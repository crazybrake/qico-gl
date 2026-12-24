# Unit tests

Tests of single functions of qico, without a session or a peer. Each
`test_*.c` is a program: it is linked with the objects of qico except
`main.o` (`unit_main.c` gives the few symbols of `main.c`), so it tests the
code that qico runs, and returns 1 when a check fails.

## Run

```sh
./configure && make
sh tests/unit/run.sh
```

On the BSDs: `MAKE=gmake sh tests/unit/run.sh`. With the sanitizers, build
the tree and the tests with the same flags:

```sh
SAN="-O1 -g -fno-omit-frame-pointer -fsanitize=address,undefined -fno-sanitize-recover=undefined"
make clean && make CFLAGS="$SAN -Wall" LDFLAGS="$SAN"
EXTRA_CFLAGS="$SAN" sh tests/unit/run.sh
```

CI (`portable.yml`) runs the tests on each system after the build, and once
more with the sanitizers on Linux.

The job `coverage` shows what the tests cover: a table in the summary of
the CI run, and the artifact `coverage` with an HTML report of each file
(`index.html`). The same by hand, with `gcovr`:

```sh
make clean && make CFLAGS="-O0 -g --coverage" LDFLAGS="--coverage"
EXTRA_CFLAGS="--coverage" sh tests/unit/run.sh
gcovr -r . -f src/ --html-details coverage/index.html
```

## Write a test

- One file per area: `test_<area>.c`, with `#include "headers.h"` and
  `#include "unit.h"`; checks with `CHECK()`, `CHECK_INT()`, `CHECK_STR()`;
  the end is `UNIT_DONE("<area>")`.
- A test for a fix fails on the code before the fix and passes after it.
- Set up only the state that the function reads (for example `rnode` for
  `flagexp()`); do not change the code of qico only for a test.
- A test that fails on `dev` for a known open problem goes into `xfail`
  with the number of its checks that fail for it and the issue: `run.sh`
  reports it and does not fail. Another number of failed checks is a new
  failure (a known problem must not hide a new one). When the fix is in
  `dev`, `run.sh` says so; remove the line.

## Tests

| file | what |
|---|---|
| `test_crc.c` | CRC32 of `crc.c` and of ZModem against the CRC-32 check value; NUL bytes count |
| `test_flagexp.c` | if-expressions: flags of the remote node, the operators give 0 or 1, many parses one after the other, a bad expression |
| `test_log.c` | `log_init()`: a log file, syslog `$facility` and `$facility:priority`, bad names |
| `test_tools.c` | `qbasename()`; `islocked()` with no file, an empty, a live and a stale pid file, and no descriptor lost |
