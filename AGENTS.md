# qico: notes for agents

`crazybrake/qico-gl` is a fork of `glasslike/qico`, the common qico branch
since 2026-12-20, for Fidonet node `2:5030/87`. `CLAUDE.md` only includes
this file. Branches:

| Branch | What | Who changes it |
|---|---|---|
| `dev`, `master` | copies of `glasslike/qico` `dev` and `master` | only a sync ("Sync fork" or a push of the glasslike branch); no own commits |
| `node` (default) | `dev` plus the commits of this fork: `debian/`, CI, `tests/lab`, the point container, these notes | rebased onto each new `dev`, then force-pushed |
| `fix-*`, topic branches | one fix, from `dev` | PR from here to `glasslike/qico` `dev` |

The old fork `crazybrake/qico` (of `askovpen/qico`) is kept for its
history: tag `pre-glasslike-2026-12-24` is its master before 2026-12-24.

Read only the topic file you need:

| Topic | File | Read when |
|---|---|---|
| Build, CI, versions, releases | `docs/agents/build-release.md` | building packages, touching `debian/`, `configure.ac`, `.github/` |
| Tests and the FTN lab | `docs/agents/testing.md` | changing protocol, outbound or session code; testing a fix |
| Known problems | `docs/agents/known-problems.md` | starting on a bug; after fixing one (update it) |
| Point container (Docker) | `docs/agents/point-container.md` | touching `Dockerfile`, `compose.yaml`, `docker/` |

Source map (`src/`): `binkp.c` binkp; `emsi.c`, `hydra.c`, `janus.c`,
`ls_z*.c` other protocols; `session.c`, `protfm.c` session and file
handling; `outbound.c`, `queue.c` outbound and queue; `nodelist.c` nodelist
index; `daemon.c` queue manager; `qipc*.c`, `clserv.c` control channel;
`qctl.c`, `qcc.c` control tools; `config.c`, `qconf.c`, `flag*.c` config.

Where to look (functions, search with `git grep -n '^name('`):

| Function | File | What |
|---|---|---|
| `session()`, `makeflist()`, `addflist()` | `session.c` | session start, the list of files to send (outbound, size checks) |
| `txopen()`, `txclose()`, `rxopen()`, `rxclose()` | `protfm.c` | open and close a file to send or receive, for all protocols; skip rules, inbound names |
| `outbound_setstatus()`, `outbound_getstatus()`, `outbound_put_bpstatus()` | `outbound.c` | the status file of a link in `qstoutbound` (hold, undialable, binkp resume) |
| `binkpsession()`, `M_file()`, `M_get()`, `M_gotskip()`, `binkp_disk_name()` | `binkp.c` | binkp session, the file commands, the name of a received file |
| `emsi_makedat()`, `emsi_parsedat()` | `emsi.c` | EMSI_DAT out and in |
| `hydra()` | `session.c` (the glue), `hydra.c` | Hydra |
| `zmodem_receive()`, `ls_zsendfinfo()` | `ls_zglue.c`, `ls_zsend.c` | ZModem |
| `janus()`, `getfname()` | `janus.c` | Janus |
| `freq_ifextrp()` | `freq.c` | file requests through the external processor (`extrp`) |
| `xrecv()` | `clserv.c` | the control channel to qctl and qcc |
| `readconfig()` | `config.c` | the config file |

## Rules

- A code change: a branch from the current `dev` of this fork (the same as
  `glasslike/dev`), never from `node`, or the PR takes the packaging with
  it. Open the PR from this fork to `glasslike/qico` `dev`, only when the
  owner says so. Never push to `glasslike/qico`, never merge there. One
  problem per branch and PR; explain in the commit message what was broken,
  how it showed, and how the fix was tested. Never open PRs against
  `askovpen/qico`.
- Tests with each change: a code change comes with unit tests for the code
  it changes (`tests/unit`, see `docs/agents/testing.md`), in the same
  commit and PR. A test fails on the code before the fix and passes after
  it; say so in the PR. When you touch code that has no tests, add tests
  for it where you can: the coverage only grows. Run the unit tests and the
  lab with AddressSanitizer and UndefinedBehaviorSanitizer too.
- Do not stack PRs: GitHub does not retarget them. If a change needs an
  open PR, wait until it is merged.
- `node` holds only the commits of this fork (packaging, CI, lab, notes),
  one topic per commit. Do not put code fixes on it. The node runs `stage`:
  `node` plus the open PR branches, rebuilt each time
  (`docs/agents/build-release.md`).
- Sync: when `glasslike/dev` moves, update `dev` here, then
  `git rebase dev node` and force-push `node` (the owner's OK). Check the
  CI of `node` after each rebase.
- Never commit secrets: `f87-passwd`, `state/`, real session or areafix
  passwords, private keys. Check `git diff --cached` before each commit.
- The live node `2:5030/87` (`nvm2.spb.ru`, in Docker) is production. Do
  not call it, change anything on it, or run node tools there without an
  explicit OK from the owner for that action. Point `2:5030/87.87` is the
  owner's test point: it may be used for experiments.
- Public texts (PRs, issues, comments, commit messages) say "in a lab" or
  "in Docker" and never name local machines or LAN addresses.
- Keep on-disk and on-wire formats compatible with 0.57.1xe on i386
  (outbound, flags, `qstoutbound`, nodelist index is rebuilt and may
  differ). Older peers must keep working.
- Format Markdown with `rumdl` at line length 75 (see `.rumdl.toml`); do
  not break inline code spans.
