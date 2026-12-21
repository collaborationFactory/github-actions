# FE 2.0 Authentication Rollout — Inventory (PFM-ISSUE-33678 AC1)

State after the rollout, 2026-12-21. Sources: `gh secret list` on each repo, `git grep` on each default branch, the
token checks in [rollout-log.md](./rollout-log.md) and research §6 and §8. Names only: no token, no secret value.

## Per repo

`JFROG_USER` is a masked secret; the identity is the one the user confirmed in the token checks (rollout-log
"Token checks"). Every product repo installs with `JFROG_TOKEN` and publishes as `JFROG_USER` + `JFROG_TOKEN`. The
release flow, the tagging, the snapshot cleanup and the upmerge check run as `github-actions[bot]` (`GITHUB_TOKEN`).

| Repo | Default | JFrog identity (`JFROG_USER`) | GitHub identities | Repo secrets now | Legacy secrets still present |
|---|---|---|---|---|---|
| cplace-remote-filesystem-fe | master | `svcusr_cplace-remotfilesys-fe` | `github-actions[bot]` | DOT_NPMRC, GIT_USER, GIT_USER_EMAIL, GIT_USER_TOKEN, JFROG_BASE64_TOKEN, JFROG_TOKEN, JFROG_URL, JFROG_USER | DOT_NPMRC, GIT_USER, GIT_USER_EMAIL, GIT_USER_TOKEN, JFROG_BASE64_TOKEN |
| cplace-project-planning-fe | master | `svcusr_cf_projplanning-fe` (`bryntum-readers`) | `github-actions[bot]` (also `bryntum-update.yml`) | same 8 as above | same 5 |
| cplace-2lforge-toolbar-fe | master | `svcusr_2lforge-all-repo-fe` | `github-actions[bot]` | same 8 | same 5 |
| cplace-2lforge-trees-fe | master | `svcusr_2lforge-all-repo-fe` | `github-actions[bot]` | same 8 | same 5 |
| cplace-citizen-ai-fe | master | `svcusr_cf_cplace_docu` | `github-actions[bot]` | same 8 | same 5 |
| cplace-dataciders-portfolio-management-fe | main | `svcusr_rpt_loomeo_jfrog` | `github-actions[bot]` | same 8 | same 5 |
| cplace-resource-management-fe | master | `squad_fe` | `github-actions[bot]` | same 8 | same 5 |
| cplace-time-bounded-values-fe | master | `squad_fe` | `github-actions[bot]` | same 8 | same 5 |
| cplace-lowcode-widget-builder-fe | master | `svcusr_cplace-lowcode-widget-buld-fe` | `github-actions[bot]`; `sva-actions-upmerge` App via cplace-gh-workflows (`auto-pr-upmerge`, `check-upmerges`) | same 8 | same 5 |
| cplace-paw-fe | master | `squad_fe` | `github-actions[bot]` | same 8 + PERCY_TOKEN, SLACK_TOKEN_UPMERGE | same 5 |
| cplace-office-reports-fe | master | `svcusr_cf_lowcode_jfrog` | `github-actions[bot]` | same 8 + PERCY_TOKEN | same 5 |
| cplace-workflow-fe | master | `svcusr_cf_lowcode_jfrog` | `github-actions[bot]` | same 8 + PERCY_TOKEN | same 5 |
| cplace-loomeo-fe | main | `svcusr_rpt_loomeo_jfrog` | `github-actions[bot]` | same 8 | same 5 |
| cplace-fe | main | `squad_fe`; Xray uses the org secrets `ENV_CPLACE_ARTIFACTORY_ACTOR`/`_TOKEN` | `github-actions[bot]`; Apps `sva-actions-read-product-fe` / `sva-actions-write-product-fe` (devkit), `sva-actions-upmerge` (heal, cplace-gh-workflows upmerge) | same 8 + ANTHROPIC_API_KEY, CPLACE_TOKEN, CPLACE_URL, CYPRESS_RECORD_KEY, DEPLOY_STORYBOOK_TOKEN, GH_ACTION_BOT, GRADLE_PROPERTIES, PERCY_TOKEN, SLACK_BOT_TOKEN, SLACK_TOKEN_UPMERGE, SLACK_UPMERGE_CHANNEL_ID, SONARQUBE_MCP_TOKEN, STORYBOOK_ACCESS_TOKEN | same 5 + GH_ACTION_BOT, GRADLE_PROPERTIES, CPLACE_TOKEN |
| cplace-e2e | master | `squad_fe`, the identity behind its old `DOT_NPMRC`; its token stored as `JFROG_TOKEN` on 2026-12-21 (user decision, instead of the new dedicated identity of design "cplace-e2e identity") | `github-actions[bot]`; `sva-actions-upmerge` App via cplace-gh-workflows (`auto-pr-upmerge`, `frontend-upmerge`) | CPLACE_INTEGRATION_TOKEN, CPLACE_JIRA_TEST_INSTANCE_* (6), CYPRESS_JIRA_* (8), DOT_NPMRC, JFROG_TOKEN, JIRA_TEST_* (6), PAT_TOKEN, SLACK_UPMERGE_CHANNEL_ID | DOT_NPMRC, PAT_TOKEN |

No default branch references `DOT_NPMRC`, `JFROG_BASE64_TOKEN` or `GIT_USER*` any more (final grep, rollout-log
"Final check"). The legacy secrets stay only for the release lines and stale branches below.

## Legacy secrets still present: deletable when

| Secret | Repos | Deletable when | Source |
|---|---|---|---|
| `DOT_NPMRC` | all 14 product repos, cplace-e2e | Release lines ≤26.4 are out of support (their callers pin `@release/X.Y` reusables that read it). The direct consumers are migrated: cplace-fe (Phase 7), project-planning-fe (Phase 3), cplace-e2e (Phase 8). Until then, release runs on the default branch log the expected "DOT_NPMRC is passed but ignored" notice. | research §8; 34294 design |
| `JFROG_BASE64_TOKEN` | all 14 product repos | The last release line referencing it is out of support. | research §8; 34293 design |
| `GIT_USER`, `GIT_USER_EMAIL` | all 14 product repos | No branch calls `fe-tag.yml` or passes them to an `@release/X.Y` reusable that requires them; release lines ≤26.4 still do. | research §8; 33676 design |
| `GIT_USER_TOKEN` | all 14 product repos | No branch calls `fe-tag.yml`, the deprecated `fe-release.yml` or `fe-snapshot@release/26.4` with it; cplace-fe release lines also use it for devkit/heal. | research §8; 34282 design |
| `GH_ACTION_BOT` | cplace-fe | The 52 remote branches that still read it, 12 of them `release/*` (22.2 … ), are gone or out of support (unused-secret check 2026-12-21). | rollout-log "Phase 9" |
| `GRADLE_PROPERTIES` | cplace-fe | The 17 remote branches that still read it (`release/test` and feature/demo branches with `label_integration_deployment.yaml`) are gone. | rollout-log "Phase 9" |
| `CPLACE_TOKEN` | cplace-fe | Now for the workflows: no branch and no reusable reads it. Kept by user decision (2026-12-21) until its owner confirms: it was created with `CPLACE_URL` and `SONARQUBE_MCP_TOKEN` (2025-11-10), probably for a Claude/MCP setup. | rollout-log "Phase 9" |
| `PAT_TOKEN` | cplace-e2e | The 4 stale branches that read it are gone: `e2e/affected-tests-on-pr`, `e2e/affected-tests-on-pr-new`, `e2e/trigger-from-pr`, `e2e/trigger-from-pr-release-25.1`. | rollout-log "cplace-e2e" |

Removing the reusable fallbacks (the `DOT_NPMRC`/`JFROG_BASE64_TOKEN`/`GIT_USER*` declarations, the `dot-npmrc`
input, making `JFROG_TOKEN` required, deleting `fe-tag.yml` and the deprecated `fe-release.yml`) belongs to the same
cleanup ticket (34294 "PR 2").

## Deleted during the rollout

| Secret | Repo | When | Why it could go |
|---|---|---|---|
| `DOT_NPMRC_TEST` | cplace-project-planning-fe | 2026-12-18 | Only the user's throwaway 34301 test branch read it; the branch was deleted first (user decision). |

## Identities (research §6, updated)

| Identity | Kind | Used by now | Change in this rollout |
|---|---|---|---|
| `svcusr_2lforge-all-repo-fe@cplace.com` | JFrog | 2lforge-toolbar-fe, 2lforge-trees-fe | install via `JFROG_TOKEN` |
| `svcusr_cf_cplace_docu@cplace.com` | JFrog | citizen-ai-fe | no longer the install user of office-reports-fe and workflow-fe |
| `svcusr_rpt_loomeo_jfrog@cplace.com` | JFrog | dataciders-portfolio-management-fe, loomeo-fe | install via `JFROG_TOKEN` |
| `squad_fe@collaboration-factory.de` | JFrog (shared generic) | cplace-fe, paw-fe, time-bounded-values-fe, resource-management-fe, cplace-e2e | no longer project-planning-fe's install user; now cplace-e2e's `JFROG_TOKEN` (it already was the user behind cplace-e2e's `DOT_NPMRC`) |
| `svcusr_cplace-lowcode-widget-buld-fe@cplace.com` | JFrog | lowcode-widget-builder-fe | install via `JFROG_TOKEN` |
| `svcusr_cf_lowcode_jfrog@cplace.com` | JFrog | office-reports-fe, workflow-fe | now also their install user (the `JFROG_USER` / `.npmrc` user mismatch is gone) |
| `svcusr_cf_projplanning-fe@cplace.com` | JFrog (`bryntum-readers`) | project-planning-fe, incl. `bryntum-update.yml` | install and Bryntum via `JFROG_TOKEN` |
| `svcusr_cplace-remotfilesys-fe@cplace.com` | JFrog | remote-filesystem-fe | install via `JFROG_TOKEN` |
| reference `_authToken` (research: owner unknown) | JFrog | nothing on any default branch; still inside the `DOT_NPMRC` secrets of cplace-e2e (`squad_fe`, per the user) and resource-management-fe | goes with `DOT_NPMRC` |
| `ENV_CPLACE_ARTIFACTORY_ACTOR`/`_TOKEN` | JFrog (org secret) | cplace-fe Xray; cplace-gh-workflows upmerge | unchanged |
| `GIT_USER`/`GIT_USER_TOKEN` per repo | GitHub shared user / PAT | release lines ≤26.4 only (`fe-tag.yml`, check-upmerge, cplace-fe devkit/heal) | **removed from every default branch**; tagging and upmerge check now run as `github-actions[bot]` |
| `GH_ACTION_BOT` | GitHub PAT | 52 stale/old-release cplace-fe branches | not on `main` |
| `PAT_TOKEN` | GitHub PAT | 4 stale cplace-e2e branches | kept, see above |
| `sva-actions-upmerge` App | GitHub App | cplace-fe heal; cplace-gh-workflows upmerge (cplace-fe, lowcode, cplace-e2e) | unchanged |
| `sva-actions-read-product-fe` / `-write-product-fe` Apps | GitHub App | cplace-fe devkit | unchanged |
| `github-actions[bot]` (id 41898282) | GITHUB_TOKEN | fe-release-flow, fe-check-upmerge, fe-cleanup-snapshots, bryntum-update, storybook | now on all 14 product repos |
