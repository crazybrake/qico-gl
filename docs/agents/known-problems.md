# Known problems

Problems found in qico. Move an entry to "Fixed" with its PR when the PR is
merged. PR numbers without a repository are of the old fork
`crazybrake/qico`; new fixes go to `glasslike/qico` from branches of this
fork.

## Open

- Files of 2 GiB and more are refused (PR #18: not sent, kept in the
  outbound; M_SKIP on receive). Sending them needs 64-bit sizes and offsets
  in `sendf`/`recvf` (`src/qcconst.h`), every protocol and the qcc IPC
  (`FETCH32`).
- qcc hangup (`h`) does not end a binkp or other IP session: qcc sends
  `QR_HANGUP` only to the session over UDP, and the session reads it at the
  top of its loop, while it waits in `select()` on the link socket for up
  to `bptimeout`.

## Fixes of the old master to check in glasslike dev

These commits of the old `crazybrake/qico` master (tag
`pre-glasslike-2026-12-24`) are not found in `glasslike/dev` by their
patch. glasslike fixed some of the same problems in its own way. Check each
one in the code of `dev`; if the problem is still there, port the fix as a
separate PR to `glasslike/qico`, then strike it here.

- `fa0643c` binkp: start the next multi-batch at once (qico<->qico hang)
- `3c36233` clserv: `xrecv` moved the message over its length prefix with
  `memcpy`
- `2b111c8` session: count totals from the session start, not the last file
  ("4095M received")
- `1696185` emsi: read the EMSI_DAT length and CRC into an unsigned int
- `48e8cba` hydra: scan and print the 32-bit fields through unsigned long
- `7a967b8` binkp: end the decoded file name after `\xHH` escapes
- `fadd1e6` rxopen: skip received files named "", "." or ".."
- `bd9d6dd` qctl, qcc: keep the `getopt()` result in an int (arm64)
- `cf23356` janus: keep the RPOS start time in a `time_t`: confirmed,
  `janus.c:206` does not build on OpenBSD and on i386 with a 64-bit
  `time_t` (portable CI, 2026-12-24)
- `c7d8f2c` binkp: parse the M_GET and M_GOT/M_SKIP file time into a
  `time_t`
- `a2223c8` refuse files of 2 GiB and more (glasslike: `e76d56f`, compare)
- `97ebe83`, `2649f64` build with C23 compilers, on macOS and the BSDs
- `6a40c00`, `2a02db6`, `ddd6aee` printf formats checked with `QPRINTF`
  (glasslike: `6c3abe8`, compare)
- `0e6ab71` qcc: exit at EOF of stdin: `glasslike/qico#16`, open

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
