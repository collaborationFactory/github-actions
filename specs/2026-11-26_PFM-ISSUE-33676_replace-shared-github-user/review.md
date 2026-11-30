# Code Review: Replace shared GitHub user account in frontend workflows (PFM-ISSUE-33676)

## Iteration 1 — 2026-11-30

*Reviewed two repositories against `plan.md`. github-actions: `origin/master...HEAD` (6 files); agents:
plan-conformance, correctness, craft, test, security. cplace-fe: `origin/main...HEAD` (2 files); agents:
plan-conformance, correctness, craft, security. 5 findings kept, 0 dropped in verification, 0 merged.
Every finding came from craft; all other agents returned none. clone-cplace-fe was not reviewed: it is the test fork, and its changes were pushed directly to its `main` and
`release/*` branches, so there is no feature-branch diff.*

### [1.1] 💡 Bot identity literals duplicated across two workflows, with a history-referencing comment

- [x] Resolved — both steps are now named "Configure git identity" and each carries a comment naming 41898282 as the github-actions[bot] user id; the upmerge comment now states why --global is needed instead of "as before"; the two inline copies were kept, because a composite action isn't justified for two call sites.

**Agent(s):** craft

**Repo:** github-actions

**File(s):**
- [fe-check-upmerge.yml:27](/.github/workflows/fe-check-upmerge.yml#L27)
- [fe-release-flow.yml:144](/.github/workflows/fe-release-flow.yml#L144)

The bot name and noreply email, including the numeric id `41898282`, are hard-coded in two workflows, under
different step names ("Configure git identity" and "Configure git user"). An identity change means editing both.
Aligning the step names would help, or a shared composite action. The comment "--global, as before" describes
the old implementation rather than the code, and will go stale. It should say why `--global` is needed.

### [1.2] 💡 New test restores its mocks inline instead of in `afterEach`

- [x] Resolved — replaced the inline mockRestore() calls with a file-level afterEach that runs jest.restoreAllMocks(), the pattern the artifacts tests use, which also isolates the older tests; all 4 tests pass.

**Agent(s):** craft

**Repo:** github-actions

**File(s):**
- [upmerge.test.ts:85](/tools/scripts/upmerge/upmerge.test.ts#L85)

`execSpy.mockRestore()` and `slackSpy.mockRestore()` run at the end of the test body. If an assertion above them
fails, they are skipped, and the `execSync` mock leaks into later tests. Moving cleanup to
`afterEach(() => jest.restoreAllMocks())` avoids that.

### [1.3] 💡 Removal of `ref: ${{ inputs.GHA_REF }}` is not explained in the diff

- [x] Resolved — no change needed: commit a51b65c and the PR #192 description already name the removal and explain that the input was never declared and always resolved to empty.

**Agent(s):** craft

**Repo:** github-actions

**File(s):**
- [fe-check-upmerge.yml:20](/.github/workflows/fe-check-upmerge.yml#L20)

**Reference(s):**
- [plan.md:158](/specs/2026-11-26_PFM-ISSUE-33676_replace-shared-github-user/plan.md#L158)

The removed line has nothing to do with the git identity, and nothing in the diff explains why it went. The
plan does authorize it: Phase 1 change 1 and design decision 6 delete the undeclared input, which always
resolved to empty. So this is about documentation only. Name the side fix in the commit or PR description, so
a reader of the workflow change doesn't take it for an accident.

### [1.4] 💡 Heal step embeds the App token in a hand-built remote URL

- [x] Resolved — won't fix: the credentialed remote URL is the approach the plan prescribed, and the runner is ephemeral, so the token in .git/config goes away with the job.

**Agent(s):** craft

**Repo:** cplace-fe

**File(s):**
- [heal-visual-baselines.yml:174](../cplace-fe/.github/workflows/heal-visual-baselines.yml#L174)

**Reference(s):**
- [plan.md:460](/specs/2026-11-26_PFM-ISSUE-33676_replace-shared-github-user/plan.md#L460)

`git remote set-url origin "https://x-access-token:${APP_TOKEN}@${SERVER_URL#https://}/…"` builds a
credentialed URL by hand. It assumes the `https://` scheme and leaves the token in `.git/config` for the rest
of the job. This is the approach the plan prescribed: the token is minted after the render steps because of
the one-hour App-token lifetime. A push scoped with `git -c http.extraheader=…` would keep the token out of
`.git/config` and keep the timing.

### [1.5] 💡 Bot noreply addresses are unexplained magic numbers repeated across workflows

- [x] Resolved — added a comment above each bot identity in heal-visual-baselines.yml and deploy_storybook.yaml naming the bot user id and the gh api users/<slug>%5Bbot%5D lookup it comes from.

**Agent(s):** craft

**Repo:** cplace-fe

**File(s):**
- [heal-visual-baselines.yml:172](../cplace-fe/.github/workflows/heal-visual-baselines.yml#L172)
- [deploy_storybook.yaml:44](../cplace-fe/.github/workflows/deploy_storybook.yaml#L44)

The `278916743+sva-actions-upmerge[bot]` and `41898282+github-actions[bot]` addresses carry numeric bot user
ids with no comment saying what they are. A one-line comment would do, for example "id from
`gh api users/<slug>%5Bbot%5D`". The same pattern in github-actions is [1.1].

## Iteration 2 — 2026-11-30

*Reviewed two repositories against `plan.md`. github-actions: `origin/master...HEAD` (6 files); agents:
plan-conformance, correctness, craft, test, security — all returned none. cplace-fe: `origin/main...HEAD` (2 files);
agents: plan-conformance, correctness, craft, security — only correctness returned a finding. 0 findings kept, 1
dropped in verification, 0 merged. The baseline excludes nothing: `test/PFM-ISSUE-33676-bot-identity` was branched
from this feature branch, so it is not a parent.*

Dropped:
- cplace-fe / correctness — "Removing BOT_EMAIL from the gate silently disables the bot-author upmerge signal" — path not in diff

## Iteration 3 — 2026-11-30

*Reviewed two repositories against `plan.md`. github-actions: `origin/master...HEAD` (6 files); agents:
plan-conformance, correctness, craft, test, security — all returned none. cplace-fe: `origin/main...HEAD` (2 files);
agents: plan-conformance, correctness, craft, security — all returned none. best-practices did not run: neither repo
has a rule that covers workflow files. 0 findings kept, 0 dropped in verification, 0 merged. The baseline excludes
nothing: `test/PFM-ISSUE-33676-bot-identity` was branched from this feature branch (plan Phase 2 §1), so it is not a
parent. clone-cplace-fe was not reviewed, as in iterations 1–2: it has no feature branch.*
