# Tests and the FTN lab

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
