# FE 2.0 Authentication Rollout — Rollout Log (PFM-ISSUE-33678 + 34960)

Progress, run links and measurements of the rollout in [plan.md](./plan.md). Nothing secret goes here: no token,
no generated `.npmrc`, no secret value.

## Header

- **27.1 branch-off date:** not tracked here (the user, 2026-12-11)
- **JFrog request for the cplace-e2e identity** (read-only `svcusr_*`, read on `cplace-npm`, its token as
  cplace-e2e repo secret `JFROG_TOKEN`): not tracked here (the user, 2026-12-11)
  Outcome (the user, 2026-12-21): no new identity; cplace-e2e keeps `squad_fe`, the user behind its old
  `DOT_NPMRC`, and its token is stored as `JFROG_TOKEN`. This departs from design "cplace-e2e identity" (a new
  dedicated `svcusr`); `squad_fe` remains the shared identity of cplace-e2e and four product repos.
- **Announcement and PR-author notifications:** done by the user (2026-12-11)
- **Template PR (Phase 1):** https://github.com/collaborationFactory/github-actions/pull/194, merged into master
  2026-12-15 12:04 UTC

- **Pre-merge test runs skipped for the remaining open PRs (the user, 2026-12-18):** after remote-filesystem,
  project-planning, toolbar, trees and citizen-ai were verified with the full recipe step 10, the 8 remaining
  PRs (dataciders #54, resource-management #289, time-bounded-values #27, lowcode #72, paw #220, office-reports
  #16, workflow #67, loomeo #78) skip the PR snapshot label and the test PR (licenses, snapshot, close). They keep
  their green PR CI of 2026-12-14 and, on 2026-12-18, a passing `verify-fe-repo.sh` with no `.github/` change on
  their default branch since the PR was opened. They were marked ready and assigned to the user, who merges them;
  only the post-merge checks (recipe step 11) are run.

## Token checks

Method: `specs/2026-12-01_PFM-ISSUE-34294_jfrog-npmrc-secret-cutover/live-test-plan.md` §5. The user runs them
locally, each repo with its own token. The token never goes into a file or a log.

- **Read check, per repo:** `200` from
  `curl -s -o /dev/null -w '%{http_code}' -H "Authorization: Bearer $TOKEN" https://cplace.jfrog.io/artifactory/api/npm/cplace-npm/@cplace-next%2fcf-frontend-sdk`.
  For project-planning-fe, also `@bryntum%2fgantt`.
- **Install check, per identity group:** in a clean checkout of one repo of the group,
  `HOME=$(mktemp -d) JFROG_TOKEN=$TOKEN bash <github-actions>/.github/actions/use-npmrc/write-npmrc.sh`, then
  `npm ci` with that `HOME`. A pass is a complete install with no E401/E403/E404.
- **Verdict:** `pass`, `fail`, or after a recorded fix and a re-check `fixed, pass`.

| Repository | Identity group (`JFROG_USER`) | Flag | Read `cplace-npm` | `npm ci` (group) | Verdict | Note |
|---|---|---|---|---|---|---|
| cplace-2lforge-toolbar-fe | `svcusr_2lforge-all-repo-fe` | | ok | ok | pass | confirmed by the user 2026-12-11 |
| cplace-2lforge-trees-fe | `svcusr_2lforge-all-repo-fe` | | ok | ok | pass | confirmed by the user 2026-12-11 |
| cplace-citizen-ai-fe | `svcusr_cf_cplace_docu` | | ok | ok | pass | confirmed by the user 2026-12-11 |
| cplace-dataciders-portfolio-management-fe | `svcusr_rpt_loomeo_jfrog` | | ok | ok | pass | confirmed by the user 2026-12-11 |
| cplace-fe | `squad_fe` | | ok | ok | pass | confirmed by the user 2026-12-11 |
| cplace-loomeo-fe | `svcusr_rpt_loomeo_jfrog` | | ok | ok | pass | confirmed by the user 2026-12-11 |
| cplace-lowcode-widget-builder-fe | `svcusr_cplace-lowcode-widget-buld-fe` | | ok | ok | pass | confirmed by the user 2026-12-11 |
| cplace-office-reports-fe | `svcusr_cf_lowcode_jfrog` | **check** | ok | ok | pass | install user was `svcusr_cf_cplace_docu`; confirmed by the user 2026-12-11 |
| cplace-paw-fe | `squad_fe` | | ok | ok | pass | confirmed by the user 2026-12-11 |
| cplace-project-planning-fe | `svcusr_cf_projplanning-fe` | **check** | ok | ok | pass | Bryntum via `bryntum-readers`; confirmed by the user 2026-12-11 |
| cplace-remote-filesystem-fe | `svcusr_cplace-remotfilesys-fe` | | ok | ok | pass | 34293 pilot; confirmed by the user 2026-12-11 |
| cplace-resource-management-fe | `squad_fe` | **check** | ok | ok | pass | old token opaque, read identity unknown; confirmed by the user 2026-12-11 |
| cplace-time-bounded-values-fe | `squad_fe` | | ok | ok | pass | confirmed by the user 2026-12-11 |
| cplace-workflow-fe | `svcusr_cf_lowcode_jfrog` | **check** | ok | ok | pass | install user was `svcusr_cf_cplace_docu`; confirmed by the user 2026-12-11 |
| cplace-e2e | `squad_fe` (user decision 2026-12-21: the identity of its old `DOT_NPMRC`, kept instead of a new dedicated identity) | **check** | ok | ok | pass | token stored 2026-12-21; PR CI install after a cache miss and the user's local `npm ci` passed (Phase 8) |

Identity groups for the install check: one repo each from `squad_fe`, `svcusr_cf_lowcode_jfrog` (both flagged
repos), `svcusr_cf_projplanning-fe`, `svcusr_rpt_loomeo_jfrog`, `svcusr_2lforge-all-repo-fe`, and every
single-repo identity.

## Open PRs touching workflows

Surveyed 2026-12-11 with recipe step 1 (open PRs with a file under `.github/workflows`). Each author is notified
when the repo comes up; "notified" is filled then.

**Decision (the user, 2026-12-17):** the surveyed PRs are stale and not relevant, so none of their authors is
notified and the "notified" column stays empty. The Slack announcement covers rebasing onto the new workflows.

| Repository | Open PRs | Notified |
|---|---|---|
| cplace-remote-filesystem-fe | #80 (frank-buettner, auto-pr-upmerge starter), #77 (Kaltenbach, release 26.2) | |
| cplace-project-planning-fe | #482 (senthanal, DO NOT MERGE trial) | |
| cplace-2lforge-toolbar-fe | #10 (fabeic893, publish-toolbar-lib) | |
| cplace-2lforge-trees-fe | — | |
| cplace-citizen-ai-fe | — | |
| cplace-dataciders-portfolio-management-fe | — | |
| cplace-resource-management-fe | #288 (senthanal, DO NOT MERGE trial), #274 (senthanal, visual regression), #254 (hudy93, release branch setup) | |
| cplace-time-bounded-values-fe | — | |
| cplace-lowcode-widget-builder-fe | #61 (dependabot, slack-github-action bump) | |
| cplace-paw-fe | #214 (senthanal, DO NOT MERGE trial), #198 (senthanal, visual regression), #197 (qa-joerg, pin actions to SHAs), #175 (frank-buettner, auto-pr-upmerge starter), #173 (slaven3kopic, tech stack 26.4), #159 (senthanal, licenses), #68 (senthanal, test snapshot) | |
| cplace-office-reports-fe | — | |
| cplace-workflow-fe | — | |
| cplace-loomeo-fe | #77 (slaven3kopic, remove unused npm dependencies) | |
| cplace-fe | 27 PRs: #3075, #3058, #2863 (qa-joerg, pin actions to SHAs), #2847, #2846, #2845, #2826, #2770, #2748, #2739, #2715, #2701, #2700, #2697, #2680, #2623, #2613, #2591, #2114, #2106, #2083, #2027, #2007, #1982, #1974, #1715, #1690 | |
| cplace-e2e | #1750 (qa-joerg, pin actions to SHAs), #1099 (vladimir-arsov, E2E workflow with Docker image reuse), #1048 (slaven3kopic, lint on changed code) | |

## Per repo

One section per repo, filled as the repo is rolled out: PR, pre-merge runs, post-merge runs, forced-release e2e
duration, notes.

### cplace-remote-filesystem-fe (Phase 2, pilot)

- **PR:** https://github.com/collaborationFactory/cplace-remote-filesystem-fe/pull/89 (opened 2026-12-11 as a
  draft, ready 2026-12-17, merged 2026-12-18 07:59 UTC after github-actions#194). Two commits: the release swap (`fe-release.yml` from the template,
  `fe-tag-pushed.yml` deleted), then the other callers.
- **Deviations:** `SONAR_PROPERTIES` (3 properties, one per line, identical in `fe-pr.yml` and `fe-sonar-scan.yml`);
  `CUSTOM_LICENSES_JSON` not set, the repo has no `custom-licenses/` file.
- **Checks before push:** `verify-fe-repo.sh` OK; `prettier@3.8.1 --check .github/workflows/*.yml` clean.
- **Pre-merge runs:**
  - PR CI: run 48875052348, `success` (2026-12-11, 10.5 min), all 16 jobs green incl. `code-quality / SonarCloud`
    and `PR Checks`. `install-deps`: cache miss, `npm ci` added 2711 packages through the token `~/.npmrc` (step env
    `JFROG_TOKEN: ***`, `DOT_NPMRC:` empty); 0 deprecation strings, 0 E401/E403/E404 across the 16 job logs. The
    SonarCloud job wrote the 3 properties as 3 lines of `sonar-project.properties`. Proves the Phase 1 templates.
  - PR snapshot (label `snapshot` on #89, 2026-12-14): run 49257908171, `success`; cache hit, step env
    `JFROG_TOKEN: ***`, `DOT_NPMRC:` empty, 0 deprecation strings, 0 auth errors. **Published 0 projects**: the PR
    changes only workflow files, so no project is affected.
  - Licenses (test PR #90, `test/PFM-ISSUE-33678-callers` → the migration branch, whitespace-only `package.json`):
    run 49257982769, `success`; cache miss, `npm ci` added 2711 packages via `JFROG_TOKEN` (`DOT_NPMRC:` empty),
    `CUSTOM_LICENSES_JSON` empty; 0 deprecation strings, 0 auth errors.
  - Close (#90 closed): run 49259361341, **`failure`** in `Delete Snapshots from NPM Registry`. `use-npmrc` and the
    install part passed (token mode, no deprecation). The artifacts script failed on `git diff … <base> HEAD`: base
    `improvement/PFM-ISSUE-33678-…` was not prefixed with `origin/`, because the hash check in
    `tools/scripts/artifacts/artifacts-handler.ts:61` (`/\b[0-9a-f]{5,40}\b/`) matches `33678` in the branch name.
    Pre-existing; caused by the recipe basing the test PR on the migration branch, not by the caller change.
    Accepted by the user (2026-12-14); the bug goes to a separate ticket. Test branch deleted.
  - Snapshot publish and close, retested (user decision 2026-12-14): test PR #91 from `test/PFM-ISSUE-33678-snapshot`
    (#89's commits plus a whitespace-only `libs/cf-sharepoint-lib/README.md` change) into `master`, so the base
    resolves to `origin/master`.
    - PR snapshot run 49261676530, `success`: cache miss, `npm ci` added 2711 packages; `Authenticating as JFrog user
      *** with JFROG_TOKEN`; published `@cplace-remote-filesystem-fe/cf-sharepoint@0.0.0-test-PFM-ISSUE-33678-snapshot-91`.
    - Close run 49263504820, `success`: `Authenticating as JFrog user *** with JFROG_TOKEN`, `Deleted artifact from
      Jfrog: cf-sharepoint@0.0.0-test-PFM-ISSUE-33678-snapshot-91`.
    - Both: 0 deprecation strings, 0 E401/E403/E404. Test branch deleted.
    - Note: `JFROG_USER` is a secret and therefore masked (`***`) in the logs; the publishing identity cannot be
      read from a log (Phase 2 manual check).
- **Open PRs:** none notified (#77 and #80 are stale; user decision 2026-12-17).
- **Post-merge** (2026-12-18, `master` at the #89 merge):
  - `verify-fe-repo.sh` on `origin/master`: OK.
  - Main CI 50252666252 `success` (12 min), all jobs green. The `snapshot` job ran but published **0 projects**:
    the merge changes only workflow files, so no project is affected. The publish path is covered by the forced
    release below.
  - PR Close of #89: 50252666611 `success`.
  - Forced `fe-release.yml` dispatch on `master`: 50252747571 `success`, 07:59:53 → 08:13:12 (13 min); `guard`
    passed, `release` logged `Forced release flow on master`, `Authenticating as JFrog user *** with JFROG_TOKEN`,
    and published the default-line snapshot `@cplace-remote-filesystem-fe/cf-sharepoint@0.0.0-SNAPSHOT-mxspm598-20261218`;
    `github-release` skipped (snapshot path). **e2e: about 2 min** (4 shards, 08:08 → 08:10). 2 expected `::notice::`
    "DOT_NPMRC is passed but ignored" (`secrets: inherit` while the `DOT_NPMRC` repo secret exists).
  - `fe-sonar-scan.yml` dispatch: 50252751172 **`failure`**. Formatter, linter, unit tests and the scan upload
    passed; the scanner then failed with `QUALITY GATE STATUS: FAILED` for `branch=master` (exit code 3). Not an
    auth or setup problem. No earlier baseline: the two previous `master` scans (32967160041, 37780994122, old
    `sonar-scan.yml`) failed earlier in `Run Linter` and never reached the gate. Gate detail (SonarQube MCP,
    2026-12-18): the only failing condition is `new_software_quality_maintainability_issues` = 4 (threshold 0);
    coverage on new code 88.9 %, every other condition OK. The 4 open issues are in `libs/cf-sharepoint-lib`
    application code, created 2025-12-01 to 2026-01-12 by other authors: S1192 and S121 (critical), two S4157
    (minor). Pre-existing code debt in the `master` new-code period, not caused by the workflow change.
    **Accepted by the user (2026-12-18)** as pre-existing code debt; a follow-up for the repo owners, not part of this
    rollout.
  - All post-merge runs: 0 `DOT_NPMRC is deprecated`, 0 npm E401/E403/E404.

### cplace-project-planning-fe (Phase 3)

- **PR:** https://github.com/collaborationFactory/cplace-project-planning-fe/pull/492 (draft, opened 2026-12-14 while github-actions#194
  is in review; merges after #194 and the pilot, one repo at a time). Two commits: the release swap, then the
  other callers. `verify-fe-repo.sh` OK and the workflows prettier-clean before the push.
- **PR CI:** run 49273017303, `success` (2026-12-14); green after a rerun of the failed jobs. Install: cache hit (token install not exercised: the licenses test PR forces a miss). 0 deprecation strings, 0 E401/E403/E404. First attempt: `code-quality / SonarCloud` failed with HTTP 403 from SonarCloud (`Failed to query JRE
    metadata`) in all 4 Sonar repos at 11:15; the same token passed in project-planning at 07:38 on another
    branch, and the rerun at 11:27 passed (`ANALYSIS SUCCESSFUL`): transient, SonarCloud side.
- **Ready for review:** 2026-12-18, after the pre-merge runs below.
- **Checks on the PR branch (2026-12-18):** `verify-fe-repo.sh` OK; every caller equals its template apart from line
  endings and the Sonar properties (the same two-line block in `fe-pr.yml` and `fe-sonar-scan.yml`). The branch is
  one commit behind `master`, which touches nothing under `.github/`.
- **Pre-merge runs (2026-12-18)** (all: 0 `DOT_NPMRC is (deprecated|passed but ignored)`, 0 E401/E403/E404):
  - PR snapshot (label `snapshot` on #492): run 50285590215 `success`; published 0 projects (only workflow files
    changed), as in the pilot.
  - `bryntum-update.yml` dispatched on the PR branch: run 50285509078 `success`; `Use .npmrc` in token mode
    (`JFROG_TOKEN: ***`), `npm view @bryntum/gantt` got through, no update available (7.3.8), so no PR was created.
  - Test PR #497 from `test/PFM-ISSUE-33678-callers` into **`master`** (pilot lesson: a base branch named
    `…-33678-…` breaks the close job's base resolution), #492's commits plus whitespace-only changes to
    `package.json` and `libs/cf-gantt-control-webbridge/README.md`:
    - Licenses 50285488170 `success`, but a cache hit (the install cache is keyed on `package-lock.json`). A
      second whitespace-only commit to `package-lock.json` forced a miss.
    - After it: Licenses 50287360754 `success` and PR snapshot 50287360757 `success`, both with a cache miss and
      `npm ci` adding 3064 packages incl. `@bryntum/gantt@7.3.8` through the token `~/.npmrc`. The snapshot
      logged `Authenticating as JFrog user *** with JFROG_TOKEN` and published
      `cf-project-planning` and `cf-project-planning-e2e-sdk-lib` `@0.0.0-test-PFM-ISSUE-33678-callers-497`.
    - PR CI 50287360861 on #497 `failure` only in `nx format:check` on the three whitespace edits (expected for
      the throwaway edits; its `install-deps` cache miss installed fine). #492's own PR CI is green.
    - Close (#497 closed): run 50292095674 `success`, base `origin/master`, token mode, `Deleted artifact from
      Jfrog` for both `…-callers-497` versions. Test branch deleted.
- **`DOT_NPMRC_TEST`:** the only reference on any remote branch was the user's own
  `test/PFM-ISSUE-34301-bryntum-via-jfrog` (TEST ONLY, no PR). Deleted with its worktree (user decision
  2026-12-18); the re-check over all remote branches was empty, no reusable names the secret, and the secret was
  deleted. Remaining secrets: `DOT_NPMRC`, `GIT_USER`, `GIT_USER_EMAIL`, `GIT_USER_TOKEN`, `JFROG_BASE64_TOKEN`,
  `JFROG_TOKEN`, `JFROG_URL`, `JFROG_USER`.
- **Open PRs:** at the merge, only #482 (senthanal, DO NOT MERGE trial) touches `.github/`; not notified (user
  decision 2026-12-17). The other 13 open PRs into `master` do not touch `.github/` and pick up the new callers on
  their next run.
- **Merged:** 2026-12-18 12:14 UTC as `5ffd8e9d` (squash).
- **Post-merge** (2026-12-18, `master` at `5ffd8e9d`; all: 0 `DOT_NPMRC is deprecated`, 0 npm E401/E403/E404):
  - `verify-fe-repo.sh` on `origin/master`: OK.
  - Main CI 50293080122 `success` (12:14 → 12:34, 20 min). `snapshot` ran and logged `No affected projects`: the
    merge changes only workflow files. The publish path is covered by the forced release below.
  - PR Close of #492: 50293080881 `success`.
  - Forced `fe-release.yml` dispatch on `master`: 50293152558 `success`, 12:15:03 → 12:40:40 (26 min); `guard`
    passed, `release` logged `Forced release flow on master`, `Authenticating as JFrog user *** with JFROG_TOKEN`,
    and published the default-line snapshot `cf-project-planning` and `cf-project-planning-e2e-sdk-lib`
    `@0.0.0-SNAPSHOT-mxsz3rmr-20261218`; `github-release` skipped (snapshot path). **e2e: about 20 min** (4
    shards from 12:16; three finished by 12:22, the longest at 12:36), far below the 120-min timeout. 2 expected
    `::notice::` "DOT_NPMRC is passed but ignored" (`secrets: inherit` while the `DOT_NPMRC` repo secret exists).
  - `fe-sonar-scan.yml` dispatch: 50293158711 `success` (9 min), `QUALITY GATE STATUS: PASSED`.

### cplace-2lforge-toolbar-fe (Phase 4)

- **PR:** https://github.com/collaborationFactory/cplace-2lforge-toolbar-fe/pull/18 (draft, opened 2026-12-14 while github-actions#194
  is in review; merges after #194 and the pilot, one repo at a time). Two commits: the release swap, then the
  other callers. `verify-fe-repo.sh` OK and the workflows prettier-clean before the push.
- **PR CI:** run 49273032688, `success` (2026-12-14). Install: cache miss, 2653 packages via `JFROG_TOKEN`. 0 deprecation strings, 0 E401/E403/E404.
- **Ready for review:** 2026-12-18, after the pre-merge runs below; assigned to the user.
- **Checks on the PR branch (2026-12-18):** `verify-fe-repo.sh` OK; every caller equals its template apart from line
  endings (no deviations). The branch is up to date with `master`.
- **Pre-merge runs (2026-12-18)** (all: 0 `DOT_NPMRC is (deprecated|passed but ignored)`, 0 E401/E403/E404):
  - PR snapshot (label `snapshot` on #18): run 50340587497 `success`; published 0 projects (only workflow files).
  - Test PR #19 from `test/PFM-ISSUE-33678-callers` into `master`, #18's commits plus whitespace-only changes to
    `package.json`, `package-lock.json` (forces the install cache miss) and `libs/toolforge-toolbar-lib/README.md`:
    - Licenses 50340582097 `success`: cache miss, `npm ci` added 2653 packages through the token `~/.npmrc`.
    - PR snapshot 50340589768 `success`: cache miss, 2653 packages; `Authenticating as JFrog user *** with
      JFROG_TOKEN`; published `toolforge-toolbar-lib@0.0.0-test-PFM-ISSUE-33678-callers-19`.
    - PR CI 50340582191 `failure` only in `nx format:check` on the whitespace edits to `package.json` and
      `package-lock.json` (expected for the throwaway edits; install and e2e green). #18's own PR CI is green.
    - Close (#19 closed): run 50343024525 `success`, token mode, `Deleted artifact from Jfrog` for the
      `…-callers-19` version. Test branch deleted.
- **Merged:** 2026-12-18 16:58 UTC as `9903b4f` (squash).
- **Post-merge** (2026-12-18, `master` at `9903b4f`; all: 0 `DOT_NPMRC is deprecated`, 0 npm E401/E403/E404):
  - `verify-fe-repo.sh` on `origin/master`: OK.
  - Main CI 50344061156 `success` (9 min); `snapshot` logged `No affected projects` (workflow-only merge).
  - PR Close of #18: 50344062270 `success`.
  - Forced `fe-release.yml` dispatch on `master`: 50344124915 `success`, 16:59:06 → 17:12:46 (14 min); `guard`
    passed, `release` logged `Forced release flow on master`, `Authenticating as JFrog user *** with JFROG_TOKEN`,
    and published the default-line snapshot `toolforge-toolbar-lib@0.0.0-SNAPSHOT-mxt8xkxl-20261218`;
    `github-release` skipped (snapshot path). **e2e: about 2.5 min** (4 shards, 17:09:05 → 17:11:35). 2 expected
    `::notice::` "DOT_NPMRC is passed but ignored" (`secrets: inherit`).
  - No `fe-sonar-scan.yml` (not a Sonar repo).

### cplace-2lforge-trees-fe (Phase 4)

- **PR:** https://github.com/collaborationFactory/cplace-2lforge-trees-fe/pull/17 (draft, opened 2026-12-14 while github-actions#194
  is in review; merges after #194 and the pilot, one repo at a time). Two commits: the release swap, then the
  other callers. `verify-fe-repo.sh` OK and the workflows prettier-clean before the push.
- **PR CI:** run 49273048041, `success` (2026-12-14). Install: cache miss, 2799 packages via `JFROG_TOKEN`. 0 deprecation strings, 0 E401/E403/E404.
- **Checks on the PR branch (2026-12-18):** `verify-fe-repo.sh` OK; every caller equals its template apart from line
  endings (no deviations). The branch is up to date with `master`.
- **Ready for review:** 2026-12-18, after the pre-merge runs below; assigned to the user.
- **Pre-merge runs (2026-12-18)** (all: 0 `DOT_NPMRC is (deprecated|passed but ignored)`, 0 E401/E403/E404):
  - PR snapshot (label `snapshot` on #17): run 50347132001 `success`; published 0 projects (only workflow files).
  - Test PR #18 from `test/PFM-ISSUE-33678-callers` into `master`, #17's commits plus whitespace-only changes to
    `package.json`, `package-lock.json` (forces the install cache miss) and
    `libs/cplace-toolforge-trees-widget/README.md`:
    - Licenses 50347125275 `success`: cache miss, `npm ci` added 2799 packages through the token `~/.npmrc`.
    - PR snapshot 50347133446 `success`: cache miss, 2799 packages; `Authenticating as JFrog user *** with
      JFROG_TOKEN`; published `cplace-toolforge-trees@0.0.0-test-PFM-ISSUE-33678-callers-18`.
    - PR CI 50347125382 `failure` only in `nx format:check` on the whitespace edits to `package.json` and
      `package-lock.json` (expected for the throwaway edits; install and e2e green). #17's own PR CI is green.
    - Close (#18 closed): run 50349193022 `success`, token mode, `Deleted artifact from Jfrog:
      cplace-toolforge-trees@0.0.0-test-PFM-ISSUE-33678-callers-18`. Test branch deleted.
- **Merged:** 2026-12-18 17:29 UTC as `1906151` (squash).
- **Post-merge** (2026-12-18, `master` at `1906151`; all: 0 `DOT_NPMRC is deprecated`, 0 npm E401/E403/E404):
  - `verify-fe-repo.sh` on `origin/master`: OK.
  - Main CI 50349903353 `success` (12 min); `snapshot` logged `No affected projects` (workflow-only merge).
  - PR Close of #17: 50349904791 `success`.
  - Forced `fe-release.yml` dispatch on `master`: 50349965145 `success`, 17:29:52 → 17:43:55 (14 min); `guard`
    passed, `release` logged `Forced release flow on master`, `Authenticating as JFrog user *** with JFROG_TOKEN`,
    and published the default-line snapshot `cplace-toolforge-trees@0.0.0-SNAPSHOT-mxt9zqev-20261218`;
    `github-release` skipped (snapshot path). **e2e: about 2.5 min** (4 shards, 17:38:42 → 17:41:15). 2 expected
    `::notice::` "DOT_NPMRC is passed but ignored" (`secrets: inherit`).
  - No `fe-sonar-scan.yml` (not a Sonar repo).

### cplace-citizen-ai-fe (Phase 4)

- **PR:** https://github.com/collaborationFactory/cplace-citizen-ai-fe/pull/93 (draft, opened 2026-12-14 while github-actions#194
  is in review; merges after #194 and the pilot, one repo at a time). Two commits: the release swap, then the
  other callers. `verify-fe-repo.sh` OK and the workflows prettier-clean before the push.
- **PR CI:** run 49273062964, `success` (2026-12-14). Install: cache miss, 2854 packages via `JFROG_TOKEN`. 0 deprecation strings, 0 E401/E403/E404.
- **Checks on the PR branch (2026-12-18):** `verify-fe-repo.sh` OK; every caller equals its template apart from line
  endings; repo-local `pull_request_assigner.yml` unchanged. The branch is one commit behind `master`, which
  touches nothing under `.github/`.
- **Ready for review:** 2026-12-18, after the pre-merge runs below; assigned to the user.
- **Pre-merge runs (2026-12-18)** (all: 0 `DOT_NPMRC is (deprecated|passed but ignored)`, 0 E401/E403/E404):
  - PR snapshot (label `snapshot` on #93): run 50353086582 `success`; published 0 projects (only workflow files).
  - Test PR #94 from `test/PFM-ISSUE-33678-callers` into `master`, #93's commits plus whitespace-only changes to
    `package.json`, `package-lock.json` (forces the install cache miss) and `libs/cf-lowcode-ai-lib/README.md`:
    - Licenses 50353083304 `success`: cache miss, `npm ci` added 2854 packages through the token `~/.npmrc`.
    - PR snapshot 50353090768 `success`: cache miss, 2854 packages; `Authenticating as JFrog user *** with
      JFROG_TOKEN`; published `cf-lowcode-ai@0.0.0-test-PFM-ISSUE-33678-callers-94`.
    - PR CI 50353083363 `failure` only in `nx format:check` on the whitespace edits to `package.json` and
      `package-lock.json` (expected for the throwaway edits; install and e2e green). #93's own PR CI is green.
      `Auto Assign` (repo-local) green.
    - Close (#94 closed): run 50356937453 `success`, token mode, `Deleted artifact from Jfrog:
      cf-lowcode-ai@0.0.0-test-PFM-ISSUE-33678-callers-94`. Test branch deleted.
- **Merged:** 2026-12-18 18:18 UTC as `f3a8de4f0` (squash).
- **Post-merge** (2026-12-18)
  (all: 0 `DOT_NPMRC is deprecated`, 0 npm E401/E403/E404; the forced release shows the 2 expected `::notice::`
  "DOT_NPMRC is passed but ignored" from `secrets: inherit`):
  - `verify-fe-repo.sh` on the default branch at the merge commit: OK.
  - Main CI 50358955897 `success` (8 min), `No affected projects`; PR Close of #93 50358956677 `success`.
  - Forced `fe-release.yml` on `master`: 50359854791 `success` (18:23 → 18:35, 12 min); `guard` passed, published `cf-lowcode-ai@0.0.0-SNAPSHOT-mxtbtmnm-20261218` with `JFROG_TOKEN`. **e2e: about 8 min** (4 shards, 18:24:33 → 18:32:19).

### cplace-dataciders-portfolio-management-fe (Phase 4)

- **PR:** https://github.com/collaborationFactory/cplace-dataciders-portfolio-management-fe/pull/54 (draft, opened 2026-12-14 while github-actions#194
  is in review; merges after #194 and the pilot, one repo at a time). Two commits: the release swap, then the
  other callers. `verify-fe-repo.sh` OK and the workflows prettier-clean before the push.
- **PR CI:** run 49273082281, `success` (2026-12-14). Install: cache miss, 2831 packages via `JFROG_TOKEN`. 0 deprecation strings, 0 E401/E403/E404.
- **Merged:** 2026-12-18 18:18 UTC as `6a7ec7d5f` (squash), without pre-merge test runs (user decision 2026-12-18).
- **Post-merge** (2026-12-18)
  (all: 0 `DOT_NPMRC is deprecated`, 0 npm E401/E403/E404; the forced release shows the 2 expected `::notice::`
  "DOT_NPMRC is passed but ignored" from `secrets: inherit`):
  - `verify-fe-repo.sh` on the default branch at the merge commit: OK.
  - Main CI 50359025268 `success` (13 min), `No affected projects`; PR Close of #54 50359024445 `success`.
  - Forced `fe-release.yml` on `main`: 50359862058 `success` (18:23 → 18:36, 13 min); `guard` passed, `e2e` skipped (`RUN_E2E: false`), published `loomeo-portfolio@0.0.0-SNAPSHOT-mxtbvm6r-20261218` with `JFROG_TOKEN`.

### cplace-resource-management-fe (Phase 4)

- **PR:** https://github.com/collaborationFactory/cplace-resource-management-fe/pull/289 (draft, opened 2026-12-14 while github-actions#194
  is in review; merges after #194 and the pilot, one repo at a time). Two commits: the release swap, then the
  other callers. `verify-fe-repo.sh` OK and the workflows prettier-clean before the push.
- **PR CI:** run 49273098459, `success` (2026-12-14); green after a rerun of the failed jobs. Install: cache hit (token install not exercised: the licenses test PR forces a miss). 0 deprecation strings, 0 E401/E403/E404. First attempt: `code-quality / SonarCloud` failed with HTTP 403 from SonarCloud (`Failed to query JRE
    metadata`) in all 4 Sonar repos at 11:15; the same token passed in project-planning at 07:38 on another
    branch, and the rerun at 11:27 passed (`ANALYSIS SUCCESSFUL`): transient, SonarCloud side.
- **Merged:** 2026-12-18 18:19 UTC as `b8bd84fd6` (squash), without pre-merge test runs (user decision 2026-12-18).
- **Post-merge** (2026-12-18)
  (all: 0 `DOT_NPMRC is deprecated`, 0 npm E401/E403/E404; the forced release shows the 2 expected `::notice::`
  "DOT_NPMRC is passed but ignored" from `secrets: inherit`):
  - `verify-fe-repo.sh` on the default branch at the merge commit: OK.
  - Main CI 50359101197 `success` (8 min), `snapshot` job `success`; PR Close of #289 50359100427 `success`.
  - Forced `fe-release.yml` on `master`: 50359870570 `success` (18:23 → 18:34, 11 min); `guard` passed, published `cf-resource-planning` and `cf-resource-planning-e2e-sdk-lib` `@0.0.0-SNAPSHOT-mxtbrb6c-20261218` with `JFROG_TOKEN`. **e2e: about 5.5 min** (18:24:48 → 18:30:24).
  - `fe-sonar-scan.yml`: 50359924263 `success`, `QUALITY GATE STATUS: PASSED`.

### cplace-time-bounded-values-fe (Phase 4)

- **PR:** https://github.com/collaborationFactory/cplace-time-bounded-values-fe/pull/27 (draft, opened 2026-12-14 while github-actions#194
  is in review; merges after #194 and the pilot, one repo at a time). Two commits: the release swap, then the
  other callers. `verify-fe-repo.sh` OK and the workflows prettier-clean before the push.
- **PR CI:** run 49273115140, `success` (2026-12-14). Install: cache miss, 2775 packages via `JFROG_TOKEN`. 0 deprecation strings, 0 E401/E403/E404.
- **Merged:** 2026-12-18 18:19 UTC as `64f834af0` (squash), without pre-merge test runs (user decision 2026-12-18).
- **Post-merge** (2026-12-18)
  (all: 0 `DOT_NPMRC is deprecated`, 0 npm E401/E403/E404; the forced release shows the 2 expected `::notice::`
  "DOT_NPMRC is passed but ignored" from `secrets: inherit`):
  - `verify-fe-repo.sh` on the default branch at the merge commit: OK.
  - Main CI 50359166502 `success` (11 min), `No affected projects`; PR Close of #27 50359166948 `success`.
  - Forced `fe-release.yml` on `master`: 50359878821 `success` (18:23 → 18:37, 13 min); `guard` passed, published `cf-timeboundedvalues-customattributetype@0.0.0-SNAPSHOT-mxtbvy6x-20261218` with `JFROG_TOKEN`. **e2e: about 2.5 min** (18:31:49 → 18:34:17).

### cplace-lowcode-widget-builder-fe (Phase 4)

- **PR:** https://github.com/collaborationFactory/cplace-lowcode-widget-builder-fe/pull/72 (draft, opened 2026-12-14 while github-actions#194
  is in review; merges after #194 and the pilot, one repo at a time). Two commits: the release swap, then the
  other callers. `verify-fe-repo.sh` OK and the workflows prettier-clean before the push.
- **PR CI:** run 49273134227, `success` (2026-12-14); green after a rerun of the failed jobs. Install: cache hit (token install not exercised: the licenses test PR forces a miss). 0 deprecation strings, 0 E401/E403/E404. First attempt: `code-quality / SonarCloud` failed with HTTP 403 from SonarCloud (`Failed to query JRE
    metadata`) in all 4 Sonar repos at 11:15; the same token passed in project-planning at 07:38 on another
    branch, and the rerun at 11:27 passed (`ANALYSIS SUCCESSFUL`): transient, SonarCloud side.
- **Merged:** 2026-12-18 18:20 UTC as `0f4c2aec8` (squash), without pre-merge test runs (user decision 2026-12-18).
- **Post-merge** (2026-12-18)
  (all: 0 `DOT_NPMRC is deprecated`, 0 npm E401/E403/E404; the forced release shows the 2 expected `::notice::`
  "DOT_NPMRC is passed but ignored" from `secrets: inherit`):
  - `verify-fe-repo.sh` on the default branch at the merge commit: OK.
  - Main CI 50359262578 `success` (8 min), `No affected projects`; PR Close of #72 50359263226 `success`. Repo-local `Delete merged branch` 50359262539 `failure`: `Reference does not exist` (the branch was already deleted on merge); harmless.
  - Forced `fe-release.yml` on `master`: 50359886900 `success` (18:23 → 18:35, 11 min); `guard` passed, published `cf-lowcode-widget-builder@0.0.0-SNAPSHOT-mxtbt5bq-20261218` with `JFROG_TOKEN`. **e2e: about 7.5 min** (18:24:39 → 18:32:12).
  - `fe-sonar-scan.yml`: 50359931919 **`failure`**, also on the rerun of the failed job: install, formatter and linter passed; `Run Unit Tests with Coverage` fails 2 tests in `libs/cf-lowcode-widget-builder-lib/src/lib/shared/services/iframe-document-builder.service.spec.ts` (`renderToIframe — edit page dialog wiring`: `editPageReply(posted)?.data` is `undefined`). Deterministic. The service and spec were last changed by PFM-ISSUE-35211 (merged into `master` via the `release/26.4` upmerge at 13:14 the same day); the PR CI runs only affected tests, so the full suite first ran here. Pre-existing product failure, not caused by the workflow change; the Sonar scan is not reached. Accepted as pre-existing by the user (2026-12-18); handed to the lowcode owners (author of PFM-ISSUE-35211), not tracked in this rollout.

### cplace-paw-fe (Phase 4)

- **PR:** https://github.com/collaborationFactory/cplace-paw-fe/pull/220 (draft, opened 2026-12-14 while github-actions#194
  is in review; merges after #194 and the pilot, one repo at a time). Two commits: the release swap, then the
  other callers. `verify-fe-repo.sh` OK and the workflows prettier-clean before the push.
- **PR CI:** run 49273150620, `success` (2026-12-14); green after a rerun of the failed jobs. Install: cache hit (token install not exercised: the licenses test PR forces a miss). 0 deprecation strings, 0 E401/E403/E404. First attempt: `code-quality / SonarCloud` failed with HTTP 403 from SonarCloud (`Failed to query JRE
    metadata`) in all 4 Sonar repos at 11:15; the same token passed in project-planning at 07:38 on another
    branch, and the rerun at 11:27 passed (`ANALYSIS SUCCESSFUL`): transient, SonarCloud side.
- **Merged:** 2026-12-18 18:20 UTC as `db4081d61` (squash), without pre-merge test runs (user decision 2026-12-18).
- **Post-merge** (2026-12-18)
  (all: 0 `DOT_NPMRC is deprecated`, 0 npm E401/E403/E404; the forced release shows the 2 expected `::notice::`
  "DOT_NPMRC is passed but ignored" from `secrets: inherit`):
  - `verify-fe-repo.sh` on the default branch at the merge commit: OK.
  - Main CI 50359347501 `success` (7 min), `No affected projects`; PR Close of #220 50359348155 `success`.
  - Forced `fe-release.yml` on `master`: 50359895250 `success` (18:23 → 18:35, 12 min); `guard` passed, published 6 projects (`cf-landing-page`, `cf-landing-page-lib-e2e`, `cf-low-code-widgets`, `cf-low-code-widgets-lib-e2e`, `cf-training-extended`, `cf-userpilot-lib`) `@0.0.0-SNAPSHOT-mxtbs6gy-20261218` with `JFROG_TOKEN`. **e2e: about 6.5 min** (18:24:44 → 18:31:22).
  - `fe-sonar-scan.yml`: 50359939142 `success`, `QUALITY GATE STATUS: PASSED`.
  - `fe-check-upmerge.yml`: cron only (18:00 UTC); first run on the new caller 2026-12-19 — pending.

### cplace-office-reports-fe (Phase 5)

- **PR:** https://github.com/collaborationFactory/cplace-office-reports-fe/pull/16 (draft, opened 2026-12-14 while github-actions#194
  is in review; merges after #194 and the pilot, one repo at a time). Two commits: the release swap, then the
  other callers. `verify-fe-repo.sh` OK and the workflows prettier-clean before the push.
- **PR CI:** run 49273163549, `success` (2026-12-14). Install: cache hit (token install not exercised: the licenses test PR forces a miss). 0 deprecation strings, 0 E401/E403/E404.
- **Merged:** 2026-12-18 18:20 UTC as `01ddab13f` (squash), without pre-merge test runs (user decision 2026-12-18).
- **Post-merge** (2026-12-18)
  (all: 0 `DOT_NPMRC is deprecated`, 0 npm E401/E403/E404; the forced release shows the 2 expected `::notice::`
  "DOT_NPMRC is passed but ignored" from `secrets: inherit`):
  - `verify-fe-repo.sh` on the default branch at the merge commit: OK.
  - Main CI 50359425913 `success` (4 min), `No affected projects`; PR Close of #16 50359426420 `success`.
  - Forced `fe-release.yml` on `master`: 50359902178 `success` (18:23 → 18:30, 6 min); `guard` passed, published `cplace-office-reports@0.0.0-SNAPSHOT-mxtbn1jl-20261218` with `JFROG_TOKEN`. **e2e: about 2.5 min** (18:24:51 → 18:27:18).
  - `fe-check-upmerge.yml`: first run on the new caller 2026-12-19 18:00 UTC — pending.

### cplace-workflow-fe (Phase 5)

- **PR:** https://github.com/collaborationFactory/cplace-workflow-fe/pull/67 (draft, opened 2026-12-14 while github-actions#194
  is in review; merges after #194 and the pilot, one repo at a time). Two commits: the release swap, then the
  other callers. `verify-fe-repo.sh` OK and the workflows prettier-clean before the push.
- **PR CI:** run 49273180599, `success` (2026-12-14). Install: cache hit (token install not exercised: the licenses test PR forces a miss). 0 deprecation strings, 0 E401/E403/E404.
- **Merged:** 2026-12-18 18:21 UTC as `e028c4cf5` (squash), without pre-merge test runs (user decision 2026-12-18).
- **Post-merge** (2026-12-18)
  (all: 0 `DOT_NPMRC is deprecated`, 0 npm E401/E403/E404; the forced release shows the 2 expected `::notice::`
  "DOT_NPMRC is passed but ignored" from `secrets: inherit`):
  - `verify-fe-repo.sh` on the default branch at the merge commit: OK.
  - Main CI 50359512961 `success` (4 min), `No affected projects`; PR Close of #67 50359512875 `success`.
  - Forced `fe-release.yml` on `master`: 50359910850 `success` (18:23 → 18:31, 7 min); `guard` passed, published `cf-workflow` and `cf-workflow-e2e-testing-sdk` `@0.0.0-SNAPSHOT-mxtbof7w-20261218` with `JFROG_TOKEN`. **e2e: about 3 min** (18:24:56 → 18:28:11).
  - `fe-check-upmerge.yml`: first run on the new caller 2026-12-19 18:00 UTC — pending.

### cplace-loomeo-fe (Phase 5)

- **PR:** https://github.com/collaborationFactory/cplace-loomeo-fe/pull/78 (draft, opened 2026-12-14 while github-actions#194
  is in review; merges after #194 and the pilot, one repo at a time). Two commits: the release swap, then the
  other callers. `verify-fe-repo.sh` OK and the workflows prettier-clean before the push.
- **PR CI:** run 49273197545, `success` (2026-12-14); 12 jobs, no e2e. Install: cache miss, 2842 packages via `JFROG_TOKEN`. 0 deprecation strings, 0 E401/E403/E404.
- **Merged:** 2026-12-18 18:21 UTC as `6a02c74ab` (squash), without pre-merge test runs (user decision 2026-12-18).
- **Post-merge** (2026-12-18)
  (all: 0 `DOT_NPMRC is deprecated`, 0 npm E401/E403/E404; the forced release shows the 2 expected `::notice::`
  "DOT_NPMRC is passed but ignored" from `secrets: inherit`):
  - `verify-fe-repo.sh` on the default branch at the merge commit: OK.
  - Main CI 50359612105 `success` (14 min), `snapshot` job `success`; PR Close of #78 50359609456 `success`.
  - Forced `fe-release.yml` on `main`: 50359918656 `success` (18:23 → 18:42, 18 min); `guard` passed, `e2e` skipped (`RUN_E2E: false`), published `loomeo-analytics`, `loomeo-calendar`, `loomeo-dependency-and-maps` `@0.0.0-SNAPSHOT-mxtc0k37-20261218` with `JFROG_TOKEN`.
  - `fe-licenses.yml` (new role) not yet run: no pre-merge test PR (user decision); first run on the next PR that changes `package.json`.

### Recheck of all migrated repos (user request 2026-12-19)

- `verify-fe-repo.sh` exits 0 on the default branch of all 13 migrated repos (pilot included), checked out at the
  live tips in temporary worktrees.
- Scheduled runs and non-green default-branch runs since 2026-12-17 00:00 UTC, all scanned for `DOT_NPMRC is
  deprecated`, `No npm credentials` and npm E401/E403/E404:
  - First daily `Check Upmerge` (`fe-check-upmerge`) after the merge, all `success`, no `GIT_USER*`: paw
    50521002664, office-reports 50521591962, workflow 50521755152, cplace-fe 50521294240 (2026-12-19 18:00–18:10).
  - cplace-fe `Deploy Storybook` (00:12 and 12:06 daily): all `success`, 1 `DOT_NPMRC is deprecated` warning each,
    expected until Phase 7 switches `deploy_storybook.yaml`. `pages-build-deployment` after it fails in `Build with
    Jekyll` on every run since at least 2026-12-15: pre-existing, unrelated.
  - lowcode `Check Upmerges` (repo-local `check-upmerges.yml` → cplace-gh-workflows, kept by the plan): fails in
    `Prepare build environment` (looks for `build.gradle`) on every run since at least 2026-12-03, before and after
    the migration. Pre-existing, unrelated; Mon–Fri only, so no run on 2026-12-19.
  - Other non-green default-branch runs: only the already recorded Sonar scans (pilot 50252751172, lowcode
    50359931919). The other repos have no scheduled workflows that ran in the window.
  - 0 deprecation warnings (apart from storybook), 0 missing credentials, 0 npm auth errors in every scanned run.

### clone-cplace-fe (dry run of Phases 6 and 7, user request 2026-12-15)

- **Reset:** clone `main` backed up as branch `backup/clone-main-2026-12-15` (old tip `233067849`), then force-pushed
  to cplace-fe `main` `c3bf93206` plus the two clone setup commits re-applied (test-fork identity: publishConfig on
  `cplace-npm-test`, cron/storybook/auto-upmerge manual-only; no CODEOWNERS). New `main`: `fe2dfdb3d`. One
  docs conflict (`apps/cf-editor-lib-e2e/README.md`) resolved as upstream text with the clone image names.
- **PR:** https://github.com/collaborationFactory/clone-cplace-fe/pull/8, Phases 6 and 7 in one PR, four commits:
  release swap; canonical callers (+ renamed-file references in `documentation/` and four cf-devkit comments that
  named `push_to_release.yaml`); generator templates; direct `DOT_NPMRC` consumers.
- **Checks before push:** `verify-fe-repo.sh` passes on every canonical caller; generator templates equal the
  github-actions templates (`@master` → `@<release-branch>`) and lint clean; prettier clean.
- **Findings for the plan:**
  - The Phase 6 `--allow` list omits the 6 `pull_request_devkit_*.yaml` callers that Phase 7 changes.
  - The Phase 6 generator grep matches `fe-tag.yml` in the verbatim template comment of `fe-release.template.yml`;
    it should match `fe-tag\.yml@`.
  - `verify-fe-repo.sh` and the Phase 9 grep match `DOT_NPMRC_CONTENT` (storybook tooling env var, kept by
    design); a word-bounded `\bDOT_NPMRC\b` separates the secret from it.
  - `devkit-test-template.yaml`: the two `working-directory` `bduff9` steps and the `~/.npmrc` mirror step are
    dropped, not replaced: `use-npmrc` already writes the user-level `~/.npmrc`. Same for the second Windows step.
- **Environment limits:** the devkit suites fail on the clone before any npm step (`Get GitHub App token for
  cross-repository checkout`: the App secrets are not visible to the clone), also on `main` (run 49546080097).
  Branch-off, Integrate, Local-Snapshot and Migrate are therefore not exercised; Foundation and Info are.
- **Pre-merge runs** (all: 0 `DOT_NPMRC is (deprecated|passed but ignored)`, 0 E401/E403/E404):
  - PR CI on #8: first run 49547164018 failed only in `nx format:check` on `.github/workflows/README.md` (the
    widened `JFROG_TOKEN` table row); fixed with a format commit. Run 49553170103 `success`, 16 jobs incl. e2e ×4,
    `repo-checks`, `A11Y Report` and `PR Checks`; `code-quality / SonarCloud` skipped (no token on the clone);
    `create-cplace-workspace:test` passed (4m 53s).
  - CF-DevKit Foundation 49553169314 and Info 49553169410 `success` (devkit template on `JFROG_TOKEN`).
  - Windows 49553169186 `success` (`use-npmrc` on Windows; the generator's `npm i` in a temp dir outside the repo
    installs with the user-level `~/.npmrc` only, so dropping the `working-directory` step is proven). The
    `create cplace workspace` step takes ~74 min, as upstream (~71 min).
  - Test PR #9 (`test/PFM-ISSUE-33678-callers` → `main`, the migration commits plus edits to `package.json` and four
    lib READMEs): Licenses 49553397634, Xray 49553396847 (fresh `npm ci`), Visual Regression cf-editor-lib
    49553396770, cf-frontend-sdk 49553396833, cf-platform-lib 49553397180, helles-ui 49553396962, PR CI
    49553397672, Windows 49553396815: all `success`.
  - PR snapshot (label on #9) 49559837172 `success`: `Authenticating as JFrog user *** with JFROG_TOKEN`; published
    cf-devkit, cf-frontend-sdk, cf-platform, cf-shell, create-cplace-workspace `@0.0.0-test-PFM-ISSUE-33678-callers-9`.
    The target registry is masked (`JFROG_URL` secret, `cplace-npm-test` per the 34283 harness); a local `jf`
    check failed (CLI error), so not independently confirmed.
  - Close (#9 closed) 49562210000 `success`: token mode, `Deleted artifact from Jfrog` for every
    `…-test-PFM-ISSUE-33678-callers-9` version. Test branch deleted.
- **Merge:** #8 merged as `89862f769` (merge commit). Clone-only follow-up `1e66a4cdd` on `main`: `fe-check-upmerge`
  and `fe-cleanup-snapshots` manual-only (user decision 2026-12-15).
- **Post-merge runs:**
  - Frontend Main CI of `89862f769`: 49569585830 `success`, 11 jobs; snapshot published cf-devkit and
    create-cplace-workspace `@0.0.0-SNAPSHOT-mxou4lpz-20261215` with `JFROG_TOKEN`; 0 deprecation, 0 auth errors.
    Main CI of `1e66a4cdd`: 49569646623 `success`.
  - PR Close of #8: 49569591502 `success`.
  - Forced `fe-release.yml` dispatch on `main`: 49569726566 `success`, 14:58:50 → 15:46:40 (48 min); `guard`
    passed, e2e ×4 green (~36 min to `release`), `release` published a default-line snapshot of all 28 projects
    (`0.0.0-SNAPSHOT-mxov8dg1-20261215`), `github-release` skipped (snapshot path). **2 `::notice::` "DOT_NPMRC is
    passed but ignored"** (install-deps and release): expected with `secrets: inherit` while the repo secret
    `DOT_NPMRC` exists; every repo's release run will show it until that secret is deleted (cleanup ticket).
  - `fe-sonar-scan.yml` dispatch 49569739410: first attempt failed in `Run Unit Tests with Coverage`:
    `create-cplace-workspace` spec, `create-nx-workspace` → `npm install` → `ETARGET @babel/helpers@^7.29.20`
    (requested by a package published at 15:07 UTC; 7.29.20 itself appeared on public npm at 15:27 UTC). Not
    auth-related: `Use .npmrc` is cache-gated and was skipped, as on upstream `main` (47782094242). Rerun (attempt
    2): formatter, linter and all unit tests `success`; `SonarQube Scan` fails with `Not authorized or
    organization not found`, because `SONAR_CLOUD_TOKEN` is not visible to the clone (known clone limit, 34294 T3).
    The scan itself is proven only on real cplace-fe (Phase 6 post-merge).
  - `fe-check-upmerge.yml` dispatch (user decision): 49592520405 `success`, no `GIT_USER*`; it found an upmerge
    needed (`Merge failed when merging … release/26.4`, expected on the diverged clone) and its Slack post was
    rejected with `invalid_auth` (the clone's `SLACK_TOKEN_UPMERGE` is stale), so nothing was posted.
- **Plan corrections applied** (user, 2026-12-15): the Phase 6 allow list gains the 6 devkit callers; the Phase 6
  generator grep matches `fe-tag\.yml@`; `verify-fe-repo.sh` check 1, the plan's script sample and the Phase 9
  grep use `\bDOT_NPMRC\b`. shellcheck clean; the script passes on the merged clone `main` (no `--allow`) and still
  flags 15 legacy-secret lines on the clone's unmigrated `release/26.4` tree.
- **Simulated branch-off and first patch release** (user request 2026-12-17): does a release line cut from the
  migrated `main` publish patch releases? Throwaway `release/99.1` from clone `main`, no seed tag (cf-devkit's
  branch-off creates none), `@master` refs kept (github-actions has no `release/99.1`; the real branch-off rewrites
  them to `@release/X.Y`).
  - `[branch-off]` tip commit (empty): run 50129474136 `success`; `guard` passed, build and e2e ×4 green, `release`
    logged `Tip commit is marked with [branch-off], skipping tagging and publishing`, `github-release` skipped.
  - A one-line README change in `libs/create-cplace-workspace`, pushed while the first run was going (queued, not
    cancelled): run 50129518952 `success`. `Authenticating as JFrog user *** with JFROG_TOKEN`, `No tag exists yet
    for release/99.1: releasing the first version of the line`, all 28 projects published as `99.1.1` under
    `release-99.1-pending` and promoted to `release-99.1`, `version/99.1.1` pushed on the pushed commit,
    `github-release` created the release, which became the repo's latest.
  - Both runs: 0 `DOT_NPMRC is deprecated`, 0 npm E401/E403/E404; the expected `DOT_NPMRC is passed but ignored`
    notices (`secrets: inherit`).
  - Not covered: cf-devkit's branch-off command itself (its local publish and the `@release/X.Y` rewrite), and the
    open branch-off-day `.1` collision (34283 Q9, deferred). The order on branch-off day matters: github-actions
    `release/X.Y` must exist before the FE branch-off pushes, or the rewritten callers fail at startup.
  - Cleaned up: the GitHub release, tag `version/99.1.1` and branch `release/99.1` deleted (latest release back to
    `version/26.4.13`). The 28 `99.1.1` packages and the `release-99.1` dist-tag stay in the clone's registry.
- **Clone state now:** `main` = cplace-fe `main` + setup commits + #8 + the manual-only follow-up. Leftovers: branch
  `backup/clone-main-2026-12-15`, the migration branch (merged), the published `0.0.0-SNAPSHOT-mxou4lpz-20261215`
  / `-mxov8dg1-20261215` snapshots and the `99.1.1` packages in the clone's registry.

### cplace-fe (Phases 6 and 7)

- **Built from the dry run (2026-12-18):** the five commits of clone-cplace-fe#8 cherry-picked onto cplace-fe `main`
  (`47407fac505`) without the clone setup commits; `main` changed nothing under `.github/`, the generator templates
  or `documentation/` since the dry-run base `c3bf93206`, and every pick applied cleanly. No clone-only content
  came along (no trigger changes apart from the new `fe-release.yml`).
- **Phase 6 PR:** https://github.com/collaborationFactory/cplace-fe/pull/3143 (ready for review and assigned to the user, 2026-12-18), branch
  `improvement/PFM-ISSUE-33678-Roll-out-new-authentication-setup-across-FE`, three commits: release swap, canonical
  callers (+ renamed-file references in `documentation/` and cf-devkit), generator templates.
  - Checks before push: `verify-fe-repo.sh` with the Phase 6 allow list OK; `pusher.name` count 0; the 7 generator
    templates equal the github-actions templates (`@master` → `@<release-branch>`), `fe-tag-pushed.template.yml`
    gone, the generator grep empty, the generator templates actionlint clean.
  - Deviations from the templates, all per the Phase 6 table: `fe-main` (`a11y-report`, per-job permissions,
    trigger `main` only as `push_main.yaml` today), `fe-pr` (`repo-checks`, `a11y-report`, Sonar properties,
    per-job permissions, `PR Checks` needs `repo-checks`), `fe-licenses` (`FOSS_DIST`, `CUSTOM_LICENSES_JSON`),
    `fe-release` (`'!release/*-beta'`), `fe-sonar-scan` (Sonar properties). No `actions: write`.
  - Remaining hits for old file names: only historical `specs/` documents and the template's own header comment.
  - Open PRs (27 surveyed, incl. #2863): not notified (user decision 2026-12-17).
- **Phase 6 merged** 2026-12-18 21:06 UTC (squash, one parent), `4816ef8e031`. #3144 retargeted to `main` by GitHub.
  - Pre-merge: PR CI 50361394660 green, incl. `Repository checks`, `A11Y Report`, `PR Checks` and
    `create-cplace-workspace:test`; no step 10 test PR on cplace-fe (done on clone-cplace-fe #9).
  - `verify-fe-repo.sh` with the Phase 6 allow list OK on merged `main`.
  - Frontend Main CI 50388482381 `success`; snapshot cf-devkit and create-cplace-workspace
    `@0.0.0-SNAPSHOT-mxthud08-20261218` published with `JFROG_TOKEN`.
  - PR Close 50388482252 `success` (token mode). CF-DevKit Branch-Off Command Tests 50388481399 `success`.
  - Forced `fe-release.yml` dispatch 50388565796 `success`, 21:07 → 22:01 (54 min): `guard` passed, e2e ×4 green
    (~38 min), `release` published all 28 projects as `0.0.0-SNAPSHOT-mxtiv8dc-20261218`, `github-release` skipped;
    2 expected "DOT_NPMRC is passed but ignored" notices.
  - `fe-sonar-scan.yml` dispatch 50388571497 `success`, `QUALITY GATE STATUS: PASSED` (first real scan; the clone had
    no token).
  - Scheduled Deploy Storybook 50416301560 on `4816ef8e0` `success`, 1 `DOT_NPMRC is deprecated` warning: expected,
    `deploy_storybook.yaml` switches in Phase 7. The following `pages-build-deployment` 50426091525 failed in
    `Build with Jekyll`, as every run since at least 2026-12-15: pre-existing, unrelated.
  - All runs: 0 `DOT_NPMRC is deprecated` (apart from storybook), 0 npm E401/E403/E404.
  - First daily `Check Upmerge` after the merge: 50521294240 (2026-12-19 18:05) `success`.
- **Phase 7 PR:** https://github.com/collaborationFactory/cplace-fe/pull/3144 (ready for review and assigned to the user, 2026-12-18), branch
  `improvement/PFM-ISSUE-33678-Switch-direct-DOT_NPMRC-consumers-to-JFROG_TOKEN`, stacked on #3143 (base: its
  branch). Two commits: the direct `DOT_NPMRC` consumers, the README table format.
  - Checks before push: `verify-fe-repo.sh` without `--allow` OK; `git grep -nE '\bDOT_NPMRC\b|JFROG_BASE64_TOKEN|GIT_USER|bduff9' -- .github`
    empty; storybook passes `DOT_NPMRC_CONTENT="$(cat ~/.npmrc)"` inline in both deploy steps.
  - `deploy_storybook.yaml` has `workflow_dispatch`, so the full storybook deploy can be dispatched from the PR
    branch before the merge (it deploys storybook.cplace.io from `gh-pages` merged with `main`).

- **Phase 7 pre-merge runs** (2026-12-19, after Phases 4–6 were approved). `main` merged into the #3144 branch
  (merge commit "PFM-ISSUE-33678 - Merge main after the Phase 6 merge", no force-push); the PR diff is now the 15
  Phase 7 files, `verify-fe-repo.sh` without `--allow` OK. All runs: 0 `DOT_NPMRC is (deprecated|passed but ignored)`,
  0 `No npm credentials`, 0 npm E401/E403/E404; `Use .npmrc` ran (not cache-skipped) in every devkit, visual
  regression and Windows run.
  - On #3144: PR CI 50540695655; devkit Foundation 50540695543, Info 50540695336, Branch-Off 50540695457, Integrate
    50540695420, Local-Snapshot 50540695271, Migrate 50540695284 (the four the clone could not run are now proven);
    Xray dispatch on the branch 50540730077 (`Configure npm authentication`, fresh `npm ci`): all `success`.
  - Test PR #3145 (`test/PFM-ISSUE-33678-phase7-paths` → `main`, draft, the Phase 7 branch plus a comment line in the
    READMEs of cf-editor-lib, cf-frontend-sdk, cf-platform-lib, helles-ui and create-cplace-workspace; no snapshot
    label): Visual Regression cf-editor-lib 50540794150, cf-frontend-sdk 50540794160, cf-platform-lib 50540794164,
    helles-ui 50540794168, Windows 50540794156, PR CI 50540794680 and the six devkit suites: all `success`. Closed
    unmerged, branch deleted.
  - Storybook full deploy dispatched from the #3144 branch (user decision 2026-12-20): 50679397805 `success`,
    21:01 → 22:17 (76 min). `Use .npmrc` ran; versions 26-1, 26-2, 26-3, 26-4 and `main` plus the shell built and
    committed to `gh-pages` (`Deploy versioned Storybook and Coverage - 2026-12-20 22:17:21 UTC`); 0 deprecation,
    0 auth errors. The next scheduled run on `main` (50699525864) also `success`.
  - **Live site not updated, pre-existing:** the `pages-build-deployment` that follows every `gh-pages` commit fails
    in `Build with Jekyll` (job log not retrievable, `BlobNotFound`); the Pages API lists 211 errored builds since
    2026-09-03, the last `built` one is 2026-09-02. storybook.cplace.io therefore serves September files
    (`Last-Modified: 02 Sep 2026`) and has no `26-4/` (404). Not caused by the auth change; the Phase 7 manual check
    "storybook.cplace.io shows every configured version" cannot pass until the cplace-fe owners fix Pages.

- **Phase 7 merged** 2026-12-21 08:12 UTC (squash, one parent), `b287c52393a`. Merged `main`: `verify-fe-repo.sh`
  without `--allow` OK; `git grep -nE '\bDOT_NPMRC\b|JFROG_BASE64_TOKEN|GIT_USER|bduff9' -- .github` empty.
  - Frontend Main CI 50757885649, PR Close 50757882868, devkit Foundation 50757881984, Info 50757881803, Branch-Off
    50757881914, Integrate 50757881809, Local-Snapshot 50757881810, Migrate 50757882155: all `success`; 0
    deprecation, 0 "ignored" notices, 0 npm E401/E403/E404.
  - Open: the first scheduled Deploy Storybook on the merged `main` (12:00 UTC).

### cplace-e2e (Phase 8)

- **PR:** https://github.com/collaborationFactory/cplace-e2e/pull/2189 (opened as draft 2026-12-18; ready for review and assigned to the user 2026-12-21, after the Phase 8 checkpoint), branch
  `improvement/PFM-ISSUE-33678-Roll-out-new-authentication-setup-across-FE`, one commit: the `bduff9/use-npmrc@v1.2`
  step in `code-formatter.yml` and `continuous-integration.yml` becomes `use-npmrc@master` with `jfrog-token`
  (unused step `id` dropped).
- **Checks before push:** `git grep -nE 'DOT_NPMRC|bduff9' -- .github` empty; lockfile entries outside `cplace-npm`:
  0; prettier clean on the LF content (CI checkout); actionlint reports only the pre-existing
  `actions/setup-node@v3` warning on `master`.
- **Blocked:** the repo secret `JFROG_TOKEN` does not exist yet (secret list 2026-12-18), so `code-formatter` and
  `Run build` fail with `No npm credentials` until it is stored. Then: local `npm ci --legacy-peer-deps` with the
  new token, delete the Actions cache (after the user agrees), re-run both checks.
- **`PAT_TOKEN`:** kept. The unused-secret check over all 492 remote branches finds it on 4 stale branches by
  another author, all with closed PRs: `e2e/affected-tests-on-pr` (#1008, #1011), `e2e/affected-tests-on-pr-new`
  (#1009), `e2e/trigger-from-pr` (#1006), `e2e/trigger-from-pr-release-25.1` (#1027). The `secrets: inherit`
  reusables (cplace-gh-workflows `auto-pr-upmerge.yml` and `frontend-upmerge.yml` at `release/2.0`,
  `check-upmerges.yml` at its test ref) do not reference it. Deletable once those branches are gone.

## Final check (Phase 9)
- **JFROG_TOKEN stored** by the user 2026-12-21 (08:18 UTC). The first PR runs (2026-12-18) had failed only in
  `Use .npmrc` (no credentials).
- **Cache miss** (user decision 2026-12-21: delete only the PR's key, not all 73 caches): deleted cache 12197768819
  (`refs/heads/master`, `Linux-modules-4b19f8e0…`, the only cache with the key the PR restored), then reran both
  checks. `Run build` (Continuous Integration 50361863125) and `code-formatter` (Code Format Check 50361873409):
  `success`, `Cache not found`, `Use .npmrc` and `Install modules` ran, `added 425 packages`; 0 deprecation, 0
  missing credentials, 0 npm E401/E403/E404.
- **Local install** with the new token in a throwaway `HOME` (`write-npmrc.sh`, then `npm ci --legacy-peer-deps`):
  run by the user 2026-12-21, passed, no auth errors.
- **Merged** 2026-12-21 09:19 UTC (merge commit, the repo's usual method), `a265e6dd2`. Merged `master`: `git grep
  -nE '\bDOT_NPMRC\b|bduff9' -- .github` empty.
  - Continuous Integration 50768587286 on `master`: `success`; `Use .npmrc` ran, install skipped on a cache hit (the
    fresh install is proven by the PR reruns), Lint and Build green; 0 deprecation, 0 missing credentials, 0 npm
    E401/E403/E404.
  - `Auto PR Upmerge` failures in the same window (e.g. 50764528608) are `Fail on conflicts` on other teams'
    upmerge PRs (8 of the last 12 runs fail): unrelated.

## Phase 9: final check and cleanup (2026-12-21)

- **Final grep** `git grep -nE '\bDOT_NPMRC\b|JFROG_BASE64_TOKEN|GIT_USER' origin/<default> -- .github`, after
  `git fetch`: empty on all 15 default branches.

  | Repo | Default | Tip | Grep hits | `verify-fe-repo.sh` |
  |---|---|---|---|---|
  | cplace-remote-filesystem-fe | master | `2b889e5` | 0 | exit 0 |
  | cplace-project-planning-fe | master | `5ffd8e9d` | 0 | exit 0 |
  | cplace-2lforge-toolbar-fe | master | `9903b4f` | 0 | exit 0 |
  | cplace-2lforge-trees-fe | master | `1906151` | 0 | exit 0 |
  | cplace-citizen-ai-fe | master | `f3a8de4` | 0 | exit 0 |
  | cplace-dataciders-portfolio-management-fe | main | `6a7ec7d` | 0 | exit 0 |
  | cplace-resource-management-fe | master | `b8bd84fd` | 0 | exit 0 |
  | cplace-time-bounded-values-fe | master | `64f834a` | 0 | exit 0 |
  | cplace-lowcode-widget-builder-fe | master | `0f4c2ae` | 0 | exit 0 |
  | cplace-paw-fe | master | `db4081d` | 0 | exit 0 |
  | cplace-office-reports-fe | master | `01ddab1` | 0 | exit 0 |
  | cplace-workflow-fe | master | `e028c4c` | 0 | exit 0 |
  | cplace-loomeo-fe | main | `6a02c74a` | 0 | exit 0 |
  | cplace-fe | main | `b287c52393a` | 0 | exit 0 (no `--allow`) |
  | cplace-e2e | master | `a265e6dd2` | 0 | n/a (not a product repo) |

- **cplace-fe unused secrets** (all 417 remote branches after `git fetch --prune`, plus the reusables they call:
  github-actions `fe-*` on every branch, cplace-gh-workflows `auto-pr-upmerge.yml@release/2.0`):
  - `GH_ACTION_BOT`: read on 52 branches, 12 of them `release/*` (from `release/22.2`). Kept.
  - `GRADLE_PROPERTIES`: read on 17 branches (`release/test` and branches carrying
    `label_integration_deployment.yaml`). Kept.
  - `CPLACE_TOKEN`: read by no workflow on any branch and by no reusable; mentioned only in
    `tools/claude-code/` (a local MCP setup that reads the developer's own environment variable). It passes the
    check, but it was **kept by user decision (2026-12-21)** until its owner confirms, because it was created
    together with `CPLACE_URL` and `SONARQUBE_MCP_TOKEN` (2025-11-10).
  - Nothing deleted in Phase 9.
- **Inventory:** [inventory.md](./inventory.md).

