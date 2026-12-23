# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [10.1.5] - 2026-12-23

### Changed

- MariaDB is started directly instead of by `mariadbd-safe`, so settings in a `[mariadbd-safe]` section of your own
  configuration files are no longer used.
- Base image updated to `bfren/debian-s6` [5.0.9](https://github.com/bfren/docker-debian-s6/blob/v5.0.9/CHANGELOG.md).
  The MariaDB and Debian versions are unchanged.

### Fixed

- `docker stop` shuts MariaDB down cleanly ([#247](https://github.com/bfren/docker-mariadb/issues/247)). Before,
  `mariadbd-safe` ignored the request to stop, so Docker waited for its timeout and then killed the container, and
  MariaDB had to run crash recovery on the next start.

### Security

- The server never runs as root - before, it was started as root and then changed to `dbadm`, and `mariadbd-safe` kept
  running as root beside it.
- `db-upgrade`, including the monthly check, runs `mariadb-upgrade` as `dbadm` instead of root
  ([docker-alpine-s6#228](https://github.com/bfren/docker-alpine-s6/issues/228)).

## [10.1.4] - 2026-12-21

### Changed

- Base image updated to `bfren/debian-s6` [5.0.8](https://github.com/bfren/docker-debian-s6/blob/v5.0.8/CHANGELOG.md),
  which moves to Nushell 0.118.0 - your own Nushell scripts may need changes. The MariaDB and Debian versions are
  unchanged.

### Security

- `/etc/my.cnf` and `/etc/my.cnf.d` now belong to `root:dbadm` rather than `dbadm:dbadm`. MariaDB runs `mariadbd-safe`
  as root, and it reads start-up options (such as `--mysqld` and `--malloc-lib`) from these files, so a process running
  as the `dbadm` user - for example a compromised server - could previously rewrite them to execute code as root in the
  container. The server still reads its configuration as before.

## [10.1.3] - 2026-12-16

### Security

- Base image updated to `bfren/debian-s6` [5.0.7](https://github.com/bfren/docker-debian-s6/blob/v5.0.7/CHANGELOG.md),
  which fixes a use-after-free in BusyBox `awk` (CVE-2026-38753). The MariaDB and Debian versions are unchanged.

## [10.1.2] - 2026-12-06

### Changed

- Base image updated to `bfren/debian-s6` [5.0.6](https://github.com/bfren/docker-debian-s6/blob/v5.0.6/CHANGELOG.md),
  which moves to `bfren/debian` 6.1.0 and BusyBox 1.38.0. Each MariaDB version stays on the same Debian version.

## [10.1.1] - 2026-12-03

### Changed

- Base image updated to `bfren/debian-s6` [5.0.5](https://github.com/bfren/docker-debian-s6/blob/v5.0.5/CHANGELOG.md).

## [10.1.0] - 2026-11-25

### Added

- MariaDB 13.1 (13.1.2) and 13.2 (13.2.1), on Debian 13 (trixie). Both are short-term releases.

### Changed

- Base image updated to `bfren/debian-s6` 5.0.4, which moves Debian 13 to 13.8 and rebuilds BusyBox, figlet and
  Nushell without changing their versions - see the
  [Debian + S6 changelog](https://github.com/bfren/docker-debian-s6/blob/main/CHANGELOG.md).

### Fixed

- README: changing a password is now a list of steps. It says that `db-root` logs in with the current
  `BF_DB_ROOT_PASSWORD` and that the application user has two accounts to change.
- README: step-by-step instructions for moving a database between containers and adding a database.
- README: the helper commands table shows how to run each command.
- The `compose` examples now use the Quay.io image, like the rest of the examples.

## [10.0.3] - 2026-11-20

### Changed

- MariaDB updated to 10.11.20, 11.4.14, 11.8.10 and 12.3.4.

## [10.0.2] - 2026-11-10

### Changed

- Base image updated to `bfren/debian-s6` 5.0.2, which updates Nushell to 0.117.0 (your own Nushell scripts may
  need changes) and keeps the container starting when `BF_TZ` cannot be set - see the
  [Debian + S6 changelog](https://github.com/bfren/docker-debian-s6/blob/main/CHANGELOG.md).
- `BF_DB_DATABASE` accepts commas as well as spaces between database names, as `bfren/postgresql` does.

### Fixed

- A password containing a single quote or backslash no longer stops MariaDB from starting - passwords, user names
  and database names are now escaped in the generated SQL, including in `db-disable-super-user`.

### Security

- The initialisation script `/tmp/init.sql` is deleted once the server is online. Before, MariaDB ran it on every
  start - granting super user access again after `db-disable-super-user`, and resetting passwords changed using
  SQL - and it left the passwords readable in `/tmp`.

## [10.0.1] - 2026-11-06

### Changed

- Base image updated to `bfren/debian-s6` 5.0.1, which rebuilds BusyBox, figlet and Nushell (Debian is unchanged) -
  see the
  [Debian + S6 changelog](https://github.com/bfren/docker-debian-s6/blob/main/CHANGELOG.md).

## [10.0.0] - 2026-11-05

### Changed

- **Breaking:** base image updated to `bfren/debian-s6` 5.0.0 - see the
  [Debian + S6 changelog](https://github.com/bfren/docker-debian-s6/blob/main/CHANGELOG.md).
  `bf env set` must now run as root.
- Images are built and published by the shared `bfren/docker` build workflow (`build.yml`), replacing the separate
  `dev.yml` and `publish.yml` workflows.

### Fixed

- Backups are written straight to the file instead of being held in memory first, so large databases no longer need
  that much memory to back up.
- `db-export dump` is refused - `/backup/dump.sql` would be restored on the next start.

[10.1.5]: https://github.com/bfren/docker-mariadb/compare/v10.1.4...v10.1.5
[10.1.4]: https://github.com/bfren/docker-mariadb/compare/v10.1.3...v10.1.4
[10.1.3]: https://github.com/bfren/docker-mariadb/compare/v10.1.2...v10.1.3
[10.1.2]: https://github.com/bfren/docker-mariadb/compare/v10.1.1...v10.1.2
[10.1.1]: https://github.com/bfren/docker-mariadb/compare/v10.1.0...v10.1.1
[10.1.0]: https://github.com/bfren/docker-mariadb/compare/v10.0.3...v10.1.0
[10.0.3]: https://github.com/bfren/docker-mariadb/compare/v10.0.2...v10.0.3
[10.0.2]: https://github.com/bfren/docker-mariadb/compare/v10.0.1...v10.0.2
[10.0.1]: https://github.com/bfren/docker-mariadb/compare/v10.0.0...v10.0.1
[10.0.0]: https://github.com/bfren/docker-mariadb/compare/v9.0.3...v10.0.0
