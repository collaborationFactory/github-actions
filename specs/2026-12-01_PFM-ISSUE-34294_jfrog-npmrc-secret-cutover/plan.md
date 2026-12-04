---
date: 2026-12-03
ticket: PFM-ISSUE-34294
related: PFM-ISSUE-33675
topic: "Runtime-generated read .npmrc from JFROG_TOKEN; DOT_NPMRC made optional and deprecated"
status: approved
design: ./design.md
research: ./research.md
branch: improvement/PFM-ISSUE-34294-Use-the-new-secrets-and-remove-the-stored-DOT_NPMRC
---

# Runtime-generated `.npmrc` and `DOT_NPMRC` deprecation Implementation Plan

## Overview

`.github/actions/use-npmrc` is rewritten in place so that it generates `~/.npmrc` from the repo's existing
`JFROG_TOKEN`. It no longer writes the stored whole-file secret `DOT_NPMRC`. `DOT_NPMRC` stays as a deprecated
fallback, and every reusable declares both secrets as optional. The templates and the README switch to
`JFROG_TOKEN`. The change is proven on `clone-cplace-fe` before the merge.

This plan delivers the design's **PR 1 only**. By user decision on 2026-12-03, the design's PR 2 (drop the
`DOT_NPMRC` declarations, the `dot-npmrc` input and the fallback, and make `jfrog-token` required) moves to the
cleanup ticket, together with deleting the repo secrets. This deviates from design Decision 5. See "After the
Last Push".

## Current State Analysis

- `.github/actions/use-npmrc/action.yml:3-6` has a single required input, `dot-npmrc`. `:15` writes it verbatim to
  `~/.npmrc`, `:31` appends `replace-registry-host=never` (PFM-ISSUE-34453), and `:47` runs the advisory
  `warn-foreign-registry.sh || true`.
- Two comments in it are wrong. `:20` claims "the prefix is the JFROG_URL secret". It is actually the `registry=`
  line inside `DOT_NPMRC`. `:44` claims "all seven workflows", but there are eight.
- Eight reusables call `use-npmrc@master` with `dot-npmrc: ${{ secrets.DOT_NPMRC }}` and declare `DOT_NPMRC` as
  `required: true`: `fe-install-deps`, `fe-licenses`, `fe-sonar`, `fe-pr-snapshot`, `fe-pr-close`,
  `fe-cleanup-snapshots`, `fe-release` and `fe-release-flow`.
  - `fe-release-flow.yml:79` also passes `DOT_NPMRC` explicitly to its nested `install-deps` job.
  - `fe-sonar.yml:57` runs `use-npmrc` only when the node_modules cache misses.
- `JFROG_TOKEN` (34293) is declared `required: false` only in the five publish/delete reusables, and there only
  as step `env:` for the `artifacts`/`snapshots` composites. `fe-install-deps`, `fe-licenses` and `fe-sonar` do
  not declare it.
- Six templates pass `DOT_NPMRC`, and `fe-release.yml` (template) uses `secrets: inherit`.
- The read proxy URL is the committed constant `JFROG_NPM_PROXY` in `tools/scripts/lockfile/lib.sh:20`. Loading
  `lib.sh` has no side effects, and `warn-foreign-registry.sh:41-45` already loads it the same way.
- `pr-checks.yml:58,61` runs shellcheck and bats only over `tools/scripts/lockfile/`. bats is installed locally
  (Git Bash); shellcheck is not.

## Desired End State

- `use-npmrc` takes two optional inputs, `jfrog-token` and `dot-npmrc`, and delegates to
  `.github/actions/use-npmrc/write-npmrc.sh`:
  - **Token passed:** `~/.npmrc` is exactly the three lines below. When `DOT_NPMRC` is also passed, the action
    emits a `::notice::` that it is ignored and can be removed from the caller.
    ```
    registry=https://cplace.jfrog.io/artifactory/api/npm/cplace-npm/
    //cplace.jfrog.io/artifactory/api/npm/cplace-npm/:_authToken=<token>
    replace-registry-host=never
    ```
  - **Only `DOT_NPMRC` passed:** the content is written verbatim plus `replace-registry-host=never`, with a
    `::warning::` deprecation.
  - **Neither:** the step fails with `::error::` before any `npm ci`.
  - In every success case the file is mode `600`, and the token never appears in the step output.
- All eight reusables declare `JFROG_TOKEN` and `DOT_NPMRC` as `required: false` and pass both to `use-npmrc`.
  `fe-release-flow`'s nested `install-deps` job gets both.
- The templates pass `JFROG_TOKEN` and no `DOT_NPMRC`.
- The README documents `JFROG_TOKEN` as the install credential and `DOT_NPMRC` as deprecated. The lockfile README
  matches the new auth scope.
- `live-test-plan.md` exists with a filled report, and the user's pre-merge token check is recorded.

Verify:
- `bats .github/actions/use-npmrc/ tools/scripts/lockfile/` passes.
- `git grep -n 'DOT_NPMRC' -- .github/workflow-templates` is empty.
- The live matrix report shows every case `pass`.

### Key Discoveries:
- Composite inputs that aren't passed arrive as `''`. "Absent" therefore means empty, the same as 34293's
  `JfrogCredentials.authMode` (`tools/scripts/artifacts/jfrog-credentials.ts:34-38`).
- The auth key is the proxy URL without its scheme: `${JFROG_NPM_PROXY#https:}`. This mirrors
  `getJfrogUrlNoHttp()` (`jfrog-credentials.ts:54`).
- Bats pattern to follow: `tools/scripts/lockfile/warn-foreign-registry.bats`. It has a `setup()` with paths under
  `BATS_TEST_TMPDIR`, uses `run`, and asserts on `status`/`output` with `[[ … == *'::warning'* ]]`.
- Live-test harness: `specs/2026-10-12_PFM-ISSUE-34283_consolidate-fe-release-workflow/clone-cplace-fe-live-tests.md`
  (Parts 1, 2 and 4). The model document is `specs/2026-11-23_PFM-ISSUE-34293_jfrog-authtoken-separate-secrets/live-test-plan.md`.
- `npm ci` runs only on a cache miss in every reusable. A live install case proves nothing unless the cache
  misses.

## What We're NOT Doing

- **Design PR 2** (moved to the cleanup ticket by user decision):
  - removing the `DOT_NPMRC` declarations, the `dot-npmrc` input and the fallback;
  - making `jfrog-token` required.
- Deleting the `DOT_NPMRC` repo secrets (cleanup ticket).
- A new composite action next to `use-npmrc`. The user chose `use-npmrc` itself as the reusable action.
- Backporting to release lines 23.1–26.4.
- Migrating direct `DOT_NPMRC` consumers outside this repo (cplace-e2e, cplace-fe, project-planning-fe
  `bryntum-update.yml`/`sonar-scan.yml`).
- A separate read token, and the org-level `ENV_CPLACE_ARTIFACTORY_*` pair.
- `~/.npmrc` generation in `fe-snapshot` and `fe-check-upmerge`.
- The `fe-tag` JFrog secrets, and `dist/`/`.gitignore` hygiene.
- Dedicated code for D2 (the cleanup-snapshots E404). The live matrix only observes it.
- Minting tokens or setting secrets. The user does that.

## Implementation Approach

Phase 1 is the walking skeleton:
- a sample bats test (pattern gate);
- `write-npmrc.sh` with all three paths;
- `use-npmrc` delegating to it;
- `fe-install-deps` wired to the token;
- one live token-only `npm ci` on `clone-cplace-fe` with a forced cache miss.

That run settles the riskiest assumption early: the clone's `JFROG_TOKEN` authenticates against the `cplace-npm`
virtual through the generated file.

Phase 2 completes the bats coverage and wires the other seven reusables. Phase 3 updates the templates and both
READMEs. Phases 4 and 5 write and run the live matrix and record the user's pre-merge token check.

Live runs follow the 34293 model. They use a test branch, `test/PFM-ISSUE-34294-npmrc`: the feature branch plus
one commit that rewrites every `collaborationFactory/github-actions/...@master` ref in `.github/workflows` and
`.github/actions` to `@test/PFM-ISSUE-34294-npmrc`. That commit never lands on the feature branch.

The input case is chosen by **editing the clone's caller**, that is, by which secret lines it passes. Every push to
github-actions, every secret change and every cache deletion on the clone is a stop for the user's consent.

---

## Phase 1: Walking skeleton — generated `~/.npmrc` for `fe-install-deps`, proven live

### Overview
Token → `use-npmrc` → `write-npmrc.sh` → `~/.npmrc` → `npm ci`, end to end for the install-deps path. The
pattern of the new bats file is reviewed before more tests are written.

### Changes Required:

#### 1. Sample test (pattern gate — stop for review before step 2)
**File**: `.github/actions/use-npmrc/write-npmrc.bats` (new)
**Changes**: Write only this test first. Then call `AskUserQuestion`: "Sample test for write-npmrc.bats written
(pattern: warn-foreign-registry.bats, HOME redirected to BATS_TEST_TMPDIR). Approve the pattern before the
remaining tests are written?" Write no further tests in this file until the user approves.

```bash
#!/usr/bin/env bats
#
# Behavioural tests for write-npmrc.sh, the generator behind the use-npmrc
# composite. HOME is redirected so that the tests never touch the real ~/.npmrc.
#
# Run with: bats .github/actions/use-npmrc/

setup() {
  WRITE="${BATS_TEST_DIRNAME}/write-npmrc.sh"
  export HOME="${BATS_TEST_TMPDIR}"
  NPMRC="${HOME}/.npmrc"
  unset JFROG_TOKEN DOT_NPMRC
}

@test "writes registry, auth token and mitigation when only JFROG_TOKEN is set" {
  export JFROG_TOKEN='test-token'

  run "${WRITE}"

  [ "${status}" -eq 0 ]
  [ "$(cat "${NPMRC}")" = "registry=https://cplace.jfrog.io/artifactory/api/npm/cplace-npm/
//cplace.jfrog.io/artifactory/api/npm/cplace-npm/:_authToken=test-token
replace-registry-host=never" ]
}
```

#### 2. Generator script
**File**: `.github/actions/use-npmrc/write-npmrc.sh` (new, executable: `git update-index --chmod=+x`)
**Changes**: Takes `JFROG_TOKEN` and `DOT_NPMRC` from the environment, never as arguments, and writes
`${HOME}/.npmrc`. Shape:

```bash
#!/usr/bin/env bash
#
# Writes ~/.npmrc for npm installs. Run by the use-npmrc composite.
#
# Inputs (environment only, never arguments, so that they never appear in a
# process listing): JFROG_TOKEN, DOT_NPMRC. An empty value counts as not set,
# because a composite receives an input that was not passed as ''.
#
#   JFROG_TOKEN set  -> generated file: the cplace-npm virtual as registry and the
#                       token as its _authToken. DOT_NPMRC, if also set, is
#                       ignored with a ::notice::.
#   only DOT_NPMRC   -> DEPRECATED: written verbatim, with a ::warning::.
#   neither          -> ::error::, exit 1, no file written.
#
# The token is written literally, never printed. See PFM-ISSUE-34294.

set -euo pipefail

LIB="$(dirname "${BASH_SOURCE[0]}")/../../../tools/scripts/lockfile/lib.sh"
readonly LIB
# shellcheck source=tools/scripts/lockfile/lib.sh
source "${LIB}"

main() {
  local npmrc="${HOME}/.npmrc"
  local token="${JFROG_TOKEN:-}" dot_npmrc="${DOT_NPMRC:-}"

  umask 077
  if [[ -n "${token}" ]]; then
    if [[ "${token}" =~ [[:space:]] ]]; then
      echo '::error::JFROG_TOKEN contains whitespace; check the repository secret.'
      return 1
    fi
    printf 'registry=%s\n%s:_authToken=%s\n' \
      "${JFROG_NPM_PROXY}" "${JFROG_NPM_PROXY#https:}" "${token}" >"${npmrc}"
    if [[ -n "${dot_npmrc}" ]]; then
      echo '::notice::DOT_NPMRC is passed but ignored, because JFROG_TOKEN is set. Remove the DOT_NPMRC line from this caller.'
    fi
  elif [[ -n "${dot_npmrc}" ]]; then
    printf '%s\n' "${dot_npmrc}" >"${npmrc}"
    echo '::warning::DOT_NPMRC is deprecated. Pass JFROG_TOKEN instead, see "JFrog and npm secrets" in the github-actions README.'
  else
    echo '::error::No npm credentials: pass the JFROG_TOKEN secret (see "JFrog and npm secrets" in the github-actions README).'
    return 1
  fi

  # PFM-ISSUE-34453 mitigation (comment moved from action.yml and corrected) ...
  echo 'replace-registry-host=never' >>"${npmrc}"
  chmod 600 "${npmrc}"
}

main "$@"
```

The PFM-ISSUE-34453 comment moves from `action.yml:16-30` to this script. Its sentence "masked as *** because the
prefix is the JFROG_URL secret" is corrected: the dropped prefix belongs to the `registry=` URL, the `cplace-npm`
virtual. In the generated file that URL is committed, not secret. In the `DOT_NPMRC` fallback it is masked as
`***`, because it comes from the secret. The `chmod` covers a pre-existing file, which `umask` does not.

#### 3. Composite
**File**: `.github/actions/use-npmrc/action.yml`
**Changes**:
- `description`: "Writes ~/.npmrc from JFROG_TOKEN (or the deprecated DOT_NPMRC) and warns about lockfile entries
  outside the cplace npm proxy".
- The write step delegates to the script.
- The warn step stays unchanged, except that "all seven workflows" in its comment becomes "every workflow using
  this action".

```yaml
inputs:
  jfrog-token:
    description: 'JFrog token (the JFROG_TOKEN secret); authenticates installs against the cplace-npm virtual'
    required: false
    default: ''
  dot-npmrc:
    description: 'Deprecated: content of a complete .npmrc; used only when jfrog-token is empty'
    required: false
    default: ''
runs:
  using: 'composite'
  steps:
    - name: Write ~/.npmrc
      shell: bash
      env:
        JFROG_TOKEN: ${{ inputs.jfrog-token }}
        DOT_NPMRC: ${{ inputs.dot-npmrc }}
      run: bash "$GITHUB_ACTION_PATH/write-npmrc.sh"
```

#### 4. CI coverage of the new script
**File**: `.github/workflows/pr-checks.yml`
**Changes**:
- `shellcheck tools/scripts/lockfile/*.sh tools/scripts/lockfile/test-helper.bash .github/actions/use-npmrc/*.sh`
- `bats tools/scripts/lockfile/ .github/actions/use-npmrc/`
- The `scripts` job comment stays valid.

#### 5. `fe-install-deps.yml` wiring
**File**: `.github/workflows/fe-install-deps.yml`

```yaml
    secrets:
      JFROG_TOKEN:
        required: false
      # deprecated, replaced by JFROG_TOKEN; used only when JFROG_TOKEN is not passed
      DOT_NPMRC:
        required: false
...
      - name: Use .npmrc
        uses: collaborationFactory/github-actions/.github/actions/use-npmrc@master
        with:
          jfrog-token: ${{ secrets.JFROG_TOKEN }}
          dot-npmrc: ${{ secrets.DOT_NPMRC }}
```

#### 6. Live smoke: token-only install on `clone-cplace-fe`
**Repos**: `collaborationFactory/github-actions` (test branch), `collaborationFactory/clone-cplace-fe`
**Changes**:
1. Create `test/PFM-ISSUE-34294-npmrc` from the feature branch, plus the ref-rewrite commit (harness 1.3
   step 5). Run harness preflight P2 and P3. **Stop for user confirmation before every push.**
2. Read-only: confirm that `JFROG_TOKEN` exists on the clone (`gh secret list -R collaborationFactory/clone-cplace-fe`).
3. On a clone branch, point the `fe-install-deps.yml` caller at `@test/PFM-ISSUE-34294-npmrc` and replace its
   `DOT_NPMRC:` line with `JFROG_TOKEN: ${{ secrets.JFROG_TOKEN }}`.
4. Force a cache miss. **Stop for consent**, then delete the clone's `*-modules-*` caches
   (`gh cache delete <key> -R …`). Then push.
5. Capture the run with the harness `capture` helper.
6. If `npm ci` fails with E401/E403 on the virtual: **stop**. The clone's token lacks read on `cplace-npm`, which
   is design Known Risk 1, and the user fixes the permission.

### Success Criteria:

#### Automated Verification:
- [x] The sample test was approved by the user before any other test in `write-npmrc.bats` was written
- [x] bats passes: `bats .github/actions/use-npmrc/ tools/scripts/lockfile/`
- [x] shellcheck passes: `shellcheck tools/scripts/lockfile/*.sh tools/scripts/lockfile/test-helper.bash .github/actions/use-npmrc/*.sh` (shellcheck installed locally, e.g. `scoop install shellcheck`). Ran shellcheck 0.11.0 (`pip install shellcheck-py`) on LF copies: the Windows working copy is CRLF (autocrlf), which shellcheck rejects with SC1017, and CI checks out LF.
- [x] The script is executable in git: `git ls-files -s .github/actions/use-npmrc/write-npmrc.sh` shows mode `100755`
- [x] `use-npmrc` has no required input: `grep -c 'required: true' .github/actions/use-npmrc/action.yml` is `0`
- [x] `fe-install-deps.yml` declares both secrets optional and passes both: `grep -A1 -E '^      (JFROG_TOKEN|DOT_NPMRC):$' .github/workflows/fe-install-deps.yml` shows `required: false` twice, and `grep -cE 'jfrog-token: \$\{\{ secrets.JFROG_TOKEN \}\}' .github/workflows/fe-install-deps.yml` is `1`
- [x] The feature branch contains no test-branch refs: `git grep -n '@test/' -- .github` is empty
- [x] No whitespace errors: `git diff --check master` is empty
- [x] Live smoke run on `clone-cplace-fe` concluded `success`:
  - its install-deps log shows the `Write ~/.npmrc` step without an annotation and an `npm ci` that ran (cache miss);
  - it contains no `E401`, `E403`, `E404` or `_authToken=` line.
  - Evidence: run [47136400865](https://github.com/collaborationFactory/clone-cplace-fe/actions/runs/47136400865)
    on clone `main` (caller edit "TEST PFM-ISSUE-34294 - install-deps on test/PFM-ISSUE-34294-npmrc with
    JFROG_TOKEN only"), all 6 jobs `success`. The `main` modules cache was deleted first; the log shows
    `Cache not found`, step env `JFROG_TOKEN: ***` / `DOT_NPMRC:` empty, and `npm ci` "added 3302 packages" in
    7 min. Zero `E401|E403|E404|_authToken=` lines. Snapshot: 0 affected projects, nothing published.
    The clone's `push_main.yaml` install-deps caller stays on `@test/PFM-ISSUE-34294-npmrc` with `JFROG_TOKEN`
    until teardown.
- [x] **HUMAN CHECKPOINT**: Call `AskUserQuestion` now with the question: "Phase 1 complete. Summary: write-npmrc.sh (token / DOT_NPMRC fallback / error), use-npmrc delegating to it, pr-checks covering it, fe-install-deps passing JFROG_TOKEN; token-only npm ci succeeded live on clone-cplace-fe (run <id>). Please review the changes and reply 'yes' to continue to Phase 2." Do NOT proceed until the user explicitly approves. This checkpoint cannot be skipped or pre-checked.

#### Manual Verification:
- [x] In the smoke run's annotations there is no `::warning::` or `::notice::` from `use-npmrc`, only possibly the lockfile advisory (check-run annotations API for the install-deps job returned none, so no lockfile advisory either)

---

## Phase 2: Full generator coverage and the remaining seven reusables

### Overview
Every input case and edge case of the script is pinned by bats. Every other reusable passes `JFROG_TOKEN` and
declares `DOT_NPMRC` as optional.

### Changes Required:

#### 1. Remaining bats tests
**File**: `.github/actions/use-npmrc/write-npmrc.bats`
**Changes**: Add the following tests in the approved pattern:
- **Token only:**
  - The output contains neither the token value nor an annotation.
  - The file mode is `600` (`stat -c %a`). This test is skipped on MINGW/MSYS, where NTFS has no Unix modes.
  - The `registry=` value equals `JFROG_NPM_PROXY` sourced from `lib.sh` in the test, so the single source of
    truth is pinned.
- **Both set:**
  - The file is the token file, and the `DOT_NPMRC` content is absent.
  - The output contains `::notice::` and no `::warning::`.
- **Only `DOT_NPMRC`:** the file is the content verbatim followed by `replace-registry-host=never`, and the output
  contains `::warning::` and `DOT_NPMRC is deprecated`.
- **Neither, or both empty strings:** the exit status is non-zero, the output contains `::error::` and
  `No npm credentials`, and no file is written.
- **Token with whitespace or a newline:** the exit status is non-zero, the output contains `::error::`, no file is
  written, and the token is not in the output.
- **Existing `~/.npmrc` with other content:** it is fully replaced, not appended to.

#### 2. Reusable workflows
**Files**: `.github/workflows/fe-licenses.yml`, `fe-sonar.yml`, `fe-pr-snapshot.yml`, `fe-pr-close.yml`,
`fe-cleanup-snapshots.yml`, `fe-release.yml`, `fe-release-flow.yml`
**Changes**:
- **`fe-licenses`, `fe-sonar`:** add `JFROG_TOKEN: required: false`.
  - In `fe-sonar`, add the description "JFrog token; authenticates npm installs against the cplace-npm virtual".
  - Change `DOT_NPMRC` to `required: false` with the comment
    `# deprecated, replaced by JFROG_TOKEN; used only when JFROG_TOKEN is not passed`. In `fe-sonar`, the
    description text becomes that wording instead.
- **The five publish/delete reusables:** `JFROG_TOKEN` is already declared. Change `DOT_NPMRC` to
  `required: false` with the same comment.
- **Every `use-npmrc` call:** add `jfrog-token: ${{ secrets.JFROG_TOKEN }}` above the existing `dot-npmrc:` line.
- **`fe-release-flow.yml:78-79`:** the nested `install-deps` job passes `JFROG_TOKEN: ${{ secrets.JFROG_TOKEN }}`
  and `DOT_NPMRC: ${{ secrets.DOT_NPMRC }}`.

### Success Criteria:

#### Automated Verification:
- [x] bats passes: `bats .github/actions/use-npmrc/ tools/scripts/lockfile/` (Windows skips only the file-mode test). 85 tests, 0 failures, 1 skip locally; the mode test runs on Linux in the PR's `pr-checks` job.
- [x] Every `use-npmrc` call passes the token: `git grep -c 'use-npmrc@' -- .github/workflows` and `git grep -c 'jfrog-token: \${{ secrets.JFROG_TOKEN }}' -- .github/workflows` give the same count per file (8 files)
- [x] No reusable requires `DOT_NPMRC`: `git grep -n -A1 -E '^      DOT_NPMRC:$' -- .github/workflows | grep 'required: true'` is empty
- [x] Every reusable that declares `DOT_NPMRC` also declares `JFROG_TOKEN`: `for f in $(git grep -l -E '^      DOT_NPMRC:$' -- .github/workflows); do grep -qE '^      JFROG_TOKEN:$' "$f" || echo "MISSING $f"; done` prints nothing
- [x] The nested release-flow install gets the token: `sed -n '/^  install-deps:/,/^  build:/p' .github/workflows/fe-release-flow.yml | grep -c 'JFROG_TOKEN: \${{ secrets.JFROG_TOKEN }}'` is `1`
- [x] No whitespace errors: `git diff --check master` is empty
- [x] **HUMAN CHECKPOINT**: Call `AskUserQuestion` now with the question: "Phase 2 complete. Summary: full bats coverage of write-npmrc.sh (token, both + notice, DOT_NPMRC + warning, neither, whitespace token, overwrite, mode 600); fe-licenses, fe-sonar, fe-pr-snapshot, fe-pr-close, fe-cleanup-snapshots, fe-release, fe-release-flow pass JFROG_TOKEN with DOT_NPMRC optional. Please review the changes and reply 'yes' to continue to Phase 3." Do NOT proceed until the user explicitly approves. This checkpoint cannot be skipped or pre-checked.

#### Manual Verification:
None.

---

## Phase 3: Templates and documentation

### Overview
New consumers start on `JFROG_TOKEN`, and the README tells existing consumers how to migrate.

### Changes Required:

#### 1. Templates
**Files**: `.github/workflow-templates/fe/`
**Changes**:
- `fe-main.yml`, `fe-pr.yml` (install-deps) and `fe-licenses.yml`: replace `DOT_NPMRC: ${{ secrets.DOT_NPMRC }}`
  with `JFROG_TOKEN: ${{ secrets.JFROG_TOKEN }}`.
- `fe-pr-snapshot.yml`, `fe-pr-close.yml` and `fe-cleanup-snapshots.yml`: delete the `DOT_NPMRC:` line, because
  `JFROG_TOKEN` is already passed.
- `fe-release.yml` (inherit): no change.

#### 2. README
**File**: `README.md`
**Changes**:
- **`:12`:** "`.npmrc` provisioning uses the in-repo composite `.github/actions/use-npmrc` (input `jfrog-token`;
  `dot-npmrc` is deprecated)…"
- **`:85`:** drop `DOT_NPMRC` from the inherit list.
- **`JFROG_TOKEN` row:**
  - Content: the token needs **read on the `cplace-npm` virtual** in addition to the deploy/delete/annotate
    rights on `cplace-npm-local`. For `cplace-project-planning-fe`, its user must be in `bryntum-readers`.
  - Used for: add "installs: `use-npmrc` writes it literally as `_authToken` for the `cplace-npm` virtual into
    `~/.npmrc` (`npm ci`, `npm view`/`npm search` in snapshot cleanup)".
  - State the trade-off in one sentence: read-only workflows receive this publish-capable token too.
- **`DOT_NPMRC` row:** "**Deprecated.** A complete `.npmrc`. Used only when `JFROG_TOKEN` is not passed; the run
  shows a deprecation warning, and a `::notice::` when both are passed."
- **New migration paragraph after the existing one:**
  - in every caller of the reusables `@master`, replace `DOT_NPMRC:` with `JFROG_TOKEN:` in the `fe-install-deps`,
    `fe-licenses` and `fe-sonar` callers, and delete it in the others;
  - callers on `@release/26.4` and older stay unchanged, and the repository secret stays while a release branch
    uses it;
  - `secrets: inherit` callers switch without an edit;
  - a run with neither secret fails with "No npm credentials";
  - install auth covers only the proxy: lockfile entries on other JFrog paths are fetched unauthenticated and
    fail, so normalize them first (`tools/scripts/lockfile/README.md`).

#### 3. Lockfile README
**File**: `tools/scripts/lockfile/README.md`
**Changes**: In "The interim mitigation in `use-npmrc`", replace "JFrog URLs stay authenticated by the secret"
with: "Entries on the proxy stay authenticated by the token in the generated `~/.npmrc`. JFrog entries outside the
proxy prefix get no credentials." The other mentions of `use-npmrc` stay valid.

### Success Criteria:

#### Automated Verification:
- [x] No template passes `DOT_NPMRC`: `git grep -n 'DOT_NPMRC' -- .github/workflow-templates` is empty
- [x] Every template that calls `fe-install-deps`, `fe-licenses`, `fe-pr-snapshot`, `fe-pr-close` or `fe-cleanup-snapshots` passes the token: `for f in $(git grep -l -E 'fe-(install-deps|licenses|pr-snapshot|pr-close|cleanup-snapshots)\.yml@' -- .github/workflow-templates); do grep -q 'JFROG_TOKEN: \${{ secrets.JFROG_TOKEN }}' "$f" || echo "MISSING $f"; done` prints nothing
- [x] README marks `DOT_NPMRC` deprecated and names the `cplace-npm` read right: `grep -c 'Deprecated' README.md` increased by 1 compared with `master`, and `grep -q 'cplace-npm` virtual' README.md`
- [x] No whitespace errors: `git diff --check master` is empty
- [x] **HUMAN CHECKPOINT**: Call `AskUserQuestion` now with the question: "Phase 3 complete. Summary: templates pass JFROG_TOKEN and no DOT_NPMRC; README documents JFROG_TOKEN as install credential (cplace-npm read right, trade-off), DOT_NPMRC deprecated, migration steps; lockfile README auth wording updated. Please review the changes and reply 'yes' to continue to Phase 4." Do NOT proceed until the user explicitly approves. This checkpoint cannot be skipped or pre-checked.

#### Manual Verification:
- [x] The README secrets table renders correctly in the GitHub preview of the branch (confirmed by the user on 2026-12-04)

---

## Phase 4: Write the live test plan

### Overview
Write the executable live matrix as `live-test-plan.md` in this topic directory, structured like the 34293 one.
Environment, execution model, helpers, the JFrog rule and teardown are taken by reference from the 34283 harness
(Parts 1, 2 and 4) instead of being copied.

### Changes Required:

#### 1. `live-test-plan.md`
**File**: `specs/2026-12-01_PFM-ISSUE-34294_jfrog-npmrc-secret-cutover/live-test-plan.md` (new)
**Changes**: The document must contain:
- **Expected change:** the three `~/.npmrc` shapes, the notice, warning and error annotations, and that
  `npm view`/`npm search` in cleanup now authenticate through the generated file (D2).
- **Environment:**
  - a read-only state check of `clone-cplace-fe`: its secrets (`JFROG_TOKEN`, `DOT_NPMRC`), its callers and their
    refs, and whether it has an `fe-sonar` caller;
  - the test branch `test/PFM-ISSUE-34294-npmrc`, recreated if stale (P3).
- **Scenario selection rules:**
  - The input case is chosen by caller edits.
  - Every install case needs a cache miss, forced by deleting the `*-modules-*` caches. That is a deletion, so it
    is a consent stop.
  - The release flow (`secrets: inherit`) receives both secrets, so it runs the "both" path.
  - No secret on the clone is deleted. Any secret change is a consent stop.
- **Cases**, each with trigger, expected end state and evidence:

  | ID | Input | Flow | Proves |
  |---|---|---|---|
  | T1 | token | main CI `fe-install-deps` | generated file, `npm ci` against the virtual (re-run of the Phase 1 smoke on the final branch) |
  | T2 | token | `fe-licenses` (PR touching `package.json`) | install + license check |
  | T3 | token | `fe-sonar` (existing or temporary caller) | cache-gated `use-npmrc` path |
  | T4 | token | `fe-pr-snapshot`, labelled PR | install via `~/.npmrc` and publish via dist `.npmrc` in one job |
  | T5 | token | `fe-pr-close` on T4's PR | install + unpublish |
  | T6 | token | `fe-cleanup-snapshots` (dispatch) | `npm view`/`npm search` without E404 (D2) |
  | B1 | both | release flow push on `BR` (inherit) | token wins, `::notice::`, publish + promote + tag |
  | B2 | both | main CI `fe-install-deps` with both lines | `::notice::`, token file |
  | L1 | `DOT_NPMRC` only | main CI `fe-install-deps` | fallback still installs, `::warning::` |
  | L2 | `DOT_NPMRC` only | `fe-pr-snapshot` | fallback in the mixed job |
  | N1 | neither | main CI `fe-install-deps` | fails in `Write ~/.npmrc` with `::error::`, before `npm ci` |

- **Evidence common to all cases (leak check):**
  - the only `_authToken=` lines in any log are the dist `.npmrc` printouts with the literal `${JFROG_TOKEN}`;
  - no log contains the generated `~/.npmrc` content;
  - no `Failed to replace env in config`;
  - every version touched is checked by exact path in `cplace-npm-test` (harness 4.2).
- **The user's pre-merge token check:** a table with one row per FE repo (14). For each repo, record whether its
  `JFROG_TOKEN` reads `cplace-npm`, and for each identity group, an `npm ci` with the generated file. Flag
  office-reports-fe, workflow-fe, resource-management-fe and project-planning-fe (Bryntum packages).
- **Pass criteria** mapped to the design's success criteria, a **report** section to be filled in Phase 5, and
  **teardown** (deferred until after the merge, see "After the Last Push").

### Success Criteria:

#### Automated Verification:
- [x] `live-test-plan.md` lists every case ID: `for id in T1 T2 T3 T4 T5 T6 B1 B2 L1 L2 N1; do grep -q "| $id " specs/2026-12-01_PFM-ISSUE-34294_jfrog-npmrc-secret-cutover/live-test-plan.md || echo "MISSING $id"; done` prints nothing
- [x] No whitespace errors: `git diff --check master -- specs/2026-12-01_PFM-ISSUE-34294_jfrog-npmrc-secret-cutover/` is empty
- [x] **HUMAN CHECKPOINT**: Call `AskUserQuestion` now with the question: "Phase 4 complete. Summary: live-test-plan.md written with cases T1–T6, B1–B2, L1–L2, N1 on clone-cplace-fe, cache-miss and consent rules, leak check, and the 14-repo pre-merge token-check table. Please review the live test plan and reply 'yes' to continue to Phase 5 (execution)." Do NOT proceed until the user explicitly approves. This checkpoint cannot be skipped or pre-checked.

#### Manual Verification:
- [x] Every case can be triggered and evaluated from the document and the harness alone (confirmed by the user on 2026-12-04)
- [x] No case writes to `cplace-npm-local`, a real FE repo, or a real `release/*` branch outside the clone (confirmed by the user on 2026-12-04)

---

## Phase 5: Run the live matrix and the pre-merge token check

### Overview
Run `live-test-plan.md` against the final feature branch through a recreated test branch, and record the results.
Fix any defect on the feature branch, then repeat the affected cases. The user runs the token check across the 14
repos, and the results are recorded in the same document.

### Changes Required:

#### 1. Execution
**Repos**: `collaborationFactory/clone-cplace-fe`, `collaborationFactory/github-actions` (test branch only)
**Changes**: Run the preflight, then the cases in the document's order. Every github-actions push, secret change
and cache or package deletion waits for user confirmation. Capture each run with the harness helpers into the
scratchpad.

#### 2. Report
**File**: `specs/2026-12-01_PFM-ISSUE-34294_jfrog-npmrc-secret-cutover/live-test-plan.md` (report section)
**Changes**: For each case, record:
- the run id and link;
- the verdict;
- the evidence lines;
- the annotations;
- the versions touched in `cplace-npm-test` and their cleanup state;
- any deviation.

Also record the user's token-check table.

#### 3. Fix for D4 (found by B1 on 2026-12-04, approach chosen by the user)
**Files**: `tools/scripts/artifacts/nx-project.ts`, `tools/scripts/artifacts/nx-project.test.ts`
**Changes**: nx restores a published library from its local cache when a later project depends on it, which
replaces its dist directory without the dist `.npmrc`. `promote()` and the failure cleanup then ran against
`JFROG_URL` with only `~/.npmrc`. `DOT_NPMRC` used to cover that by accident; the generated file does not (E401).
- New `restoreNpmrcInDist()`: rewrites the dist `.npmrc` from the content written at publish time, if it is missing.
- `promote()` calls it before `npm dist-tag add`.
- `deleteArtifact()` writes the dist `.npmrc` whenever it is missing and credentials are passed (not only when the
  whole dist directory is missing), and otherwise restores it.
- Three jest tests: promote restores before moving the tag, promote leaves an existing file alone, and the cleanup
  writes the token `.npmrc` before the lookup when the dist directory exists without it.
- Before B1 ran, the feature branch was rebased onto `master` `82d5e28` (PFM-ISSUE-33676), by user decision:
  the branch predated it and still required `GIT_USER*`, which the clone no longer has.

### Success Criteria:

#### Automated Verification:
- [x] Every case in the report has a run id and a verdict: `grep -cE '^\| (T[1-6]|B[12]|L[12]|N1) .*\| (pass|fail|skipped) ' specs/2026-12-01_PFM-ISSUE-34294_jfrog-npmrc-secret-cutover/live-test-plan.md` is at least `11`
- [x] All cases are recorded as `pass`, or a deviation was accepted by the user and is noted in the report (D3 accepted; B1's failure D4 was fixed and B1r passes)
- [x] bats still passes on the final branch: `bats .github/actions/use-npmrc/ tools/scripts/lockfile/` (85 tests, 0 failures, 1 skip: the mode test on Windows)
- [x] The D4 fix is covered: `npx jest tools/scripts/artifacts` passes the three new tests; its only failures are the 8 that also fail on the unchanged tree on Windows (`isE2eAppWithPublicApi` ×2, `getAllNxProjects … public_api.ts` in `utils` and `artifacts-handler-tag`, `NxProject can provide jfrog Url`, `e2e app is not publishable …`)
- [x] The feature branch contains no test-branch refs: `git grep -n '@test/' -- .github` is empty
- [x] **HUMAN CHECKPOINT**: Call `AskUserQuestion` now with the question: "Phase 5 complete. Summary: live matrix on clone-cplace-fe — <n> pass / <n> fail / <n> skipped, D2 <gone|persists>; token check across 14 repos recorded. Please review the report and reply 'yes' to close the plan." Do NOT proceed until the user explicitly approves. This checkpoint cannot be skipped or pre-checked.

#### Manual Verification:
- [x] Spot-check the B1 and L1 run summaries in the GitHub UI: the notice and the warning read as intended (confirmed by the user on 2026-12-04)
- [x] No leftover test versions remain in `cplace-npm-test` beyond those the report deliberately keeps (`26.4.14` ×27, and the four D3 leftovers listed for teardown)

---

## Testing Strategy

### Unit Tests:
`write-npmrc.bats` covers:
- the exact token file;
- token precedence over `DOT_NPMRC`, with the notice;
- the verbatim `DOT_NPMRC` fallback, with the warning;
- the error with neither or with empty strings;
- the rejection of a token containing whitespace;
- that the token is never in the output;
- that an existing file is overwritten;
- mode `600`;
- the registry equal to `JFROG_NPM_PROXY`.

The existing `warn-foreign-registry.bats` stays unchanged and green.

### Integration Tests:
The live matrix on `clone-cplace-fe` (Phases 1 and 5) covers:
- every reusable that runs `use-npmrc`;
- all four input cases;
- D2;
- the leak check.

### Manual Testing Steps:
1. Phase 1 smoke: token-only `npm ci` on the clone with a forced cache miss.
2. Phase 5: the T, B, L and N cases from `live-test-plan.md`.
3. The user's token check across the 14 FE repos.

## After the Last Push

- **Pre-merge token check (moved here from Phase 5; the user's step, before the merge):** fill the 14-repo table in `live-test-plan.md` §5. Every repo needs a verdict, and none may read `fail` without a recorded fix; a `fail` blocks the merge. Recorded in `live-test-plan.md` §5.
- **Merge-time switch:** at the merge, the release flow and the mixed jobs in all 14 repos switch to the token,
  because the token wins. Watch the next pushes on two or three repos' default and release branches for install
  errors. Rollback is a master revert. Recorded in PFM-ISSUE-34294.
- **Reference repos (33675 AC4):** first `cplace-remote-filesystem-fe`, then `cplace-project-planning-fe`
  (including the Bryntum packages). Each switches its `install-deps`/`licenses`/`sonar` callers to `JFROG_TOKEN`
  and deletes the `DOT_NPMRC` lines, then runs CI green with no `::warning::`/`::notice::` from `use-npmrc`.
  After that, the remaining 12 repos follow. Recorded in PFM-ISSUE-34294.
- **Clone teardown:** point the clone's callers back to `@master` with `JFROG_TOKEN`, and delete
  `test/PFM-ISSUE-34294-npmrc`. Each step is a stop. Also delete the four D3 leftovers in `cplace-npm-test`
  (`cf-devkit` and `create-cplace-workspace` at `0.0.0-test-34294-pr-token-6` and `…-pr-legacy-7`) by exact
  path. Recorded in `live-test-plan.md`'s teardown.
- **First snapshot cleanup after the merge (from T6):** D2 is gone, so each repo's scheduled
  `fe-cleanup-snapshots` now gets past the search and really deletes the snapshots older than 4 months that piled
  up while D2 blocked it. On the clone the search alone found 2008 candidates and took 23 min. Watch the first
  scheduled run in two or three repos for duration and for what it deletes. Recorded in PFM-ISSUE-34294.
- **Notice wording for `secrets: inherit` callers (O1, from B1a):** the `use-npmrc` notice says "Remove the
  DOT_NPMRC line from this caller", but an inherit caller (every repo's release flow) has no such line. It shows on
  every release run until the repository secret is deleted. Decide with the user whether to reword it before the
  merge. Recorded in PFM-ISSUE-34294.
- **Cleanup ticket** (to be created; it now holds the design's PR 2):
  - Entry check: a search of the 14 repos' default branches, and of any release branch calling reusables
    `@master`, finds no `DOT_NPMRC` reference.
  - Then remove the `DOT_NPMRC` declarations from all reusables, remove the `dot-npmrc` input, the fallback and
    the notice from `use-npmrc`, and make `jfrog-token` required.
  - Delete the repo secrets only once the last release line through 26.4 is out of support and the direct
    consumers (cplace-e2e, cplace-fe, project-planning-fe) have migrated.
  - Recorded in the cleanup ticket, linked from PFM-ISSUE-34294.
- **33675 AC1/AC3** are revised on the ticket by the user. If D2 persists, it stays on its own ticket.

## Performance Considerations

None. The change writes a three-line file once per job.

## Migration Notes

**Rollback:** revert the merge commit on `master`.

- Repos that still pass `DOT_NPMRC` keep working on the revert.
- A repo that has already replaced `DOT_NPMRC:` with `JFROG_TOKEN:` in its `install-deps`/`licenses`/`sonar`
  callers fails after a revert. `DOT_NPMRC` is required again there, and `JFROG_TOKEN` is undeclared. That repo
  must revert its caller edit too. During the reference-repo window, only the two reference repos are at risk.

Release branches are unaffected: they pin `use-npmrc@release/X.Y` or `bduff9/use-npmrc@v1.1`.

## References

- Research: [Research Document](./research.md)
- Design: [Design Document](./design.md)
- Tickets: [PFM-ISSUE-34294](https://base.cplace.io/pages/chduu2mpiug4855q91t5eerdh/PFM-ISSUE-34294-Use-the-new-secrets-and-remove-the-stored-DOT-NPMRC-secret),
  [PFM-ISSUE-33675](https://base.cplace.io/pages/keq1ackt7c8iqg12ifgx9l6pa/PFM-ISSUE-33675-Standardize-JFrog-npm-read-and-publish-authentication-in-frontend-workflows)
- Similar implementation: `tools/scripts/artifacts/jfrog-credentials.ts:34-52` (precedence, warning, error),
  `tools/scripts/lockfile/warn-foreign-registry.sh:41-45` (loading `lib.sh`)
- Test pattern: `tools/scripts/lockfile/warn-foreign-registry.bats`
- Live tests: [34293 live-test plan](../2026-11-23_PFM-ISSUE-34293_jfrog-authtoken-separate-secrets/live-test-plan.md),
  [34283 harness](../2026-10-12_PFM-ISSUE-34283_consolidate-fe-release-workflow/clone-cplace-fe-live-tests.md)
