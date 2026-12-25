#!/bin/sh
# A session point -> node whose node side stops (SIGSTOP), then `h` in a
# real qcc on the point: how long the session lives after it.
# usage: hangup.sh [modes] [directions]; run from tests/lab/faults
set -u
cd "$(dirname "$0")/.." || exit 2
X=${LABX:-}; P="-p labh$X"; NODE=qico-lab-node$X; POINT=qico-lab-point$X
SP=/var/spool/ftn
ex() { docker exec -u ftn "$@"; }
[ -n "${NOBUILD:-}" ] || docker compose $P build -q >/dev/null 2>&1 || { echo build failed; exit 2; }
docker compose $P up -d >/dev/null 2>&1; sleep 4
docker cp -q faults/hangup-qcc.sh $POINT:/tmp/hangup-qcc.sh
for mode in ${1:-binkp hydra zmodem janus}; do for dir in ${2:-recv send}; do
  case $mode in
    binkp) args="-b -i node:24554"; proto=JHZ1C ;;
    hydra) args="-i node:60179"; proto=684H ;;
    zmodem) args="-i node:60179"; proto=Z ;;
    janus) args="-i node:60179"; proto=J ;;
  esac
  echo "protorder $proto" > lab-proto.conf
  ex $NODE sh -c "rm -rf $SP/outbound/* $SP/files $SP/inbound/*/*; mkdir -p $SP/outbound/13a60057.pnt $SP/files"
  ex $POINT sh -c "rm -rf $SP/outbound/* $SP/files $SP/inbound/*/* $SP/qstoutbound/*; mkdir -p $SP/files"
  if [ $dir = recv ]; then
    ex $NODE sh -c "truncate -s 1900M $SP/files/big.bin; echo $SP/files/big.bin > $SP/outbound/13a60057.pnt/00000057.flo"
  else
    ex $POINT sh -c "truncate -s 1900M $SP/files/big.bin; echo $SP/files/big.bin > $SP/outbound/13a60057.flo"
  fi
  ex $POINT sh -c 'wc -l < /var/log/qico/qico.log' > /tmp/n$X.$$ 2>/dev/null || echo 0 > /tmp/n$X.$$
  ex -d $POINT sh -c "qico $args 2:5030/87 >/dev/null 2>&1; date +%s.%N > /tmp/end"
  ex $POINT rm -f /tmp/end /tmp/key
  sleep 1.5
  # stop only the session of the node (qico with a session, not the daemon)
  docker exec $NODE sh -c 'for p in /proc/[0-9]*; do c=$(tr "\0" " " < $p/cmdline 2>/dev/null); case $c in *anager*|*runsv*|*tcpsvd*|*ipsvd*|"sh "*|"") ;; *qico*) kill -STOP ${p#/proc/}; echo stopped;; esac; done' | tr '\n' ' '
  ex -e TERM=xterm $POINT sh /tmp/hangup-qcc.sh
  echo "$mode $dir: $(ex $POINT sh -c 'if [ -f /tmp/end ]; then awk "BEGIN{printf \"ended %.1f s after h\", $(cat /tmp/end)-$(cat /tmp/key)}"; else echo "still alive 20 s after h"; fi')"
  ex $POINT sh -c "tail -n +$(( $(cat /tmp/n$X.$$) + 1 )) /var/log/qico/qico.log" | grep -v DBG | tail -3 | cut -c1-130 | sed 's/^/    /'
  docker exec $NODE sh -c 'for p in /proc/[0-9]*; do grep -q "^State:.*T" $p/status 2>/dev/null && kill -KILL ${p#/proc/}; done'
  docker exec $POINT sh -c 'for p in /proc/[0-9]*; do c=$(tr "\0" " " < $p/cmdline 2>/dev/null); case $c in *anager*|*runsv*|*svd*|"sh "*|"") ;; *qico*) kill -KILL ${p#/proc/};; esac; done'
done; done
docker compose $P down -v >/dev/null 2>&1; rm -f /tmp/n$X.$$
