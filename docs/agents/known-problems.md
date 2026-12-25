# Known problems

New findings go to the issues of this fork, `crazybrake/qico-gl`, not to
this file: one issue per finding (what, where, how to see it), labels
`bug`, `build`, `upstream` (to fix by a PR to `glasslike/qico`),
`node-only` (packaging, CI, lab, notes), `known-limit`, `tests`, `ci`. Then
a branch `fix-*` from `dev` with a unit test in `tests/unit` (in
`tests/unit/xfail` with the issue while the fix is not in `dev`), and a PR
to `glasslike/qico` `dev` that names the issue in its body
(`Fixes crazybrake/qico-gl#N`: the issue then shows the PR and its state).
Status labels: `status: in progress` (a branch in work, assignee set),
`status: in PR` (the fix is in an open PR and in `stage`); no status label
means not started. The issue does not close by itself (the PR goes to
`dev`, the default branch of glasslike is `master`): when the PR is merged
and `dev` is synced, close it with a comment "merged in glasslike/qico#N
(`<commit>`)" and remove its line from `tests/unit/xfail`. This file keeps
the old list and pointers.

## Open

- The open issues: `gh issue list -R crazybrake/qico-gl`. Among them: 2 GiB
  files in Hydra and ZModem (#5, `known-limit`), the endless write wait of
  `tty_bufblock()` (#17, fixed in `stage`).
- ZModem ZCRC answer: `glasslike/qico#23`. qico does not ask for ZCRC
  itself, so `tests/lab` does not see it; `tests/unit/test_crc.c` checks
  the CRC.

## Fixes of the old master to check in glasslike dev

These commits of the old `crazybrake/qico` master (tag
`pre-glasslike-2026-12-24`) are not found in `glasslike/dev` by their
patch. glasslike fixed some of the same problems in its own way. Check each
one in the code of `dev`; if the problem is still there, port the fix as a
separate PR to `glasslike/qico`, then strike it here.

Checked against `dev` `d81a236` on 2026-12-24:

Still open in `dev`, to port (one PR each):

- `cf23356` janus: keep the RPOS start time in a `time_t`:
  `glasslike/qico#19`. Without it `dev` does not build on OpenBSD and on
  i386 with a 64-bit `time_t`; with it both build (portable CI of `stage`).
- `6a40c00`, `2a02db6`, `ddd6aee` printf formats: `glasslike/qico#20`
  (glasslike `6c3abe8` fixed others): a `time_t` is still printed with
  `%ld`, `%lu`, `%lo` or `%lX` in `emsi.c:566`, `freq.c:80`, `janus.c:780`,
  `ls_zsend.c:248`, `outbound.c:978`, `outbound.c:980`, `qcc.c:766`,
  `session.c:1258` (CI warnings where `time_t` is `long long`: OpenBSD,
  i386 with a 64-bit `time_t`). In `janus.c:780` and `ls_zsend.c:248` the
  file time goes on the wire, so it is wrong there, not only in the log.
- `a2223c8` files of 2 GiB and more: `glasslike/qico#21` (binkp only; Hydra
  and ZModem send such a file, only the log is wrong): glasslike `e76d56f`
  skips such a file only when binkp receives it. `txopen()` still puts
  `st_size` into the `int` `sendf.ftot`, and `rxopen()` puts the offered
  size into the `int` `recvf.ftot` for Hydra, ZModem and Janus.
- `fadd1e6` received file names "", "." or "..": `glasslike/qico#22`:
  `binkp_disk_name()` refuses them for binkp, but `rxopen()` (Hydra,
  ZModem, Janus) checks only an empty `name`, not an empty or dot base
  name.

Fixed in `dev` in its own way (no port):

- `fa0643c` binkp multi-batch: `continue` after the reset of `mib`
  (`binkp.c`, with the same comment).
- `3c36233` clserv `xrecv`: `memmove()`.
- `2b111c8` session totals: no `toff - soff` any more.
- `1696185` emsi: `EMSI_DAT` length and CRC read into `unsigned`.
- `48e8cba` hydra: 32-bit fields through `unsigned long`.
- `7a967b8` binkp `\xHH` names: `binkp_disk_name()`.
- `bd9d6dd` qctl, qcc: `getopt()` result in an `int`.
- `c7d8f2c` binkp file time: parsed with `BINKP_TIME_MAX`.
- `97ebe83`, `2649f64` C23 builds: the portable CI of `stage` builds on all
  systems (macOS: see the run).
- `0e6ab71` qcc at EOF of stdin: `glasslike/qico#16`, merged (`b6bdf0b`).

## Fixed (in the old master, in glasslike dev unless listed above)

- binkp without NR: an `M_GET` that came after a small file was sent to the
  end ("got M_GET for unknown file") was ignored, so every session hung
  until the timeout and the file never went; seen on 2:5030/87 with a binkd
  1.1a-115 link that kept a partial file (PR #34). on the node since
  2026-12-20, the stuck bundle then went from the offset binkd asked.
- binkp/1.1 multi-batch: both qico sides waited for each other's EOB of the
  next batch until `BP_TIMEOUT` (PR #5).
- Zero-sized `.bsy`/`.csy` (written by tossers) locked a link forever:
  `killoldbsy` (PR #6); glasslike has `kill-old-bsy` (`12h`) instead.
- binkp: a zero-length file was never completed by the receiver, so the
  session hung (PR #7).
- Queue manager SIGSEGV on the node about every 10 days: use-after-free
  when a dead line was the list tail (PR #10).
- `loglevels` empty or with empty items read past the string (PR #12); qcc
  left the terminal in the German NRC set (PR #13).
- binkp inactivity timeout fixed at 300 s: `bptimeout` (PR #15); client
  port open to the world: `serveraddr` (PR #16).
- "4095M received" in `total:` lines after a resumed file: the line used
  `toff - soff` (start of the last file) instead of `toff - stot`.
- Allocation failures: `xmalloc()`, `xcalloc()` and `xrealloc()` log "could
  not allocate" and abort; the message printed `size_t` with `%d`. On the
  old node host the inbound qico ran under `softlimit -m 3000000` (3 MB),
  too little for sessions with long file lists and even for the log line;
  the node now uses 30 MB.
