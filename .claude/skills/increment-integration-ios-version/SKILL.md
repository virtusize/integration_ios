---
name: increment-integration-ios-version
description: Bump the Virtusize iOS SDK (integration_ios) version in one go - SDKVersion, the three podspecs, the Xcode project versions, the version assertions in tests, the README snippets, and the CHANGES.md heading. Use when asked to increment, bump, or prepare a release version of the iOS SDK. Target is patch+1 by default, or `--release X.Y.Z`. Finishes with `--commit`: an "Increment version: X.Y.Z" commit, the X.Y.Z tag, and a push of both.
argument-hint: "[--release X.Y.Z] [--dry-run] | --commit [--no-push] [--dry-run]"
allowed-tools: Bash(.claude/skills/increment-integration-ios-version/scripts/bump-version.sh *), Bash(git describe *), Bash(git log *), Bash(git diff *), Bash(git tag *)
---

# Increment integration_ios version

`Virtusize`, `VirtusizeCore`, and `VirtusizeAuth` ship under one version that is a literal in many
files. This skill edits them, never rewrites released changelog entries, and then commits, tags,
and pushes the result.

## Run

From the `integration_ios` repo root:

```bash
.claude/skills/increment-integration-ios-version/scripts/bump-version.sh $ARGUMENTS
```

Always run `--dry-run` first, show the user the plan, then run for real.

### How the target version is chosen

The current version is `SDKVersion` in `Virtusize/Sources/VirtusizeConfiguration.swift` (the single
source of truth; it is what the SDK reports to the API).

1. `--release X.Y.Z` given: use it as-is (leading `v` is stripped). Must be newer than the current
   version and not already a git tag.
2. No `--release`:
   - `CHANGES.md` has a pending `### Changes` section on top, or its newest entry equals the
     current version: bump the patch number.
   - Newest changelog entry is newer than the code: that entry is the target.
   - Newest changelog entry is older than the code: the script stops; fix the changelog or pass
     `--release`.

### What the script touches

| File | What |
| --- | --- |
| `Virtusize/Sources/VirtusizeConfiguration.swift` | `SDKVersion` |
| `Virtusize.podspec`, `VirtusizeCore.podspec`, `VirtusizeAuth.podspec` | `s.version` |
| `Virtusize.xcodeproj`, `VirtusizeCore/VirtusizeCore.xcodeproj`, `VirtusizeAuth/VirtusizeAuth.xcodeproj` (`project.pbxproj`) | `CURRENT_PROJECT_VERSION` of the framework targets (test targets keep `0`) |
| `Virtusize/Tests/APIEventTests.swift` | `integrationVersion` / `snippetVersion` assertions |
| `README.md`, `README-JP.md` | `pod 'Virtusize', '~> X.Y.Z'` and the SPM "minimum version of" line |
| `CHANGES.md` | pending `### Changes` heading renamed to `### X.Y.Z`; if there is none, a `### X.Y.Z` section with a TODO line is inserted above the newest entry |

Replacements match the surrounding pattern, not the old number, so a pin that drifted behind is
fixed too (the README pod line has lagged before). A `WARN pattern not found` line means a file
changed shape: fix the `rewrite` line in the script rather than editing by hand. The final
"Leftover" list shows tracked files that still mention the old version; decide whether each one is
the SDK version and, if so, add a `rewrite` line.

## After the script

1. Show `git diff --stat` to the user.
2. If a TODO placeholder was inserted, draft the notes from
   `git log <previous-tag>..HEAD --oneline` and replace the TODO line. Follow the prefixes listed at
   the top of `CHANGES.md` (`Feature`, `Fix`, `Cleanup`, `Refactor`, `Docs`), one bullet per change.
3. Commit, tag, and push. This is part of the skill; do it once the release notes are in place,
   unless the user asked for the bump only:

   ```bash
   .claude/skills/increment-integration-ios-version/scripts/bump-version.sh --commit --dry-run   # show the plan
   .claude/skills/increment-integration-ios-version/scripts/bump-version.sh --commit
   ```

   It commits `Increment version: X.Y.Z` containing only the version files and changelogs (other
   modified or staged files are left alone), creates the annotated tag `X.Y.Z` (no `v` prefix), and
   pushes the current branch plus the tag to its remote in one atomic push. Before running it:
   - Look at the dry-run file list and `git diff` of those files. A listed file is committed whole,
     so unrelated edits inside one (for example extra changelog lines) go along with it.
   - It refuses to run while a `TODO` is left under the version's changelog heading.
   - It pushes whatever branch is checked out. If that is not the release branch, check with the
     user first, or use `--commit --no-push` to stop after the local commit and tag.
   - If the push is rejected (protected branch, hook, remote ahead), the commit and tag stay local;
     fix the cause and re-run `--commit`, which skips the steps already done.

   Pushing the tag makes the version resolvable through SPM straight away. CocoaPods publishing
   starts when a GitHub release is created for the tag (`.github/workflows/release.yml` pushes Core,
   Auth, then Virtusize to trunk). A trunk version cannot be replaced, so do not create the release
   unless asked.

## Gotchas

- `--release` does not have to be a patch bump; `2.13.0` or `3.0.0` work the same.
- `Package.swift` carries no SDK version; SPM clients pick the version up from the git tag, so the
  tag must point at the commit that contains the bump.
- `make test` covers `APIEventTests`; run it if anything other than the version changed nearby.
- The Flutter SDK pins this version in its podspec; after the release is live, bump it there with
  that repo's `increment-virtusize-flutter-sdk-version --ios X.Y.Z`.
- A dirty working tree is fine: `--commit` only commits the version files and changelogs.
