#!/bin/sh
# ZModem over EMSI through zproxy.py, which spoils the CRC of
# the first ZRINIT in each direction; run from tests/lab/faults
set -u
cd "$(dirname "$0")/.." || exit 2
P="-p labz"
docker compose $P build -q >/dev/null 2>&1 || { echo build failed; exit 2; }
docker compose $P up -d >/dev/null 2>&1; sleep 5
echo "protorder Z" > lab-proto.conf
net=$(docker inspect -f '{{range $k,$v := .NetworkSettings.Networks}}{{$k}}{{end}}' qico-lab-node)
docker rm -f zproxy >/dev/null 2>&1
docker run -d --name zproxy --network $net -v "$PWD/faults/zproxy.py:/p.py:ro" python:3-alpine python3 -u -I /p.py >/dev/null
sleep 2
SP=/var/spool/ftn
ex() { docker exec -u ftn "$@"; }
docker exec qico-lab-point sv down /etc/service/qico-daemon >/dev/null
ex qico-lab-node sh -c "mkdir -p $SP/outbound/13a60057.pnt $SP/files &&
  head -c 100000 /dev/urandom > $SP/files/zn.bin && md5sum $SP/files/zn.bin | cut -c1-32 &&
  echo ^$SP/files/zn.bin > $SP/outbound/13a60057.pnt/00000057.flo"
ex qico-lab-point sh -c "mkdir -p $SP/outbound $SP/files &&
  head -c 100000 /dev/urandom > $SP/files/zp.bin && md5sum $SP/files/zp.bin | cut -c1-32 &&
  echo ^$SP/files/zp.bin > $SP/outbound/13a60057.flo"
ex qico-lab-point timeout 120 qico -i zproxy:60180 2:5030/87 >/dev/null 2>&1; echo "point qico rc=$?"
sleep 2
echo "--- proxy:"; docker logs zproxy 2>&1
echo "--- point log:"; ex qico-lab-point sh -c "grep -h -E 'tcpip' /var/log/qico/qico.log | grep -v DBG | tail -6"
echo "--- node log:"; ex qico-lab-node sh -c "grep -h -E 'tcpip' /var/log/qico/qico.log | grep -v DBG | tail -6"
echo "--- received:"; ex qico-lab-point sh -c "md5sum $SP/inbound/*/zn.bin 2>/dev/null | cut -c1-32"; ex qico-lab-node sh -c "md5sum $SP/inbound/*/zp.bin 2>/dev/null | cut -c1-32"
docker rm -f zproxy >/dev/null 2>&1
docker compose $P down -v >/dev/null 2>&1
