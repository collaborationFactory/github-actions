# FE 2.0 Authentication Rollout and Workflow Unification (PFM-ISSUE-33678 + 34960) Implementation Plan

## Overview

Fix the FE workflow templates in github-actions. Then bring the default branch of the 14 `frontend-product` repos to
the canonical `fe-*.yml` set: `JFROG_TOKEN` and `GITHUB_TOKEN` only, and one release flow. Give cplace-e2e the same
credential switch. Migrate the workflows that read `DOT_NPMRC` directly, delete the secrets that no branch uses, and
record the technical-user inventory. Release branches are never edited.

## Current State Analysis

- No repo has adopted the epic changes. Every default branch still passes `DOT_NPMRC`/`JFROG_BASE64_TOKEN`, calls
  `fe-tag.yml` and the deprecated `fe-release.yml`, and 4 repos pass `GIT_USER*` (research §2).
- Live default-branch file lists (checked 2026-12-11) match research §A:
  - Set A `fe-*.yml`: 2lforge-toolbar, 2lforge-trees, citizen-ai, dataciders, lowcode, paw (plus 2 `cron_*.yaml`),
    project-planning, remote-filesystem, resource-management, time-bounded-values.
  - Set B: office-reports, workflow (`push_main`, `pr_open`, `pr_snapshot`, `pr_close`, `licenses`,
    `cron_cleanup_snapshots`, `cron_check_upmerge`, `push_release`, `tag_pushed`, all `.yml`).
  - Set C: cplace-fe (`.yaml` set).
  - Set D: loomeo (`main`, `pr`, `pr-snapshot`, `pr-close`, `release`, `tag_pushed`).
- The templates have defects (research §B, "Template defects"):
  - `.github/workflow-templates/fe/fe-pr.yml:40-42` passes `GHA_REF`/`GHA_BASE` to `fe-code-quality.yml`, which
    declares neither (`.github/workflows/fe-code-quality.yml:4-28`).
  - No Sonar token is passed, there is no sonar-scan template, and there is no `-beta` option.
  - The licenses template hard-codes `CUSTOM_LICENSES_JSON`, the e2e job ids are inconsistent, and some comments and
    names are wrong.
- `SONAR_CLOUD_TOKEN` is an org secret visible only to the Sonar repos. For example it is visible to
  remote-filesystem and not to toolbar, time-bounded-values or loomeo. `fe-code-quality.yml:92-113` skips Sonar when
  the token is empty, so a template that always passes the token is safe everywhere.
- A missing `CUSTOM_LICENSES_JSON` file is tolerated: cplace-fe `libs/cf-frontend-licenses/src/lib/cf-frontend-licenses-lib.util.ts:23-31`
  catches the read error and the list stays `[]`.
- cplace-e2e master's `package-lock.json` resolves all 425 entries through
  `cplace.jfrog.io/artifactory/api/npm/cplace-npm`. The `replace-registry-host=never` line from `use-npmrc` is
  therefore a no-op there.
- cplace-fe storybook (`deploy_storybook.yaml:70-73,98,114` on `main`) writes `~/.npmrc` via `use-npmrc@master` and
  passes the raw secret as `DOT_NPMRC_CONTENT`. `tools/storybook/services/NpmService.ts:18-30` writes that content
  to the repo-root `.npmrc` of each version branch.
- `actionlint` is installed locally (`~/go/bin/actionlint`).

## Desired End State

- github-actions master carries corrected FE templates (including `fe-sonar-scan.yml`) and a README section
  "FE repository layout".
- The default branch of each of the 14 product repos has:
  - only the canonical caller files, named `fe-main`, `fe-pr`, `fe-pr-snapshot`, `fe-pr-close`, `fe-licenses`,
    `fe-cleanup-snapshots`, `fe-release`, plus `fe-sonar-scan` and `fe-check-upmerge` where the repo has those roles
  - the template's workflow `name:`s and job ids
  - the deviations recorded in this plan's per-repo table, and none beyond them
  - repo-local workflows kept as they are
- No default branch of the 15 repos references `DOT_NPMRC`, `JFROG_BASE64_TOKEN`, `GIT_USER` or `GIT_USER_TOKEN`
  anywhere under `.github/`. cplace-fe storybook's `DOT_NPMRC_CONTENT` env var (Phase 7) is not the secret and
  stays.
- Every PR caller keeps a job named `PR Checks`.
- Secrets that no branch uses are deleted. `inventory.md` lists every identity and every remaining legacy secret
  with its "deletable when" condition.
- Verify with `verify-fe-repo.sh` on each default branch, plus the per-repo run evidence in `rollout-log.md`.

### Key Discoveries:
- `fe-release-flow.yml:47-72` guard: an old `fe-release|fe-tag.yml@` caller anywhere on the branch fails the run.
  The release swap must be in one commit.
- `fe-pr-snapshot.yml:25` runs only with the PR label `snapshot`.
- `write-npmrc.sh:33-49`: with `JFROG_TOKEN` set, `DOT_NPMRC` is ignored with a `::notice::`; with only `DOT_NPMRC`
  it emits a `::warning::`. These two strings are what the "no `use-npmrc` warnings" check looks for.
- Org ruleset `product-fe` requires only `PR Checks` (research §D). Renaming files and other jobs breaks no
  required check.
- cplace-fe `pull_request.yaml:212-216` gates `PR Checks` on `[build, code-quality, e2e, repo-checks]`, and its jobs
  carry `actions: write` "for cancel-workflow-action". No reusable uses that action any more (research §B).
- cplace-e2e `auto-pr-upmerge.yml:34` and `frontend-upmerge.yml:20` call cplace-gh-workflows with
  `secrets: inherit`. Whether `PAT_TOKEN` is unused depends on those reusables too.

## What We're NOT Doing

- Editing any `release/*` branch in any repo, or pushing test commits to a shared `release/*` tip.
- Removing the deprecated reusable fallbacks, making `JFROG_TOKEN` required, or deleting `fe-tag.yml` and the
  deprecated `fe-release.yml` (cleanup ticket).
- Deleting a secret that any branch of the repo still references.
- frontend-project and untyped `-fe` repos (34960 follow-up), the FE skeleton (35053), and per-job least privilege
  (35504).
- Moving lowcode's `check-upmerges.yml` to `fe-check-upmerge` without its owner's agreement.
- Adding `fe-check-upmerge` to a repo whose owner has not opted in.
- Enabling e2e in loomeo or dataciders, and changing repo-local workflows (assigners, lowcode's PR automation,
  `auto-pr-upmerge`) beyond their credentials.
- Tag rulesets, the epic AC1 wording, and the Shared Source Environment docs (33677).

## Implementation Approach

Templates first, then repo by repo. Each repo gets one PR on its default branch, on the branch
`improvement/PFM-ISSUE-33678-Roll-out-new-authentication-setup-across-FE`. The PR is built from the recipe below and
checked by `verify-fe-repo.sh`. It is verified on the PR branch (PR caller types and a test PR), and after the merge
on the default branch (main snapshot, forced release dispatch).

The pilot's draft PR runs the copied templates before the template PR merges. That is the first end-to-end
integration.

Progress, run links and measurements go into `rollout-log.md` in this spec folder. Nothing secret goes there.

The spec documents are committed in two places. `research.md`, `design.md` and `plan.md` go with the template PR
(Phase 1). `rollout-log.md`, `inventory.md`, the ticked `plan.md` and any README follow-ups go with a final
github-actions PR (Phase 9), which is the branch's last push.

Decisions settled here (deferred by the design):

- **Open PRs:** our PRs merge first. Owners of conflicting open PRs are told before each PR is opened, and they
  rebase afterwards (user, 2026-12-11). This includes cplace-fe #2863 and its 26 workflow PRs, paw #173/#159/#197,
  remote-filesystem #77, resource-management #254 and cplace-e2e #1750.
- **Tooling:** a checklist (the recipe) plus `verify-fe-repo.sh`. There is no generator script.
- **Unused-secret check:**
  - `git grep` for the secret name over every remote branch of the repo, under `.github/`.
  - For every `secrets: inherit` caller found on any branch, the called reusable's ref is also grepped.
  - A secret is deletable only if both come back empty.
- **cplace-e2e lockfile:** checked above (all entries on `cplace-npm`). Phase 8 re-counts it and runs a local
  `npm ci` with the generated npmrc.
- **Storybook npmrc:** workflow-only change. `use-npmrc` gets `jfrog-token`, and the two deploy steps set
  `DOT_NPMRC_CONTENT="$(cat ~/.npmrc)"` inline. The tooling is unchanged.
- **JFrog request for cplace-e2e:** filed by the user in Phase 0. cplace-e2e is migrated last.
- **Owner questions:** lowcode's check-upmerge, `fe-check-upmerge` opt-ins, and dataciders' licenses file. They are
  asked in each PR description; today's behaviour stays until the owner answers.
- **Branch-off:** 27.1 is cut for github-actions and the FE repos at the same time. The rollout is planned against
  that date.

### Per-repo recipe (applied in Phases 2–6)

On a fresh branch from the repo's default branch (`git fetch origin && git switch -c <branch> origin/<default>`):

1. **List open PRs touching workflows:** `gh pr list -R collaborationFactory/<repo> --state open --json number,title,files --jq '.[] | select(any(.files[]; .path | startswith(".github/workflows"))) | "\(.number) \(.title)"'`.
   Record them in `rollout-log.md` and notify their authors.
2. **Release swap, in one commit:**
   - add `.github/workflows/fe-release.yml` from the template
   - delete the old release caller and the tag-push caller
   - for repos without e2e, uncomment `RUN_E2E: false`
3. **Rename or replace** every other template-role caller with the template file (names from the table below),
   including the workflow `name:` and job ids.
4. **Re-apply only the repo's deviations** (table below) on top of the template content.
5. **Permissions:** the template's 4-key block, not `write-all`. cplace-fe keeps its per-job structure (Phase 6).
6. **Repo-local workflows:** change only their npm credentials, where the phase says so.
7. **References to renamed files:** run `git grep -nE '<old file names>|workflow_run' -- .github README.md` and fix
   every hit (workflow READMEs, `workflow_run` triggers).
8. **Verify:** run `bash <github-actions>/specs/2026-12-10_PFM-ISSUE-33678_fe-auth-rollout/verify-fe-repo.sh .`.
   It must pass.
9. **Open the PR** with the description block below.
10. **Pre-merge verification** on the PR branch:
    - The PR's own `Frontend Pull Request CI` is green, including `PR Checks`.
    - Add the label `snapshot`: `Frontend Pull Request Snapshot CI` is green and publishes.
    - Open a throwaway test PR `test/PFM-ISSUE-33678-callers` based on the migration branch, with a whitespace-only
      change to `package.json`: `Frontend Licenses CI` is green. Close it: `Frontend Pull Request Close CI` is green.
      Then delete the branch.
    - In none of these runs does a log contain `DOT_NPMRC is deprecated` or `DOT_NPMRC is passed but ignored`. Check
      with `gh run view <id> -R <repo> --log | grep -cE 'DOT_NPMRC is (deprecated|passed but ignored)'`, which must
      print `0`.
11. **After the merge**, on the default branch:
    - The `Frontend Main CI` run of the merge commit is green and its `snapshot` job publishes.
    - `gh workflow run fe-release.yml -R collaborationFactory/<repo> --ref <default> -f force=true`: the run is green,
      `guard` passes, and a default-line snapshot of all projects is published. Record the e2e duration.
    - Where the repo has `fe-sonar-scan.yml`: `gh workflow run fe-sonar-scan.yml --ref <default>` is green.
    - Where it has `fe-check-upmerge.yml`: the next daily run is green.
12. **Record** in `rollout-log.md`: PR link, run links, the open PRs notified, and e2e duration.

**PR description block** (copied into every per-repo PR):

```markdown
PFM-ISSUE-33678 / PFM-ISSUE-34960 — FE workflows on the new authentication setup and canonical names.

- JFrog: `JFROG_TOKEN` only (no `DOT_NPMRC`, `JFROG_BASE64_TOKEN`). GitHub: `GITHUB_TOKEN` and the bot identity (no `GIT_USER*`).
- Release: one `fe-release.yml` caller (`fe-release-flow`), replacing the old release + tag-push callers.
- Names and content: the github-actions templates (`.github/workflow-templates/fe/`). Deviations in this repo: <list>.
- Release branches are unchanged; they keep their old callers and secrets until they leave support.

**Upmerges from release/26.4 and older:** a conflict on a renamed or deleted workflow file is resolved by keeping
this branch's state (the deletion). A re-added old release caller makes `Frontend Release CI` fail in `guard`.

**Questions for the owner:** <only where listed in the per-repo table>
```

### Per-repo table

Old → new names are listed only where they differ. `sonar` means: rename `sonar-scan.yml` → `fe-sonar-scan.yml`,
make `SONAR_PROPERTIES` identical in `fe-pr.yml` and `fe-sonar-scan.yml` (multi-line block), and keep the repo's own
exclusions.

| Repo | Default | Renames / deletions | Deviations kept | Roles added | Owner questions |
|---|---|---|---|---|---|
| cplace-remote-filesystem-fe | master | delete `fe-tag-pushed.yml`; sonar | Sonar properties. Fix `sonar-scan.yml:10`: its 3 properties joined by `;` on one line become separate lines | — | upmerge opt-in |
| cplace-project-planning-fe | master | delete `fe-tag-pushed.yml`; sonar | Sonar properties (unify the PR and scan lists); `bryntum-update.yml` | `fe-cleanup-snapshots.yml` | upmerge opt-in |
| cplace-2lforge-toolbar-fe | master | delete `fe-tag-pushed.yml` | — | — | upmerge opt-in |
| cplace-2lforge-trees-fe | master | delete `fe-tag-pushed.yml` | — | — | upmerge opt-in |
| cplace-citizen-ai-fe | master | delete `fe-tag-pushed.yml` | `pull_request_assigner.yml` (repo-local) | — | upmerge opt-in |
| cplace-dataciders-portfolio-management-fe | main | delete `fe-tag-pushed.yml` | `RUN_E2E: false`; `CUSTOM_LICENSES_JSON: cplace-foss-list.json` | — | licenses file; e2e before release; upmerge opt-in |
| cplace-resource-management-fe | master | delete `fe-tag-pushed.yml`; sonar | Sonar properties (unify the PR and scan lists) | `fe-cleanup-snapshots.yml` | upmerge opt-in |
| cplace-time-bounded-values-fe | master | delete `fe-tag-pushed.yml` | — | — | upmerge opt-in |
| cplace-lowcode-widget-builder-fe | master | delete `fe-tag-pushed.yml`; sonar | Sonar properties; `CUSTOM_LICENSES_JSON`; `check-upmerges.yml` (cplace-gh-workflows) and its other repo-local workflows; drop `actions: write` | — | move to `fe-check-upmerge`? |
| cplace-paw-fe | master | delete `fe-tag-pushed.yml`; `cron_check_upmerge.yaml` → `fe-check-upmerge.yml` (drop `GIT_USER*`); `cron_cleanup_snapshots.yaml` → `fe-cleanup-snapshots.yml`; sonar | Sonar properties; `pull_request_assigner.yaml` | — | — |
| cplace-office-reports-fe / cplace-workflow-fe | master | `push_main` → `fe-main`; `pr_open` → `fe-pr`; `pr_snapshot` → `fe-pr-snapshot`; `pr_close` → `fe-pr-close`; `licenses` → `fe-licenses`; `cron_cleanup_snapshots` → `fe-cleanup-snapshots`; `cron_check_upmerge` → `fe-check-upmerge` (drop `GIT_USER*`); `push_release` + `tag_pushed` → `fe-release` | `request_assigner.yaml` | — | — |
| cplace-loomeo-fe | main | `main` → `fe-main` (no `e2e` job); `pr` → `fe-pr` (no `e2e` job, `pr-checks` needs `[build, code-quality]`); `pr-snapshot` → `fe-pr-snapshot`; `pr-close` → `fe-pr-close`; `release` + `tag_pushed` → `fe-release` | `RUN_E2E: false`; no e2e jobs | `fe-licenses.yml`, `fe-cleanup-snapshots.yml` | e2e; upmerge opt-in |
| cplace-fe | main | Phase 6 table | Phase 6 | — | — |

A repo whose owner opts in to the upmerge check gets `fe-check-upmerge.yml` from the template in a follow-up commit
on the same PR if the answer comes before the merge, or else in a separate small PR. Either way it is recorded in
`rollout-log.md`.

## Phase 0: Preparation

### Overview
Clear the gates that block the repo PRs: token read checks, the cplace-e2e identity request, the open-PR survey,
and the branch-off date.

### Changes Required:

#### 1. Rollout log
**File**: `specs/2026-12-10_PFM-ISSUE-33678_fe-auth-rollout/rollout-log.md`
**Changes**: new file with these sections:
- header: 27.1 branch-off date, JFrog request reference for cplace-e2e
- token-check table: the 14 repos plus cplace-e2e, with columns read, install, verdict, note (same columns as
  34294 `live-test-plan.md` §5)
- open PRs per repo
- one section per repo: PR, runs, durations, notes

#### 2. Token checks (the user, locally, each repo's own token)
- Read check: `curl -s -o /dev/null -w '%{http_code}' -H "Authorization: Bearer $TOKEN" https://cplace.jfrog.io/artifactory/api/npm/cplace-npm/@cplace-next%2fcf-frontend-sdk`
  must return `200`. For project-planning-fe, also `@bryntum%2fgantt`.
- Install check, per identity group: in a clean checkout of one repo per group,
  `HOME=$(mktemp -d) JFROG_TOKEN=$TOKEN bash <github-actions>/.github/actions/use-npmrc/write-npmrc.sh`, then
  `npm ci` with that `HOME`.
- The token is never written to a file in any repository or log.

#### 3. JFrog request
The user files the request with a JFrog admin:
- a read-only `svcusr_*` identity for cplace-e2e, with read on `cplace-npm`
- its reference token, to be stored as cplace-e2e repo secret `JFROG_TOKEN`

#### 4. Announcement
- Post the rollout order and the "our PR first, rebase afterwards" rule to the FE squad channel. The user names the
  channel; read its topic before posting.
- Comment on each open PR listed in step 1 of the recipe when its repo comes up.

### Success Criteria:

#### Automated Verification:
- [x] `rollout-log.md` exists, and its token table has a `pass` verdict for all 14 `-fe` repos, or a `fail` with a
      recorded fix and a re-check `pass`: `grep -cE '\| (pass|fixed, pass) \|' rollout-log.md` = 14
- [x] ~~The 27.1 branch-off date and the JFrog request reference are filled in the `rollout-log.md` header~~ —
      dropped by the user (2026-12-11): branch-off, the JFrog request and the announcement are the user's, not tracked
      in the log
- [x] **HUMAN CHECKPOINT**: Call `AskUserQuestion` now with the question: "Phase 0 complete. Summary: token checks recorded for all 14 FE repos, cplace-e2e JFrog identity requested, branch-off date recorded. Please review rollout-log.md and reply 'yes' to continue to Phase 1." Do NOT proceed until the user explicitly approves. This checkpoint cannot be skipped or pre-checked.

#### Manual Verification:
None.

---

## Phase 1: github-actions template fixes

### Overview
One github-actions master PR (branch `improvement/PFM-ISSUE-33678-Roll-out-new-authentication-setup-across-FE`). It
makes every template copyable verbatim, adds the sonar-scan template, documents the canonical layout, and adds the
verification script. It also carries `research.md`, `design.md` and this `plan.md`. Its templates are proven by the
Phase 2 pilot draft PR **before** this PR merges.

### Changes Required:

#### 1. PR template: Sonar and the stale inputs
**File**: `.github/workflow-templates/fe/fe-pr.yml`
**Changes**: replace the `code-quality` job (`:37-42`); add a blank line before `e2e`.

```yaml
  code-quality:
    needs: install-deps
    uses: collaborationFactory/github-actions/.github/workflows/fe-code-quality.yml@master
    # Repos with SonarCloud only: the same SONAR_PROPERTIES value as in fe-sonar-scan.yml.
    # with:
    #   SONAR_PROPERTIES: |
    #     sonar.exclusions=**/*.spec.ts,**/*e2e/**
    secrets:
      # Sonar runs only where this org secret is visible to the repo; elsewhere it is empty and skipped.
      SONAR_CLOUD_TOKEN: ${{ secrets.SONAR_CLOUD_TOKEN }}

```

Also add a comment above `pr-checks`:

```yaml
  # The org ruleset requires the check "PR Checks": keep this job name. Repos without e2e drop it from needs.
```

#### 2. Main template: job id and Percy comment
**File**: `.github/workflow-templates/fe/fe-main.yml`
**Changes**:
- rename job `e2e-tests` → `e2e`, the same as `fe-pr.yml`
- delete the misleading comment at `:30`
- put the `fe-pr.yml` comment above `PERCY_TOKEN`: "PERCY_TOKEN is optional, and it should only be provided in case
  you want to use Cypress with Percy"

#### 3. Release template: the `-beta` option
**File**: `.github/workflow-templates/fe/fe-release.yml`
**Changes**: under `branches:`:

```yaml
    branches:
      - 'release/*'
      # - '!release/*-beta' # only for repos with beta release lines that must not be released
```

#### 4. Licenses template: optional custom list
**File**: `.github/workflow-templates/fe/fe-licenses.yml`
**Changes**: replace `:23`:

```yaml
      # Only if the repo has a custom licenses list, e.g. custom-licenses/custom-licenses.json:
      # CUSTOM_LICENSES_JSON: custom-licenses/custom-licenses.json
```

#### 5. New sonar-scan template
**File**: `.github/workflow-templates/fe/fe-sonar-scan.yml`
**Changes**: new file:

```yaml
name: 'Frontend Sonar Scan'
on:
  workflow_dispatch:

permissions:
  contents: read

jobs:
  code-quality:
    uses: collaborationFactory/github-actions/.github/workflows/fe-sonar.yml@master
    with:
      # The same value as SONAR_PROPERTIES of the code-quality job in fe-pr.yml.
      SONAR_PROPERTIES: |
        sonar.exclusions=**/*.spec.ts,**/*e2e/**
    secrets:
      SONAR_CLOUD_TOKEN: ${{ secrets.SONAR_CLOUD_TOKEN }}
      JFROG_TOKEN: ${{ secrets.JFROG_TOKEN }}
```

#### 6. Reusable names
**File**: `.github/workflows/fe-licenses.yml`
**Changes**: `:1` → `name: Frontend Licenses Workflow`.

**File**: `.github/workflows/fe-check-upmerge.yml`
**Changes**: `:1` → `name: Check whether upmerge is necessary on a CRON Schedule`.

**File**: `.github/workflows/fe-cleanup-snapshots.yml`
**Changes**: declare the optional input `GHA_REF` (string, default `''`) that the checkout step already reads. Behaviour
is unchanged; actionlint flagged the undeclared input (added at the Phase 1 mismatch stop, the user, 2026-12-11).

#### 7. README: FE repository layout
**File**: `README.md`
**Changes**: a new `### FE repository layout` section after `### Migration steps` (`:44-67`), containing:
- the canonical file table: template file → role → required/optional (`fe-sonar-scan`, `fe-check-upmerge`
  optional)
- the rule "copy the template; deviations only as listed in the PR, e.g. `RUN_E2E: false`, Sonar properties,
  custom `pr-checks` needs, `CUSTOM_LICENSES_JSON`"
- the `PR Checks` contract
- the upmerge rule: "a conflict on a renamed or deleted workflow file is resolved by keeping the default-branch
  state; a re-added old release caller fails `guard`"

#### 8. Verification script (new pattern: review this sample before Phase 2)
**File**: `specs/2026-12-10_PFM-ISSUE-33678_fe-auth-rollout/verify-fe-repo.sh`
**Changes**: new file. It is a spec-folder helper, not shipped tooling.

```bash
#!/usr/bin/env bash
# Checks a FE repo checkout against the PFM-ISSUE-33678 / 34960 target shape.
# Usage: verify-fe-repo.sh <repo-dir> [--allow <workflow-file>]...
#   --allow: a repo-local workflow that may still reference DOT_NPMRC (cplace-fe between Phase 6 and 7 only).
set -euo pipefail

dir=$1; shift
allow=()
while [[ $# -gt 0 ]]; do [[ $1 == --allow ]] && allow+=("$2") && shift 2 || { echo "unknown arg $1"; exit 2; }; done
wf="$dir/.github/workflows"
fail=0
err() { echo "FAIL: $*"; fail=1; }

# 1. no legacy credentials
while IFS= read -r hit; do
  file=${hit%%:*}; base=$(basename "$file")
  [[ " ${allow[*]} " == *" $base "* ]] || err "legacy secret: $hit"
done < <(grep -nE '\bDOT_NPMRC\b|JFROG_BASE64_TOKEN|GIT_USER' "$wf"/*.y*ml 2>/dev/null || true)

# 2. no old release callers (same pattern as the fe-release-flow guard)
old=$(grep -lE '^[^#]*github-actions/\.github/workflows/(fe-release|fe-tag)\.yml@' "$wf"/*.y*ml 2>/dev/null || true)
[[ -z $old ]] || err "old release callers: $old"

# 3. every caller of a github-actions FE reusable has a canonical name
canonical='fe-main.yml fe-pr.yml fe-pr-snapshot.yml fe-pr-close.yml fe-licenses.yml fe-cleanup-snapshots.yml fe-check-upmerge.yml fe-release.yml fe-sonar-scan.yml'
for f in $(grep -lE 'collaborationFactory/github-actions/\.github/workflows/fe-' "$wf"/*.y*ml); do
  [[ " $canonical " == *" $(basename "$f") "* ]] || err "non-canonical caller name: $(basename "$f")"
done
[[ -f $wf/fe-release.yml ]] && grep -q 'fe-release-flow.yml@' "$wf/fe-release.yml" || err "fe-release.yml does not call fe-release-flow"

# 4. required check and permissions
grep -qE '^\s+name: PR Checks\s*$' "$wf/fe-pr.yml" || err "fe-pr.yml has no job named 'PR Checks'"
wa=$(grep -lE '^permissions:\s*write-all' "$wf"/*.y*ml 2>/dev/null || true)
[[ -z $wa ]] || err "write-all: $wa"

# 5. syntax
actionlint "$wf"/*.y*ml || err "actionlint"

[[ $fail -eq 0 ]] && echo "OK: $dir" || exit 1
```

`shellcheck` must pass on the implemented script.

### Success Criteria:

#### Automated Verification:
- [x] Templates lint clean: `actionlint .github/workflow-templates/fe/*.yml`
- [x] Reusables lint clean: `actionlint .github/workflows/fe-*.yml`
- [x] No template passes `GHA_REF`/`GHA_BASE` to code-quality: `grep -n -A4 'fe-code-quality.yml' .github/workflow-templates/fe/fe-pr.yml | grep -c GHA_` = 0
- [x] No template references a deprecated secret: `grep -rnE 'DOT_NPMRC|JFROG_BASE64_TOKEN|GIT_USER' .github/workflow-templates/fe/` is empty
- [x] The script lints clean: `shellcheck specs/2026-12-10_PFM-ISSUE-33678_fe-auth-rollout/verify-fe-repo.sh`
- [x] The script fails on an unmigrated repo and lists its legacy secrets, old callers and `write-all`: `verify-fe-repo.sh ../cplace-remote-filesystem-fe` (checkout at `origin/master`) exits 1
- [x] The existing bats suites pass locally: `bats tools/scripts/lockfile/ .github/actions/use-npmrc/` (86/86). `npm test`
      is left to the PR's `pr-checks.yml`: locally on Windows 6 jest tests fail on `\` path separators, unrelated to
      this change
- [x] The Phase 2 pilot draft PR, built from these templates, has a green `Frontend Pull Request CI` (see Phase 2 item 2) before this PR is marked ready
- [x] **HUMAN CHECKPOINT**: Call `AskUserQuestion` now with the question: "Phase 1 complete. Summary: FE templates fixed, fe-sonar-scan template and README layout section added, verify-fe-repo.sh written; the pilot draft PR runs green on them. Please review the template PR and reply 'yes' to continue to Phase 2." Do NOT proceed until the user explicitly approves. This checkpoint cannot be skipped or pre-checked.

#### Manual Verification:
- [ ] Read the rendered README section on the PR: the file table and the upmerge rule are understandable without
      this plan.

---

## Phase 2: Pilot cplace-remote-filesystem-fe (closes 34287)

### Overview
The first repo, done with the full recipe. Its draft PR is opened while the Phase 1 PR is still open, and is
the first integration of the templates. It merges only after the template PR has merged.

### Changes Required:

#### 1. Canonical callers
**File**: `cplace-remote-filesystem-fe: .github/workflows/*`
**Changes**:
- the recipe and its table row
- `fe-release.yml` from the template; delete `fe-tag-pushed.yml`
- `sonar-scan.yml` → `fe-sonar-scan.yml`, with the `;`-joined properties split into lines and identical to
  `fe-pr.yml`
- the 4-key permissions block replaces `write-all`

#### 2. Integration before the template PR merges
Open the PR as a draft as soon as Phase 1's templates are final. Its runs use the master reusables, which the
template PR barely changes, so they prove the copied caller content.

#### 3. Stale PR #77
Comment on #77 that it is superseded on the release callers.

### Success Criteria:

#### Automated Verification:
- [x] `verify-fe-repo.sh ../cplace-remote-filesystem-fe` exits 0 on the PR branch
- [x] Pre-merge runs green, with no `use-npmrc` deprecation strings (recipe step 10): PR CI incl. `PR Checks`, PR snapshot (label `snapshot`), licenses and close via the test PR
- [x] Post-merge: `Frontend Main CI` green with snapshot published; forced `fe-release.yml` dispatch on `master` green, with `guard` passing and a default-line snapshot published; `fe-sonar-scan.yml` dispatch green (the dispatch failed only on the `master` quality gate, 4 pre-existing maintainability issues in `libs/cf-sharepoint-lib`; accepted by the user 2026-12-18, see rollout-log.md)
- [x] `rollout-log.md` holds the PR, the run links and the e2e duration of the forced run
- [x] **HUMAN CHECKPOINT**: Call `AskUserQuestion` now with the question: "Phase 2 complete. Summary: remote-filesystem-fe migrated and verified on every caller type; forced release dispatch took <duration>. Please review and reply 'yes' to continue to Phase 3." Do NOT proceed until the user explicitly approves. This checkpoint cannot be skipped or pre-checked.

#### Manual Verification:
- [ ] In the forced release run, the `snapshot`/`release` job log shows the publishing identity
      `svcusr_cplace-remotfilesys-fe`.

---

## Phase 3: cplace-project-planning-fe

### Overview
The second reference repo: the recipe plus Bryntum and the new cleanup caller.

### Changes Required:

#### 1. Canonical callers
**File**: `cplace-project-planning-fe: .github/workflows/*`
**Changes**:
- the recipe and its table row
- unify the Sonar exclusion lists of `fe-pr.yml` and `fe-sonar-scan.yml` (union of both, as one multi-line
  block)
- add `fe-cleanup-snapshots.yml` from the template

#### 2. Bryntum update
**File**: `cplace-project-planning-fe: .github/workflows/bryntum-update.yml`
**Changes**: replace the `bduff9/use-npmrc@v1.1` step with:

```yaml
      - name: Use .npmrc
        uses: collaborationFactory/github-actions/.github/actions/use-npmrc@master
        with:
          jfrog-token: ${{ secrets.JFROG_TOKEN }}
```

#### 3. Secret
Delete `DOT_NPMRC_TEST` once the unused-secret check is empty:
- `git grep -l DOT_NPMRC_TEST $(git branch -r | grep -v HEAD) -- .github`
- `gh secret delete DOT_NPMRC_TEST -R collaborationFactory/cplace-project-planning-fe`

### Success Criteria:

#### Automated Verification:
- [x] `verify-fe-repo.sh ../cplace-project-planning-fe` exits 0 on the PR branch (covers `bryntum-update.yml`)
- [x] Pre-merge runs green per recipe step 10 (test PR into `master`, not the migration branch, per the pilot; see rollout-log.md)
- [x] `bryntum-update.yml` dispatched on the PR branch (`gh workflow run bryntum-update.yml --ref <branch>`, if it has `workflow_dispatch`; otherwise after the merge on `master`) gets through `npm view @bryntum/gantt` without E401/E403
- [x] Post-merge runs green per recipe step 11; the forced-run e2e duration is recorded (about 20 min; see rollout-log.md)
- [x] `gh secret list -R collaborationFactory/cplace-project-planning-fe` no longer lists `DOT_NPMRC_TEST`
- [x] **HUMAN CHECKPOINT**: Call `AskUserQuestion` now with the question: "Phase 3 complete. Summary: project-planning-fe migrated (incl. Bryntum update and cleanup caller), DOT_NPMRC_TEST deleted. Please review and reply 'yes' to continue to Phase 4." Do NOT proceed until the user explicitly approves. This checkpoint cannot be skipped or pre-checked.

#### Manual Verification:
None.

---

## Phase 4: The remaining repos that already use `fe-*` names (8)

### Overview
toolbar, trees, citizen-ai, dataciders, resource-management, time-bounded-values, lowcode and paw: one PR each,
following the recipe and their table rows. Repos are done one at a time. Each one is verified before the next one
merges, in the order of the table.

### Changes Required:

#### 1. Canonical callers per repo
**File**: `cplace-2lforge-toolbar-fe: .github/workflows/*`, `cplace-2lforge-trees-fe: .github/workflows/*`,
`cplace-citizen-ai-fe: .github/workflows/*`, `cplace-dataciders-portfolio-management-fe: .github/workflows/*`,
`cplace-resource-management-fe: .github/workflows/*`, `cplace-time-bounded-values-fe: .github/workflows/*`,
`cplace-lowcode-widget-builder-fe: .github/workflows/*`, `cplace-paw-fe: .github/workflows/*`
**Changes**: the recipe, plus the table row of each repo. In particular:
- dataciders: `RUN_E2E: false`
- resource-management: the new cleanup caller
- paw: the two `cron_*.yaml` renames and dropping `GIT_USER*`
- lowcode: `check-upmerges.yml` stays, unless its owner agrees

### Success Criteria:

#### Automated Verification:
- [x] `verify-fe-repo.sh` exits 0 on each of the 8 PR branches
- [ ] Pre- and post-merge runs green per recipe steps 10–11 for each repo, recorded in `rollout-log.md` (step 10
      done for toolbar, trees and citizen-ai only; skipped for the other 5 by the user, 2026-12-18, see
      rollout-log.md)
- [x] paw: after the merge, the next daily `Check Upmerge` run on `master` is green (50521002664, 2026-12-19)
- [x] **HUMAN CHECKPOINT**: Call `AskUserQuestion` now with the question: "Phase 4 complete. Summary: 8 set-A repos migrated and verified; owner answers: <list>. Please review and reply 'yes' to continue to Phase 5." Do NOT proceed until the user explicitly approves. This checkpoint cannot be skipped or pre-checked.

#### Manual Verification:
None.

---

## Phase 5: The repos that need renames (office-reports, workflow, loomeo)

### Overview
Rename sets B and D to the canonical names. loomeo also gets licenses and cleanup.

### Changes Required:

#### 1. office-reports and workflow
**File**: `cplace-office-reports-fe: .github/workflows/*`, `cplace-workflow-fe: .github/workflows/*`
**Changes**:
- the renames in the table, done with `git mv`, then the template content replaces the file content
- the workflow names `Frontend-Main-CI`/`Frontend-Release-CI`/`Check-Upmerge` become the template names
- `GIT_USER*` dropped from `fe-check-upmerge.yml`
- `request_assigner.yaml` untouched

#### 2. loomeo
**File**: `cplace-loomeo-fe: .github/workflows/*`
**Changes**:
- the renames in the table
- `fe-main.yml` without the `e2e` job
- `fe-pr.yml` without the `e2e` job and with `needs: [ build, code-quality ]` in `pr-checks`
- `fe-release.yml` with `RUN_E2E: false`
- new `fe-licenses.yml` and `fe-cleanup-snapshots.yml` from the template
- loomeo has no `custom-licenses` file, so `CUSTOM_LICENSES_JSON` stays commented

### Success Criteria:

#### Automated Verification:
- [x] `verify-fe-repo.sh` exits 0 on each of the 3 PR branches
- [x] No old file name remains in each repo: `git ls-files .github/workflows | grep -E '/(push_|pr_|cron_|licenses\.yml|tag_pushed|main\.yml|pr\.yml|pr-|release\.yml)'` is empty
- [ ] Pre- and post-merge runs green per recipe steps 10–11 for each repo (step 10 skipped by the user,
      2026-12-18, see rollout-log.md)
- [ ] loomeo: the test PR's `Frontend Licenses CI` run is green (new role) — skipped with step 10 (the user,
      2026-12-18); the role first runs on loomeo's next PR that changes `package.json`
- [x] office-reports, workflow: the next daily `Check Upmerge` run on `master` is green (50521591962, 50521755152, 2026-12-19)
- [x] **HUMAN CHECKPOINT**: Call `AskUserQuestion` now with the question: "Phase 5 complete. Summary: office-reports-fe, workflow-fe and loomeo-fe renamed to the canonical set and verified. Please review and reply 'yes' to continue to Phase 6." Do NOT proceed until the user explicitly approves. This checkpoint cannot be skipped or pre-checked.

#### Manual Verification:
None.

---

## Phase 6: cplace-fe canonical PR

### Overview
Bring cplace-fe's set C to the canonical names, with its documented extras. Its direct `DOT_NPMRC` consumers stay
for Phase 7 and are passed to the script with `--allow`. The same PR brings the workflow templates of the
`create-cplace-workspace` generator to the github-actions templates.

**Research**: See [Additional Research: cplace-fe workspace generator templates](./research.md#additional-research-cplace-fe-workspace-generator-templates)

### Changes Required:

#### 1. Renames and content
**File**: `cplace-fe: .github/workflows/*`
**Changes**:

| Old | New | Content |
|---|---|---|
| `push_main.yaml` | `fe-main.yml` | Template plus the `a11y-report` job (`needs: e2e`, renamed from `e2e-tests`). Keep the workflow-level `contents: read` and per-job permissions; drop `actions: write`. |
| `pull_request.yaml` | `fe-pr.yml` | Template plus `repo-checks` and `a11y-report`. `pr-checks` needs `[build, code-quality, e2e, repo-checks]`. Sonar properties as today. Per-job permissions without `actions: write`. Its `repo-checks` npmrc step is migrated here, the same as Phase 7 item 1. |
| `pull_request_snapshot.yaml` | `fe-pr-snapshot.yml` | Template |
| `pull_request_close.yaml` | `fe-pr-close.yml` | Template |
| `pull_request_licenses.yaml` | `fe-licenses.yml` | Template plus `FOSS_DIST: dist/libs/cf-frontend-licenses` and `CUSTOM_LICENSES_JSON` |
| `cron_cleanup_snapshots.yaml` | `fe-cleanup-snapshots.yml` | Template |
| `cron_check_upmerge.yaml` | `fe-check-upmerge.yml` | Template (no `GIT_USER*`) |
| `push_to_release.yaml` + `on_tag_pushed.yaml` | `fe-release.yml` | Template with `'!release/*-beta'` uncommented; no `squad-fe` pusher guard |
| `sonar-scan.yml` | `fe-sonar-scan.yml` | Template; properties identical to `fe-pr.yml` |

- Fix references to renamed files: `.github/workflows/README.md`, any `workflow_run`, and `tools/` or docs that
  name the files (recipe step 7).
- All other workflows are untouched in this PR. The workspace generator templates change as item 3.

#### 2. Coordination
Comment on #2863 and the open workflow PRs (recipe step 1) before opening the PR. They rebase after the merge.

#### 3. Workspace generator templates
**File**: `cplace-fe: libs/create-cplace-workspace/src/lib/templates/build/*.template.yml`
**Changes**:
- `build.ts:20-25` copies every file of this folder to `.github/workflows/` and drops `.template` from the name;
  `utils/templates.ts:17,29` replaces `.template.` with `.` in the content and `<release-branch>` with
  `getCplaceReleaseBranch()` (`master` on `main`). The templates are still on the old setup (`DOT_NPMRC`,
  `JFROG_BASE64_TOKEN`, `GIT_USER*`, `write-all`, `fe-tag.yml`, the deprecated `fe-release` reusable).
- Each of the 7 roles (`fe-main`, `fe-pr`, `fe-pr-snapshot`, `fe-pr-close`, `fe-licenses`, `fe-cleanup-snapshots`,
  `fe-release`) becomes the github-actions template `.github/workflow-templates/fe/<role>.yml` verbatim, with every
  `@master` replaced by `@<release-branch>`: the 4-key permissions, `JFROG_TOKEN` only, `fe-release-flow`, job ids
  and comments. `CUSTOM_LICENSES_JSON` stays commented; the generator creates no `custom-licenses/` file.
- Delete `fe-tag-pushed.template.yml`.
- `fe-sonar-scan` and `fe-check-upmerge` are not added: optional roles, and a new workspace has no Sonar project and
  no upmerge opt-in.
- `build.ts` and `cplace-workspace.spec.ts` are unchanged; the spec (`:152-161`) loops over the folder.
- Only `main` changes; the generators on `release/*` keep their old templates.
- Name the generator change in the deviations line of the PR description.

### Success Criteria:

#### Automated Verification:
- [x] `verify-fe-repo.sh ../cplace-fe --allow pull_request_visual_regression.yaml --allow pull_request_visual_regression_cf_frontend_sdk.yaml --allow pull_request_visual_regression_cf_platform_lib.yaml --allow pull_request_visual_regression_helles_ui.yaml --allow xray-scan.yml --allow pull_request_windows.yaml --allow devkit-test-template.yaml --allow deploy_storybook.yaml --allow pull_request_devkit_branch_off.yaml --allow pull_request_devkit_foundation.yaml --allow pull_request_devkit_info.yaml --allow pull_request_devkit_integrate.yaml --allow pull_request_devkit_local_snapshot.yaml --allow pull_request_devkit_migrate.yaml` exits 0 on the PR branch, and the allow list names only files that Phase 7 changes
- [x] `grep -c "pusher.name" .github/workflows/fe-release.yml` = 0
- [x] The generator templates match the github-actions templates: for each of the 7 roles,
      `diff <(sed 's/@master/@<release-branch>/g' <github-actions>/.github/workflow-templates/fe/<role>.yml) libs/create-cplace-workspace/src/lib/templates/build/<role>.template.yml`
      is empty, and `fe-tag-pushed.template.yml` does not exist
- [x] No generator template uses a legacy secret, an old release caller or `write-all`:
      `git grep -nE 'DOT_NPMRC|JFROG_BASE64_TOKEN|GIT_USER|fe-tag\.yml@|fe-release\.template\.yml|write-all' -- libs/create-cplace-workspace/src/lib/templates/build` is empty
- [x] The generator templates lint clean with the marker replaced in a scratch copy:
      `tmp=$(mktemp -d) && mkdir -p "$tmp/.github/workflows" && for f in libs/create-cplace-workspace/src/lib/templates/build/*.template.yml; do sed 's/<release-branch>/master/g' "$f" > "$tmp/.github/workflows/$(basename "${f/.template/}")"; done && actionlint "$tmp"/.github/workflows/*.yml`
- [x] `npx nx test create-cplace-workspace` is green, including `should have frontend build` (in PR CI of #3143, run 50361394660)
- [ ] Pre-merge runs green per recipe step 10, including `repo-checks` and `a11y-report` (PR CI of #3143 green incl. `Repository checks` and `A11Y Report`; the step 10 test PR ran on clone-cplace-fe #9 only, not repeated on cplace-fe; see rollout-log.md)
- [x] Post-merge: `Frontend Main CI` green with snapshot; forced `fe-release.yml` dispatch on `main` green; `fe-sonar-scan.yml` dispatch green; the next daily `Check Upmerge` green (2026-12-18, upmerge 50521294240 on 2026-12-19; see rollout-log.md)
- [x] **HUMAN CHECKPOINT**: Call `AskUserQuestion` now with the question: "Phase 6 complete. Summary: cplace-fe on the canonical set with its extras; forced release dispatch took <duration>. Please review and reply 'yes' to continue to Phase 7." Do NOT proceed until the user explicitly approves. This checkpoint cannot be skipped or pre-checked.

#### Manual Verification:
- [x] On a PR into `main`, the GitHub checks list shows `PR Checks` and it is the gating check; the PR is mergeable. (#3143 and #3144: `PR Checks` passed and gated the merge, 2026-12-18 and 2026-12-21)

---

## Phase 7: cplace-fe direct `DOT_NPMRC` consumers (second PR)

### Overview
Switch cplace-fe's own workflows from `DOT_NPMRC` to the token-generated npmrc. Verify each one before the merge.

### Changes Required:

#### 1. bduff9 steps
**File**: `cplace-fe: .github/workflows/pull_request_visual_regression*.yaml` (×4),
`cplace-fe: .github/workflows/xray-scan.yml`, `cplace-fe: .github/workflows/pull_request_windows.yaml`
**Changes**: every `bduff9/use-npmrc` step becomes:

```yaml
      - name: Use .npmrc
        uses: collaborationFactory/github-actions/.github/actions/use-npmrc@master
        with:
          jfrog-token: ${{ secrets.JFROG_TOKEN }}
```

Windows: `use-npmrc` is a bash composite. It runs on Windows runners via Git Bash, but `$HOME` resolves to the
runner profile. If the Windows run cannot install, write the two lines inline with `shell: bash` instead, and
record that.

#### 2. devkit
**File**: `cplace-fe: .github/workflows/devkit-test-template.yaml`
**Changes**:
- replace the step that writes `DOT_NPMRC` to `~/.npmrc` with the `use-npmrc` step above
- in its 6 callers (`pull_request_devkit_*.yaml`), replace a passed `DOT_NPMRC` secret with `JFROG_TOKEN`, and
  declare `JFROG_TOKEN` instead of `DOT_NPMRC` in the template's `workflow_call.secrets`

#### 3. Storybook
**File**: `cplace-fe: .github/workflows/deploy_storybook.yaml`
**Changes**:
- `:71-73`: `jfrog-token: ${{ secrets.JFROG_TOKEN }}` instead of `dot-npmrc`
- `:98`, `:114`: remove the `DOT_NPMRC_CONTENT` env lines, and prefix the commands:

```yaml
        run: DOT_NPMRC_CONTENT="$(cat ~/.npmrc)" npx ts-node tools/storybook/cli/shell-deployer.ts deploy --base-href "https://storybook.cplace.io/"
```

(the same for the version-deployer step at `:99`)

### Success Criteria:

#### Automated Verification:
- [x] `verify-fe-repo.sh ../cplace-fe` (no `--allow`) exits 0 on the PR branch
- [x] Visual regression ×4, Windows and one devkit caller run green on the PR (triggered by the paths they watch, or via a test PR touching those paths), with no deprecation strings (all 6 devkit suites on #3144, the rest on test PR #3145; see rollout-log.md)
- [x] `xray-scan.yml` dispatched on the PR branch is green (50540730077)
- [x] Storybook: a full deploy over every configured version, dispatched from the PR branch, is green. If the workflow only deploys from `main`, this is the first run after the merge, and the merge is reverted if it fails. Run link recorded. (dispatched from #3144's branch: https://github.com/collaborationFactory/cplace-fe/actions/runs/50679397805, `success`)
- [x] **HUMAN CHECKPOINT**: Call `AskUserQuestion` now with the question: "Phase 7 complete. Summary: cplace-fe's direct DOT_NPMRC consumers switched to JFROG_TOKEN; visual regression, Windows, devkit, xray and a full storybook deploy are green. Please review and reply 'yes' to continue to Phase 8." Do NOT proceed until the user explicitly approves. This checkpoint cannot be skipped or pre-checked.

#### Manual Verification:
- [ ] storybook.cplace.io shows every configured version after the deploy run. Not met, pre-existing: GitHub Pages has failed to publish every gh-pages commit since 2026-09-03 (last good build 2026-09-02), so the site still serves the September files; see rollout-log.md.

---

## Phase 8: cplace-e2e

### Overview
Credentials only. cplace-e2e is not an Nx FE repo, so no renames.

### Changes Required:

#### 1. Secret
The user stores the new identity's token as repo secret `JFROG_TOKEN` (the JFrog request from Phase 0).

#### 2. Workflows
**File**: `cplace-e2e: .github/workflows/code-formatter.yml`, `cplace-e2e: .github/workflows/continuous-integration.yml`
**Changes**: replace the `bduff9/use-npmrc@v1.2` step (`:26-30` / `:22-26`) with the `use-npmrc` step from
Phase 7 item 1. Keep `id: use-npmrc` if a later step references it.

#### 3. `PAT_TOKEN`
- Run the unused-secret check over all remote branches.
- Also grep the cplace-gh-workflows `release/2.0` reusables called with `inherit`: `auto-pr-upmerge.yml` and
  `frontend-upmerge.yml`.
- If both are empty, delete the secret.

### Success Criteria:

#### Automated Verification:
- [x] The lockfile still resolves only through `cplace-npm`: `grep -o '"resolved": "https://[^"]*' package-lock.json | grep -vc 'cplace.jfrog.io/artifactory/api/npm/cplace-npm/'` = 0
- [x] Local install with the new token: `HOME=$(mktemp -d) JFROG_TOKEN=$TOKEN bash <github-actions>/.github/actions/use-npmrc/write-npmrc.sh` then `npm ci --legacy-peer-deps` with that `HOME` completes, with no E401/E403/E404 (run by the user 2026-12-21, passed, no auth errors)
- [x] `git grep -nE 'DOT_NPMRC|bduff9' -- .github` on the PR branch is empty
- [x] On the PR, `code-formatter` and `Run build` (the `qa-product` required checks) are green after a cache miss. Force the miss by deleting the cache: `gh cache delete --all -R collaborationFactory/cplace-e2e`, after the user agrees. (user chose to delete only the PR's cache key instead of all caches, 2026-12-21; see rollout-log.md)
- [x] `PAT_TOKEN` is deleted, or kept with the referencing branch or reusable recorded in `rollout-log.md`
- [x] **HUMAN CHECKPOINT**: Call `AskUserQuestion` now with the question: "Phase 8 complete. Summary: cplace-e2e installs with its own JFROG_TOKEN; PAT_TOKEN <deleted / kept because …>. Please review and reply 'yes' to continue to Phase 9." Do NOT proceed until the user explicitly approves. This checkpoint cannot be skipped or pre-checked.

#### Manual Verification:
None.

---

## Phase 9: Cleanup, inventory and the final github-actions PR

### Overview
Delete the remaining secrets that nothing uses, write the AC1 inventory, run the final check over all 15 default
branches, and commit the record.

### Changes Required:

#### 1. cplace-fe unused secrets
Run the unused-secret check for `GH_ACTION_BOT`, `CPLACE_TOKEN` and `GRADLE_PROPERTIES` on cplace-fe. Every remote
branch must come back empty, and so must the reusables of every `inherit` caller found. Delete each secret that
passes.

#### 2. Inventory
**File**: `specs/2026-12-10_PFM-ISSUE-33678_fe-auth-rollout/inventory.md`
**Changes**:
- per repo: the `JFROG_USER` identity, the GitHub identities used (Apps, `github-actions[bot]`), and the repo
  secrets present after the rollout
- per legacy secret still present: the "deletable when" condition, from research §8
- the identities table from research §6, updated: cplace-e2e's new identity, and deleted secrets marked

#### 3. Final grep
For each of the 15 repos: `git fetch origin && git grep -nE '\bDOT_NPMRC\b|JFROG_BASE64_TOKEN|GIT_USER' origin/<default> -- .github`.
The word boundary keeps cplace-fe storybook's `DOT_NPMRC_CONTENT` env var (Phase 7) out of the result.
Record the results in `rollout-log.md`.

#### 4. Final PR
**File**: `specs/2026-12-10_PFM-ISSUE-33678_fe-auth-rollout/rollout-log.md`,
`specs/2026-12-10_PFM-ISSUE-33678_fe-auth-rollout/inventory.md`,
`specs/2026-12-10_PFM-ISSUE-33678_fe-auth-rollout/plan.md`, `README.md` if needed
**Changes**:
- commit the log, the inventory and the ticked plan
- README follow-ups found during the rollout, if any

### Success Criteria:

#### Automated Verification:
- [x] The final grep is empty on all 15 default branches (recorded per repo in `rollout-log.md`)
- [x] `verify-fe-repo.sh` exits 0 on the default branch of each of the 14 product repos
- [x] `inventory.md` has a "deletable when" entry for every legacy secret that `gh secret list` still shows on the 15 repos
- [x] **HUMAN CHECKPOINT**: Call `AskUserQuestion` now with the question: "Phase 9 complete. Summary: unused secrets deleted, inventory written, all 15 default branches free of legacy secrets. Please review inventory.md and reply 'yes' to finish." Do NOT proceed until the user explicitly approves. This checkpoint cannot be skipped or pre-checked.

#### Manual Verification:
None.

---

## Testing Strategy

### Unit Tests:
- None new. The existing bats and jest suites of github-actions must keep passing.
- `verify-fe-repo.sh` is checked against a known-bad checkout (unmigrated remote-filesystem, which must fail) and
  against each migrated branch (which must pass).

### Integration Tests:
- Per repo, every caller type runs on the real repo:
  - PR, PR snapshot, licenses and close on the PR branch and the test PR
  - main snapshot and the forced release dispatch after the merge
  - sonar dispatch, and the daily upmerge check where the repo has it
- The pilot draft PR runs the templates before the template PR merges.

### Manual Testing Steps:
1. Phase 0 token checks, the user, locally.
2. The pilot's forced release run: confirm the publishing identity in the log.
3. cplace-fe: `PR Checks` gates a PR into `main`; storybook shows all versions after the deploy.

## After the Last Push

- **First scheduled snapshot cleanup** (next cron: 2027-01-28) in the repos that gained the role (project-planning,
  resource-management, loomeo) and in two other repos. It deletes the backlog of snapshots older than 4 months and
  may run long. Watch its duration and what it deletes. Recorded in PFM-ISSUE-33678.
- **Upmerges from release lines ≤26.4:** each repo's first upmerge after its rollout PR will conflict on the renamed
  or deleted caller files. Resolve by keeping the deletion. A re-added old caller fails `guard`. Recorded in the
  upmerge PRs.
- **27.1 branch-off** (date in `rollout-log.md`): github-actions `release/27.1` and the FE repos are cut together.
  Check that each repo's `release/27.1` callers reference `@release/27.1`, and that the first push there starts
  `Frontend Release CI`. Recorded in PFM-ISSUE-33678.
- **Owner answers that come after a repo's merge** (upmerge opt-ins, lowcode check-upmerge, dataciders licenses and
  e2e): applied as small follow-up PRs. Recorded in PFM-ISSUE-34960.
- **Cleanup ticket:** once the last release line ≤26.4 is out of support, use `inventory.md` to delete the remaining
  legacy secrets, then remove the reusable fallbacks. Recorded in the cleanup ticket.
- **Tickets:** close 34287 against the pilot PR. Close 33678 with AC3 met as "removed where possible". Leave 34960
  open for the skeleton (35053) and the frontend-project repos. Recorded on the tickets.

## Performance Considerations

- A forced release run builds and e2e-tests every project. The 120-minute `fe-e2e` timeout is measured in Phases
  2, 3 and 6. If a run comes within 15 minutes of the timeout, stop and raise it with the user before the next repo.
- Adding the `fe-pr` concurrency block cancels superseded PR runs, which lowers runner load.

## Migration Notes

- **Rollback per repo:** revert the repo's merge commit. The old callers come back and still work, because master
  keeps the deprecated reusables and secrets.
- **Do not revert github-actions master** after repos have switched. Their `JFROG_TOKEN` callers would fail. A
  rollback of the template PR touches only templates, the README and two reusable names, so reverting it is safe.
- Release lines ≤26.4 are unaffected throughout.

## References

- Research: [Research Document](./research.md)
- Design: [Design Document](./design.md)
- Original tickets: PFM-ISSUE-33678, PFM-ISSUE-34960 (epic WP-1963); related 34287, 35053, 35504
- Token check method: `specs/2026-12-01_PFM-ISSUE-34294_jfrog-npmrc-secret-cutover/live-test-plan.md` §5
- Templates: `.github/workflow-templates/fe/`; release flow guard `.github/workflows/fe-release-flow.yml:47-72`
