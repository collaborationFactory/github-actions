# FE 2.0 Authentication Rollout — Rollout Log (PFM-ISSUE-33678 + 34960)

Progress, run links and measurements of the rollout in [plan.md](./plan.md). Nothing secret goes here: no token,
no generated `.npmrc`, no secret value.

## Header

- **27.1 branch-off date:** not tracked here (the user, 2026-12-11)
- **JFrog request for the cplace-e2e identity** (read-only `svcusr_*`, read on `cplace-npm`, its token as
  cplace-e2e repo secret `JFROG_TOKEN`): not tracked here (the user, 2026-12-11)
- **Announcement and PR-author notifications:** done by the user (2026-12-11)
- **Template PR (Phase 1):** https://github.com/collaborationFactory/github-actions/pull/194, merged into master
  2026-12-15 12:04 UTC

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
| cplace-e2e | new identity (JFrog request) | **check** | | | pending | checked in Phase 8, once the identity exists |

Identity groups for the install check: one repo each from `squad_fe`, `svcusr_cf_lowcode_jfrog` (both flagged
repos), `svcusr_cf_projplanning-fe`, `svcusr_rpt_loomeo_jfrog`, `svcusr_2lforge-all-repo-fe`, and every
single-repo identity.

## Open PRs touching workflows

Surveyed 2026-12-11 with recipe step 1 (open PRs with a file under `.github/workflows`). Each author is notified
when the repo comes up; "notified" is filled then.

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

- **PR:** https://github.com/collaborationFactory/cplace-remote-filesystem-fe/pull/89 (draft, opened 2026-12-11;
  merges after github-actions#194). Two commits: the release swap (`fe-release.yml` from the template,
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

### cplace-project-planning-fe (Phase 3)

- **PR:** https://github.com/collaborationFactory/cplace-project-planning-fe/pull/492 (draft, opened 2026-12-14 while github-actions#194
  is in review; merges after #194 and the pilot, one repo at a time). Two commits: the release swap, then the
  other callers. `verify-fe-repo.sh` OK and the workflows prettier-clean before the push.
- **PR CI:** run 49273017303, `success` (2026-12-14); green after a rerun of the failed jobs. Install: cache hit (token install not exercised: the licenses test PR forces a miss). 0 deprecation strings, 0 E401/E403/E404. First attempt: `code-quality / SonarCloud` failed with HTTP 403 from SonarCloud (`Failed to query JRE
    metadata`) in all 4 Sonar repos at 11:15; the same token passed in project-planning at 07:38 on another
    branch, and the rerun at 11:27 passed (`ANALYSIS SUCCESSFUL`): transient, SonarCloud side.

### cplace-2lforge-toolbar-fe (Phase 4)

- **PR:** https://github.com/collaborationFactory/cplace-2lforge-toolbar-fe/pull/18 (draft, opened 2026-12-14 while github-actions#194
  is in review; merges after #194 and the pilot, one repo at a time). Two commits: the release swap, then the
  other callers. `verify-fe-repo.sh` OK and the workflows prettier-clean before the push.
- **PR CI:** run 49273032688, `success` (2026-12-14). Install: cache miss, 2653 packages via `JFROG_TOKEN`. 0 deprecation strings, 0 E401/E403/E404.

### cplace-2lforge-trees-fe (Phase 4)

- **PR:** https://github.com/collaborationFactory/cplace-2lforge-trees-fe/pull/17 (draft, opened 2026-12-14 while github-actions#194
  is in review; merges after #194 and the pilot, one repo at a time). Two commits: the release swap, then the
  other callers. `verify-fe-repo.sh` OK and the workflows prettier-clean before the push.
- **PR CI:** run 49273048041, `success` (2026-12-14). Install: cache miss, 2799 packages via `JFROG_TOKEN`. 0 deprecation strings, 0 E401/E403/E404.

### cplace-citizen-ai-fe (Phase 4)

- **PR:** https://github.com/collaborationFactory/cplace-citizen-ai-fe/pull/93 (draft, opened 2026-12-14 while github-actions#194
  is in review; merges after #194 and the pilot, one repo at a time). Two commits: the release swap, then the
  other callers. `verify-fe-repo.sh` OK and the workflows prettier-clean before the push.
- **PR CI:** run 49273062964, `success` (2026-12-14). Install: cache miss, 2854 packages via `JFROG_TOKEN`. 0 deprecation strings, 0 E401/E403/E404.

### cplace-dataciders-portfolio-management-fe (Phase 4)

- **PR:** https://github.com/collaborationFactory/cplace-dataciders-portfolio-management-fe/pull/54 (draft, opened 2026-12-14 while github-actions#194
  is in review; merges after #194 and the pilot, one repo at a time). Two commits: the release swap, then the
  other callers. `verify-fe-repo.sh` OK and the workflows prettier-clean before the push.
- **PR CI:** run 49273082281, `success` (2026-12-14). Install: cache miss, 2831 packages via `JFROG_TOKEN`. 0 deprecation strings, 0 E401/E403/E404.

### cplace-resource-management-fe (Phase 4)

- **PR:** https://github.com/collaborationFactory/cplace-resource-management-fe/pull/289 (draft, opened 2026-12-14 while github-actions#194
  is in review; merges after #194 and the pilot, one repo at a time). Two commits: the release swap, then the
  other callers. `verify-fe-repo.sh` OK and the workflows prettier-clean before the push.
- **PR CI:** run 49273098459, `success` (2026-12-14); green after a rerun of the failed jobs. Install: cache hit (token install not exercised: the licenses test PR forces a miss). 0 deprecation strings, 0 E401/E403/E404. First attempt: `code-quality / SonarCloud` failed with HTTP 403 from SonarCloud (`Failed to query JRE
    metadata`) in all 4 Sonar repos at 11:15; the same token passed in project-planning at 07:38 on another
    branch, and the rerun at 11:27 passed (`ANALYSIS SUCCESSFUL`): transient, SonarCloud side.

### cplace-time-bounded-values-fe (Phase 4)

- **PR:** https://github.com/collaborationFactory/cplace-time-bounded-values-fe/pull/27 (draft, opened 2026-12-14 while github-actions#194
  is in review; merges after #194 and the pilot, one repo at a time). Two commits: the release swap, then the
  other callers. `verify-fe-repo.sh` OK and the workflows prettier-clean before the push.
- **PR CI:** run 49273115140, `success` (2026-12-14). Install: cache miss, 2775 packages via `JFROG_TOKEN`. 0 deprecation strings, 0 E401/E403/E404.

### cplace-lowcode-widget-builder-fe (Phase 4)

- **PR:** https://github.com/collaborationFactory/cplace-lowcode-widget-builder-fe/pull/72 (draft, opened 2026-12-14 while github-actions#194
  is in review; merges after #194 and the pilot, one repo at a time). Two commits: the release swap, then the
  other callers. `verify-fe-repo.sh` OK and the workflows prettier-clean before the push.
- **PR CI:** run 49273134227, `success` (2026-12-14); green after a rerun of the failed jobs. Install: cache hit (token install not exercised: the licenses test PR forces a miss). 0 deprecation strings, 0 E401/E403/E404. First attempt: `code-quality / SonarCloud` failed with HTTP 403 from SonarCloud (`Failed to query JRE
    metadata`) in all 4 Sonar repos at 11:15; the same token passed in project-planning at 07:38 on another
    branch, and the rerun at 11:27 passed (`ANALYSIS SUCCESSFUL`): transient, SonarCloud side.

### cplace-paw-fe (Phase 4)

- **PR:** https://github.com/collaborationFactory/cplace-paw-fe/pull/220 (draft, opened 2026-12-14 while github-actions#194
  is in review; merges after #194 and the pilot, one repo at a time). Two commits: the release swap, then the
  other callers. `verify-fe-repo.sh` OK and the workflows prettier-clean before the push.
- **PR CI:** run 49273150620, `success` (2026-12-14); green after a rerun of the failed jobs. Install: cache hit (token install not exercised: the licenses test PR forces a miss). 0 deprecation strings, 0 E401/E403/E404. First attempt: `code-quality / SonarCloud` failed with HTTP 403 from SonarCloud (`Failed to query JRE
    metadata`) in all 4 Sonar repos at 11:15; the same token passed in project-planning at 07:38 on another
    branch, and the rerun at 11:27 passed (`ANALYSIS SUCCESSFUL`): transient, SonarCloud side.

### cplace-office-reports-fe (Phase 5)

- **PR:** https://github.com/collaborationFactory/cplace-office-reports-fe/pull/16 (draft, opened 2026-12-14 while github-actions#194
  is in review; merges after #194 and the pilot, one repo at a time). Two commits: the release swap, then the
  other callers. `verify-fe-repo.sh` OK and the workflows prettier-clean before the push.
- **PR CI:** run 49273163549, `success` (2026-12-14). Install: cache hit (token install not exercised: the licenses test PR forces a miss). 0 deprecation strings, 0 E401/E403/E404.

### cplace-workflow-fe (Phase 5)

- **PR:** https://github.com/collaborationFactory/cplace-workflow-fe/pull/67 (draft, opened 2026-12-14 while github-actions#194
  is in review; merges after #194 and the pilot, one repo at a time). Two commits: the release swap, then the
  other callers. `verify-fe-repo.sh` OK and the workflows prettier-clean before the push.
- **PR CI:** run 49273180599, `success` (2026-12-14). Install: cache hit (token install not exercised: the licenses test PR forces a miss). 0 deprecation strings, 0 E401/E403/E404.

### cplace-loomeo-fe (Phase 5)

- **PR:** https://github.com/collaborationFactory/cplace-loomeo-fe/pull/78 (draft, opened 2026-12-14 while github-actions#194
  is in review; merges after #194 and the pilot, one repo at a time). Two commits: the release swap, then the
  other callers. `verify-fe-repo.sh` OK and the workflows prettier-clean before the push.
- **PR CI:** run 49273197545, `success` (2026-12-14); 12 jobs, no e2e. Install: cache miss, 2842 packages via `JFROG_TOKEN`. 0 deprecation strings, 0 E401/E403/E404.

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
- **Clone state now:** `main` = cplace-fe `main` + setup commits + #8 + the manual-only follow-up. Leftovers: branch
  `backup/clone-main-2026-12-15`, the migration branch (merged), and the published `0.0.0-SNAPSHOT-mxou4lpz-20261215`
  / `-mxov8dg1-20261215` snapshots in the clone's registry.

### cplace-fe (Phases 6 and 7)

### cplace-e2e (Phase 8)

## Final check (Phase 9)
