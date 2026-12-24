# qico lab

A node `2:5030/87` and a point `2:5030/87.87` built from this source tree
(the repository `Dockerfile`), on an internal Docker network with the test
password `labtest`. No route out: the lab cannot call a real node. It runs
on amd64 and arm64.

```sh
cd tests/lab
docker compose up -d --build
./run.sh            # 5 rounds of binkp, hydra, zmodem and janus
./run.sh 20 binkp   # 20 rounds of binkp only
docker compose down
```

Each round puts one random file (0 bytes to 3 MB) in the outbound of each
side, calls the node from the point (`qico -b -i node:24554` for binkp,
`qico -i node:60179` for EMSI) and checks that both files arrived with the
same MD5. The modes set `protorder` in `lab-proto.conf`, which both sides
include: Hydra (`684H`), ZModem (`Z`), Janus (`J`). Janus in qico paces
itself for a modem (about 2 KB/s over TCP), so its files are smaller.

Logs: `docker exec qico-lab-point tail /var/log/qico/qico.log`, the same
for `qico-lab-node`.
