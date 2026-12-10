---
date: 2026-12-03
branch: improvement/PFM-ISSUE-34294-Use-the-new-secrets-and-remove-the-stored-DOT_NPMRC
topic: "Live test plan for PFM-ISSUE-34294 - runtime-generated ~/.npmrc from JFROG_TOKEN, DOT_NPMRC deprecated"
tags: [live-test, test-plan, clone-cplace-fe, jfrog, npm, npmrc, use-npmrc]
status: draft
---

# Live test plan: PFM-ISSUE-34294 in `clone-cplace-fe`

This plan validates the PFM-ISSUE-34294 implementation on the test fork `collaborationFactory/clone-cplace-fe`.
Installs read through the `cplace-npm` virtual. Publishes and deletes go only to the JFrog test registry
`cplace-npm-test`, and only touch `@cplace-next/*` versions these runs create.

**What it proves.** `use-npmrc` writes the right `~/.npmrc` for each of the four input cases (token, both,
`DOT_NPMRC` only, neither), in every reusable that runs it, and every later npm call in the job authenticates
through that file. The token never shows up in a log.

**What it reuses.** The environment, tools, helper library, per-case procedure, JFrog rule and teardown come from
the 34283 live-test document
[`clone-cplace-fe-live-tests.md`](../2026-10-12_PFM-ISSUE-34283_consolidate-fe-release-workflow/clone-cplace-fe-live-tests.md),
abbreviated **LT** (Parts 1, 2 and 4; "LT 2.2" is its helper library). The 34293 plan
[`live-test-plan.md`](../2026-11-23_PFM-ISSUE-34293_jfrog-authtoken-separate-secrets/live-test-plan.md) is
abbreviated **LT93** (its S4 helpers, its A/L/N rules for the dist `.npmrc`, and its release-flow deviations
D1/D2). This plan lists only the deltas and the cases.

**Already done.** The Phase 1 smoke ([plan.md](./plan.md), Phase 1 §6) ran on 2026-12-03: run `47136400865`
on `main`, token only, cache miss, `npm ci` added 3302 packages, no annotation, all jobs `success`. Case T1
repeats it on the final branch.

---

## 1. Expected change

| ID | Item | Before (master) | Expected with 34294 |
|---|---|---|---|
| C1 | `~/.npmrc`, token passed (with or without `DOT_NPMRC`) | `DOT_NPMRC` verbatim + `replace-registry-host=never` | exactly three lines: `registry=https://cplace.jfrog.io/artifactory/api/npm/cplace-npm/`, `//cplace.jfrog.io/artifactory/api/npm/cplace-npm/:_authToken=<token>`, `replace-registry-host=never`; mode `600` |
| C2 | `~/.npmrc`, only `DOT_NPMRC` | as today | unchanged: verbatim + `replace-registry-host=never` |
| C3 | annotation, both passed | none | one `notice`: `DOT_NPMRC is passed but ignored, because JFROG_TOKEN is set. …` per `use-npmrc` call |
| C4 | annotation, only `DOT_NPMRC` | none | one `warning`: `DOT_NPMRC is deprecated. Pass JFROG_TOKEN instead, …` per `use-npmrc` call |
| C5 | neither passed | the run fails at startup (`DOT_NPMRC` is `required: true`) | the run starts; the `Use .npmrc` step fails with the `error` annotation `No npm credentials: …`; `npm ci` does not run |
| C6 | secret declarations in the eight reusables | `DOT_NPMRC: required: true` | `JFROG_TOKEN` and `DOT_NPMRC` both `required: false`, both passed to every `use-npmrc` call; `fe-release-flow`'s nested `install-deps` gets both |
| C7 | `npm view`/`npm search` in snapshot cleanup | authenticate with `DOT_NPMRC` | authenticate with the generated file (token mode); the D2 E404 (LT93 §6) is expected to disappear |
| C8 | npm error URLs | the `registry=` prefix comes from the secret, so an install error prints `***` | in token mode the URL is committed, so errors print it in clear |

**What does not change:** the dist `.npmrc` that publishes, unpublishes and moves dist-tags (34293; it still
takes `JFROG_TOKEN` from step env), the advisory lockfile warning step, `fe-snapshot` and `fe-check-upmerge`
(no `use-npmrc`).

---

## 2. Test environment

### 2.1 State on 2026-12-03 (read-only check)

| Item | Value |
|---|---|
| Secrets | `DOT_NPMRC`, `GRADLE_PROPERTIES`, `JFROG_BASE64_TOKEN`, `JFROG_TOKEN`, `JFROG_URL`, `JFROG_USER`, `SLACK_TOKEN_UPMERGE`. No `SONAR_CLOUD_TOKEN`, no `GIT_USER*` |
| Branches | `main`, `release/26.4`, `release/26.3`, `fix/PFM-ISSUE-35119-…` (leftover) |
| Version tags | up to `version/26.4.13` |
| Labels | `snapshot` exists |
| `node_modules` caches | `release/26.4`, `release/26.3` (`Linux-modules-6cafb80d…`); `main`'s was deleted for the Phase 1 smoke and re-created by it |
| `main` callers | `push_main.yaml`: `fe-install-deps` `@test/PFM-ISSUE-34294-npmrc` with `JFROG_TOKEN` (Phase 1 smoke), `fe-build` `@test/PFM-ISSUE-34282-github-token`, `fe-snapshot` `@test/PFM-ISSUE-34293-jfrog-token`. `pull_request.yaml`: `fe-install-deps`/`fe-build` `@master` with `DOT_NPMRC`. `pull_request_licenses.yaml` (`paths: package.json, package-lock.json`): `fe-licenses` `@master` with `DOT_NPMRC`. `pull_request_snapshot.yaml`, `pull_request_close.yaml`, `cron_cleanup_snapshots.yaml`: `@test/PFM-ISSUE-34293-jfrog-token` with `JFROG_TOKEN` and `DOT_NPMRC`. `sonar-scan.yml` (dispatch only): `fe-sonar` `@master` with `SONAR_CLOUD_TOKEN` and `DOT_NPMRC`. `fe-release.yml` → `fe-release-flow.yml@test/PFM-ISSUE-34282-github-token`, `secrets: inherit` |
| `release/26.4` callers | `fe-release.yml` → `fe-release-flow.yml@test/PFM-ISSUE-33676-bot-identity` (**another ticket's test branch**), `secrets: inherit`, `RUN_E2E` commented out. Other callers `@release/26.4` |
| Other workflows on PR | `xray-scan.yml` runs on `package.json`/`package-lock.json` changes with `bduff9/use-npmrc` and `DOT_NPMRC`. Out of scope (design "NOT doing"); its result is ignored |

Recheck the rows before Phase 5 starts; record any change in the report.

### 2.2 Placeholders (in addition to LT)

| Name | Value |
|---|---|
| `TEST_BRANCH` | `test/PFM-ISSUE-34294-npmrc` |
| `FB` | `improvement/PFM-ISSUE-34294-Use-the-new-secrets-and-remove-the-stored-DOT_NPMRC` |
| `MB` | `main` |
| `BR` | `release/26.4` |
| `OUT` | `<scratchpad>/34294` (results, captures, `lib.sh`) |
| `WT` | `$OUT/wt`, a working copy of the clone (LT 1.4: `core.longpaths`, `core.autocrlf false`) |

### 2.3 Rules for this series

- **The input case is chosen by caller edits:** which secret lines the clone's caller passes. Never by
  changing or deleting a clone secret. Any secret change is a stop (LT 2.1).
- **Every install case needs a cache miss.** In every reusable `npm ci` runs only when the `node_modules`
  cache misses, and `fe-sonar` even skips `use-npmrc` on a hit. Before each install case, list the
  `*-modules-*` caches of the refs the case runs on (`MB`, the PR merge ref `refs/pull/<n>/merge`, `BR`) and
  delete them. **Every cache deletion is a stop:** show the ids and keys, then delete with
  `gh api -X DELETE repos/$R/actions/caches/<id>`. Evidence row X1 (§3) proves that the cache missed. A case
  whose log shows a cache hit is `inconclusive` and runs again.
- **The release flow (`secrets: inherit`) receives both secrets**, so it always runs the "both" path (B1).
- Every push to `github-actions` is a stop (LT 2.1). Pushes, PRs, labels and dispatches on the clone are allowed.
- One case at a time (LT 2.1, LT 2.3).

### 2.4 Setup

**S1: Recreate the test branch** (stop: the delete and the push). The Phase 1 test branch predates Phases 2
and 3, so P3 fails until it is recreated.
1. Delete the remote `TEST_BRANCH` and recreate it from `origin/$FB`.
2. One commit rewrites every internal `collaborationFactory/github-actions/.github/...@master` ref in
   `.github/workflows` and `.github/actions` to `@$TEST_BRANCH` (14 files). `workflow-templates` stay on
   `@master`.
3. Run LT P2 and P3 against `TEST_BRANCH`/`FB`. Both must be empty.

**S2: Point the `main` callers at the test branch, token only.** One commit on `MB`, `.github/workflows`
only, no `package.json`/`package-lock.json`:
- `pull_request.yaml` `install-deps`, `pull_request_licenses.yaml`: `@master` → `@$TEST_BRANCH`;
  `DOT_NPMRC:` line → `JFROG_TOKEN: ${{ secrets.JFROG_TOKEN }}`. (`fe-build` stays as it is: no `use-npmrc`.)
- `pull_request_snapshot.yaml`, `pull_request_close.yaml`, `cron_cleanup_snapshots.yaml`:
  `@test/PFM-ISSUE-34293-jfrog-token` → `@$TEST_BRANCH`; delete the `DOT_NPMRC:` line.
- `sonar-scan.yml`: `@master` → `@$TEST_BRANCH`; `DOT_NPMRC:` line → `JFROG_TOKEN: ${{ secrets.JFROG_TOKEN }}`;
  add `GITHUB_RUNNER: ubuntu-latest` under `with:`, so the case does not depend on a `medium` runner.
- `push_main.yaml`: `install-deps` is already `@$TEST_BRANCH` with `JFROG_TOKEN`.
- **Before the push** (stop): delete `MB`'s `*-modules-*` cache. The push starts the main CI, which is **T1**.

**S3: Helpers.** Source LT 2.2 into `$OUT/lib.sh`, plus LT93 S4 `annotations`, plus:

```bash
# caches <ref>: node_modules caches of one ref (id, key)
caches() { gh api "repos/$R/actions/caches?ref=$1&per_page=100" --jq '.actions_caches[] | select(.key | test("-modules-")) | "\(.id)\t\(.key)"'; }
# leak_check <log>: lines that must not appear in any 34294 run
leak_check() {
  grep -n '_authToken=' "$1" | grep -v '_authToken=${JFROG_TOKEN}'
  grep -nE 'api/npm/cplace-npm/:_authToken|Failed to replace env in config' "$1"
}
# auth_errors <log>
auth_errors() { grep -nE 'E401|E403|E404|ENEEDAUTH|Unable to authenticate' "$1"; }
```

**S4: Preflight.** LT P2, P3, P9 (nothing in flight), P10 (tools), plus:

| ID | Check | Pass |
|---|---|---|
| Q1 | `gh api repos/$R/actions/secrets --jq '.secrets[].name'` | lists `JFROG_TOKEN`, `DOT_NPMRC`, `JFROG_BASE64_TOKEN`, `JFROG_URL`, `JFROG_USER` |
| Q2 | `uses:` and secret lines of the seven callers on `MB` | as after S2 |
| Q3 | `git diff origin/master...origin/$FB --stat -- .github README.md tools` | only the files of [plan.md](./plan.md) Phases 1–3 |

---

## 3. Expected-state rules

**X: every case that runs `use-npmrc`**

| Row | Rule | Evidence |
|---|---|---|
| X1 | Install cases: the job log has `Cache not found for input keys` and an `npm ci` that ran (`added N packages`) | job log |
| X2 | The `Write ~/.npmrc` step env shows `JFROG_TOKEN: ***` when a token is passed (empty otherwise) and `DOT_NPMRC: ***` or empty, as the case passes them | job log |
| X3 | `leak_check` is empty: the only `_authToken=` lines are dist `.npmrc` printouts with the literal `${JFROG_TOKEN}`, and no log contains the generated `~/.npmrc` content | all job logs of the run |
| X4 | `auth_errors` is empty, except where a case expects an error | all job logs |
| X5 | The `use-npmrc` annotations are exactly the case's: T none, B one `notice` (C3), L one `warning` (C4), N one `failure` (C5). The lockfile advisory `warning` may appear in any case, and is recorded | `annotations` per job |
| X6 | Every version the run created or deleted is checked by exact path in `cplace-npm-test` (LT 4.2) | AQL |

**Publish and delete rows:** for the mixed jobs (`fe-pr-snapshot`, `fe-pr-close`, `fe-cleanup-snapshots`, the
release flow), the LT93 §3 A rules apply to the dist `.npmrc` (token mode), or the L rules when the case passes
`JFROG_BASE64_TOKEN` instead (L2). The release rules are LT 3.1 RELEASE(N), with D1 (LT93 §6: no GitHub
release while `RUN_E2E: false`) accepted as pre-existing.

---

## 4. Test cases

Before each case: `T0`, `snapshot "$OUT/<ID>/before"`, the cache check and deletion (§2.3). After it: capture,
evaluate, `verdict.md`, ledger, results line (LT 2.3).

| ID | Input | Flow | Trigger | Proves |
|---|---|---|---|---|
| T1 | token | main CI `fe-install-deps` | the S2 push to `MB` | generated file, `npm ci` against the virtual (re-run of the Phase 1 smoke on the final branch) |
| T2 | token | `fe-licenses` (PR touching `package-lock.json`) | open PR from `test/34294-pr-token` | install + license check |
| T3 | token | `fe-sonar` (`sonar-scan.yml`, dispatch) | `gh workflow run sonar-scan.yml -R $R --ref main` | cache-gated `use-npmrc` path |
| T4 | token | `fe-pr-snapshot`, labelled PR | label `snapshot` on T2's PR | install via `~/.npmrc` and publish via dist `.npmrc` in one job |
| T5 | token | `fe-pr-close` on T4's PR | close T2's PR unmerged | install + unpublish |
| T6 | token | `fe-cleanup-snapshots` (dispatch) | `gh workflow run cron_cleanup_snapshots.yaml -R $R --ref main` | `npm view`/`npm search` without E404 (D2) |
| B1 | both | release flow push on `BR` (inherit) | caller edit on `BR`, then forced dispatch | token wins, `::notice::`, publish + promote + tag |
| B2 | both | main CI `fe-install-deps` with both lines | caller edit pushed to `MB` | `::notice::`, token file |
| L1 | `DOT_NPMRC` only | main CI `fe-install-deps` | caller edit pushed to `MB` | fallback still installs, `::warning::` |
| L2 | `DOT_NPMRC` only | `fe-pr-snapshot` | labelled PR from `test/34294-pr-legacy` with a legacy caller | fallback in the mixed job |
| N1 | neither | main CI `fe-install-deps` | caller edit pushed to `MB` | fails in `Write ~/.npmrc` with `::error::`, before `npm ci` |

### T1: Main CI, token (re-run of the smoke)

- **Precondition:** S1–S4 done; `MB`'s cache deleted before the S2 push.
- **Expected:** "Frontend Main CI" `success`. `install-deps` uses `fe-install-deps.yml@refs/heads/$TEST_BRANCH`.
  X1–X5 with no `use-npmrc` annotation. The snapshot job has no project affected (workflow-only commit) and
  publishes nothing.
- **Compare** with the Phase 1 run `47136400865`.

### T2: Licenses, token

- **Setup:** branch `test/34294-pr-token` from `origin/main` plus one commit that adds a trailing newline to
  `package-lock.json`. That triggers `pull_request_licenses.yaml` (and `xray-scan.yml`, ignored), and the new
  lock hash makes every cache miss without a deletion.
- **Trigger:** `gh pr create -R $R --base main --head test/34294-pr-token --title "34294 T2 token" --body "live test, do not merge"`.
- **Expected:** the licenses run `success`: X1–X5, no `use-npmrc` annotation, and the license check ran on the
  installed tree. The PR CI run (`pull_request.yaml` `install-deps`, token) is an extra token observation: X1–X5.

### T3: Sonar, token

- **Precondition:** S2 done (the caller passes `JFROG_TOKEN`, `GITHUB_RUNNER: ubuntu-latest`). Delete `MB`'s
  cache (stop), because `fe-sonar` runs `use-npmrc` only on a cache miss.
- **Trigger:** `gh workflow run sonar-scan.yml -R $R --ref main`; find the run with `runs_since "$T0"`.
- **Expected:** the run starts. Steps `Use .npmrc` and `Install dependencies` `success`, with X1–X5 and no
  `use-npmrc` annotation.
- **Out of scope:** the clone has no `SONAR_CLOUD_TOKEN`, so the scan step is expected to fail. Steps after
  `Install dependencies` (format, lint, tests, scan) are not 34294 rows. Cancel the run once
  `Install dependencies` has finished, and record the cancel. If GitHub refuses the call at startup because
  `SONAR_CLOUD_TOKEN` is empty, record T3 as `skipped`, with that reason, and ask the user for a temporary
  secret value (stop).

### T4: PR snapshot, token

- **Precondition:** T2's PR open. Delete the caches of `refs/pull/<n>/merge` (stop): T2's runs saved one.
- **Trigger:** `gh api repos/$R/issues/<n>/labels -f 'labels[]=snapshot'`.
- **Expected:** "Frontend Pull Request Snapshot CI" `success`: X1–X5, no `use-npmrc` annotation; LT93 A1–A6 for
  the publish (two-line dist `.npmrc` printout per project, `"authMode":"TOKEN"`); versions
  `0.0.0-test-34294-pr-token-<n>` published (record the package list).

### T5: PR close, token

- **Precondition:** T4 done. Delete the PR ref's caches again (stop): T4 saved one.
- **Trigger:** `gh pr close <n> -R $R` (unmerged).
- **Expected:** "Frontend Pull Request Close CI" `success`: X1–X5, no `use-npmrc` annotation; every T4 version
  unpublished; AQL 0 hits (allow LT 2.3 step 5 metadata delay).
- **Cleanup:** delete the branch `test/34294-pr-token`.

### T6: Snapshot cleanup, token (D2)

- **Precondition:** S2 done (the cleanup caller passes only `JFROG_TOKEN`). No cache deletion needed:
  `fe-cleanup-snapshots` runs no `npm ci`.
- **Trigger:** `gh workflow run cron_cleanup_snapshots.yaml -R $R --ref main`.
- **Expected:** `success`. X2–X5. The `CleanupSnapshots` search (`npm search`/`npm view`) runs with the generated
  file and ends without E404, which is the D2 symptom of 34293's T5 (run `45587848793`). AQL before = after,
  unless a snapshot in `cplace-npm-test` is at least 4 months old.
- **If D2 persists:** record `fail` with the failing package and the now-unmasked URL (C8), and keep D2 on its own
  ticket (design "Side issues").
- **Stop** if any `npm unpublish` appears: check its version against the ledger first (LT 4.2).

### B1: Release flow on `BR`, both

- **Why `BR` needs a stop:** `BR`'s caller points at `@test/PFM-ISSUE-33676-bot-identity`, another ticket's test
  branch. Ask the user before re-pointing it, and restore it after the case.
  - Fallback, if the user declines: a forced dispatch of `MB`'s `fe-release.yml` (snapshot path of the release
    flow). It proves the same `use-npmrc` path, with no promote and no tag.
- **Setup:** one commit on `BR`: in `fe-release.yml`, the ref → `@$TEST_BRANCH`, and `RUN_E2E: false` active
  (the clone cannot run e2e; LT 1.7). Keep `secrets: inherit`. Delete `BR`'s cache before the push (stop). The
  push starts a release run with nothing affected: expected NO-RELEASE (LT 3.1). That run is **B1a**: the nested
  `install-deps` with X1–X5 and one `notice`.
- **Trigger:** `gh workflow run fe-release.yml -R $R --ref $BR -f force=true`. The `release` job installs again
  (its cache was saved by B1a, so the install proof is B1a; the `release` job's `Use .npmrc` still shows the
  notice).
- **Expected:** RELEASE(N), with `N` from the before-snapshot (26.4.14 if nothing else released). Every
  `use-npmrc` call writes the token file and emits one `notice` (X5). No `warning`. LT93 A1–A6 on the `release`
  job. D1 applies: `github-release` is skipped (pre-existing; create the GitHub release by hand only if the user
  asks).
- **Restore:** one commit on `BR` back to `@test/PFM-ISSUE-33676-bot-identity` with `RUN_E2E` commented out,
  exactly the previous content (NO-RELEASE run, recorded as an extra observation).

### B2: Main CI, both

- **Trigger:** delete `MB`'s cache (stop), then push one commit to `MB` that adds
  `DOT_NPMRC: ${{ secrets.DOT_NPMRC }}` under `push_main.yaml`'s `install-deps` secrets (next to `JFROG_TOKEN`).
- **Expected:** `success`; X1–X4; exactly one `notice` `DOT_NPMRC is passed but ignored …` on `install-deps`, and
  no `warning` from `use-npmrc`. The step env shows both as `***`.

### L1: Main CI, `DOT_NPMRC` only

- **Trigger:** delete `MB`'s cache (stop), then push one commit to `MB` that removes the `JFROG_TOKEN:` line from
  `push_main.yaml`'s `install-deps` secrets (only `DOT_NPMRC` left).
- **Expected:** `success`; X1–X4; exactly one `warning` `DOT_NPMRC is deprecated …` on `install-deps`, visible in
  the run summary. `npm ci` installs through `DOT_NPMRC`.

### L2: PR snapshot, `DOT_NPMRC` only

- **Setup:** branch `test/34294-pr-legacy` from `origin/main` plus one commit:
  - `package-lock.json`: a trailing newline (cache miss);
  - `pull_request_snapshot.yaml`: drop `JFROG_TOKEN:`, keep `DOT_NPMRC:`, and add
    `JFROG_BASE64_TOKEN: ${{ secrets.JFROG_BASE64_TOKEN }}`, so the publish has a credential (legacy mode). A
    `pull_request` run uses the workflow files of the PR's merge ref, so this selects the case for this PR only.
- **Trigger:** open the PR with the label: `gh pr create … --label snapshot`.
- **Expected:** "Frontend Pull Request Snapshot CI" `success`. On the job: one `warning` `DOT_NPMRC is
  deprecated …` (`use-npmrc`) and one `warning` `JFROG_BASE64_TOKEN is deprecated …` (artifacts, LT93 L rules);
  X1–X4; versions `0.0.0-test-34294-pr-legacy-<n>` published.
- **Cleanup:** close the PR. The close run on `MB`'s token caller unpublishes the versions; check with AQL = 0.
  Delete the branch.

### N1: Main CI, neither

- **Trigger:** push one commit to `MB` that removes the whole `secrets:` block of `push_main.yaml`'s
  `install-deps` job. No cache deletion is needed: in `fe-install-deps`, `use-npmrc` is not cache-gated.
- **Expected:** the run starts: no `Secret … is required` startup failure (C6). `install-deps` `failure` at
  `Use .npmrc` with one `failure` annotation `No npm credentials: …`; `Install modules` did not run; `build` and
  `snapshot` skipped. X3.
- **Restore:** push the caller back to `JFROG_TOKEN` only (recorded as an extra observation).

---

## 5. The user's pre-merge token check

Design Known Risk 1: a repo whose `JFROG_TOKEN` cannot read `cplace-npm` breaks at merge, because the token
wins. The user runs this check, locally and with each repo's own token, before the merge. The token never goes
into a file in this repository or into a log.

- **Read check, per repo:** a `200` from
  `curl -s -o /dev/null -w '%{http_code}' -H "Authorization: Bearer $TOKEN" https://cplace.jfrog.io/artifactory/api/npm/cplace-npm/@cplace-next%2fcf-frontend-sdk`.
  For project-planning-fe, also a Bryntum package, e.g. `@bryntum%2fgantt`.
- **Install check, per identity group:** in a clean checkout of the group's repository,
  `HOME=$(mktemp -d) JFROG_TOKEN=$TOKEN bash <github-actions>/.github/actions/use-npmrc/write-npmrc.sh`, then
  `npm ci` with that `HOME`. A pass is a complete install with no E401/E403/E404.

| Repository | Identity group (`JFROG_USER`) | Flag | Read `cplace-npm` | `npm ci` (group) | Verdict | Note |
|---|---|---|---|---|---|---|
| cplace-2lforge-toolbar-fe | `svcusr_2lforge-all-repo-fe` | | | | | |
| cplace-2lforge-trees-fe | `svcusr_2lforge-all-repo-fe` | | | | | |
| cplace-citizen-ai-fe | `svcusr_cf_cplace_docu` | | | | | |
| cplace-dataciders-portfolio-management-fe | `svcusr_rpt_loomeo_jfrog` | | | | | |
| cplace-fe | `squad_fe` | | | | | |
| cplace-loomeo-fe | `svcusr_rpt_loomeo_jfrog` | | | | | |
| cplace-lowcode-widget-builder-fe | `svcusr_cplace-lowcode-widget-buld-fe` | | | | | |
| cplace-office-reports-fe | `svcusr_cf_lowcode_jfrog` | **check** | | | | install user was `svcusr_cf_cplace_docu` |
| cplace-paw-fe | `squad_fe` | | | | | |
| cplace-project-planning-fe | `svcusr_cf_projplanning-fe` | **check** | | | | Bryntum via `bryntum-readers` |
| cplace-remote-filesystem-fe | `svcusr_cplace-remotfilesys-fe` | | | | | 34293 pilot |
| cplace-resource-management-fe | `squad_fe` | **check** | | | | old token opaque, read identity unknown |
| cplace-time-bounded-values-fe | `squad_fe` | | | | | |
| cplace-workflow-fe | `svcusr_cf_lowcode_jfrog` | **check** | | | | install user was `svcusr_cf_cplace_docu` |

Identity groups for the install check: one repo each from `squad_fe`, `svcusr_cf_lowcode_jfrog` (both flagged
repos), `svcusr_cf_projplanning-fe`, `svcusr_rpt_loomeo_jfrog`, `svcusr_2lforge-all-repo-fe`, and every
single-repo identity. A `fail` blocks the merge until the identity or permission is fixed, and the fix is noted
in the row.

---

## 6. Pass criteria for the ticket

| Requirement / success criterion ([design.md](./design.md)) | Shown by |
|---|---|
| The install `~/.npmrc` is generated at runtime from `JFROG_TOKEN` | X1/X2 in T1–T6, B1, B2 |
| Installs and publishes succeed with the generated file | T1–T5 install; T4, B1 publish; T5 unpublish; B1 promote and tag |
| All four input cases behave as specified | T (token), B1/B2 (both, notice), L1/L2 (`DOT_NPMRC` only, warning), N1 (neither, error) |
| Every reusable that runs `use-npmrc` is covered | install-deps T1/B2/L1/N1, licenses T2, sonar T3, pr-snapshot T4/L2, pr-close T5, cleanup-snapshots T6, release flow + nested install-deps B1 |
| Cleanup no longer fails with E404 (D2) | T6 |
| No log line contains the token | X3 in every case |
| No startup failure for callers passing either, both or neither | every case starts; N1 in particular |
| The 34453 mitigation and the advisory step stay | the token file's third line (bats), the warn step in every `use-npmrc` call |
| Every repo's token reads `cplace-npm` | §5, all 14 rows |

Any failed row stops the series (LT 2.1). Record it, fix it on `FB`, recreate the test branch (S1) and rerun
from the failed case. T1–T5, B1, B2, L1, L2 and N1 must pass. T6 must pass, or D2 is recorded as persisting
(design: then it stays on its own ticket).

---

## 7. Report

To be filled in Phase 5. One row per case; the verdict is `pass`, `fail` or `skipped`. Run ids are
`clone-cplace-fe` Actions runs (`https://github.com/collaborationFactory/clone-cplace-fe/actions/runs/<id>`).
Captures, evidence and the ledger are in `$OUT` (scratchpad, not kept).

Executed from 2026-12-03 against `TEST_BRANCH` `3fd97e8`, recreated from `FB` `e48a4b3` (P2, P3 empty; Q1, Q3,
P9, P10 OK). S2 is clone `main` commit `17306aa`.

**Rebase on 2026-12-04 (before B1).** The first B1a run (47297643979) failed at startup with `Secret GIT_USER is required, but not provided`: `FB` predated `master` `82d5e28` (PFM-ISSUE-33676, #192), which makes `GIT_USER`/`GIT_USER_EMAIL` optional in `fe-release-flow.yml`, and the 33676-adapted clone no longer has those secrets. `FB` was rebased onto `82d5e28` (now `b2feaa2`; conflicts in `fe-release-flow.yml` and `README.md` resolved by keeping 33676's text plus the 34294 change) and `TEST_BRANCH` recreated as `aac8fa4` (P2, P3 empty). T1–T6 stay valid: `82d5e28` touches only the release flow and upmerge, which none of them run. B1 onward runs on `aac8fa4`.

| Case | Run(s) | Evidence | Annotations | Versions touched in `cplace-npm-test` (state) | Verdict | Note |
|---|---|---|---|---|---|---|
| T1 | 47147767268 | `fe-install-deps.yml@3fd97e8`; `Cache not found` (cache `11520445198` deleted first), `npm ci` added 3302 packages; step env `JFROG_TOKEN: ***`, `DOT_NPMRC:` empty; `leak_check` and `auth_errors` empty | none | none (snapshot: 0 projects) | pass | the S2 push; all 6 jobs `success` |
| T2 | 47151775840 (licenses), 47151775730 (PR CI) | `fe-licenses.yml@3fd97e8`: `Cache not found` (new lock hash), `npm ci` added 3302 packages, `Check Licenses Local` and `Run Diff` `success`; step env `JFROG_TOKEN: ***`, `DOT_NPMRC:` empty. PR CI `install-deps` the same (token, cache miss, 3302 packages). `leak_check` and `auth_errors` empty in both | none | none | pass | PR #6 from `test/34294-pr-token` (trailing newline in `package-lock.json`); `xray-scan` ignored |
| T3 | 47159921084 | `fe-sonar.yml@3fd97e8`; the run started although the clone has no `SONAR_CLOUD_TOKEN`; `Cache not found` (cache `11523718356` deleted first), cache-gated `Use .npmrc` and `Install dependencies` `success`, `npm ci` added 3302 packages; step env `JFROG_TOKEN: ***`, `DOT_NPMRC:` empty; `leak_check` and `auth_errors` empty | only the two cancel annotations | none | pass | cancelled by hand after `Run Formatter Check`, during `Run Linter` (scan out of scope, §4 T3) |
| T4 | 47162290941 | `fe-pr-snapshot.yml@3fd97e8`; `Cache not found` (cache `11524905214` deleted first), `npm ci` added 3302 packages via `~/.npmrc` (step env `JFROG_TOKEN: ***`, `DOT_NPMRC:` empty); then in the same job 27× dist `.npmrc` with `_authToken=${JFROG_TOKEN}` + `Publishing as JFrog user`, `"authMode":"TOKEN"`, 27 `+ @cplace-next/` lines = 27 tarballs (AQL); `leak_check` and `auth_errors` empty | none | `0.0.0-test-34294-pr-token-6` ×27 (to be deleted by T5) | pass | label `snapshot` on PR #6 |
| T5 | 47190908837 | `fe-pr-close.yml@3fd97e8`; install part as specified: `Cache not found` (cache `11528358084` deleted first), `npm ci` added 3302 packages, step env `JFROG_TOKEN: ***`, `DOT_NPMRC:` empty; 27× token dist `.npmrc`, `"authMode":"TOKEN"`, 27× `Deleted artifact from Jfrog`; `leak_check` and `auth_errors` empty. **But AQL still holds 2 of the 27** (`cf-devkit`, `create-cplace-workspace`), unchanged after 4 min, still listed in their npm metadata with `latest-pr-snapshot` → that version | none | `0.0.0-test-34294-pr-token-6`: 25 deleted, 2 left (`cf-devkit`, `create-cplace-workspace`; delete at teardown) | pass | deviation D3, accepted by the user. Run `success`; branch `test/34294-pr-token` deleted |
| T6 | 47194736740 | `fe-cleanup-snapshots.yml@3fd97e8`; step env `JFROG_TOKEN: ***`, `DOT_NPMRC:` empty; the `CleanupSnapshots` search ran through the generated `~/.npmrc` **without E404** (D2 gone): 21 packages searched, 2008 snapshot candidates ≥ 4 months old (from the `cplace-npm` virtual), each checked with `npm show` against `cplace-npm-test` with the token dist `.npmrc` (21 printouts) → 2008× `does not exist in the registry. Skipping deletion`; no `npm unpublish`; `leak_check` and `auth_errors` empty | none | none (AQL 531 before and after) | pass | the cleanup step took 23 min (2008 lookups); see the After-the-Last-Push note in plan.md |
| B1a | 47311498541 | push of an empty commit on `BR` after the caller edit (`f251621`); all reusables `@aac8fa4`; nested `install-deps`: `Cache not found`, `npm ci` added 3302 packages, step env `JFROG_TOKEN: ***`, `DOT_NPMRC: ***`; `release` job: the same env, cache hit; NO-RELEASE (`No projects are affected since version/26.4.13`); `leak_check` and `auth_errors` empty | one `notice` `DOT_NPMRC is passed but ignored …` on `install-deps` and on `release` | none | pass | first attempt 47297643979 failed at startup (rebase note above); observation O1 |
| B1 | 47314723410 | forced dispatch on `BR`; install as in B1a (notice on `install-deps` and `release`); publish phase: 26× token dist `.npmrc`, 26 `+ @cplace-next/…@26.4.14` under `release-26.4-pending`; **promote failed**: first `npm dist-tag add @cplace-next/cf-e2e-testing-sdk@26.4.14 release-26.4 --registry=<JFROG_URL>` → E401; `Unpublish the incomplete release` failed too (`npm show` E401) | notice ×2, failure ×2 | `26.4.14`: 23 tarballs left, `release-26.4-pending` → 26.4.14, `release-26.4` still 26.4.13, no tag | fail | D4; superseded by B1r. The 23 leftover `26.4.14` tarballs were deleted by exact path (user decision), AQL 0 |
| B1r | 47321844455 | forced dispatch on `BR` after the D4 fix (`TEST_BRANCH` `e8519c4`, `BR` cache `11567342837` deleted first); nested `install-deps`: `Cache not found`, 3302 packages, both secrets `***`; `release`: 27 published under `release-26.4-pending` (token dist `.npmrc`), `Restoring the dist .npmrc of cf-e2e-testing-sdk` and `… cf-frontend-sdk` (the two rebuilt libraries), 27× `+release-26.4`, tag `version/26.4.14` pushed, no tag-triggered run; `leak_check` and `auth_errors` empty | one `notice` on `install-deps` and on `release` | `26.4.14` ×27 (kept), `release-26.4` → 26.4.14, no `-pending` left | pass | D1: `github-release` skipped (pre-existing, `RUN_E2E: false`). `BR` caller then restored byte-identically to `d5b628a55` (commit `a3b93b0`) |
| B2 | 47327816634 | `push_main.yaml` `install-deps` with `JFROG_TOKEN` and `DOT_NPMRC` (clone `main` push); `fe-install-deps.yml@e8519c4`; `Cache not found` (no `main` cache left after T3's cancel), `npm ci` added 3302 packages; step env `JFROG_TOKEN: ***`, `DOT_NPMRC: ***`; `leak_check` and `auth_errors` empty; all 6 jobs `success` | exactly one `notice` `DOT_NPMRC is passed but ignored …` on `install-deps`, no `warning` | none (snapshot: 0 projects) | pass | |
| L1 | 47333497217 | `push_main.yaml` `install-deps` with `DOT_NPMRC` only; `fe-install-deps.yml@e8519c4`; `Cache not found` (cache `11571970962` deleted first), `npm ci` added 3302 packages through the verbatim `DOT_NPMRC`; step env `JFROG_TOKEN:` empty, `DOT_NPMRC: ***`; `leak_check` and `auth_errors` empty; all 6 jobs `success` | exactly one `warning` `DOT_NPMRC is deprecated. Pass JFROG_TOKEN instead, …` on `install-deps` | none (snapshot: 0 projects) | pass | |
| L2 | 47337060364 (snapshot), 47340732989 (close) | PR #7 from `test/34294-pr-legacy` (lockfile newline; `pull_request_snapshot.yaml` with `DOT_NPMRC` and `JFROG_BASE64_TOKEN`, no `JFROG_TOKEN`); `fe-pr-snapshot.yml@e8519c4`: `Cache not found`, `npm ci` added 3302 packages through `DOT_NPMRC` (step env `JFROG_TOKEN:` empty, `DOT_NPMRC: ***`), then in the same job `"authMode":"LEGACY"` and 27 published (printout masked by `DOT_NPMRC`, as in LT93 L2); `leak_check` and `auth_errors` empty. Close (token caller on `MB`): 27× token dist `.npmrc`, 27× `Deleted artifact` | snapshot: one `warning` `DOT_NPMRC is deprecated …` and one `warning` `JFROG_BASE64_TOKEN is deprecated …`; close: none | `0.0.0-test-34294-pr-legacy-7`: 25 deleted, 2 left (`cf-devkit`, `create-cplace-workspace`, D3; delete at teardown) | pass | branch deleted |
| N1 | 47341298154 | `push_main.yaml` `install-deps` without a `secrets:` block; the run **started** (no `Secret … is required` startup failure); `install-deps` `failure` at `Use .npmrc`, `Install modules` skipped (no `npm ci` line in any log), `build` and `snapshot` skipped; `leak_check` empty | one `failure` `No npm credentials: pass the JFROG_TOKEN secret …` (plus the generic exit-code annotation) | none | pass | caller restored to `JFROG_TOKEN` only afterwards |

**Summary:** 12 pass (T1–T6, B1a, B1r, B2, L1, L2, N1), 1 superseded fail (B1, D4, fixed and proven by B1r). T5 and L2 with the accepted test-environment deviation D3. D2 is gone (T6). Every reusable that runs `use-npmrc` ran in token mode with a cache miss, the four input cases behaved as specified, and no log contains the token or the generated `~/.npmrc`.

Additional observations (all `success`): `BR` caller restore 47326223536 (on `@test/PFM-ISSUE-33676-bot-identity`, NO-RELEASE), `MB` caller restore to token only after N1 47341628063.

Observations:
- **O1: the notice's advice does not fit `secrets: inherit` callers** (B1a). Its text says "Remove the DOT_NPMRC line from this caller", but an inherit caller has no such line; the notice will appear on every release-flow run in each FE repo until the repository secret `DOT_NPMRC` is deleted (cleanup ticket). Raised with the user at the Phase 5 checkpoint.

Deviations:
- **D4 (fixed, 34294 regression): promote and failure cleanup lose their credentials once nx rebuilds a published library** (B1; `$OUT/B1/run-47314723410`). After `cf-e2e-testing-sdk` is published, nx restores it from its local cache as a dependency of `cf-frontend-sdk` (`cf-e2e-testing-sdk:build [local cache]`), which rewrites `dist/libs/cf-e2e-testing-sdk/` without the dist `.npmrc` the tool wrote. `promote()` and the cleanup's `packageExists()` run in that directory with `--registry=<JFROG_URL>`, so npm has only `~/.npmrc`. Before 34294 that was `DOT_NPMRC`, which also held credentials for the publish registry and silently covered the gap (34293's T4 promote passed); the generated file authenticates only the `cplace-npm` virtual (design Decision 3), so the request is anonymous → E401. In production every release whose published libraries are rebuilt as dependencies would fail the same way at merge.
  **Fix** (user's choice, commit "PFM-ISSUE-34294 - Restore the dist .npmrc before promote and delete when a rebuild removed it"): `NxProject.restoreNpmrcInDist()` rewrites the missing dist `.npmrc` before `promote()`, and `deleteArtifact()` writes it whenever it is missing. Proven by B1r.
- **D3, test environment, accepted by the user on 2026-12-03: the PR-close unpublish leaves `cf-devkit` and `create-cplace-workspace`** (T5;
  `$OUT/T5/run-47190908837`). Both are libraries with their own `package.json` that take the dist-missing path
  of `NxProject.deleteArtifact`. `setVersionOrGeneratePackageJsonInDist` throws ENOENT reading the not yet
  existing dist `package.json`, catches it, and writes the **source** manifest (version `0.0.1`, no
  `publishConfig`) to dist. `npm unpublish @cplace-next/<p>@0.0.0-test-34294-pr-token-6 --force` then prints
  `- @cplace-next/<p>@…` (success) and a warning about the source `package.json` (`cf-devkit@0.0.1 No bin file
  found`), but the version stays in `cplace-npm-test`. The other 25 projects (apps without their own
  `package.json`) are deleted. The 34293 close runs (45576981303, 45597704246) processed 16 projects that did not
  include these two, so history cannot say whether this predates 34294. The only 34294 influence on that step is
  `~/.npmrc` (now `registry=` the `cplace-npm` virtual with the token).
  User's explanation: without `publishConfig` the unpublish goes to the default registry, the `cplace-npm`
  virtual (production), where these test versions never existed, so nothing is deleted there. In production
  `JFROG_URL` is the virtual's own deployment target, so the clone's split between `cplace-npm-test` and the
  default registry does not exist there. Read-only check: the production packuments of both packages
  (`/api/npm/cplace-npm/@cplace-next%2F<p>`) were last modified at 15:00–15:02Z, before T5 (20:08Z), and contain no
  `34294` version. The two leftovers in `cplace-npm-test` go to teardown (exact-path delete, stop).

---

## 8. Teardown

**Deferred until `FB` is merged** (plan "After the Last Push"). Stop before each step (LT 4.3). Tags, releases and
release tarballs created here stay unless the user decides otherwise; PR-snapshot versions are deleted inside
T5 and L2.

1. **Callers on `MB`.** After the merge, point every caller from §2.4 S2 back to `@master` with `JFROG_TOKEN` and
   no `DOT_NPMRC`. Before the merge this is not possible, because `@master` still requires `DOT_NPMRC`.
   `push_main.yaml`'s `fe-build`/`fe-snapshot` refs belong to the 34282/34293 teardowns.
2. **Caller on `BR`.** Restored after B1r (commit `a3b93b0`, byte-identical to `d5b628a55`, `@test/PFM-ISSUE-33676-bot-identity`). Done.
3. **Test branch.** Delete `TEST_BRANCH` in `github-actions` only once no clone caller references it (a
   contents grep for `@test/PFM-ISSUE-34294` on `MB` and `BR` is empty). Pushing the deletion is a stop.
4. **Secrets.** Unchanged: the clone keeps `JFROG_TOKEN` and `DOT_NPMRC`.
5. **Throwaway branches.** `test/34294-pr-*` are deleted inside their cases; verify none is left.
6. **D3 leftovers.** Delete by exact path (stop): `@cplace-next/cf-devkit` and `@cplace-next/create-cplace-workspace` at `0.0.0-test-34294-pr-token-6` and `0.0.0-test-34294-pr-legacy-7` (four tarballs; their `latest-pr-snapshot` tags point at them). `26.4.14` (B1r) stays, like the earlier test releases.
