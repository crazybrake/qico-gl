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
qico, qctl and qcc from that tarball on macOS (arm64 and x86_64), FreeBSD,
NetBSD and OpenBSD, and on Linux amd64, arm64 and i386 (64-bit `time_t`),
on each push and PR. It compiles with `-Wall` but without `-Werror`: the
code is `glasslike/dev`, so a warning is shown in the log and fixed by a PR
to `glasslike/qico`, not here.

The workflows of glasslike (`compile-check.yml`, `debian-12.yml`,
`debian-13.yml`, `netbsd.yml`, scripts in `.github/scripts/`) run only by
hand (`workflow_dispatch`) or on a release. Do not change them here; send
changes to `glasslike/qico`.

Version (`debian/ci-version`, written into `debian/changelog` by CI):

`AC_INIT` comes from `glasslike/dev`, for example `0.60.6-dev`;
`ci-version` drops the `-dev`, so a build of master is `0.60.6~gitN.SHA-1`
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
