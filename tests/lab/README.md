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

## Fault cases

The scripts in `faults/` start the lab under their own compose project
(stop the main one first: the container names are the same), set up one
fault, run one session and print the logs. The first three belong to bugs
found by gcc `-Wextra`:

- `faults/janus-full-disk.sh`: the point inbound is a 16 KiB tmpfs, the
  node sends a 40000-byte file by Janus. Good: `write error on big.bin`,
  the session fails, the node keeps the file. Bad (before
  crazybrake/qico-gl#13): `rcvd: big.bin, 40000 bytes [ok]`, 16384 bytes on
  disk, the file gone at the node.
- `faults/zmodem-bad-zrinit.sh`: `faults/zproxy.py` (in a `python:3-alpine`
  container) sits between the point and the node and changes one CRC digit
  of the first `ZRINIT` in each direction. Good: both 100000-byte files
  arrive with the same MD5. Bad (before crazybrake/qico-gl#14):
  `0b sent, 0b received`, and both sides log the session as successful.
- `faults/qcc-narrow.sh [widths]`: qcc in the node container with one queue
  line, in a pty of 40 and 100 columns. Good: no CPU, the address `87.87`
  shown. Bad (before crazybrake/qico-gl#15): at 40 columns qcc uses all of
  a CPU and stops drawing.
- `faults/hangup.sh [modes] ["recv send"]`: the qico of the node is stopped
  with SIGSTOP in the middle of a 1900 MB file, then `h` in a real qcc on
  the point. Good: the session ends at once (Janus and Hydra in 1 to 2 s).
  Bad (before crazybrake/qico-gl#4): still alive 20 s after the key. With
  that fix but without the one of crazybrake/qico-gl#17 the ZModem send
  stays alive, and the Hydra send ends after about 12 s.
