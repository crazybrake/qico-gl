#!/bin/sh
# Unit tests of qico. Build the tree first (./configure && make), then:
#   tests/unit/run.sh [built tree]          (default: the tree of this file)
# Each test_*.c is linked with the objects of qico except main.o, so it
# tests the code that qico runs; unit_main.c gives what main.o gave. A test program returns 1 when a check
# fails; this script returns 1 when a test fails or does not build.
# EXTRA_CFLAGS is added to the compiler flags of the tests (for example
# the sanitizer flags; build the tree with the same flags). A test in
# the file xfail fails for a known open problem with the number of
# failed checks given there and does not count; any other number fails.
set -u
here=$(cd "$(dirname "$0")" && pwd)
top=$(cd "${1:-$here/../..}" && pwd)
src="$top/src"
out="$top/tests/unit/bin"

[ -f "$src/Makefile" ] || { echo "no $src/Makefile: run ./configure and make first" >&2; exit 1; }
vars=$(cd "$src" && ${MAKE:-make} -s -f Makefile -f "$here/vars.mk" unit-vars) || exit 1
cc=$(echo "$vars" | sed -n 1p)
cppflags=$(echo "$vars" | sed -n 2p)
cflags=$(echo "$vars" | sed -n 3p)
ldflags=$(echo "$vars" | sed -n 4p)
objs=""
for o in $(echo "$vars" | sed -n 5p); do
	case "$o" in
	main.o|-*) ;;
	*.o) [ -f "$src/$o" ] || { echo "no $src/$o: run make first" >&2; exit 1; }
	     objs="$objs $src/$o" ;;
	esac
done
libs=$(echo "$vars" | sed -n 6p)

mkdir -p "$out"
fail=0
$cc $cppflags -I"$src" -I"$top" $cflags ${EXTRA_CFLAGS:-} -c -o "$out/unit_main.o" "$here/unit_main.c" || exit 1
objs="$objs $out/unit_main.o"
for t in "$here"/test_*.c; do
	n=$(basename "$t" .c)
	if ! $cc $cppflags -I"$src" -I"$top" -I"$here" $cflags ${EXTRA_CFLAGS:-} \
		-o "$out/$n" "$t" $objs $ldflags ${EXTRA_CFLAGS:-} $libs; then
		echo "$n: does not build"
		fail=1
		continue
	fi
	# xfail: "<test> <failed checks> <issue>"
	known=$(sed -n "s/^$n[[:space:]][[:space:]]*//p" "$here/xfail")
	want=${known%%[[:space:]]*}
	issue=${known#*[[:space:]]}
	res=$( cd "$out" && "./$n" 2>&1 ); rc=$?
	printf '%s\n' "$res"
	got=$(printf '%s\n' "$res" | sed -n 's/^.*: [0-9]* checks, \([0-9]*\) failed$/\1/p' | tail -1)
	if [ $rc = 0 ]; then
		[ -n "$known" ] && echo "$n: passes now; remove it from tests/unit/xfail ($issue)"
	elif [ -n "$known" ] && [ "$got" = "$want" ]; then
		echo "$n: $got failed checks, a known problem: $issue"
	elif [ -n "$known" ]; then
		echo "$n: ${got:-?} failed checks, not the $want of $issue: a new failure"
		fail=1
	else
		fail=1
	fi
done
[ $fail = 0 ] && echo "unit tests: all passed" || echo "unit tests: FAILED"
exit $fail
