#!/bin/sh

#======================================================================================================================
# Smoke test: start the image normally (under S6, not with --entrypoint) and check:
#   1. the server starts, and is supervised directly by s6-supervise and running as dbadm
#   2. the monthly upgrade job works after the first start, which creates a file that it writes to
#   3. docker stop shuts the server down cleanly, instead of waiting for Docker to kill it (docker-mariadb#247)
#   4. the server starts again without crash recovery, and has kept its data
#
# Usage: smoke.sh IMAGE_TAG
#======================================================================================================================

set -eu

IMAGE=${1:?Usage: smoke.sh IMAGE_TAG}
NAME=smoke-mariadb-$$
LOG=/var/log/mariadb/error.log

cleanup() { docker rm -fv ${NAME} > /dev/null 2>&1 || true ; }
trap cleanup EXIT

# write a failure message, show the end of the container log and exit
fail() {
    echo "SMOKE TEST FAILED: $*"
    docker logs ${NAME} 2>&1 | tail -n 40
    exit 1
}

# run a command inside the container, with the environment that services and cron jobs have
in_container() { docker exec ${NAME} /bin/withenv sh -c "$1" 2> /dev/null; }

# run SQL as the application user
sql() { in_container "mariadb --user=smoke --password=smoke-pass smoke -Ne \"$1\""; }

# true if the server accepts connections and the upgrade service has finished
ready() { sql "SELECT 1;" > /dev/null && ! in_container "pidof mariadb-upgrade" > /dev/null; }

# wait up to 90 seconds for the server
wait_ready() {
    T=90
    until ready ; do
        [ ${T} -gt 0 ] || fail "the server was not ready in time"
        [ "$(docker inspect -f '{{.State.Running}}' ${NAME})" = "true" ] || fail "the container stopped"
        sleep 1 ; T=$((T - 1))
    done
    # on first start the upgrade begins a moment after the server is online
    sleep 5
    until ready ; do sleep 1 ; done
}

echo "Smoke testing ${IMAGE}."

# 1. server
docker run -d --name ${NAME} -e BF_DB_ROOT_PASSWORD=root-pass -e BF_DB_APPLICATION=smoke -e BF_DB_PASSWORD=smoke-pass \
    ${IMAGE} > /dev/null
wait_ready
SERVER=$(in_container "pidof mariadbd")
PARENT=$(in_container "cat /proc/\$(awk '{print \$4}' /proc/${SERVER}/stat)/comm")
[ "${PARENT}" = "s6-supervise" ] || fail "the server's parent is '${PARENT}', expected 's6-supervise'"
OWNER=$(in_container "stat -c %U /proc/${SERVER}")
[ "${OWNER}" = "dbadm" ] || fail "the server is running as '${OWNER}', expected 'dbadm'"
echo " .. the server is running as dbadm and supervised directly by s6-supervise"

# 2. monthly upgrade job
in_container "bf-cron monthly" > /dev/null || fail "the monthly upgrade job failed"
echo " .. the monthly upgrade job works"

# 3. docker stop
sql "CREATE TABLE t (id INT); INSERT INTO t VALUES (247);" || fail "could not write to the database"
docker stop -t 60 ${NAME} > /dev/null
CODE=$(docker inspect -f '{{.State.ExitCode}}' ${NAME})
[ "${CODE}" = "0" ] || fail "docker stop finished with exit code ${CODE}, expected 0"
# the log service stops before the server, so the end of the shutdown is only in the log file
docker cp ${NAME}:${LOG} - | grep -aq "Shutdown complete" || fail "the server did not shut down cleanly"
echo " .. docker stop shut the server down cleanly"

# 4. restart
docker start ${NAME} > /dev/null
wait_ready
[ "$(sql 'SELECT id FROM t;')" = "247" ] || fail "the data was not kept"
in_container "grep -i 'crash recovery' ${LOG}" && fail "the server needed crash recovery"
echo " .. the server started again without crash recovery"

echo "Smoke test passed."
