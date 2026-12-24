#!/bin/sh
# inside the lab node: qcc in a pty of $1 columns for 20 s
cols=$1
sleep 25 | script -qc "stty cols $cols rows 25; timeout --foreground -s KILL 20 qcc" /dev/null > /tmp/q$cols.out 2>&1 &
sleep 10
echo "cols $cols, after 10 s:"
for p in /proc/[0-9]*; do
  case $(tr -d '\0' < $p/cmdline 2>/dev/null) in
    qcc*) awk '{print "  qcc pid", $1, "state", $3, "cpu", ($14+$15)/100 " s"}' $p/stat ;;
  esac
done
sleep 12
n=0; for p in /proc/[0-9]*; do case $(tr -d '\0' < $p/cmdline 2>/dev/null) in qcc*) n=$((n+1));; esac; done
echo "  qcc left: $n; output $(wc -c < /tmp/q$cols.out) bytes, '87.87' shown $(grep -c '87\.87' /tmp/q$cols.out) times"
