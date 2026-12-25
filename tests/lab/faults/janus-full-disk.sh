#!/bin/sh
# Janus, node -> point, a 40000-byte file into a point inbound
# on a 16 KiB tmpfs (a full disk); run from tests/lab/faults
set -u
cd "$(dirname "$0")/.." || exit 2
cat > faults/full.yaml <<'Y'
services:
  point:
    tmpfs:
      - /var/spool/ftn/inbound:size=16k,mode=1777
Y
P="-p labj -f compose.yaml -f faults/full.yaml"
docker compose $P build -q >/dev/null 2>&1 || { echo build failed; exit 2; }
docker compose $P up -d >/dev/null 2>&1; sleep 5
echo "protorder J" > lab-proto.conf
SP=/var/spool/ftn
ex() { docker exec -u ftn "$@"; }
docker exec qico-lab-point sv down /etc/service/qico-daemon >/dev/null
ex qico-lab-point sh -c "mkdir -p $SP/inbound/protected $SP/inbound/unprotected; df -k $SP/inbound | tail -1"
ex qico-lab-node sh -c "mkdir -p $SP/outbound/13a60057.pnt $SP/files &&
  head -c 40000 /dev/urandom > $SP/files/big.bin && md5sum $SP/files/big.bin &&
  echo ^$SP/files/big.bin > $SP/outbound/13a60057.pnt/00000057.flo"
ex qico-lab-point timeout 120 qico -i node:60179 2:5030/87 >/dev/null 2>&1; echo "point qico rc=$?"
sleep 2
echo "--- point log:"; ex qico-lab-point sh -c "grep -h -i -E 'janus|big.bin|write error|error|session' /var/log/qico/qico.log | tail -12"
echo "--- node log:"; ex qico-lab-node sh -c "grep -h -i -E 'big.bin|janus|session|error' /var/log/qico/qico.log | tail -8"
echo "--- point inbound:"; ex qico-lab-point sh -c "find $SP/inbound -type f -exec ls -l {} \; ; md5sum $SP/inbound/*/big.bin 2>/dev/null"
echo "--- node: file left to send?"; ex qico-lab-node sh -c "ls -l $SP/files/big.bin 2>&1; cat $SP/outbound/13a60057.pnt/00000057.flo 2>&1"
docker compose $P down -v >/dev/null 2>&1
rm -f faults/full.yaml
