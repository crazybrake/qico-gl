#!/bin/sh
# qcc in the node container with a queue line for 2:5030/87.87
# in a pty of each width in $1 (default "40 100"); run from tests/lab/faults
set -u
cd "$(dirname "$0")/.." || exit 2
P="-p labq"
docker compose $P build -q >/dev/null 2>&1 || { echo build failed; exit 2; }
docker compose $P up -d >/dev/null 2>&1; sleep 5
SP=/var/spool/ftn
docker exec -u ftn qico-lab-node sh -c "mkdir -p $SP/outbound/13a60057.pnt $SP/files &&
  head -c 5000 /dev/urandom > $SP/files/q.bin && echo $SP/files/q.bin > $SP/outbound/13a60057.pnt/00000057.flo"
docker cp faults/qcc-run.sh qico-lab-node:/tmp/qcc-run.sh
# the queue manager fills the queue about a minute after the start
sleep 100
for cols in ${1:-40 100}; do docker exec -u ftn -e TERM=xterm qico-lab-node sh /tmp/qcc-run.sh $cols; done
docker compose $P down -v >/dev/null 2>&1
