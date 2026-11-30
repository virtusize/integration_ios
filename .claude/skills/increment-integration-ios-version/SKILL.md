---
name: increment-integration-ios-version
description: Bump the Virtusize iOS SDK (integration_ios) version in one go - SDKVersion, the Xcode project versions, the version assertions in tests, the README snippets, and the CHANGES.md heading. Use when asked to increment, bump, or prepare a release version of the iOS SDK. Target is patch+1 by default, or `--release X.Y.Z`. Finishes with `--commit`: an "Increment version: X.Y.Z" commit, the X.Y.Z tag, and a push of both, then prints the "Release Updates" announcement message and the GitHub release notes.
argument-hint: "[--release X.Y.Z] [--dry-run] | --commit [--no-push] [--dry-run] | --message | --github-notes"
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
| `Virtusize.xcodeproj`, `VirtusizeCore/VirtusizeCore.xcodeproj`, `VirtusizeAuth/VirtusizeAuth.xcodeproj` (`project.pbxproj`) | `CURRENT_PROJECT_VERSION` of the framework targets (test targets keep `0`) |
| `Virtusize/Tests/APIEventTests.swift` | `integrationVersion` / `snippetVersion` assertions |
| `README.md`, `README-JP.md` | the SPM "minimum version of" line |
| `CHANGES.md` | pending `### Changes` heading renamed to `### X.Y.Z`; if there is none, a `### X.Y.Z` section with a TODO line is inserted above the newest entry |

Replacements match the surrounding pattern, not the old number, so a pin that drifted behind is
fixed too. A `WARN pattern not found` line means a file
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

   The SDK is distributed through Swift Package Manager only (CocoaPods support was removed), so
   pushing the tag **is** the release: clients and the Flutter SDK can resolve `X.Y.Z` straight
   away, and a pushed tag should never be moved. There is no separate publish step. A GitHub
   release for the tag is optional and only carries the notes.

4. Release message. `--commit` ends by printing the announcement for the new version, and
   `--message` prints it again at any time without changing anything:

   ```bash
   .claude/skills/increment-integration-ios-version/scripts/bump-version.sh --message
   ```

   The script builds it from the version's changelog section, in this shape:

   ```
   Release Updates:

   New <repo> X.Y.Z released.

   Changes:

   <one line per changelog entry>


   Sample apps updated and distributed to Google Play Store and Apple Test Flight
   ```

   Give that message to the user as the last thing in the reply, in a code block, after editing it:
   - After each changelog line, add one or two plain sentences saying what changed for the
     integrator or shopper. Take them from `git log -p <previous-tag>..X.Y.Z`, not from guesses;
     leave a line as it is when the diff adds nothing worth saying.
   - Keep the "Sample apps ..." line only when the sample apps were built and distributed for
     this version. Otherwise drop it and tell the user it was dropped.
   - When the user released several SDKs in one session, join them into one message: a single
     "Release Updates:" header, then one "New ... released." block per SDK.

5. GitHub release notes. `--commit` also prints the body for the GitHub release of the tag, and
   `--github-notes` prints it again at any time without changing anything:

   ```bash
   .claude/skills/increment-integration-ios-version/scripts/bump-version.sh --github-notes
   ```

   It follows GitHub's own release layout:

   ```markdown
   ## What's Changed

   <the version's changelog section, exactly as written>

   **Full Changelog**: https://github.com/<org>/<repo>/compare/<previous tag>...X.Y.Z
   ```

   Bullets, `Fix:` / `Feature:` prefixes, and any `###` platform sub-sections are kept. The compare
   link runs from the newest `X.Y.Z` tag below the current version to the current version; the
   line is left out when there is no earlier tag or the remote is not on GitHub. Give the notes to
   the user in their own code block, unedited, next to the release message from step 4. Do not
   create the GitHub release yourself unless asked.

## Gotchas

- `--release` does not have to be a patch bump; `2.13.0` or `3.0.0` work the same.
- `Package.swift` carries no SDK version; SPM clients pick the version up from the git tag, so the
  tag must point at the commit that contains the bump.
- `make test` covers `APIEventTests`; run it if anything other than the version changed nearby.
- The Flutter SDK pins this version in its `Package.swift`; once the tag is pushed, bump it there with
  that repo's `increment-virtusize-flutter-sdk-version --ios X.Y.Z`.
- A dirty working tree is fine: `--commit` only commits the version files and changelogs.
