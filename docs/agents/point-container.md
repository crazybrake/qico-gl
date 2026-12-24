# Container for point 2:5030/87.87

This repository builds qico Debian packages and a reusable container for
the Fidonet point `2:5030/87.87`. Keep the container workflow working
whenever changing qico, Debian packaging, Docker files, or runtime
configuration.

## Container architecture

- `Dockerfile` is a multi-stage build based on `debian:bookworm-slim`.
- The builder runs `autoreconf --install --force`, builds the Debian
  packages, and exports `qico-common` plus `qico-qcc` into the runtime
  stage.
- Use `qico-qcc`, not the mutually conflicting `qico` package, because the
  runtime must contain the ncurses `qcc` frontend.
- `/usr/bin/runsvdir -P /etc/service` is PID 1.
- `/etc/service/qico-daemon/run` supervises foreground `qico -f` as `ftn`.
- `/etc/service/binkp/run` supervises ipsvd's `/usr/bin/tcpsvd` on TCP
  24554. Debian's `ipsvd` package calls the binary `tcpsvd`, not
  `tcpserver`.
- Every accepted BinkP session runs `/usr/sbin/qico -a binkp` as `ftn:ftn`.
- `/etc/service/qico-log/run` follows qico logs into container stdout.
- The healthcheck uses `sv check` for the BinkP and daemon services. Do not
  use `sv status` as a healthcheck because its aggregate exit status is
  unsuitable.

## Address and uplink

- Local point address: `2:5030/87.87`.
- Uplink address: `2:5030/87`.
- Uplink BinkP hostname: `nvm2.spb.ru`.
- BinkP port: TCP 24554.
- The tested hostname resolved to `161.35.68.212` on 2026-08-03; always
  prefer the hostname because the address can change.
- A real test session was completed successfully on 2026-08-03 using
  CRAM-MD5. The remote identified itself as `2:5030/87`; no traffic was
  queued, so the session transferred zero bytes and ended with
  `session successful [ok]`.

Manual outbound test from a running container:

```sh
docker compose exec -u ftn qico qico -b -i nvm2.spb.ru 2:5030/87
```

Equivalent low-level form inside the container:

```sh
chpst -u ftn:ftn /usr/sbin/qico -b -i nvm2.spb.ru 2:5030/87
```

Check the result without exposing secrets:

```sh
docker compose exec qico tail -n 120 /var/log/qico/qico.log
```

Look for `established binkp/1.1 session` and
`session with 2:5030/87 successful [ok]`.

## Password handling

- The real uplink password is stored on the host in `f87-passwd` using qico
  syntax:

  ```text
  password        2:5030/87              SECRET
  ```

- `f87-passwd` is ignored by Git. Never commit it, print it, include it in
  an image layer, put it on a command line, or include its value in
  logs/replies.
- Keep it mode 0600 on the host: `chmod 600 f87-passwd`.
- Compose mounts it read-only at `/run/secrets/f87-passwd`.
- The entrypoint, running as root, copies it to `/run/qico/qico.passwd`
  with owner `ftn:ftn` and mode 0600. This copy is necessary because a
  bind-mounted mode-0600 file keeps the host UID and is usually unreadable
  by container UID 100 (`ftn`).
- The fallback `docker/qico.passwd` contains only `CHANGE_ME` and is safe
  for the image. Startup warns when the fallback is used.
- When a restricted Docker daemon cannot mount paths below the repository,
  make a temporary protected copy in `/tmp`, mount that at
  `/run/secrets/f87-passwd`, and remove it immediately after testing. Do
  not weaken permissions on the original file.

## Build and run

Normal deployment:

```sh
chmod 600 f87-passwd
docker compose build
docker compose up -d
docker compose logs -f
```

If the Compose plugin is unavailable, build directly:

```sh
docker build -t qico:2.5030.87.87 .
```

The expected image tag is `qico:2.5030.87.87`. On this development host the
verified image was about 29 MB. Builder warnings from old Autotools code
and debhelper compatibility level 8 are currently non-fatal.

Inspect runtime state:

```sh
docker compose ps
docker compose exec qico sv check \
  /etc/service/binkp \
  /etc/service/qico-daemon \
  /etc/service/qico-log
docker compose exec qico qico -t
```

Expected results are all services `ok: run`, qico reporting
`Config file is OK`, and the container health status becoming `healthy`.

## Ports and qcc

- TCP 24554 is publicly published for incoming BinkP.
- TCP 60178 is the qico/qcc control interface.
- Compose binds 60178 to `127.0.0.1` only. Keep this loopback restriction
  unless UI authentication and network protections are deliberately added.
- `docker/qico.conf` sets `server 60178` and currently does not set
  `serverpwd`; loopback binding is therefore the security boundary.

Run qcc from the host terminal through Docker:

```sh
docker compose exec qico qcc -n
```

Or use a qcc binary installed/built on the host:

```sh
qcc -n -a 127.0.0.1 -P 60178
```

`-a` selects the host, `-P` selects the UI port, and `-n` disables beeps.
Exit with `q` or F10. The host-to-container connection on `127.0.0.1:60178`
and the ncurses UI were tested successfully.

If `serverpwd` is later enabled in `docker/qico.conf`, connect with
`qcc -w-` to request the UI password interactively. Do not pass a real
password directly as `-w PASSWORD`, because it becomes visible in the
process list.

## Persistent data and migration

Compose keeps mutable state outside the image:

- `state/spool` -> `/var/spool/ftn`
- `state/log` -> `/var/log/qico`
- `f87-passwd` -> `/run/secrets/f87-passwd` (read-only)

The entrypoint creates required inbound, outbound, qstoutbound, nodelist,
log, and runtime directories and assigns them to `ftn`. Rebuilding or
replacing the container must not delete `state/`.

To migrate, copy the repository or Compose/Docker files, `f87-passwd`, and
the entire `state/` directory. The image can be rebuilt on the target or
moved with `docker save qico:2.5030.87.87` and `docker load`. Restore
restrictive password permissions before starting.

## Relevant files

- `Dockerfile`: package build and runtime image.
- `compose.yaml`: ports, persistent mounts, restart policy.
- `docker/qico.conf`: point and runtime qico configuration.
- `docker/qico.passwd`: non-secret fallback template.
- `docker/entrypoint.sh`: directories, ownership, secret installation,
  config validation, and PID 1 handoff.
- `docker/services/*/run`: runit services.
- `DOCKER.md`: user-facing quick-start documentation.
- `debian/rules`, `debian/*.install`: parallel-safe Debian package build.

The entrypoint has no deployment-specific path or account literals in its
logic. Its defaults can be overridden with `QICO_USER`, `QICO_GROUP`,
`QICO_BIN`, `QICO_RUN_DIR`, `QICO_SPOOL_DIR`, `QICO_LOG_DIR`,
`QICO_SPOOL_SUBDIRS`, `QICO_BINKP_ADDRESS`, `QICO_BINKP_PORT`,
`QICO_BINKP_CONNECTIONS`, `QICO_PASSWORD_SOURCE`, `QICO_PASSWORD_FALLBACK`,
`QICO_PASSWORD_FILE`, `QICO_PASSWORD_PLACEHOLDER`, `QICO_DIR_MODE`,
`QICO_LOG_MODE`, `QICO_SECRET_MODE`, `QICO_MASTER_LOG`, and
`QICO_SESSION_LOG`. Keep these defaults aligned with `docker/qico.conf`,
Compose mounts, and runit scripts.

## Verification after changes

At minimum run:

```sh
git diff --check
docker build -t qico:2.5030.87.87 .
```

Then start a temporary container with the real password mounted only when
an authorized live-session test is required. Verify `sv check`, `qico -t`,
Docker health, TCP 60178 from the host, and qcc startup. Do not make an
external FTN call merely as a generic build smoke test; live calls require
explicit user authorization.

Preserve unrelated user changes and build artifacts. In particular, do not
delete or overwrite local secrets, `state/`, or unrelated dirty-worktree
files.
