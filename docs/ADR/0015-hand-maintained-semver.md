# ADR 0015 — Hand-maintained semantic version

**Status**: accepted (2026-12-03).

## Context

Deriving the version from commit types makes every commit subject a release decision and requires
the full git history in CI to compute it.

## Decision

- A `VERSION` file at the repository root holds the version, SemVer `MAJOR.MINOR.PATCH`. It is
  changed by hand, in the change that warrants it.
- The server build, both Flutter hosts and the Docker image read it. `scripts/version.sh check`
  keeps the host `pubspec.yaml` files equal to it and derives the build number as
  `MAJOR*1000000 + MINOR*1000 + PATCH`.
- Releases are built by `.github/workflows/release.yml` when a push to `master` carries a `VERSION`
  that has no `v*` tag yet; the workflow creates the tag `v` + `VERSION` on that commit. It publishes a GitHub release with the APK, the desktop
  AppImage, Flatpak bundle and tar.gz, the content pack validator (Linux and Windows) and
  `content-pack.schema.json`, and pushes the server image to GHCR. Pushes whose `VERSION` is already tagged publish
  nothing.
- Commit subjects do not affect the version.

## Consequences

- Explicit control over what is a release and which number it gets.
- Simpler CI: no git history is needed to compute a version.
- Someone has to remember to bump `VERSION`.
- The `pubspec.yaml` copies are checked by `scripts/version.sh check`, not read from `VERSION`.
