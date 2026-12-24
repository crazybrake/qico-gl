# Tests and the FTN lab

## Unit tests

- Each code change has unit tests for the functions that it changes, in
  `tests/unit`, run by `make check`. A test for a fix fails on the code
  before the fix and passes after it; put both results in the PR.
- Grow the coverage: when a change touches a function without tests, add
  tests for it, also for the old behaviour that does not change. Start with
  pure functions (CRC, file names, address and flag parsing, the status
  file); for code that reads the config or globals, set up the minimal
  state in the test, do not change the code only for the test.
- Run the unit tests on each system of `portable.yml` (`make check` is a CI
  step), and once more with the sanitizers (below).
- `tests/unit/run.sh` builds and runs the tests (see
  `tests/unit/README.md`); a test that fails on `dev` for an open issue
  goes into `tests/unit/xfail`.
- `tests/unit` is in this fork only (not in `glasslike/qico`): propose it
  to the maintainer as its own PR (crazybrake/qico-gl#6). Until then, a fix
  PR to `glasslike` names the test in the fork and its result before and
  after the fix.

## Sanitizers

- Build the unit tests with
  `CFLAGS="-O1 -g -fno-omit-frame-pointer -fsanitize=address,undefined -fno-sanitize-recover=undefined"`
  (and the same in `LDFLAGS`) and run them; a sanitizer report is a test
  failure. Use gcc on Linux and clang on macOS or FreeBSD: they find
  different things.
- Also run the lab with a sanitizer build of the node and the point, for
  each change of a protocol or session file. This is not a normal CI test:
  the sessions are slow, the timing changes, and a report can come from
  code that the change did not touch. Read each report: fix it in its own
  branch, or write it to `docs/agents/known-problems.md`. Set
  `ASAN_OPTIONS=detect_leaks=0` for the daemon if the leaks at exit hide
  the real reports, and log to a file
  (`ASAN_OPTIONS=log_path=/var/log/qico/asan`,
  `UBSAN_OPTIONS=print_stacktrace=1:log_path=/var/log/qico/ubsan`).
- Never run a sanitizer build on the live node.

## The lab

- Portable lab: `tests/lab` (see its README): node and point built from
  this tree in Docker, binkp and EMSI (Hydra, ZModem, Janus) sessions with
  files both ways; amd64 and arm64. Run it for each change of a protocol or
  session file, on amd64 and on arm64.
- Against older qico: run the same rounds with the node or the point on the
  build that 2:5030/87 ran before, and on the original i386 0.57.1xe
  packages (a reference image, not in this tree), in all four pairs
  (new/new, old/new, new/old, old/old). Older peers must keep working.
- Builds on other systems: `portable.yml` on each push (see
  `build-release.md`).
- qico rereads its config on `qctl -R` or SIGHUP; no restart needed.
