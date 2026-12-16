# Decaid fork release automation

This branch (`fork-ci`, the fork's default branch) holds only the tooling that
builds patched Decaid releases. Source code lives on upstream tags and on patch
branches.

`.github/workflows/fork-release.yml` runs every three hours:

1. Finds the latest stable upstream release of `decentespresso/decaid`.
2. Fingerprints the release commit plus the tip of every branch in
   `patches.txt`. If a fork release with that fingerprint exists, or an open
   blocker issue carries it, the run stops.
3. Checks out the upstream tag and cherry-picks each patch branch in order.
   Patches already in the release are dropped and noted in the release notes.
   The upstream workflows are removed from the build commit so the fork never
   runs them.
4. Runs `flutter analyze` and the test suite (4 shards) while building a
   release APK signed with the fork's key, with the in-app updater pointed at
   this repository.
5. Tags the commit `vX.Y.Z-fork.N` and publishes a GitHub release with the APK.

On a conflict or failure it opens a `Fork build blocked: ...` issue and
publishes nothing. Pushing a fixed patch branch changes the fingerprint, so the
next run retries; the issue closes when a release succeeds. To retry the same
patch set (for example after a flaky test), re-run the failed jobs or dispatch
the workflow with `force`.

## Patches

Each patch is a branch on this fork based on upstream `main`. Add or remove
branch names in `patches.txt`. Updating a listed branch produces a new
`-fork.N+1` release of the current upstream version.

## Secrets

- `ANDROID_KEYSTORE_B64`, `ANDROID_KEYSTORE_PASSWORD`: release signing key,
  alias `decaid-fork`. Losing it means reinstalling the app on the tablet.
- `FORK_DEPLOY_KEY`: write deploy key used to push build branches and tags
  (the default token cannot push commits that touch workflow files).
