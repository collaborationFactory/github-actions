---
date: 2026-12-10T12:58:00+01:00
git_commit: fbc46f29399ef9a1f3994bb35815406e01c6fba7
branch: master
topic: "Roll out the WP-1963 FE workflow authentication changes to the 15 FE repos (PFM-ISSUE-33678)"
tags: [research, codebase, github-actions, fe-workflows, rollout, jfrog, github-token, fe-release-flow, secrets, workflow-unification, rulesets, status-checks]
status: complete
last_updated: 2026-12-10
last_updated_note: "Added follow-up research for folding PFM-ISSUE-34960 (unify FE workflow names/content) into the rollout, done as PRs on the current default branches"
---

# Research: Roll out the WP-1963 FE workflow authentication changes to the 15 FE repos

**Date**: 2026-12-10T12:58:00+01:00
**Git Commit**: fbc46f29399ef9a1f3994bb35815406e01c6fba7
**Branch**: master

## Research Question

Roll out the changes in the FE workflows to the 15 product FE repos, as described in PFM-ISSUE-33678, taking into account
every change made in epic WP-1963 (Modernize FE 2.0 Frontend Workflow Authentication).

## PFM Ticket Context

- **Ticket**: [PFM-ISSUE-33678](https://base.cplace.io/pages/i4eloqr0gdjnm59uwra9vbrte/PFM-ISSUE-33678-Roll-out-new-authentication-setup-across-FE-2.0-frontend-repositories)
- **Title**: Roll out new authentication setup across FE 2.0 frontend repositories
- **Type**: PFM-ISSUE (Type field: 30.groundwork). Priority 20.high. Status 50.working.
- **Target Release**: not set
- **Assignee**: Vladimir Arsov (requested by Christian Kaltenbach). Squad 01 - Build & Connect, Team Stratum.
- **Parent epic**: [WP-1963 Modernize FE 2.0 Frontend Workflow Authentication](https://base.cplace.io/pages/bzqjct9gt505sq7dm2hgu11m0/WP-1963-Modernize-FE-2.0-Frontend-Workflow-Authentication) (initiative PI-150)
- **Suggested Branch**: `improvement/PFM-ISSUE-33678-Roll-out-new-authentication-setup-across-FE`
- **Description**:
  - *User Story*: As the Build & Connect POD, I want all FE 2.0 frontend repositories migrated to the new
    authentication setup with legacy credentials removed, so that the modernization is realized across the full estate
    and security/maintainability benefits are not left half-applied.
  - *Description*: Inventory the technical users currently in use across FE 2.0 frontend repositories (JFrog read,
    JFrog publish, shared GitHub user, any others discovered), then migrate each repository to the new authentication
    setup delivered by the other issues of this epic.
  - *Tasks*:
    1. Collect all existing technical users in use across FE 2.0 frontend repositories.
    2. For each repository, plan and execute the migration to the new authentication setup.
    3. Remove legacy credentials and secrets once migration is verified.
  - *Acceptance Criteria*:
    1. A complete inventory of the technical users currently in use across FE 2.0 frontend repositories exists.
    2. All in-scope FE 2.0 frontend repositories are migrated to the new authentication setup.
    3. Legacy credentials and secrets are removed from migrated repositories.
- **Epic acceptance criteria** (WP-1963):
  1. JFrog npm read and publish use separate, scope-appropriate credentials.
  2. The shared GitHub user account is no longer used in standardized FE 2.0 frontend workflows.
  3. FE 2.0 repositories are migrated.
  4. Internal and Shared Source Environment documentation reflects the new setup.
- **Epic out of scope**:
  - Workflow restructuring beyond the auth switch.
  - Reusable workflow components.
  - FE source code changes.
  - Backend (Java) workflows.
- **Sibling tickets already merged on master**: 34285 (#182), 34283 (#183), 34282 (#189), 34293 (#191), 33676 (#192),
  34294 (#193).
- **Sibling tickets that overlap with this rollout**:
  - 34287: pilot on cplace-remote-filesystem-fe.
  - 34286: retire the shared GitHub user and its secrets.
  - 26147: clean up repository secrets.
  - 34284: release immutability.
  - 34295: `always-auth`.
  - 34296: JFrog anonymous user.
  - 35504: least-privilege template permissions.
  - 34960: unify FE workflows.

## Summary

- **Nothing is rolled out yet.**
  - All 15 repos are still on the old caller shape, on both the default branch and `release/26.4`. That is 14
    `type=frontend-product` `-fe` repos plus `cplace-e2e`, which has `type=qa-product`.
  - No repo calls `fe-release-flow.yml`, passes `JFROG_TOKEN`, or uses `secrets: inherit` for FE workflows.
  - Nothing is broken today either. github-actions@master keeps every old secret declared as optional and deprecated,
    so the old callers keep working.
  - That also means pilot 34287 has not been executed in production.
- **The rollout is a caller-side change on the default branch of each repo only.** Five kinds of edits:
  - **JFrog caller edits (34293/34294):**
    - `DOT_NPMRC` becomes `JFROG_TOKEN` in the install-deps, licenses and sonar callers.
    - `JFROG_BASE64_TOKEN` becomes `JFROG_TOKEN` in the snapshot, pr-snapshot, pr-close and cleanup callers, and the
      `DOT_NPMRC` line is dropped there.
  - **Release flow consolidation (34283/34282):**
    - In one commit per repo, replace the two old callers (release caller → `fe-tag.yml`, and tag-push caller →
      `fe-release.yml`) with the single `fe-release.yml` caller from the template.
    - The new caller uses `fe-release-flow.yml@master`, `secrets: inherit`, `contents: write` and the release
      concurrency block.
    - The `guard` job fails while any old caller remains.
  - **Shared-user removal (33676):** drop `GIT_USER`/`GIT_USER_EMAIL` from the check-upmerge callers in cplace-fe,
    paw-fe, office-reports-fe and workflow-fe.
  - **Template hygiene from 34283:** add the `fe-pr` concurrency block, and remove any `fe-main` concurrency block.
  - **Repo-specific direct `DOT_NPMRC` consumers:** these are out of scope of the shared-workflow tickets and block
    deleting `DOT_NPMRC`.
    - cplace-fe: about 13 workflows.
    - project-planning-fe: `bryntum-update.yml`.
    - cplace-e2e: 2 workflows.
- **Release branches must not be touched.**
  - Every `release/26.4` and older caller pins `@release/26.4` or older. None of the epic commits are on any
    github-actions release branch, so those reusables don't know `JFROG_TOKEN` or `fe-release-flow.yml`.
  - The new shape reaches release lines only at the next branch-off (27.1). That branch-off copies the default-branch
    callers and rewrites `@master` to `@release/27.1`.
- **AC3 "remove legacy credentials" conflicts with the design decisions of the sibling tickets.**
  - `DOT_NPMRC`, `JFROG_BASE64_TOKEN`, `GIT_USER_TOKEN`, `GIT_USER` and `GIT_USER_EMAIL` are still needed by release
    lines 23.x-26.4.
  - The 34293, 34294 and 33676 specs defer secret deletion, and removal of the reusable fallbacks, to a "separate cleanup
    ticket" that waits for those lines to leave support.
  - So within 33678, the repo secrets can only be removed where no live branch uses them. This must be settled in the
    design (see Open Questions).
- **Prerequisites are almost all in place.**
  - `JFROG_TOKEN` was set on 2026-11-24 in all 14 `-fe` repos. **cplace-e2e has no `JFROG_TOKEN` and no `JFROG_*`
    secrets at all.**
  - The pre-merge token read check for the 14 repos (34294 live-test-plan §5) has no recorded verdicts in the spec.
    Flagged identities: office-reports-fe, workflow-fe, resource-management-fe, project-planning-fe (Bryntum).

## Detailed Findings

### 1. The 15 repos in scope

- The list is defined in `specs/2026-11-26_PFM-ISSUE-33676_replace-shared-github-user/plan.md:84-87`: the 14 repos with
  `type=frontend-product`, plus `cplace-e2e`.
- Excluded from the rollout (`specs/2026-10-12_PFM-ISSUE-34283_consolidate-fe-release-workflow/design.md:103`):
  cplace-bayer-prompt-fe, frontend-applications, frontend-consumer, frontend-documentation-test.

| Repo | Default | Release branches | Workflow naming | Special |
|---|---|---|---|---|
| cplace-fe | `main` | 5.17 … 26.4, plus `*-beta` (25.2-26.2) and `release/test` | non-standard (`push_main.yaml`, `push_to_release.yaml`, `on_tag_pushed.yaml`, `pull_request*.yaml`, `cron_*.yaml`) | Many direct `DOT_NPMRC` consumers. `-beta` trigger exclusions. Devkit/heal already on Apps on `main`. 26 open workflow PRs. |
| cplace-2lforge-toolbar-fe | master | 25.1-26.4 | standard `fe-*` | `write-all`. Stale PR #10. |
| cplace-2lforge-trees-fe | master | 25.1-26.4 | standard (byte-identical to toolbar) | — |
| cplace-citizen-ai-fe | master | 24.2-26.4 | standard | Extra `pull_request_assigner.yml` (kentaro-m) |
| cplace-dataciders-portfolio-management-fe | `main` | 25.1-26.4 | standard | Release caller has no e2e, so it needs `RUN_E2E: false`. Licenses uses `cplace-foss-list.json`. |
| cplace-loomeo-fe | `main` | 22.4-26.4 | non-standard (`main`, `pr`, `pr-snapshot`, `pr-close`, `release`, `tag_pushed`) | No e2e (`RUN_E2E: false`). No licenses or cleanup callers. Empty root `.npmrc`. |
| cplace-lowcode-widget-builder-fe | master | 25.4-26.4 | standard + `sonar-scan` + more | Already has scoped permissions. Custom `SONAR_PROPERTIES`. Upmerge via cplace-gh-workflows. |
| cplace-office-reports-fe | master | 24.4-26.4 | non-standard (`cron_*`, `pr_*`, `push_main`, `push_release`, `tag_pushed`) | check-upmerge passes `GIT_USER*`. `write-all`. |
| cplace-paw-fe | master | 23.1-26.4 | standard + `cron_check_upmerge.yaml`, `cron_cleanup_snapshots.yaml`, `sonar-scan` | Scoped permissions. check-upmerge passes `GIT_USER*`. 7 open workflow PRs (#173, #159, #197 …). |
| cplace-project-planning-fe | master | 24.4-26.4 | standard + `sonar-scan` + `bryntum-update.yml` | `bryntum-update.yml` uses `bduff9/use-npmrc@v1.1` with `DOT_NPMRC`. Unused `DOT_NPMRC_TEST`. No cleanup caller. |
| cplace-remote-filesystem-fe | master | 25.4-26.4 | standard + `sonar-scan` | Pilot repo (34287). Stale PR #77 touches the release callers. |
| cplace-resource-management-fe | master | 23.3-26.4 | standard + `sonar-scan` | No cleanup or check-upmerge. PRs #288, #274, #254. |
| cplace-time-bounded-values-fe | master | 24.2-26.4 | standard | No sonar, no check-upmerge |
| cplace-workflow-fe | master | 24.2-26.4 | non-standard (like office-reports) | check-upmerge passes `GIT_USER*`. `write-all`. |
| cplace-e2e | master | 22.2-26.4, plus `release/master` | own workflows | Calls no github-actions FE workflow. `bduff9/use-npmrc@v1.2` + `DOT_NPMRC` in `code-formatter.yml` and `continuous-integration.yml`. **No `JFROG_TOKEN`.** |

Source: live read-only `gh` audit on 2026-12-10. The raw dumps are in the session scratchpad, which is not committed.

### 2. Current caller state (all repos, default branch)

The current shape is identical in all 14 `-fe` repos (also documented in
`specs/2026-11-23_PFM-ISSUE-34293_jfrog-authtoken-separate-secrets/research.md:171-187`):

| Caller | Calls | Secrets passed today |
|---|---|---|
| main/push_main | fe-install-deps, fe-e2e, fe-build, fe-snapshot | `DOT_NPMRC`, then `JFROG_BASE64_TOKEN` + `JFROG_URL` + `JFROG_USER` |
| pr/pull_request | fe-install-deps, fe-build, fe-code-quality, fe-e2e | `DOT_NPMRC` (+ `SONAR_CLOUD_TOKEN`, `PERCY_TOKEN`) |
| pr-snapshot, pr-close, cleanup-snapshots | the matching reusables | 3× JFrog + `DOT_NPMRC` |
| licenses | fe-licenses | `DOT_NPMRC` |
| sonar-scan | fe-sonar | `SONAR_CLOUD_TOKEN` + `DOT_NPMRC` |
| release (push `release/*`) | install-deps, e2e, build, **fe-tag.yml** | `DOT_NPMRC`, 3× JFrog, **`GIT_USER_TOKEN`, `GIT_USER`, `GIT_USER_EMAIL`** |
| tag-pushed (tags `*/*`) | **fe-release.yml** | 3× JFrog + `DOT_NPMRC` |
| check-upmerge (4 repos) | fe-check-upmerge | `SLACK_TOKEN_UPMERGE` + `GIT_USER` + `GIT_USER_EMAIL` |

- On `release/26.4`, every reference is `@release/26.4`. The snapshot caller also passes `GIT_USER_TOKEN` in every repo
  except resource-management-fe.
- **Repo secrets present** in all 14 `-fe` repos: `DOT_NPMRC`, `GIT_USER`, `GIT_USER_EMAIL`, `GIT_USER_TOKEN`,
  `JFROG_BASE64_TOKEN`, `JFROG_TOKEN` (set 2026-11-24), `JFROG_URL`, `JFROG_USER`.
- **cplace-e2e secrets:** `DOT_NPMRC` and `PAT_TOKEN` (not referenced by its own workflows), plus test credentials.
- **No repo has a root `.npmrc` with auth, registry or `always-auth`.** All install auth comes from `DOT_NPMRC`.
- **Org App secrets** `SVA_ACTIONS_UPMERGE_ID`/`_KEY`:
  - Visible to cplace-fe, citizen-ai-fe, lowcode-widget-builder-fe and all batch-2 FE repos.
  - Not visible to 2lforge-toolbar-fe, 2lforge-trees-fe, dataciders-portfolio-management-fe or loomeo-fe.
  - This matters only for App-based flows. Only cplace-fe's heal uses the App.

### 3. Target caller contract on github-actions@master

Reusable workflow declarations (`.github/workflows/`):

- `fe-install-deps.yml:5-14`, `fe-licenses.yml:5-17` and `fe-sonar.yml:6-31`:
  - `JFROG_TOKEN` (optional, new) and `DOT_NPMRC` (optional, deprecated).
  - `use-npmrc` prefers the token. With `DOT_NPMRC` only, it shows a `::warning::`. With neither, it fails with
    `::error::` (`.github/actions/use-npmrc/`, `write-npmrc.sh:33-48`).
- `fe-snapshot.yml:5-21`:
  - `JFROG_TOKEN` (optional), `JFROG_BASE64_TOKEN` (optional, deprecated, `:16`), `JFROG_URL` and `JFROG_USER`
    (required).
  - **`GIT_USER_TOKEN` is no longer declared** (34285, faa4771). It was optional before. Default-branch callers don't pass
    it, but the `release/26.4` callers pass it to `@release/26.4`, which still declares it.
- `fe-pr-snapshot.yml`, `fe-pr-close.yml` and `fe-cleanup-snapshots.yml`: `JFROG_TOKEN`/`JFROG_BASE64_TOKEN`/`DOT_NPMRC`
  optional, URL and USER required.
- `fe-check-upmerge.yml:5-13`: `SLACK_TOKEN_UPMERGE` required. `GIT_USER`/`GIT_USER_EMAIL` optional and unused. The bot
  identity is set inside the workflow (`:27-30`).
- `fe-release-flow.yml:5-35`:
  - Inputs `FORCE` and `RUN_E2E`.
  - Secrets `JFROG_TOKEN`, `JFROG_BASE64_TOKEN` (`:19`) and `DOT_NPMRC` (`:26`) optional. `JFROG_URL` and `JFROG_USER`
    required. `GIT_USER`/`GIT_USER_EMAIL` optional and unused. `PERCY_TOKEN` optional.
  - Tag and GitHub release use `github.token` with job-level `contents: write`.
  - `guard` (`:47-72`) fails when any workflow in the branch still references `(fe-release|fe-tag).yml@`, or when the
    dispatch ref is neither the default branch nor `release/*`.
- `fe-release.yml` and `fe-tag.yml` (deprecated): kept for unmigrated callers. `fe-tag.yml` still **requires**
  `GIT_USER_TOKEN`, `GIT_USER` and `GIT_USER_EMAIL` (`fe-tag.yml:22`).

Templates in `.github/workflow-templates/fe/` define the target state:

- They reference `@master` and pass `JFROG_TOKEN` (+ `JFROG_URL`/`JFROG_USER` for publish).
- `fe-release.yml` template:
  - Triggers: `push: release/*` and `workflow_dispatch` (`force`).
  - `permissions: contents: write` (`:18-19`).
  - Concurrency `fe-release-${{ github.ref }}`, never cancelled (`:22-24`).
  - One job calling `fe-release-flow.yml@master` with `secrets: inherit`.
- There is no sonar template, and the `fe-tag-pushed` template was deleted.
- **Template defect that predates the epic:** `.github/workflow-templates/fe/fe-pr.yml:40-42` passes `GHA_REF`/`GHA_BASE`
  to `fe-code-quality.yml`, which declares neither input (`.github/workflows/fe-code-quality.yml:4-27`). Do not copy those
  lines.
- README documents the migration: FE Release Flow (`README.md:18-67`), required secrets (`:83-96`), JFrog/npm secrets
  with the per-caller recipe and the `@release/26.4` exception (`:98-126`), tag rulesets (`:128-133`).

### 4. Per-commit caller impact (what the rollout must apply)

| Commit | Caller change | Breaking if not applied? |
|---|---|---|
| faa4771 (34285) | Never pass `GIT_USER_TOKEN` to `fe-snapshot@master` | Yes, for such callers. None on default branches. |
| c2e7397 (34283) | Replace the release + tag-push callers with the single `fe-release.yml` caller (`fe-release-flow`, `inherit`, `contents: write`, concurrency) in one commit. Add `fe-pr` concurrency. | No. The old flow still works with a deprecation warning. |
| 3e8a45b (34282) | The release caller must grant `contents: write`. No explicit `GIT_USER_TOKEN`. | Only for explicit-secret callers of `fe-release-flow` |
| 87b8f01 (34293) | `JFROG_BASE64_TOKEN:` becomes `JFROG_TOKEN:`. `JFROG_USER` must own the token. `JFROG_URL` ends with `/`. | No (warning) |
| 82d5e28 (33676) | Drop `GIT_USER`/`GIT_USER_EMAIL` from the check-upmerge callers | No (cleanup) |
| fbc46f2 (34294) | `DOT_NPMRC:` becomes `JFROG_TOKEN:` in install-deps/licenses/sonar. Delete `DOT_NPMRC:` elsewhere. | No. **But** `inherit` callers switch to token installs automatically. |

- The undeclared-secret failure only applies to explicit `secrets:` blocks.
- Rollback hazard (`specs/2026-12-01_PFM-ISSUE-34294_jfrog-npmrc-secret-cutover/plan.md:634-639`): a repo that switched
  to `JFROG_TOKEN` must also revert its caller if github-actions master is reverted.

### 5. Repo-specific direct consumers of legacy credentials

These need a per-repo replacement that the shared workflows do not provide.

- **cplace-fe (`main`):**
  - `pull_request.yaml` inline job: `bduff9/use-npmrc@dbe8c51` with `DOT_NPMRC`.
  - `pull_request_visual_regression*.yaml` ×4 and `xray-scan.yml`: bduff9 with `DOT_NPMRC`. xray also uses org
    `ENV_CPLACE_ARTIFACTORY_*` with `jfrog/setup-jfrog-cli`.
  - `pull_request_windows.yaml`: `bduff9/use-npmrc@v1.2`, unpinned, used twice. It installs without a lockfile and
    relies on the `registry=` line.
  - `devkit-test-template.yaml` and its 6 `pull_request_devkit_*` callers: `DOT_NPMRC` written to `~/.npmrc`, then
    `npm install` of paw-fe without a lockfile.
  - `deploy_storybook.yaml`: `use-npmrc@master` with `dot-npmrc` plus env `DOT_NPMRC_CONTENT`, which
    `tools/storybook/services/NpmService.ts:42` uses for `npm ci` on older release branches. It cannot migrate while
    release branches need `DOT_NPMRC`
    (`specs/2026-11-16_PFM-ISSUE-34301_third-party-npm-registries-jfrog/design.md:272-273`).
  - `heal-visual-baselines.yml:116`: `npm ci` without an npmrc step, so it is probably broken on a cache miss
    (separate finding, 34301 design `:282`).
  - On `release/26.4`, devkit, heal and storybook still use the `GIT_USER_TOKEN` PAT and the `squad-fe` identity.
    33676/34281 decided to leave release lines unchanged.
  - Repo secrets not referenced by any workflow: `GH_ACTION_BOT`, `CPLACE_TOKEN`, `GRADLE_PROPERTIES`.
  - `push_to_release.yaml` and `on_tag_pushed.yaml` exclude `!release/*-beta`. The new template only has `release/*`,
    so decide whether to keep the exclusion.
- **cplace-project-planning-fe:**
  - `bryntum-update.yml` (cron, 1st and 15th of the month) runs `bduff9/use-npmrc@v1.1` + `DOT_NPMRC`, then
    `npm view`/`npm install @bryntum/gantt`.
  - Per 34301 Option B, Bryntum resolves through the JFrog remote via `cplace-npm` as `svcusr_cf_projplanning-fe`
    (`bryntum-readers`). The token-generated `~/.npmrc` therefore covers it.
  - `DOT_NPMRC_TEST` is unused. It was created for the 34301 test branches and is not scheduled for deletion.
- **cplace-e2e:**
  - `code-formatter.yml` and `continuous-integration.yml` use `bduff9/use-npmrc@v1.2` + `DOT_NPMRC`, then `npm ci`.
  - It needs a JFrog read identity and token. Its `.npmrc` uses an `_authToken` reference token and has no `JFROG_USER`
    (`C:/cplace-dev/secrets fe repos/secrets-comparison.md:41`, a local file that is not committed).
  - The replacement must keep a default `registry=…/cplace-npm/` **without** `replace-registry-host=never`, because
    `release/26.1` has 328 npmjs `resolved` entries
    (`specs/2026-11-16_PFM-ISSUE-34301_third-party-npm-registries-jfrog/research.md:297-299`).
  - Its upmerge (`cplace-gh-workflows@release/2.0`, `inherit`) already uses the GitHub App.

### 6. Technical-user inventory (AC1 input)

Sources:
- `C:/cplace-dev/secrets fe repos/secrets-comparison.md` (local, not committed).
- `specs/2026-12-01_PFM-ISSUE-34294_jfrog-npmrc-secret-cutover/live-test-plan.md:308-323`.
- The live audit.

| Identity | Kind | Used by |
|---|---|---|
| `svcusr_2lforge-all-repo-fe@cplace.com` | JFrog | 2lforge-toolbar-fe, 2lforge-trees-fe |
| `svcusr_cf_cplace_docu@cplace.com` | JFrog | citizen-ai-fe. Was also the old `.npmrc` user of office-reports-fe and workflow-fe. |
| `svcusr_rpt_loomeo_jfrog@cplace.com` | JFrog | dataciders-portfolio-management-fe, loomeo-fe |
| `squad_fe@collaboration-factory.de` | JFrog (shared generic) | cplace-fe, paw-fe, time-bounded-values-fe, resource-management-fe. Was the old `.npmrc` user of project-planning-fe. |
| `svcusr_cplace-lowcode-widget-buld-fe@cplace.com` | JFrog | lowcode-widget-builder-fe |
| `svcusr_cf_lowcode_jfrog@cplace.com` | JFrog | office-reports-fe, workflow-fe (`JFROG_USER` vs `.npmrc` user mismatch) |
| `svcusr_cf_projplanning-fe@cplace.com` | JFrog (`bryntum-readers`) | project-planning-fe |
| `svcusr_cplace-remotfilesys-fe@cplace.com` | JFrog | remote-filesystem-fe |
| reference `_authToken` (owner unknown) | JFrog | cplace-e2e `DOT_NPMRC`; resource-management-fe old `DOT_NPMRC` |
| `ENV_CPLACE_ARTIFACTORY_ACTOR`/`_TOKEN` | JFrog (org secret) | cplace-fe xray; cplace-gh-workflows upmerge |
| `GIT_USER`/`GIT_USER_TOKEN` per repo (e.g. `squad-fe`, `svcusr-cf-product-lowcode-fe`; resource-management uses a full email) | GitHub shared user / PAT | `fe-tag.yml` callers (14 repos), check-upmerge (4), cplace-fe release lines |
| `PAT_TOKEN` | GitHub PAT | cplace-e2e (unreferenced) |
| `sva-actions-upmerge` App (Integration 3487076) | GitHub App | cplace-fe heal; cplace-gh-workflows upmerge |
| `sva-actions-read-product-fe` / `-write-product-fe` Apps | GitHub App | cplace-fe devkit (34281) |
| `github-actions[bot]` (id 41898282) | GITHUB_TOKEN | fe-release-flow, fe-check-upmerge, bryntum-update, storybook (main) |

### 7. Release branches and branch-off

- None of the six epic commits is on any github-actions `release/*` branch. `release/26.4` reusables require
  `DOT_NPMRC`, `JFROG_BASE64_TOKEN` and `GIT_USER*`, and know no `JFROG_TOKEN` or `fe-release-flow.yml`.
- Consumer `release/*` callers pin `@release/X.Y`. **Do not edit them.** A `JFROG_TOKEN` pass would be undeclared, and a
  `fe-release-flow@release/26.4` reference would not resolve.
- Branch-off copies the default-branch callers into `release/X.Y` and rewrites `@master` to `@release/X.Y`.
  - github-actions itself does this through `[branch-off]` commits 0ef41b0/ba7c252.
  - So once the default branches are migrated, release/27.1 is born with the new flow.
  - The github-actions `release/27.1` branch must exist and carry the new contract
    (`specs/2026-10-12_PFM-ISSUE-34283_consolidate-fe-release-workflow/design.md:298`).
- Upmerge gotcha (`specs/2026-11-26_PFM-ISSUE-33676_replace-shared-github-user/live-test-log.md:37-51`):
  - The default branch gets a new `fe-release.yml` caller while release lines keep their old `fe-release.yml`
    (template-named repos), so upmerges will produce add/add or content conflicts on the caller files.
  - Resolve them by keeping the default-branch version.
- The default-branch release caller is inert for `push: release/*`. It is live only for `workflow_dispatch`, and serves
  as the seed for branch-off.

### 8. Secret deletion constraints (AC3)

| Secret | Deletable when | Source |
|---|---|---|
| `GIT_USER`, `GIT_USER_EMAIL` | No branch calls `fe-tag.yml` or passes them explicitly to an `@release/X.Y` reusable that requires them. Release lines ≤26.4 still do. | 33676 research `:246-250`, design `:131-135` |
| `GIT_USER_TOKEN` | No branch calls `fe-tag.yml`/`fe-release.yml` (deprecated) or `fe-snapshot@release/26.4` with it. cplace-fe release lines use it for devkit/heal. | 34282 design `:52`, 33676 plan `:638-641` |
| `JFROG_BASE64_TOKEN` | Last release line referencing it is out of support | 34293 design `:72`, `:175` |
| `DOT_NPMRC` | Release lines ≤26.4 out of support **and** cplace-fe, project-planning-fe and cplace-e2e direct consumers migrated | 34294 design `:79-80`, plan `:618-625` |
| `DOT_NPMRC_TEST` (project-planning-fe) | Now. The 34301 test branches are throwaway. | 34301 plan `:306-313` |

- The reusable fallbacks also go away only in that cleanup ticket (the 34294 "PR 2", moved by user decision on
  2026-12-03, `plan.md:21-24`):
  - The `DOT_NPMRC`/`JFROG_BASE64_TOKEN`/`GIT_USER*` declarations.
  - The `dot-npmrc` input.
  - Making `JFROG_TOKEN` required.
  - Deleting `fe-tag.yml` and the deprecated `fe-release.yml`.

### 9. Rollout mechanics precedent

- **Order:** merge the master change, then pilot `cplace-remote-filesystem-fe` (34287), then reference repo two
  `cplace-project-planning-fe`, then the remaining 12
  (`specs/2026-11-23_PFM-ISSUE-34293_jfrog-authtoken-separate-secrets/plan.md:551-557`,
  `specs/2026-12-01_PFM-ISSUE-34294_jfrog-npmrc-secret-cutover/design.md:81-87`).
- **Per-repo verification** (34294 plan `:602-605`):
  - A green run on every caller type.
  - No `::warning::`/`::notice::` from `use-npmrc`.
  - A snapshot publish from the default branch.
  - Watch the first scheduled `fe-cleanup-snapshots`. It will delete a backlog of snapshots older than 4 months that
    piled up while defect D2 blocked it (2008 candidates and 23 min on the clone).
- **Release-flow verification:** use `workflow_dispatch` with `force` on the default branch. That publishes the
  `default`-line snapshot of all projects (34283 live tests).
  - Forced runs build everything. The 120-minute `fe-e2e` timeout risk is unmeasured.
- **No tooling exists for cross-repo PRs.** The node24 precedent needed no consumer edits
  (`specs/2026-06-05_node24-workflow-migration/design.md:17`). A per-repo PR script or a checklist would be new work.
- **Rule from node24 (`validation-log.md:33-43`):** never push test commits to a shared `release/*` tip.

## Code References

- `.github/workflow-templates/fe/fe-release.yml:18-24` - target release caller (permissions, concurrency)
- `.github/workflow-templates/fe/fe-main.yml:22-56` - target main caller (`JFROG_TOKEN`, snapshot secrets)
- `.github/workflow-templates/fe/fe-pr.yml:14-16` - PR concurrency block; `:40-42` stale `GHA_REF`/`GHA_BASE` to code-quality
- `.github/workflows/fe-release-flow.yml:5-35` - inputs and secrets; `:47-72` guard; `:81-83` nested install-deps secrets
- `.github/workflows/fe-snapshot.yml:5-21` - no `GIT_USER_TOKEN`; `JFROG_BASE64_TOKEN` optional at `:16`
- `.github/workflows/fe-tag.yml:5-27` - deprecated, still requires `GIT_USER*`
- `.github/workflows/fe-check-upmerge.yml:5-13,27-30` - optional unused `GIT_USER*`, bot identity
- `.github/workflows/fe-code-quality.yml:4-27` - inputs (no `GHA_REF`/`GHA_BASE`)
- `.github/actions/use-npmrc/action.yml:3-11`, `write-npmrc.sh:33-48` - token/fallback precedence
- `tools/scripts/artifacts/jfrog-credentials.ts:34-52` - publish credential precedence
- `README.md:18-67, 83-133` - consumer migration documentation

## Architecture Insights

- **Dual-support window.** Every epic change was made backward compatible on master: deprecated secrets became optional,
  and the old reusables were kept with warnings. Consumers can therefore migrate repo by repo, and the strict contract
  comes only in a final cleanup step.
- **Release lines are frozen by ref pinning.** Release lines pick up the new shape only at branch-off, which makes the
  default branch the only rollout target. Repo-secret deletion is gated on the support lifetime of 26.4 and older lines.
- **`secrets: inherit` only for the release flow.** Every other caller keeps explicit secrets, so dropping a declaration
  in a reusable later breaks any caller that still passes it.
- **One identity per repo.** `JFROG_TOKEN` serves both read and publish, owned by the repo's `svcusr_*`. The epic's AC1
  (separate read/publish credentials) was consciously dropped in 34294 (`design.md:47-52`). The ticket requester has to
  revise it.

## Historical Context (from specs/)

- `specs/2026-10-12_PFM-ISSUE-34283_consolidate-fe-release-workflow/` - release flow consolidation. It defers the consumer
  migration to pilot 34287 and the rollout (`design.md:97-104`) and has the live-test harness
  (`clone-cplace-fe-live-tests.md`).
- `specs/2026-10-26_PFM-ISSUE-34282_github-token-scoped-permissions/` - `GITHUB_TOKEN` tag/release. Tag ruleset (Q10) is
  unowned. 35504 owns least-privilege template permissions.
- `specs/2026-11-26_PFM-ISSUE-33676_replace-shared-github-user/` - bot identity. Its AC1 usage map (`research.md:220-287`)
  and the cleanup list U13-U17 (`research.md:246-250`) are direct inputs to this ticket.
- `specs/2026-11-23_PFM-ISSUE-34293_jfrog-authtoken-separate-secrets/` - `JFROG_TOKEN` for publish. Caller mapping
  `research.md:171-209`, migration notes `plan.md:545-561`.
- `specs/2026-12-01_PFM-ISSUE-34294_jfrog-npmrc-secret-cutover/` - `DOT_NPMRC` to a generated `~/.npmrc`. Token-check
  table `live-test-plan.md:295-328`, After the Last Push `plan.md:596-626`.
- `specs/2026-11-16_PFM-ISSUE-34301_third-party-npm-registries-jfrog/` - Bryntum via JFrog (Option B, project-planning-fe
  PRs #476-#480), direct-consumer list `design.md:262-285`.
- `specs/2026-06-05_node24-workflow-migration/` - cross-repo validation precedent (test-branch ref rewrite, validation
  log).

## Related Research

- `specs/2026-11-26_PFM-ISSUE-33676_replace-shared-github-user/research.md`
- `specs/2026-11-23_PFM-ISSUE-34293_jfrog-authtoken-separate-secrets/research.md`
- `specs/2026-12-01_PFM-ISSUE-34294_jfrog-npmrc-secret-cutover/research.md`

## Open Questions

1. **AC3 vs release lines.** Legacy repo secrets are still required by release lines 23.x-26.4. Does 33678:
   - remove only the secrets nothing uses anymore (`DOT_NPMRC_TEST`, cplace-e2e `PAT_TOKEN`, cplace-fe `GH_ACTION_BOT`
     etc.), or
   - also absorb the "separate cleanup ticket" (fallback removal and secret deletion after 26.4 goes out of support)?

   Related: how do 34286 and 26147 split this work?
2. **Pilot 34287.** Run it first as its own ticket on cplace-remote-filesystem-fe, or fold it into 33678 as repo #1?
3. **Scope of direct consumers.**
   - Are cplace-fe's ~13 direct `DOT_NPMRC` workflows (devkit, visual regression, windows, xray, storybook) in 33678, or
     a cplace-fe-owned follow-up?
   - Same question for `bryntum-update.yml` in project-planning-fe.
   - Same question for cplace-e2e.
4. **cplace-e2e identity.** Which JFrog identity and token does cplace-e2e get? It has no `JFROG_TOKEN` today, and only
   reads (no publish). Who mints it?
5. **Token read check.** Were the 34294 §5 verdicts recorded for all 14 repos? Especially office-reports-fe, workflow-fe,
   resource-management-fe and project-planning-fe (Bryntum). If not, this check gates the JFrog caller switch.
6. **Branch-off timing.** When is the 27.1 branch-off? The default-branch callers should be migrated before it, so that
   27.1 is born on the new shape. Does github-actions `release/27.1` get cut at the same time?
7. **Template hygiene in the same PR?**
   - Least-privilege `permissions:` (most repos still have `write-all`) belongs to 35504.
   - Normalizing non-standard file names (office-reports-fe, workflow-fe, loomeo-fe, cplace-fe) belongs to 34960.
   - Is the rollout limited strictly to auth-related lines plus the release-flow swap?
   - *Update:* the user decided to fold 34960 into the rollout. See the follow-up section below.
8. **cplace-fe `-beta` exclusion.** Keep `!release/*-beta` in the new `fe-release.yml` caller?
9. **Conflicting open PRs.**
   - cplace-fe #2863 (SHA pinning).
   - paw-fe #173/#159.
   - remote-filesystem-fe stale #77 (touches the release callers).
   - resource-management-fe #254.
   - cplace-e2e #1750.

   Coordinate with the owners, or rebase afterwards?
10. **Tag rulesets.** None exist today. If any repo gets a `version/*` ruleset before the rollout, GitHub Actions must be
    a bypass actor (`README.md:128-133`).
11. **Epic AC1 wording.** "Separate read/publish credentials" was dropped in 34294. It must be revised on WP-1963/33675
    with the requester.
12. **Documentation (epic AC4 / 33677).** Shared Source Environment documentation is not covered by the README alone.

## Follow-up Research 2026-12-10T14:30+01:00: folding in PFM-ISSUE-34960 (unify FE workflows)

### Clarifications from the user

- **One PR per repo, against the current default branch.** That is `master`, or `main` for cplace-fe,
  cplace-loomeo-fe and cplace-dataciders-portfolio-management-fe. Release branches are not edited. This confirms
  findings §7.
- **PFM-ISSUE-34960 is folded into the same per-repo PRs.**

### Ticket: PFM-ISSUE-34960

- **Ticket**: [PFM-ISSUE-34960](https://base.cplace.io/pages/df7ifx5abeot616uzm98nqtix/PFM-ISSUE-34960-Unify-GitHub-Actions-workflows-in-frontend-repositories)
- **Title**: Unify GitHub Actions workflows in frontend repositories
- **Fields**:
  - Type 30.groundwork. Priority 40.low. Status 30.workable.
  - No assignee. No target release.
  - Requested by Vladimir Arsov.
  - Parent epic WP-1963.
  - Suggested branch: `improvement/PFM-ISSUE-34960-Unify-GitHub-Actions-workflows-in-frontend`.
- **Problem**:
  - Frontend repos (`frontend-project` and `frontend-product` types) use "three different sets" of workflow names for
    the same steps, and the content may have diverged.
  - So every change has to be applied to every set, fixes drift apart, required checks can't be configured uniformly,
    and developers can't rely on a consistent CI setup.
- **Tasks**:
  1. Inventory the repos and their workflow sets.
  2. Compare the sets and document the differences to keep or drop.
  3. Define canonical file, workflow and job names. Job names are status-check names.
  4. Define canonical content: thin callers of central reusables, with Node, caching, triggers and JFrog publishing
     aligned.
  5. Update the FE skeleton used by `create-repo-flow` in "cplace-cli".
  6. Migrate all FE repos and delete the obsolete files.
  7. Update the required status checks in rulesets.
- **Acceptance criteria**:
  1. Same file, workflow and job names everywhere.
  2. Shared logic lives in one place.
  3. No obsolete-set workflows remain.
  4. Build, test and publish behaviour is functionally equivalent.
  5. Rulesets reference the new check names, and no PR is blocked by a missing check.
  6. New FE repos get the canonical workflows.

### A. The naming sets: there are four

Default branches, audited live on 2026-12-10:

| Role | Set A `fe-*.yml` (toolbar, trees, citizen-ai, dataciders, project-planning, remote-filesystem, resource-management, time-bounded-values, lowcode, paw) | Set B (office-reports, workflow; byte-identical) | Set C (cplace-fe) | Set D (loomeo) |
|---|---|---|---|---|
| main | fe-main.yml | push_main.yml | push_main.yaml | main.yml |
| pr | fe-pr.yml | pr_open.yml | pull_request.yaml | pr.yml |
| pr-snapshot | fe-pr-snapshot.yml | pr_snapshot.yml | pull_request_snapshot.yaml | pr-snapshot.yml |
| pr-close | fe-pr-close.yml | pr_close.yml | pull_request_close.yaml | pr-close.yml |
| licenses | fe-licenses.yml | licenses.yml | pull_request_licenses.yaml | — |
| cleanup-snapshots | fe-cleanup-snapshots.yml (paw: `cron_cleanup_snapshots.yaml`; absent in project-planning, resource-management) | cron_cleanup_snapshots.yml | cron_cleanup_snapshots.yaml | — |
| check-upmerge | paw: `cron_check_upmerge.yaml`; lowcode: `check-upmerges.yml` (cplace-gh-workflows); absent elsewhere | cron_check_upmerge.yml | cron_check_upmerge.yaml | — |
| release (old, → fe-tag) | fe-release.yml | push_release.yml | push_to_release.yaml | release.yml |
| tag-pushed (old, → fe-release) | fe-tag-pushed.yml | tag_pushed.yml | on_tag_pushed.yaml | tag_pushed.yml |
| sonar-scan (no template) | sonar-scan.yml in project-planning, remote-filesystem, resource-management, lowcode, paw | — | sonar-scan.yml | — |

- paw is a hybrid: set A plus C-style `cron_*.yaml`.
- loomeo is a fourth set: different file names, but its workflow `name:`s equal the template's.
- Set B renames the workflows themselves: `Frontend-Main-CI`, `Frontend-Release-CI`, `Check-Upmerge`.
- The content is close to the template in every repo. What differs is permissions, secrets and a few inputs, not the
  structure. The callers are already thin, and Node setup, caching and publishing all sit in the github-actions
  reusables.
- So 34960 task 4.1 ("extract shared logic into reusables") is essentially done for the template roles.
- The exceptions are cplace-fe's inline jobs (`repo-checks`, `a11y-report`) and repo-local workflows (§C).

### B. Content deviations from the templates

Classified as (b) a functional difference to keep or (c) drift to drop.

- **(c) `permissions: write-all`** in toolbar, trees, citizen-ai, dataciders, project-planning, remote-filesystem,
  resource-management, time-bounded-values, office-reports, workflow and loomeo.
  - lowcode, paw and cplace-fe use the 4-key template block.
  - lowcode `fe-main`/`fe-pr` and cplace-fe `push_main`/`pull_request` also add `actions: write` "for
    cancel-workflow-action". No reusable uses that action any more, so this is drift.
  - cplace-fe's workflow-level `contents: read` plus per-job permissions is stricter than the template, which is a
    candidate for 35504.
- **(c) Old secrets:**
  - `DOT_NPMRC` and `JFROG_BASE64_TOKEN` everywhere.
  - `GIT_USER*` in the check-upmerge callers of cplace-fe, paw, office-reports and workflow.
  - Both are covered by the 33678 edits above.
- **PR caller:**
  - **The template's `concurrency: fe-pr-<n>` block is missing in all 14 repos.** Adding it is new behaviour.
  - (b) `SONAR_PROPERTIES` and/or `SONAR_CLOUD_TOKEN` are passed to code-quality in cplace-fe, lowcode, paw,
    project-planning, remote-filesystem and resource-management. **The template passes no Sonar token**, so a verbatim
    copy silently drops Sonar for those 6 repos.
  - (c) The PR and sonar-scan exclusion lists have drifted apart in project-planning and resource-management.
    remote-filesystem `sonar-scan.yml:10` joins three properties with `;` on one line, so they end up swallowed into
    `sonar.exclusions`.
  - (b) loomeo's `pr-checks` needs only `[build, code-quality]` because it has no e2e job.
  - (b) cplace-fe adds `repo-checks` (inline `bduff9/use-npmrc` + `DOT_NPMRC`) and `a11y-report` to the PR, and an
    `a11y-report` job to main. `repo-checks` is part of the `pr-checks` gate.
- **Licenses:**
  - (b) cplace-fe uses `FOSS_DIST: dist/libs/cf-frontend-licenses`.
  - dataciders passes `CUSTOM_LICENSES_JSON: cplace-foss-list.json`. Ask the owner.
  - `custom-licenses/custom-licenses.json` (the template default) exists only in cplace-fe and lowcode. The other repos
    pass a path to a missing file. Check whether `cf-frontend-licenses` tolerates that.
  - loomeo has no licenses workflow.
- **Release:**
  - (b) loomeo has no e2e anywhere, although `apps/loomeo-*-lib-e2e` exist. Use `RUN_E2E: false`, or decide to enable
    e2e.
  - dataciders runs e2e on PR and main but not before release. This is inconsistent: ask the owner whether to set
    `RUN_E2E: false`.
  - (b) cplace-fe excludes `!release/*-beta`. The template lacks that exclusion.
  - (b, decision needed) cplace-fe only tags when `github.event.pusher.name == 'squad-fe'` (`push_to_release.yaml:43`).
    `fe-release-flow` has no equivalent.
    - Pushes to `release/*` by the `sva-actions-upmerge` App (heal) or by cplace-gh-workflows `auto-pr-upmerge` would
      now start a release run.
    - Pushes by `GITHUB_TOKEN` start no workflow.
- **Missing roles, so adding the template adds behaviour:**
  - cleanup-snapshots: project-planning, resource-management, loomeo.
  - check-upmerge: daily Slack upmerge check, absent in 9 repos.
  - licenses: loomeo.
- **Template defects (github-actions master):**
  1. `fe-pr.yml:40-42` passes `GHA_REF`/`GHA_BASE` to `fe-code-quality.yml`, which declares neither input, so a
     verbatim copy fails at startup. No repo copied those lines.
  2. `fe-pr.yml` passes no `SONAR_CLOUD_TOKEN` or `SONAR_PROPERTIES`.
  3. There is no `sonar-scan` template, although 6 repos share the same shape. All are `workflow_dispatch`, with job
     `code-quality` calling `fe-sonar`.
  4. `fe-release.yml` has no `!release/*-beta` option.
  5. `fe-licenses.yml:23` hard-codes the `custom-licenses.json` path.
  6. Cosmetic issues:
     - The e2e job ID is `e2e-tests` in main and `e2e` in pr.
     - The `fe-main.yml:30` Percy comment is misleading.
     - The reusable `fe-licenses.yml:1` is named "Frontend Install Dependencies Workflow".
     - `fe-check-upmerge.yml:1` has the typo "wether".

### C. Repo-local workflows with no template role

| Repo | Workflow | Assessment |
|---|---|---|
| citizen-ai, paw, office-reports, workflow, cplace-fe, lowcode | PR auto-assigner (`kentaro-m/auto-assign-action`, 4 file names, versions v1.1.2-v2.0.2, `write-all` vs least privilege) | Candidate for a canonical optional template. lowcode's version (pinned v2.0.2, least privilege) is the best. |
| lowcode | assign-milestone, delete-branch-on-pr-merge, update-labels-on-pr-merge, slack-pr-notification, team-member-pr-notification | Repo-specific |
| lowcode, cplace-fe, cplace-e2e | `auto-pr-upmerge.yml` → `cplace-gh-workflows@release/2.0` | Org-standard from the second central repo |
| lowcode | `check-upmerges.yml` → `cplace-gh-workflows/check-upmerges.yml@release/2.0` | **Second implementation of the check-upmerge role.** cplace-fe, paw, office-reports and workflow use `github-actions/fe-check-upmerge.yml`. Pick one. |
| project-planning | `bryntum-update.yml` | Repo-specific; needs the `JFROG_TOKEN` migration (§5) |
| cplace-fe | storybook, devkit (7 files), heal, visual regression (4), windows, xray-scan | Repo-specific; inline npm auth with `DOT_NPMRC` (§5) |
| cplace-e2e | code-formatter, continuous-integration, frontend-upmerge | Not an Nx FE repo, `type=qa-product`. **Out of 34960 scope.** In 33678 scope for `DOT_NPMRC` only. |

### D. Required status checks: renaming is safe

- **Classic branch protection has been removed** from all 15 repos. All 23 rules in
  `C:/cplace-dev/frontend-repos-branch-protection-rules_backup.tsv` (2026-10-01) are gone, and the GraphQL count is 0.
- **The org ruleset `product-fe` (id 23989082)** applies to every `type=frontend-product` repo.
  - It covers `~DEFAULT_BRANCH` and `release/*`.
  - It requires 1 approval and exactly one check context, **`PR Checks`**, with no integration_id and strict=false.
  - Bypass actors: OrganizationAdmin, `svr_maintain`, App `sva-actions-upmerge` (3487076), teams
    `svgh_product_all_maintain` and `svgh_frontend_repo_admins`.
  - `github-actions` (GITHUB_TOKEN) is **not** a bypass actor. That is fine, because `fe-release-flow` pushes only a tag
    and no branch commits.
- **`qa-product` (7185524)** applies to cplace-e2e and requires `Run build` and `code-quality`.
- **There is no tag ruleset.** `version/*` is unprotected, so the README tag-ruleset caveat does not bite today.
- **Effect on the renames:**
  - `PR Checks` is produced by the `pr-checks` job (`name: PR Checks`) that the FE ruleset ticket 34271 (commit
    0377951) added to the template and that all 14 PR callers already have.
  - So **renaming files, workflow names and other job IDs breaks no required check**, as long as the PR caller keeps a
    job named `PR Checks`.
  - That makes 34960 task 7 and AC5 largely a no-op for the product repos. Only the `PR Checks` contract has to hold.
- **Pre-existing gaps, not caused by the rollout:**
  - Release branches up to 25.2 have no `pr-checks` job, so PRs into them need a bypass.
  - lowcode PR #69 into `release/26.4` was merged with `PR Checks` failing (bypass).
- **Gate semantics change when a repo switches to the template:**
  - loomeo would gain e2e in its `needs`.
  - cplace-fe would lose `repo-checks`.
  - Both need a custom `needs` list, or a documented deviation.

### E. Skeleton for new repos (34960 task 5 / AC6)

- `create-repo-flow` is `cb gh create-repo-flow` in **collaborationFactory/cplace-build-env-cli**, not in
  "cplace-cli".
  - `src/commands/gh/GhCommand.ts:95`
  - `src/service/gh/GitHubRepositoryCreationFlowService.ts:49-65`
- **For `frontend-product` and `frontend-project` it creates an empty repo with no workflows.**
  - `GhBaseTypes.ts:4` has `SKELETON_REPOS = ['product','partner-product','project']`.
  - The MergeSkeleton, CleanUpWorkflows, PrepareWorkflowsEnvFiles and AddArtifactoryPublishingSecrets steps skip FE
    types (`RepositoryFlowServiceStep.ts:105-111,144-150,165-173,311-315`).
  - `WorkflowCleanUpService.ts:66-73` keeps backend workflows only. It would delete `fe-*.yml` if FE types were simply
    added.
  - Evidence: `cplace-gerresheimer-fe`, created by the flow on 2026-11-16, is empty.
- **No org `.github` repo exists**, so there are no org workflow templates. `github-actions/.github/workflow-templates/fe/`
  is copied by hand.
- **PFM-ISSUE-35053** ("cb: Automate Frontend repository creation for initial SSC/ESS2 requests", same epic, status
  "needs specification") already plans the FE skeleton:
  - a new `cplace-frontend-repo-skeleton` with `version/YY.N` branches
  - an FE keep-list
  - an FE UpdateVersionConfigs that pins `@release/YY.N`
  - org-level secrets
- 35053's secret list is outdated against 34293/34294/33676. It still lists `DOT_NPMRC`, `GIT_USER*` and
  `JFROG_BASE64_TOKEN`.
- So 34960 task 5 / AC6 cannot be "update the skeleton". It depends on, or merges into, 35053. The canonical templates
  in github-actions would be its source.

### F. Scope of 34960 beyond the 15 repos

- **frontend-project repos (15, all private):**
  - 2lforge-scores, connect, conti, daimler-prm, dataciders-timemachine, freshfields (empty), gerresheimer (empty),
    lpm-icp (GitLab CI, not Nx), pag-rm, presales-css (no workflows), pss, traton-fusi, vw-pepmot, vwg-generic-trax,
    vwg-hil-booking-tool.
  - Most use the old `fe-*` 8-set. **Their callers pin `@release/YY.N`** (23.4-26.4; 2lforge-scores pins `fe-build` to
    a `fix/` branch), not `@master`. traton-fusi calls `*.template.yml` reusables.
  - These are customer projects owned by other teams. Migrating them would mean moving them to `@master` or to a
    future `@release/27.1`.
- **About 30 active `-fe` repos have no `type` property**, so they fall outside both the ruleset and 34960's literal
  scope. Examples: traton-fe, bayer-prompt-fe, qgate-fe, dortmund-mps-fe, board-fe, bmw-emt-mvp-fe, loomeo-roche-fe.
  `cplace-vwg-ptm-fe` has `type=project`.
- **cplace-e2e** is `type=qa-product` and outside 34960.
- Recommendation for the design: limit the folded 34960 work to the 14 `frontend-product` repos (the 33678 PRs), and
  leave the frontend-project repos and the skeleton (35053) as separate follow-ups. The user has to confirm this.

### G. Effect on the per-repo PR

One PR per repo on the default branch then contains:

1. **Auth edits (33678):** `JFROG_TOKEN` instead of `DOT_NPMRC`/`JFROG_BASE64_TOKEN`, and drop `GIT_USER*`.
2. **Release swap (34283):**
   - Add the new `fe-release.yml` caller (`fe-release-flow`, `secrets: inherit`).
   - Delete the old release and tag-pushed callers in the same commit, because of the guard.
3. **Rename (34960):** bring set B, C and D files to the `fe-*.yml` names, and set the workflow `name:`s to the template
   values.
   - Set A repos need no file renames, except paw's two `cron_*.yaml` files.
   - Run history restarts for every renamed file.
4. **Content alignment (34960):**
   - Permissions as in the template (or stricter, with 35504 in mind).
   - PR concurrency.
   - Keep the functional differences: Sonar properties/token, `RUN_E2E: false`, `pr-checks` needs, cplace-fe extras,
     licenses inputs.
   - Optionally add the missing roles (cleanup, licenses, check-upmerge).

Further points for the design:

- **Template fixes on github-actions master should land first**, so that each repo can copy them verbatim:
  - Sonar token/properties in `fe-pr`.
  - A sonar-scan template.
  - Remove the stale `GHA_REF`/`GHA_BASE` inputs.
  - A `-beta` exclusion, or documented cplace-fe deviation.
  - A licenses path fix.
- **Upmerge interaction:** release lines up to 26.4 keep the old file names.
  - Upmerges from `release/26.4` into the default branch will hit modify/delete conflicts whenever a release line
    touches a renamed or deleted workflow file.
  - Resolve them by keeping the deletion.
  - Watch the guard: a merge that re-adds an old caller to the default branch makes `fe-release-flow` fail on dispatch.
- **Conflicting open PRs** (found in the first audit) increase with the renames. Examples:
  - cplace-fe has 26 open PRs that touch workflows.
  - paw #173/#159/#197.
  - remote-filesystem #77.

### Additional Open Questions

13. **34960 scope.** Confirm that only the 14 `frontend-product` repos are in scope. Do frontend-project repos, untyped
    `-fe` repos and the skeleton (35053) stay as follow-ups? Is 34960 closed by this rollout, or split?
14. **Canonical set for repo-specific roles.**
    - Should sonar-scan and the PR auto-assigner become templates?
    - Which check-upmerge implementation wins: github-actions `fe-check-upmerge` or cplace-gh-workflows
      `check-upmerges` (lowcode)?
    - Should missing roles (cleanup, licenses, check-upmerge) be added, given that this changes behaviour (Slack
      messages, snapshot deletion)?
15. **cplace-fe.** Can cplace-fe be a canonical caller with documented extras (`repo-checks`, `a11y-report`,
    `!release/*-beta`, the squad-fe pusher guard)? Or does it stay a documented exception? Which identities push to
    cplace-fe `release/*` today, and should those pushes trigger releases?
16. **loomeo and dataciders e2e.** Keep `RUN_E2E: false` and the missing e2e jobs, or enable e2e?
17. **Template fixes first?** Should one github-actions master PR (template defects 1-5) precede the 14 repo PRs?

## Additional Research: cplace-fe workspace generator templates

*Added: 2026-12-15*

- `cplace-fe: libs/create-cplace-workspace/src/lib/templates/build/` holds 8 `fe-*.template.yml` callers (main, pr,
  pr-snapshot, pr-close, licenses, cleanup-snapshots, release, tag-pushed). All still use `write-all`, `DOT_NPMRC`,
  `JFROG_BASE64_TOKEN`, `GIT_USER*`, `fe-tag.yml` and the deprecated `fe-release` reusable (checked on `origin/main`).
- `build.ts:20-25` copies each file to `.github/workflows/<name without .template>`. `utils/templates.ts:17` replaces
  `.template.` with `.` in the content; `:29` replaces `<release-branch>` with `getCplaceReleaseBranch()`
  (`utils/helpers.ts:51-57`: the release branch of the published package, else `master`).
- `cplace-workspace.spec.ts:152-161` iterates the template folder and checks only that each output exists and contains
  the release branch, so adding or deleting templates needs no test change.
- The generator creates no `custom-licenses/` file; a missing `CUSTOM_LICENSES_JSON` file is tolerated anyway.
- This generator is separate from the FE skeleton in `cplace-build-env-cli` (35053).
- No rule index covers workflow YAML (github-actions rule links are broken; cplace-fe frontend rules and `CLAUDE.md`
  do not cover it).
