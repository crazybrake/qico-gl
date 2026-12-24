# qico point 2:5030/87.87

The image builds the Debian qico package from this source tree in a builder
stage and installs it into a clean Debian runtime image. `runsvdir` is PID 1.
It supervises the foreground qico daemon, an ipsvd `tcpsvd` listener for
BinkP, and a log follower.

## Configure the password

Create `f87-passwd` in qico configuration format for the uplink
`2:5030/87` (the supplied Compose file mounts it read-only):

```text
password        2:5030/87              your-secret-here
```

Do not commit the real password. Restrict the file on the host:

```sh
chmod 600 f87-passwd
```

## Build and run

```sh
docker compose build
docker compose up -d
docker compose logs -f
```

The BinkP listener is published on TCP port 24554. The qcc control interface
is published on host loopback (`127.0.0.1:60178`) and is not exposed to the
network. Persistent mail queues,
inbound files, and logs are kept below `state/`, so rebuilding or replacing
the container does not remove them.

To move the node to another machine, copy the repository (including your
uncommitted `f87-passwd`) and the `state/` directory, then run the same
Compose commands. Alternatively, transfer a prebuilt image with `docker save`
and `docker load`; keep `compose.yaml`, the password file, and `state/` beside
it.

## Operations

```sh
docker compose ps
docker compose exec qico sv status /etc/service/*
docker compose exec qico qico -T
docker compose restart qico
```

Run qcc installed on the Docker host with:

```sh
qcc -a 127.0.0.1 -P 60178
```

The image uses the `qico-qcc` Debian package, so the frontend can also be
started inside the container with `docker compose exec qico qcc`. No qcc UI
password is configured because the published port is restricted to loopback.

To change station metadata or paths, edit `docker/qico.conf` and rebuild the
image. The spool and logs remain intact because they are host-mounted.
