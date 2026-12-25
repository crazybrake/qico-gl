#!/bin/sh
# inside the point: qcc in a pty, slot 1, then h
( sleep 2; printf 1; sleep 1; date +%s.%N > /tmp/key; printf h; sleep 20 ) |
  script -qc "stty cols 100 rows 30; timeout --foreground -s KILL 24 qcc" /dev/null > /tmp/qcc.out 2>&1 &
i=0; while [ $i -lt 23 ] && ! [ -f /tmp/end ]; do sleep 1; i=$((i+1)); done
