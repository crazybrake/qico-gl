#!/bin/sh
# qico lab: sessions point 2:5030/87.87 -> node 2:5030/87 with one file
# each way per round: binkp (24554), then EMSI (60179) with Hydra, ZModem
# and Janus. Each file must arrive with the same MD5. Start the lab first:
#   docker compose up -d --build
#   ./run.sh [rounds] [modes]   default: 5, "binkp hydra zmodem janus"
set -u
N=${1:-5}
MODES=${2:-binkp hydra zmodem janus}
NODE=qico-lab-node
POINT=qico-lab-point
SP=/var/spool/ftn
BIG="0 1 1000 65536 1048576 3000000"
# Janus in qico paces itself for a modem: about 2 KB/s over TCP.
SMALL="0 1 1000 4096 16384 32768"

ex() { docker exec -u ftn "$@"; }
pick() { n=$1; set -- $SIZES; i=$(( n % $# + 1 )); eval echo "\${$i}"; }

# The point calls only from this script, not from its queue manager.
docker exec "$POINT" sv down /etc/service/qico-daemon >/dev/null


fail=0
r=0
for mode in $MODES; do
  SIZES=$BIG
  case $mode in
    binkp) args="-b -i node:24554"; proto=JHZ1C ;;
    hydra) args="-i node:60179"; proto=684H ;;
    zmodem) args="-i node:60179"; proto=Z ;;
    janus) args="-i node:60179"; proto=J; SIZES=$SMALL ;;
    *) echo "unknown mode $mode" >&2; exit 2 ;;
  esac
  # one file for both sides (compose mounts it), read at each session
  echo "protorder $proto" > "$(dirname "$0")/lab-proto.conf"
  i=0
  while [ "$i" -lt "$N" ]; do
    i=$((i + 1)); r=$((r + 1))
    s1=$(pick "$r"); s2=$(pick $((r * 7 + 3)))
    tag=$mode$r$$
    ex "$NODE" sh -c "mkdir -p $SP/outbound/13a60057.pnt $SP/files &&
      head -c $s1 /dev/urandom > $SP/files/n$tag.bin &&
      echo ^$SP/files/n$tag.bin >> $SP/outbound/13a60057.pnt/00000057.flo"
    ex "$POINT" sh -c "mkdir -p $SP/outbound $SP/files &&
      head -c $s2 /dev/urandom > $SP/files/p$tag.bin &&
      echo ^$SP/files/p$tag.bin >> $SP/outbound/13a60057.flo"
    m1=$(ex "$NODE" md5sum "$SP/files/n$tag.bin" | cut -d' ' -f1)
    m2=$(ex "$POINT" md5sum "$SP/files/p$tag.bin" | cut -d' ' -f1)
    t0=$(date +%s)
    ex "$POINT" timeout 180 qico $args 2:5030/87 >/dev/null 2>&1
    rc=$?
    t=$(( $(date +%s) - t0 ))
    g1=$(ex "$POINT" sh -c "md5sum $SP/inbound/*/n$tag.bin 2>/dev/null" |
      cut -d' ' -f1)
    g2=$(ex "$NODE" sh -c "md5sum $SP/inbound/*/p$tag.bin 2>/dev/null" |
      cut -d' ' -f1)
    if [ -n "$m1" ] && [ -n "$m2" ] && [ "$g1" = "$m1" ] &&
      [ "$g2" = "$m2" ]; then
      p=$(ex "$POINT" sh -c "grep -h 'options:' /var/log/qico/qico.log |
        tail -1" | sed 's/.*options: //')
      echo "$mode round $i ($s1/$s2 bytes): ok ${t}s $p"
    else
      echo "$mode round $i ($s1/$s2 bytes): FAIL rc=$rc ${t}s" \
        "node->point ${g1:-missing} point->node ${g2:-missing}"
      fail=$((fail + 1))
    fi
  done
done
echo "protorder JHZ1C" > "$(dirname "$0")/lab-proto.conf"
echo "failures: $fail"
[ "$fail" = 0 ]
