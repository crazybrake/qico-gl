# Build, CI and versions

Debian packages: `qico-common`, `qico` and `qico-qcc`. `qico` and
`qico-qcc` conflict; install one (`qico-qcc` adds the `qcc` UI).

```sh
autoreconf -fi
dpkg-buildpackage -us -uc -b
```

CI: `.github/workflows/debian.yml` builds them in `debian:trixie` (amd64)
on every push and PR and uploads them as artifacts. A tag `vX.Y.Z` also
creates a GitHub release with the `.deb` files.

Portable builds: `.github/workflows/portable.yml` makes the source tarball
on Linux (`autoreconf -fi`, `./configure`, `make distcheck`) and builds
qico, qctl and qcc from that tarball on macOS x86_64, FreeBSD, NetBSD and
OpenBSD, and on Linux amd64, arm64 and i386 (64-bit `time_t`), on each push
and PR. macOS arm64 (`macos-latest`, job `macos-arm`) runs once a day on
`node` and by hand (Run workflow, on any branch): its runners are few, and
on each push the job waited for hours. Before a release or a new node
image, run it by hand on `stage`. On `node` it compiles with
`-Wall -Wextra` but without `-Werror`: the code is `glasslike/dev`, so a
warning is shown in the log and fixed by a PR to `glasslike/qico`, not
here. On `stage` (the open PRs, which make the build clean) it adds
`-Werror`, so a new warning stops the packages for the node. When the PRs
that clean the build (#24 to #33) are in `dev`, use `-Werror` on all
branches.

Expected red on `node` until the PRs are in `dev`: Linux i386 and OpenBSD
(`janus.c:206`, glasslike/qico#19) and `sanitize` (LeakSanitizer stops
`test_log` in the known bug of `log_init()`, glasslike/qico#26: the `xfail`
count cannot match). `stage` is green on all of them.

The workflows of glasslike (`compile-check.yml`, `debian-12.yml`,
`debian-13.yml`, `netbsd.yml`, scripts in `.github/scripts/`) run only by
hand (`workflow_dispatch`) or on a release. Do not change them here; send
changes to `glasslike/qico`.

Version (`debian/ci-version`, written into `debian/changelog` by CI):

`AC_INIT` comes from `glasslike/dev`, for example `0.60.6-dev`;
`ci-version` drops the `-dev`, so a build of `node` is `0.60.6~gitN.SHA-1`
and sorts before the release `0.60.6`.

| Commit | AC_INIT | Package version |
|---|---|---|
| tagged `vX.Y.Z` | `X.Y.Z` (else CI fails) | `X.Y.Z-1` |
| after tag `vX.Y.Z` | still `X.Y.Z` | `X.Y.Z+gitN.SHA-1` |
| after tag | raised to `X.Y.W` | `X.Y.W~gitN.SHA-1` |

`N` is the number of commits since the last tag. `+` sorts after the
release, `~` before the next one, so apt always upgrades correctly.

Release: the version and the release are made in `glasslike/qico`
(`Release X.Y.Z` commits on `dev`). After a release is in `dev` and `node`
is rebased onto it, tag the release commit of `node` `vX.Y.Z` (it must
equal `AC_INIT`) and push the tag: the CI makes a GitHub release with the
`.deb` files.

## Stage: open PRs before the merge

The way of a fix:

```text
glasslike/qico  dev ──●──────────────●(merge of PR)──────────►
                       \             ↑                \
fork   dev (copy) ──────●            │                 ● sync (Sync fork)
                         \           │                  \
       fix-x              ●──● ── PR ┘ (fork → glasslike  \
                               \        dev, owner's OK)   \
       node   ●──●──●──●  (dev + packaging)  ── rebase ──── ●──●──●──●
                        \    \                              \
       stage             M(fix-x)  → .deb → node 2:5030/87     M(the other open PRs)
```

1. `fix-x` branches from `dev`, is tested in the lab, and its PR goes from
   the fork to `glasslike/qico` `dev`.
2. Until the merge, `stage` takes `fix-x` with a merge, and the node runs a
   package of `stage`.
3. After the merge, `dev` of the fork is synced, `node` is rebased onto it,
   `fix-x` leaves the list of `stage`, and its branch is deleted.

The node runs fixes before glasslike merges them. Branch `stage` of this
fork is `node` plus a `--no-ff` merge of each open PR branch, one merge
commit per PR (`stage: merge glasslike/qico#N (branch)`). The Debian CI
builds it like any branch; its artifact `qico-debs-<version>` is the
package for the image of the node.

Rules:

- Never commit on `stage` and never open a PR from it: it is rebuilt from
  `node` each time. Fixes stay on their `fix-*` branches from `dev`.
- A PR branch goes into `stage` after its lab test and its PR. When
  glasslike merges the PR, drop its branch from the list: after the sync
  the fix is in `dev` and `node`.
- Rebuild after each change of `node` or of the list, then force-push (the
  owner's OK):

```sh
git fetch glasslike && git fetch qico-gl
git switch -C stage qico-gl/node
for pr in 18:glasslike/rootdir-chdir-log 20:qico-gl/fix-time-t-formats; do
  git merge --no-ff --no-edit -m "stage: merge glasslike/qico#${pr%%:*} (${pr#*:})" "${pr#*:}"
done
git push -f qico-gl stage
```

A conflict in the loop means two open PRs change the same lines: stop and
ask the owner, do not resolve it on `stage`.

The list of PR branches in `stage` now:

| PR | Branch | Repository |
|---|---|---|
| glasslike/qico#18 | `rootdir-chdir-log` | `glasslike` |
| glasslike/qico#19 | `fix-janus-rpos-time-t` | `qico-gl` |
| glasslike/qico#20 | `fix-time-t-formats` | `qico-gl` |
| glasslike/qico#21 | `fix-binkp-2gib-send` | `qico-gl` |
| glasslike/qico#22 | `fix-rxopen-dot-names` | `qico-gl` |
| glasslike/qico#23 | `fix-zmodem-zcrc-nul` | `qico-gl` |
| glasslike/qico#24 | `fix-flagexp-regen` | `qico-gl` |
| glasslike/qico#25 | `fix-islocked-fclose` | `qico-gl` |
| glasslike/qico#26 | `fix-log-syslog-priority` | `qico-gl` |
| glasslike/qico#27 | `fix-log-va-start` | `qico-gl` |
| glasslike/qico#28 | `fix-qcchist-localtime` | `qico-gl` |
| glasslike/qico#29 | `build-wall-cleanup` | `qico-gl` |
| glasslike/qico#30 | `fix-janus-fwrite-check` | `qico-gl` |
| glasslike/qico#31 | `fix-zmodem-init-badcrc` | `qico-gl` |
| glasslike/qico#32 | `fix-qcc-narrow-queue` | `qico-gl` |
| glasslike/qico#33 | `build-wextra` | `qico-gl` |
| glasslike/qico#34 | `fix-ip-hangup` | `qico-gl` |
| crazybrake/qico-gl#17, on top of #34 | `fix-write-wait` | `qico-gl` |

The branch of #18 was pushed to `glasslike/qico` before this fork existed;
new PR branches are in this fork. Merged and out of `stage`: #16, #17
(2026-12-24).
