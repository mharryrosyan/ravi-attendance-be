# Attendance PHP sandbox

Source: `https://github.com/orangehrm/orangehrm.git` v5.9.1, `230e9cfbe33c45a81e0186d5077709171cea2c7e`. Imported unchanged paths: `bin`, `build`, `devTools/core`, `installer` (including its separate installer client), `lib`, `src` except `src/client` and `src/test/functional`, `web`, root `.gitignore`, `.htaccess`, `CHANGELOG.TXT`, `index.php`, `phpunit.xml`, `LICENSE`. Source, fixtures and copyright notices remain GPL; provide corresponding source/build instructions and review third-party notices before any distribution. No upstream deployment workflows imported.

PHP owns Twig HTML, authentication, sessions, API, `/attendance/images/` and database-backed theme images. The only proxied FE path is `/attendance/dist/`. The FE image ID replaces the filesystem build timestamp; no asset fallback. From a clean checkout:

```sh
docker build -t ravi-attendance-be:local .
docker pull mariadb@sha256:e5fe75b2b9de0eb9f6f9a4d9c97272fb3a7480e389ccd487a786bab2a12cc0d7
docker pull nginx@sha256:8eb04fe3b385090e9aa02961f77398ad09b6bf33ab07f6669a5bb7acce22c0d3
export DB_IMAGE=$(docker image inspect -f '{{.Id}}' mariadb@sha256:e5fe75b2b9de0eb9f6f9a4d9c97272fb3a7480e389ccd487a786bab2a12cc0d7)
export EDGE_IMAGE=$(docker image inspect -f '{{.Id}}' nginx@sha256:8eb04fe3b385090e9aa02961f77398ad09b6bf33ab07f6669a5bb7acce22c0d3)
export BE_IMAGE=$(docker image inspect -f '{{.Id}}' ravi-attendance-be:local)
# Export FE_IMAGE separately: use the exact image ID supplied by the FE build.
bash sandbox/up.sh
```

This disposable single-user stack is not a production deployment. Only the nginx edge publishes a host port (127.0.0.1:18742); PHP uses its CLI web server, MariaDB and the assets server have no host ports. Secrets are generated under `.sandbox/` (ignored, private); login as `Admin` with the password in `.sandbox/admin`. No CORS or cookie-domain overrides. `bash sandbox/down.sh` removes this stack, **including its DB**. Re-run `up.sh` for a fresh DB. No other project shares these containers or networks.

For an update, diff the two pinned upstream commits for these paths, port changes on a branch, recheck installer/lock/platform requirements and verify fixtures, browser login, punches, list and missing asset behavior against the matching FE. No Ravi publication/release gate is implied.
