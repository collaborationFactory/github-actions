# GitHub actions for collaboration Factory

## Node 24 Compatibility

All reusable FE workflows (`.github/workflows/fe-*.yml`) are Node 24 compatible (GitHub's default
JavaScript action runtime since June 2026).

- All external actions are pinned to commit SHAs (`uses: owner/repo@<sha> # vX.Y.Z`) and unified to
  the latest majors: checkout v6, cache v5, setup-node v6, upload-artifact v7, download-artifact v8,
  github-script v9, sonarqube-scan-action v8.
- Self-hosted runners must run GitHub Actions Runner **>= 2.327.1**.
- `.npmrc` provisioning uses the in-repo composite `.github/actions/use-npmrc` (input `jfrog-token`;
  `dot-npmrc` is deprecated), referenced per release branch like all internal composites.
- `.github/dependabot.yml` keeps the SHA pins current on `master` and the active release branches
  (`release/25.2` through `release/26.2`) via per-branch `target-branch` entries; each branch gets
  one grouped Action-update PR per week.

## FE Release Flow

### What it does

`.github/workflows/fe-release-flow.yml` releases a FE repo in **one run** per push to `release/*`
(or per manual dispatch):

guard → install-deps → build ∥ e2e → release (publish + promote + tag, one job) → GitHub release

The `release` job computes the next `version/X.Y.Z` and checks whether any project is affected since
the previous tag of the release line. If so, it publishes all publishable projects at that version,
then pushes the tag. Publish before tag: a `version/*` tag always stands for a complete release. If
the publish or the tag push fails, the job unpublishes that version's artifacts again, so a re-run
or the next push releases the same version. Do not cancel a running release: see Recovery.

The npm dist-tag `release-X.Y` moves only once the whole release is published:

1. **Publish** every project under the staging tag `release-X.Y-pending`.
2. **Promote**: `npm dist-tag add <package>@X.Y.Z release-X.Y`, then remove the staging tag.
3. **Tag**: push `version/X.Y.Z`.

Unpublishing a version also drops every dist-tag that points to it. With the staging tag, a run
that fails while publishing leaves `release-X.Y` on the previous version of every package. (Live
test A8 showed that publishing straight under `release-X.Y` left most packages without the tag after
the cleanup.) The flow never sets `latest`.

### Migration steps

Migrate a branch of a consumer repo in **one commit**:

1. **Add the release caller.** Copy `.github/workflow-templates/fe/fe-release.yml` to
   `.github/workflows/fe-release.yml`, with the `@release/X.Y` (or `@master`) ref of that branch.
   - Keep the file name `fe-release.yml`. The copy on the default branch is the seed for branch-off.
   - Set `RUN_E2E: false` only for repos that do not run e2e before a release.
2. **Delete the old release callers**: `fe-release.yml` as tagger, plus `fe-tag-pushed.yml` /
   `on_tag_pushed.yaml` / `tag_pushed.yml`.
   - The release flow pushes its tag with `GITHUB_TOKEN`, which starts no workflow. A tag-push
     workflow left in the tree would still release manually pushed `version/*` tags, and an old
     `fe-tag.yml` caller would tag in parallel.
   - The `guard` job fails while any workflow of the branch still calls `workflows/fe-release.yml` or
     `workflows/fe-tag.yml`.
3. **Update the PR and main callers.** `fe-install-deps.yml` no longer cancels superseded runs;
   each caller decides that itself now (see Concurrency).
   - `fe-pr.yml`: add the `concurrency` block of the template, so a new push to the PR cancels the
     previous run.
   - `fe-main.yml`: remove any `concurrency` block. Every push to main runs to completion and
     publishes its snapshot.

`fe-tag.yml` and `workflows/fe-release.yml` are **deprecated**: every run of them shows a warning.
They stay functional for branches that are not migrated yet.

### FE repository layout

Every FE product repository has the same caller files under `.github/workflows/`. Each one is a copy of
the template of the same name in `.github/workflow-templates/fe/`:

| File                       | Role                                                                                  | Required |
| -------------------------- | ------------------------------------------------------------------------------------- | -------- |
| `fe-main.yml`              | `Frontend Main CI`: build, e2e and snapshot on each push to the default branch        | yes      |
| `fe-pr.yml`                | `Frontend Pull Request CI`: build, code quality, e2e and the `PR Checks` job          | yes      |
| `fe-pr-snapshot.yml`       | `Frontend Pull Request Snapshot CI`: PR snapshot when the PR has the label `snapshot` | yes      |
| `fe-pr-close.yml`          | `Frontend Pull Request Close CI`: removes the PR snapshot                             | yes      |
| `fe-licenses.yml`          | `Frontend Licenses CI`: license check when `package.json` or the lockfile changes     | yes      |
| `fe-cleanup-snapshots.yml` | `Cleanup Snapshots Action`: deletes old snapshots on a schedule                       | yes      |
| `fe-release.yml`           | `Frontend Release CI`: the release flow (see above)                                   | yes      |
| `fe-sonar-scan.yml`        | `Frontend Sonar Scan`: SonarCloud scan of a branch, by dispatch                       | optional |
| `fe-check-upmerge.yml`     | `Check Upmerge`: daily check for missing upmerges                                     | optional |

Rules:

- **Copy the template.** Keep its file name, workflow `name:` and job ids. Change only what the repository
  needs, and list each change in the PR. Usual deviations: `RUN_E2E: false` in `fe-release.yml` and no `e2e`
  job for repos without e2e, the repository's `SONAR_PROPERTIES` (the same value in `fe-pr.yml` and
  `fe-sonar-scan.yml`), extra jobs in the `needs` of `pr-checks`, and `CUSTOM_LICENSES_JSON` for a repository
  with a custom licenses list.
- **`PR Checks`.** The org ruleset requires the check `PR Checks`. Keep the job `pr-checks` with this name in
  `fe-pr.yml`; it succeeds only when every job in its `needs` succeeded.
- **Repository-local workflows** (assigners, automation) keep their own names. They are not part of this
  layout.
- **Upmerges from release lines that still have the old caller files.** A conflict on a renamed or deleted
  workflow file is resolved by keeping the state of the target branch (the rename or the deletion). An old
  release caller that comes back makes `guard` fail in `Frontend Release CI`.

### Triggers and `force`

| Trigger                  | Branch         | Behavior                                                                                                                    |
| ------------------------ | -------------- | --------------------------------------------------------------------------------------------------------------------------- |
| push                     | `release/*`    | build/e2e → release if a project is affected since the previous tag of the line (or first tag of the line) → GitHub release |
| dispatch, `force: true`  | `release/*`    | build/e2e → release (affected check bypassed) → GitHub release                                                              |
| dispatch, `force: true`  | default branch | build/e2e → snapshot of all projects, no tag, no GitHub release                                                             |
| dispatch, `force: false` | either         | build/e2e only (dry run)                                                                                                    |

Build and e2e always cover all projects. A dispatch on any other ref fails in `guard`. Every push
runs the flow, including upmerges, like in the backend repos. Only commits created by branch-off
(subject prefix `[branch-off]`) are never tagged or published, not even by a forced dispatch: that
run ends green with the warning "FORCE is ignored".

### Required secrets

Passed with `secrets: inherit`: `JFROG_TOKEN`, `JFROG_URL`, `JFROG_USER`, and optionally
`PERCY_TOKEN`. The caller needs `permissions: contents: write`; the flow grants it only to the
`release` and `github-release` jobs. The flow sets the `github-actions[bot]` git identity itself;
`GIT_USER` and `GIT_USER_EMAIL` are still accepted but unused. The upmerge check
(`fe-check-upmerge.yml`) needs only `SLACK_TOKEN_UPMERGE`.

The tag is pushed with `GITHUB_TOKEN`; the flow does not use `GIT_USER_TOKEN`. The deprecated
`fe-tag.yml` and `workflows/fe-release.yml` still need it: remove it from a repo only once none of
its branches calls them.

A repo can delete `GIT_USER` and `GIT_USER_EMAIL` once no caller passes them explicitly, and
`GIT_USER_TOKEN` once none of its branches calls `fe-tag.yml` or `workflows/fe-release.yml`.

#### JFrog and npm secrets (all FE workflows)

| Secret               | Content                                                                                                                                                                                                                     | Used for                                                                                                                                                                                                                                                                                                                                                                                                                    |
| -------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `JFROG_URL`          | URL of the npm repository artifacts are published to (`cplace-npm-local`); must end with `/`, or `npm publish` fails with ENEEDAUTH                                                                                         | `<scope>:registry=`, `publishConfig.registry`, `--registry=` and the credential key of the generated dist `.npmrc`                                                                                                                                                                                                                                                                                                          |
| `JFROG_USER`         | JFrog user that owns `JFROG_TOKEN`                                                                                                                                                                                          | logged as the publishing identity; not used for authentication                                                                                                                                                                                                                                                                                                                                                              |
| `JFROG_TOKEN`        | JFrog reference token of `JFROG_USER` with deploy, delete and annotate rights on `cplace-npm-local`, and **read on the `cplace-npm` virtual** (for `cplace-project-planning-fe`, `JFROG_USER` must be in `bryntum-readers`) | publish, unpublish, `npm show` and `dist-tag`: written literally as `_authToken=${JFROG_TOKEN}` into the dist `.npmrc` and expanded by npm at runtime; installs: `use-npmrc` writes it literally as `_authToken` for the `cplace-npm` virtual into `~/.npmrc` (`npm ci`, `npm view`/`npm search` in snapshot cleanup). Read-only workflows (install-deps, licenses, sonar) therefore receive this publish-capable token too |
| `JFROG_BASE64_TOKEN` | **Deprecated.** `base64(user:secret)`                                                                                                                                                                                       | `_auth` in the dist `.npmrc`, only when `JFROG_TOKEN` is not passed; the run shows a deprecation warning                                                                                                                                                                                                                                                                                                                    |
| `DOT_NPMRC`          | **Deprecated.** A complete `.npmrc`                                                                                                                                                                                         | installs, only when `JFROG_TOKEN` is not passed; the run shows a deprecation warning, and a `::notice::` when both are passed; never used for publishing                                                                                                                                                                                                                                                                    |

To migrate a repository: set the `JFROG_TOKEN` secret (and make `JFROG_USER` its owner), then replace the
`JFROG_BASE64_TOKEN:` line with `JFROG_TOKEN: ${{ secrets.JFROG_TOKEN }}` in every caller that references the
reusables `@master` or `@release/27.1` and later. Callers that reference `@release/26.4` or older stay unchanged:
those reusables do not declare `JFROG_TOKEN` and still require `JFROG_BASE64_TOKEN`. Workflows called with
`secrets: inherit` pick it up without an edit. Keep the `JFROG_BASE64_TOKEN` repository secret while a
release branch still passes it. A publishing or deleting run without either secret fails with "No JFrog
credentials".

To switch installs to `JFROG_TOKEN` (the token needs read on the `cplace-npm` virtual, see the table):

- In every caller that references the reusables `@master`, replace the `DOT_NPMRC:` line with
  `JFROG_TOKEN: ${{ secrets.JFROG_TOKEN }}` in the `fe-install-deps`, `fe-licenses` and `fe-sonar` callers,
  and delete it in the others, which already pass `JFROG_TOKEN`.
- Callers that reference `@release/26.4` or older stay unchanged. Keep the `DOT_NPMRC` repository secret while
  a release branch still uses it.
- Workflows called with `secrets: inherit` switch without an edit.
- A run with neither secret fails in `use-npmrc` with "No npm credentials".
- The generated `~/.npmrc` authenticates only the cplace npm proxy. Lockfile entries on other JFrog paths are
  fetched without credentials and fail, so normalize them first (`tools/scripts/lockfile/README.md`).

### Tag rulesets

The tag is pushed as GitHub Actions (`GITHUB_TOKEN`), after publish and promote. A ruleset that
restricts `version/*` tags must list GitHub Actions as a bypass actor. Otherwise the push is
rejected, the cleanup unpublishes the version, and the promoted packages lose `release-X.Y` (see
"Promote or tag push failed" under Recovery).

### Recovery

- **Publish or tag push failed**: the "Unpublish the incomplete release" step has removed the
  version's artifacts. "Re-run failed jobs" (or the next push) publishes and tags the same version.
- **Promote or tag push failed** (a JFrog error while moving `release-X.Y`, or the push of the git
  tag): the cleanup unpublishes the version as above. The packages already promoted lose
  `release-X.Y` until the next successful release of the line; it does not fall back to the
  previous version. `npm ci` and installs from the lock file are unaffected; only resolving the tag
  fresh (`npm update`, `npm install <package>@release-X.Y`) fails meanwhile. To fix it at once:
  `npm dist-tag add <package>@<previous version> release-X.Y`.
- **A staging tag `release-X.Y-pending` is left on a package**: its removal failed after the
  promotion (a warning in the log). It is harmless; remove it with
  `npm dist-tag rm <package> release-X.Y-pending`.
- **A release run was cancelled while publishing**: not supported, the result is not consistent.
  The cancel ends the publish step, but not the publisher process. It keeps building and publishing
  until the job ends, also while the cleanup step runs. It can leave packages of that version behind
  and, in the worst case, still move `release-X.Y` and push the tag. Live test A9 left 3 of 27
  packages behind. Check the tag first: if `version/X.Y.Z` exists, the release is complete. If not,
  use "Re-run failed jobs": the publish fails on the first leftover package, and the cleanup of that
  attempt unpublishes all packages of the version. Re-run failed jobs again to release it. A
  cancel before the publish step starts is safe.
- **The cleanup did not run or failed** (lost runner, JFrog error): the next publish of that version
  fails with E403. `npm unpublish` can also report success and delete nothing (seen once, in live
  test A9); the next re-run then fails with E403 on that package, and its cleanup unpublishes the
  version again. If it survives that too, unpublish the packages of that version that are still in
  the registry (`npm unpublish <scope>/<package>@X.Y.Z --force`), then re-run.
- **Only `github-release` failed**: use **"Re-run failed jobs"**. It reuses the tag of the `release`
  job and creates the GitHub release (it does nothing if the release already exists). Do not use
  "Re-run all jobs": the `release` job finds nothing affected since the tag it already pushed, so the
  GitHub release is skipped. If the run can no longer be re-run, create the release by hand:
  `gh release create version/X.Y.Z --verify-tag --generate-notes`.
- **A forced dispatch** releases even when no project is affected.
- **Warning: do not re-run a successful forced dispatch.** A re-run keeps `force: true`, so it cuts
  another patch with identical content. Re-running a successful push run is harmless: nothing is
  affected since the tag it pushed.

### Concurrency

Concurrency is set by the callers, not by the reusable workflows:

| Caller           | Group                                           | Behavior                                                                 |
| ---------------- | ----------------------------------------------- | ------------------------------------------------------------------------ |
| `fe-release.yml` | `fe-release-${{ github.ref }}`                  | one run per branch, never cancelled; only the newest pending run is kept |
| `fe-pr.yml`      | `fe-pr-${{ github.event.pull_request.number }}` | a new push to the PR cancels the previous run                            |
| `fe-main.yml`    | none                                            | every push runs to completion, runs may overlap                          |

No release is lost when a pending release run is cancelled: the run that executes checks everything
since the previous tag of the line.

`fe-main.yml` has no group on purpose. Its snapshot covers the projects affected since
`github.event.before`, so a cancelled run, or a pending run that a group drops when a third push
arrives, would leave the projects affected only by that push without a snapshot. Overlapping runs
publish distinct snapshot versions; the `snapshot` dist-tag ends up on the run that finishes last.

### GitHub release

Created with `GITHUB_TOKEN`, like the tag. The generated notes start at the previous tag of the same release line,
and "Latest" is set only for the highest `version/*` tag.
