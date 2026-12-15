# FE 2.0 Authentication Rollout and Workflow Unification (PFM-ISSUE-33678 + 34960) - Design Approach

## Overview

Roll out the epic WP-1963 workflow changes (new JFrog credentials, shared-user removal, the single release flow) to the
14 `frontend-product` repos plus cplace-e2e, and in the same per-repo PRs bring the 14 product repos to one canonical
set of workflow files (PFM-ISSUE-34960). The github-actions templates are fixed first and become the canonical shape;
each repo then gets one PR on its default branch. Release branches are not touched; the new shape reaches release
lines at the 27.1 branch-off.

## Problem Statement

The epic changed how the shared FE workflows authenticate to JFrog (`JFROG_TOKEN` instead of `DOT_NPMRC` and
`JFROG_BASE64_TOKEN`) and to GitHub (`GITHUB_TOKEN` and the bot identity instead of the shared `GIT_USER*` user), and
merged the two-step release into one release flow. None of the 15 FE repos has adopted any of it. They work only
because github-actions master still accepts the deprecated secrets, so the security benefit is not realized and the
legacy credentials cannot be retired. Separately, the FE repos use four different sets of workflow file names
(`fe-*`, `push_main`/`pr_open`, cplace-fe's `.yaml` set, loomeo's set) and their content has drifted, so every change
has to be made several ways and there is no uniform CI layout.

### Requirements
- 33678 AC1: an inventory of the technical users used across the FE repos.
- 33678 AC2: all in-scope repos migrated to the new authentication setup.
- 33678 AC3: legacy credentials removed from migrated repos (interpreted per decision 4).
- 34960 AC1–AC5 for the 14 product repos: same file, workflow and job names, shared logic in one place, no obsolete
  workflows, functionally equivalent build/test/publish, no PR blocked by a missing required check.

### Constraints
- Release branches (`release/*`, 26.4 and older) are not edited: they pin `@release/X.Y` reusables, which know neither
  `JFROG_TOKEN` nor `fe-release-flow.yml`.
- Release lines 23.x–26.4 still need `DOT_NPMRC`, `JFROG_BASE64_TOKEN`, `GIT_USER_TOKEN`, `GIT_USER` and
  `GIT_USER_EMAIL` until they leave support.
- The required status check in org ruleset `product-fe` is `PR Checks`; every PR caller must keep a job with that name.
- `fe-release-flow`'s guard fails while any old `fe-release.yml`/`fe-tag.yml` caller remains on the branch, so the
  release swap must happen in one commit.
- The default branches should be migrated before the 27.1 branch-off.
- Epic out of scope: reusable workflow components, FE source changes, backend workflows.

## Design Decisions Summary

1. **Templates first**: one github-actions master PR fixes the FE templates before any repo PR, so that each repo PR
   is "the template plus documented per-repo deviations".
   - Remove the stale `GHA_REF`/`GHA_BASE` inputs in `fe-pr`, pass the Sonar token and properties, add a `sonar-scan`
     template, make the licenses path an input, add a `!release/*-beta` exclusion option, fix the cosmetic defects.
   - The fixed templates are also the source for the FE skeleton in 35053.
2. **Scope: 14 product repos, plus cplace-e2e for credentials only**: 34960 is folded in for its tasks 1–4, 6 and 7 on
   the product repos.
   - The skeleton (34960 task 5, AC6) moves to 35053; frontend-project and untyped `-fe` repos get a follow-up. 34960
     stays open for those parts.
3. **One PR per repo on the default branch** (`master`; `main` for cplace-fe, loomeo, dataciders), containing:
   - Credentials: `JFROG_TOKEN` instead of `DOT_NPMRC`/`JFROG_BASE64_TOKEN`; no `GIT_USER*`.
   - Release flow: the old release and tag-push callers replaced in one commit by the single `fe-release.yml` caller.
   - Names: canonical `fe-*.yml` file names and template workflow `name:`s.
   - Content: the template content, with the repo's deviations documented.
4. **Credential cleanup only where nothing uses it**: delete only secrets that no live branch uses, after checking
   every live branch. Everything else is recorded in the inventory with the condition that unblocks it, for the cleanup
   ticket.
   - Candidates now: project-planning `DOT_NPMRC_TEST`, cplace-e2e `PAT_TOKEN`, cplace-fe `GH_ACTION_BOT`,
     `CPLACE_TOKEN`, `GRADLE_PROPERTIES`.
   - The reusable fallbacks, a required `JFROG_TOKEN` and deleting `fe-tag.yml`/the deprecated `fe-release.yml` stay in
     the cleanup ticket.
5. **Direct `DOT_NPMRC` consumers migrate too**: no default branch uses `DOT_NPMRC` afterwards.
   - Bryntum update (project-planning) and cplace-e2e's two workflows: in their repos' PRs.
   - cplace-fe's ~13 (repo-checks, visual regression ×4, xray, Windows, devkit + 6 callers, storybook): a second
     cplace-fe PR after its canonical one.
6. **cplace-fe is canonical, with documented extras**: renamed to `fe-*.yml` with template content.
   - Extras kept: `repo-checks` and `a11y-report` jobs, custom `pr-checks` needs list, `FOSS_DIST`, its stricter
     per-job permissions, the `-beta` exclusion.
   - The `squad-fe` pusher guard is dropped: every push to `release/*` runs the release flow (from 27.1 on).
7. **Identities**: each `-fe` repo keeps its existing `JFROG_TOKEN`; cplace-e2e gets a new dedicated read-only
   `svcusr` with its own `JFROG_TOKEN`.
8. **Workflow roles**: cleanup-snapshots and licenses are added where missing; the upmerge check only where the
   owner opts in. github-actions `fe-check-upmerge` is the canonical upmerge check.
9. **Permissions**: the template's 4-key workflow-level block replaces `write-all`; per-job least privilege stays with
   35504.
10. **Rollout order**: template PR → pilot remote-filesystem-fe (closes 34287) → project-planning-fe → the remaining
    12 + cplace-e2e, each verified before the next.

This means:
- Every product repo's default branch has the same file names and thin callers, one release flow, and authenticates
  only with its own `JFROG_TOKEN` and `GITHUB_TOKEN`.
- Release lines ≤26.4 keep running unchanged on the old secrets; 27.1 is born on the new shape at branch-off.
- `PR Checks` stays the only required check, so no ruleset change is needed.
- Deleting the remaining legacy secrets is gated only on the old release lines leaving support.
- A future change to an FE workflow is made once in the template and copied identically into every repo.

Major trade-offs we're accepting:
1. AC3 is met as "removed where possible": most legacy secrets stay in the repos for months, in exchange for not
   breaking supported release lines and not holding 33678 open until they leave support.
2. Renaming resets run history and causes modify/delete conflicts on upmerges from release lines ≤26.4; they must be
   resolved by keeping the deletion. We accept this for one naming set.
3. Uniformity is not total: cplace-fe's extras, loomeo/dataciders without e2e, lowcode's check-upmerge (unless its owner
   agrees) and opt-in upmerge checks remain as documented deviations, instead of forcing behaviour changes.
4. From 27.1 on, heal-App baseline commits on cplace-fe start release runs; we accept the extra runs rather than keep a
   one-repo guard tied to an App identity.
5. cplace-e2e's migration depends on a JFrog admin minting its identity.
6. 34960 is split: the skeleton and the frontend-project repos stay open elsewhere.

What we're NOT doing (out of scope):
- Editing any `release/*` branch in any repo.
- Removing the deprecated reusable fallbacks, making `JFROG_TOKEN` required, or deleting `fe-tag.yml` and the
  deprecated `fe-release.yml` (the cleanup ticket).
- Deleting secrets that any live branch still uses.
- frontend-project repos and untyped `-fe` repos (34960 follow-up).
- The FE skeleton in `cplace-build-env-cli` (35053).
- Per-job least-privilege permissions (35504).
- Consolidating `fe-check-upmerge` with cplace-gh-workflows `check-upmerges`.
- Enabling e2e in loomeo or before release in dataciders.
- Revising epic AC1 wording (separate read/publish credentials) and the Shared Source Environment docs (33677).
- Tag rulesets.

Deferred to planning:
- Coordinating with the conflicting open PRs (cplace-fe #2863 and its 26 workflow PRs, paw #173/#159/#197,
  remote-filesystem #77, resource-management #254, cplace-e2e #1750) — sequencing and communication, not shape.
- Whether the per-repo PRs are produced by a script or by a checklist — execution tooling.
- How to verify a secret is unused on every live branch before deleting it — verification method.
- Checking that cplace-e2e's default-branch lockfile installs correctly with the generated npmrc
  (`replace-registry-host=never`) — verification step.
- How the storybook tooling gets its npmrc (pass the generated content, or rely on `~/.npmrc`) — implementation detail.
- Arranging the JFrog admin request for the cplace-e2e identity — process.

Success criteria:
- Every product repo's default branch has only `fe-*.yml` callers with template names, and a green run on every caller
  type with no `use-npmrc` warnings, a snapshot publish and a forced `workflow_dispatch` release run.
- `git grep` for `DOT_NPMRC`, `JFROG_BASE64_TOKEN` and `GIT_USER` on the 15 default branches finds nothing.
- PRs on every repo are still gated by `PR Checks` and none is blocked by a missing check.
- The technical-user inventory exists with a "deletable when" condition for every legacy secret still present.

## Design Decisions - Details

### Template fixes before the rollout

**Chosen Approach:** one github-actions master PR fixes template defects 1–5 and the cosmetic issues before the pilot.

**Rationale:** a verbatim template copy today fails at startup (`fe-pr.yml:40-42` passes `GHA_REF`/`GHA_BASE` to
`fe-code-quality.yml`, which declares neither) or silently drops Sonar in 6 repos. Fixing the template once makes
34960's canonical content one reviewable artifact instead of 14 diverging hand edits, and gives 35053 a correct
source.

**Alternatives Considered:**
- **Keep templates, fix locally in each repo**: Rejected because the templates stay wrong for every future repo and
  the per-repo fixes would drift again.

**Implications:**
- The pilot waits for one github-actions PR.
- The `-beta` exclusion becomes a template option that cplace-fe uses.

---

### Scope of the 34960 fold

**Chosen Approach:** the 14 `frontend-product` repos only; cplace-e2e gets credential edits only (it is
`qa-product` and not an Nx FE repo).

**Rationale:** the product repos are the only ones on `@master` under the shared `product-fe` ruleset and owned by the
team. frontend-project repos pin `@release/YY.N`, belong to other teams and include GitLab CI; the skeleton lives in
`cplace-build-env-cli`, where 35053 already plans it.

**Alternatives Considered:**
- **Product repos plus the skeleton**: Rejected because it touches a second repo whose FE support 35053 already plans.
- **Everything 34960 names**: Rejected because it multiplies the scope with repos needing ref moves and other owners.

**Implications:**
- 34960 cannot be closed by this rollout alone; its remaining parts need a follow-up and 35053.

---

### Legacy credential removal (AC3)

**Chosen Approach:** delete only secrets no live branch uses; record the rest with their unblocking condition.

**Rationale:** release lines ≤26.4 still require the old secrets. The 34293, 34294 and 33676 designs all deferred
their deletion and the fallback removal to a separate cleanup ticket.

**Alternatives Considered:**
- **Absorb the cleanup ticket**: Rejected because it holds 33678 open until 26.4 leaves support.

**Implications:**
- The AC1 inventory gains a "deletable when" column; AC3 is closed as "removed where possible".

---

### Direct `DOT_NPMRC` consumers

**Chosen Approach:** migrate all of them in this ticket; Bryntum and cplace-e2e in their repos' PRs, cplace-fe's in a
second cplace-fe PR after the canonical one, storybook included.

**Rationale:** AC2 "migrated" holds only when no default-branch workflow uses `DOT_NPMRC`. cplace-fe's are test
infrastructure with their own registry quirks (installs without a lockfile, devkit installing paw-fe), so they are
verified and reverted separately from the canonical rewrite.

Storybook was believed blocked (34301 design `:272-273`) because it builds old release branches. Checking cplace-fe
`main` showed it is not: `deploy_storybook.yaml:70-73` writes `~/.npmrc` via `use-npmrc@master`, and
`:98`/`:114` pass the content as `DOT_NPMRC_CONTENT` to the storybook CLIs, which restore the tooling from `main`,
write it to the repo-root `.npmrc` of each version branch (`NpmService.setupNpmrc`) and run `npm ci`. Only `main`'s
workflow and tooling need to change. Risk: the generated npmrc adds `replace-registry-host=never`, so `resolved`
npmjs entries on old branches are fetched from npmjs directly.

**Alternatives Considered:**
- **All in the main per-repo PRs**: Rejected because it mixes cplace-fe's canonical rewrite with risky test-infra
  changes in a repo with 26 open workflow PRs.
- **Shared callers only; direct consumers in follow-ups**: Rejected because AC2 would hold only for shared workflows
  and cplace-e2e would get nothing.

**Implications:**
- Storybook is verified with a full deploy over every configured version.
- After this, the cleanup ticket's only gate for `DOT_NPMRC` is the release lines leaving support.

---

### cplace-fe: canonical with documented extras

**Chosen Approach:** rename to `fe-*.yml` with template content; keep `repo-checks`, `a11y-report`, a custom
`pr-checks` needs list, `FOSS_DIST`, its stricter per-job permissions and the `-beta` exclusion as documented
deviations.

**Rationale:** after the template fixes, only the extra jobs remain outside the template, and they fit as deviations.
Making it an exception would leave 34960 AC1 failing for the repo most people work in.

**Alternatives Considered:**
- **Documented exception (credentials and release swap only)**: Rejected because the set-C names and layout would
  remain, and every future change would still be made two ways.

**Implications:**
- The largest renaming PR; coordinating its open PRs is part of planning.

---

### cplace-fe release trigger

**Chosen Approach:** drop the `squad-fe` pusher guard; every push to `release/*` runs the release flow.

**Rationale:** the guard (`push_to_release.yaml:43`, `pusher.name != 'squad-fe'`) skipped tagging for pushes made
by the shared user, which is being retired. On `main`, heal already pushes as the `sva-actions-upmerge` App and
storybook as `github-actions[bot]` (`GITHUB_TOKEN` pushes start no workflow). The other 13 repos have no guard.
The change applies only to the `main` caller, so it takes effect from release/27.1 on; release lines ≤26.4 keep their
own caller and guard.

(Correction to research §B, which had the guard's direction reversed.)

**Alternatives Considered:**
- **Carry the intent over as an `if:` skipping the heal App**: Rejected because it invents a one-repo deviation tied
  to an App identity.

**Implications:**
- From 27.1 on, heal baseline commits start release runs (build, e2e, tag only if affected).

---

### cplace-e2e identity

**Chosen Approach:** a new dedicated read-only `svcusr` for cplace-e2e, its token stored as `JFROG_TOKEN`.

**Rationale:** follows one-identity-per-repo and replaces a reference `_authToken` whose owner is unknown.

**Alternatives Considered:**
- **Reuse an existing identity (e.g. `squad_fe`)**: Rejected because it spreads the shared generic identity the epic
  is moving away from.
- **Store the current reference token as `JFROG_TOKEN`**: Rejected because the owner stays unknown and it cannot be
  rotated with confidence.

**Implications:**
- Depends on a JFrog admin minting the user and token.

---

### Missing workflow roles

**Chosen Approach:** add cleanup-snapshots (project-planning, resource-management, loomeo) and licenses (loomeo)
where missing; add the upmerge check only where the owner opts in.

**Rationale:** a tie-break between uniformity and behaviour nobody asked for. Cleanup and licenses have no outside
audience; Slack messages land in channels their owners control.

**Alternatives Considered:**
- **Add none**: Rejected because the repos would keep different role sets.
- **Add all everywhere**: Rejected because 9 repos would start posting daily Slack messages.

**Implications:**
- The first cleanup run in the newly added repos deletes snapshots older than 4 months.
- The licenses path must exist or the input must be set (template fix).

---

### Canonical check-upmerge implementation

**Chosen Approach:** github-actions `fe-check-upmerge` (cplace-cli upmerge action, `github-actions[bot]`,
`SLACK_TOKEN_UPMERGE`). lowcode, which calls cplace-gh-workflows `check-upmerges@release/2.0` (`SLACK_BOT_TOKEN`,
`SLACK_UPMERGE_CHANNEL_ID`, fails on missing upmerges), moves only with its owner's agreement; otherwise it is a
documented deviation.

**Rationale:** keeps 4 of 5 users unchanged and the FE template set self-contained; consolidating reusables across the
two central repos is out of the epic's scope.

**Alternatives Considered:**
- **cplace-gh-workflows as canonical**: Rejected because it changes Slack behaviour in 4 repos and does the reusable
  consolidation the epic excludes.

**Implications:**
- The opt-in upmerge check from the roles decision uses `fe-check-upmerge`.

---

### Permissions

**Chosen Approach:** the template's 4-key workflow-level block replaces `write-all`; cplace-fe keeps its stricter
setup.

**Rationale:** removes the worst drift at no design cost and leaves 35504's scope intact.

**Alternatives Considered:**
- **Least privilege per job now (absorb 35504)**: Rejected because it needs a permissions audit of every reusable
  before the template PR and delays the pilot.

**Implications:**
- 35504 later tightens the template and rolls it out itself.

---

### loomeo and dataciders e2e

**Chosen Approach:** keep today's behaviour as documented deviations: `RUN_E2E: false` in both release callers, a
custom `pr-checks` needs list for loomeo.

**Implications:**
- Owners are asked to enable e2e later.

---

### Pilot 34287

**Chosen Approach:** the pilot on cplace-remote-filesystem-fe is repo #1 of this rollout; 34287 is closed against the
verified pilot PR.

**Implications:**
- One plan covers all repos; the verify-before-next gate stays.

---

## Overall Architecture

A template-first, repo-by-repo migration of the default branches, inside the dual-support window that github-actions
master already provides: the deprecated secrets are optional and the old reusables still work, so each repo can switch
independently and release lines stay on their pinned `@release/X.Y` contract until they leave support.

### Key Components
1. **github-actions FE templates** (`.github/workflow-templates/fe/`): the canonical shape every repo copies.
2. **github-actions reusables** (`fe-install-deps`, `fe-release-flow`, `fe-snapshot`, `fe-check-upmerge`, …):
   unchanged in contract; already accept `JFROG_TOKEN` and the old secrets.
3. **Per-repo callers** on each default branch: thin `fe-*.yml` files matching the templates plus documented
   deviations.
4. **Repo-local workflows** with direct npm auth (cplace-fe test infra and storybook, Bryntum update, cplace-e2e):
   switched to the token-generated npmrc.
5. **Technical-user inventory**: per repo, the identities and secrets in use and when each legacy secret becomes
   deletable.

### Data Flow
- Install: caller passes `JFROG_TOKEN` → `use-npmrc` writes `~/.npmrc` (cplace-npm virtual + token) → `npm ci`.
- Publish: `JFROG_TOKEN` + `JFROG_USER` + `JFROG_URL` → snapshot/release publish to JFrog.
- Release: push to `release/*` (from 27.1) or `workflow_dispatch` → `fe-release-flow` (`secrets: inherit`,
  `contents: write`) → build, e2e, tag and GitHub release with `GITHUB_TOKEN`.

### Integration Points
- Org ruleset `product-fe`: required check `PR Checks`, unchanged.
- Release branch-off (27.1): copies default-branch callers and rewrites `@master` to `@release/27.1`; github-actions
  `release/27.1` must carry the new contract.
- Upmerges from release lines ≤26.4 into the default branch: conflicts on renamed or deleted callers are resolved by
  keeping the default-branch state.
- JFrog: per-repo `svcusr_*` identities; a new one for cplace-e2e.

## Known Risks

1. **Upmerge reintroduces an old caller**: a merge from `release/26.4` re-adds `push_to_release.yaml` or similar, and
   `fe-release-flow`'s guard fails on dispatch. - Mitigation: document "keep the deletion" for upmerge conflicts in
   each PR and in the README; the guard makes it visible.
2. **Token read check not recorded**: 34294 §5 verdicts are missing, notably for office-reports, workflow,
   resource-management and project-planning (Bryntum). - Mitigation: run the read check per repo before its PR merges.
3. **Snapshot cleanup backlog**: the first cleanup run deletes about 2000 old snapshots and can run long. -
   Mitigation: watch the first scheduled run per repo.
4. **Forced release run duration**: a forced dispatch builds and e2e-tests all projects; the 120-minute `fe-e2e`
   timeout is unmeasured in large repos. - Mitigation: measure during the pilot and project-planning.
5. **Storybook on old branches**: `replace-registry-host=never` fetches npmjs `resolved` entries directly. -
   Mitigation: a full storybook deploy over all configured versions before merging the second cplace-fe PR.
6. **cplace-e2e identity**: depends on a JFrog admin. - Mitigation: request it at the start, and sequence cplace-e2e
   last.
7. **Branch-off timing**: if 27.1 is cut before the default branches are migrated, 27.1 is born on the old shape. -
   Mitigation: plan the rollout against the branch-off date.

## Next Steps

1. Review this design document
2. Refine if needed based on feedback
3. Proceed to implementation planning: `/spec-driven-development:create_plan specs/2026-12-10_PFM-ISSUE-33678_fe-auth-rollout/design.md`

## References

- Original tickets: PFM-ISSUE-33678, PFM-ISSUE-34960 (epic WP-1963); related 34287, 35053, 35504, 34286, 26147
- Related research: [research.md](./research.md)
- Sibling designs: `specs/2026-10-12_PFM-ISSUE-34283_consolidate-fe-release-workflow/design.md`,
  `specs/2026-11-23_PFM-ISSUE-34293_jfrog-authtoken-separate-secrets/`,
  `specs/2026-12-01_PFM-ISSUE-34294_jfrog-npmrc-secret-cutover/design.md`,
  `specs/2026-11-26_PFM-ISSUE-33676_replace-shared-github-user/design.md`,
  `specs/2026-11-16_PFM-ISSUE-34301_third-party-npm-registries-jfrog/design.md`
- Templates: `.github/workflow-templates/fe/`; README `README.md:18-133`
