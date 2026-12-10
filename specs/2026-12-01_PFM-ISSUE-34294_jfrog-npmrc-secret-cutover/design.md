---
date: 2026-12-01
ticket: PFM-ISSUE-34294
related: PFM-ISSUE-33675
topic: "Runtime-generated read .npmrc from JFROG_TOKEN and removal of DOT_NPMRC from master"
status: approved-for-planning
research: ./research.md
---

# Runtime-generated `.npmrc` and `DOT_NPMRC` cutover - Design Approach

## Overview

Replace the stored whole-`.npmrc` secret `DOT_NPMRC` in the shared FE workflows with a `~/.npmrc` generated at
runtime from the existing per-repo `JFROG_TOKEN` (introduced by PFM-ISSUE-34293). `use-npmrc` is rewritten in place
to generate the file. A short dual-support window lets the FE repos switch over, and then every `DOT_NPMRC`
reference is removed from master. Deleting the repo secrets is left to a separate cleanup ticket.

## Problem Statement

Install-time npm auth comes from `DOT_NPMRC`, a per-repo secret holding a complete, hand-maintained `.npmrc` that
`use-npmrc` writes verbatim to `~/.npmrc` ([Research §1](./research.md)). The routing and credentials live in
opaque secret text, they drift between repos, and they cannot be reviewed. Publishing already generates its own
`.npmrc` from `JFROG_*` (34293). PFM-ISSUE-34294 asks to generate the read `.npmrc` the same way and to remove
`DOT_NPMRC`. The removal gate, PFM-ISSUE-34301 (all third-party registries proxied through JFrog, Bryntum lockfile
PRs #476–#480 merged), is met.

### Requirements
- The install/read `~/.npmrc` is generated at workflow runtime, not stored as a secret.
- Installs and publishes succeed with the generated file.
- No FE workflow on master relies on `DOT_NPMRC`; `DOT_NPMRC` and its `use-npmrc` usage are removed from master.
- Keep the PFM-ISSUE-34453 `replace-registry-host=never` mitigation and the advisory `warn-foreign-registry.sh` step.

### Constraints
- Default branches follow the reusables and `use-npmrc` at `@master`. Removing a declared secret breaks callers
  that still pass it, and adding a required one breaks callers that don't.
- Release branches are self-contained. On 25.2–26.4 they pin `use-npmrc@release/X.Y`, and 23.1–25.1 use
  `bduff9/use-npmrc@v1.1`. No release line loads the composite from master, so they keep working for as long as
  the `DOT_NPMRC` repo secret exists.
- Credentials are per repo. project-planning-fe must read as `svcusr_cf_projplanning-fe`, the only build identity
  in `bryntum-readers`, and that account is also its `JFROG_USER`.
- Live testing happens only on `clone-cplace-fe`, never on real `release/*` branches. Secret changes need the
  user's consent.

## Design Decisions Summary

1. **One credential, `JFROG_TOKEN`, for read and publish**: the generated `~/.npmrc` authenticates with each
   repo's existing per-repo `JFROG_TOKEN`. No separate read secret is introduced.
   - In most repos the `DOT_NPMRC` install user is already the `JFROG_USER` account
     (`secrets-comparison.md`), and for project-planning-fe this is exactly the Bryntum-entitled identity.
   - 33675 AC1 (separate read/publish secrets) and AC3 (read-only jobs without publish credential) are dropped.
     This is recorded on the ticket.
2. **Generation in `use-npmrc`, rewritten in place, with a literal token**: the composite keeps its path and name
   and gains a `jfrog-token` input. It writes the token literally into `~/.npmrc` (`chmod 600`, never echoed).
   - Exposure is the same as today (credentials already sit in `~/.npmrc`), and no per-step env wiring is
     needed: every later npm call in the job authenticates, including the `npm view`/`npm search` calls in
     `artifacts`/`snapshots`.
   - The `replace-registry-host=never` line, the warn step, the bats tests and the comments that name
     `use-npmrc` all stay. The inaccurate comments at `:20` and `:44` are corrected.
3. **Minimal file content from the shared proxy constant**: `registry=` and `_authToken` keyed to the
   `cplace-npm` virtual, plus `replace-registry-host=never`. There are no scope lines.
   - The URL comes from `JFROG_NPM_PROXY` (`tools/scripts/lockfile/lib.sh:20`), the single source of truth
     shared with the lockfile checks. No URL secret is used.
   - `@fortawesome`, own scopes and Bryntum all resolve through `cplace-npm`, so none of them is handled
     specially.
4. **Dual-support window, token wins**: during migration `use-npmrc` takes `jfrog-token` and `dot-npmrc`, both
   optional, and the reusables declare `JFROG_TOKEN` and `DOT_NPMRC` as `required: false`.
   - Token present: the action generates the file and ignores `DOT_NPMRC`. Only `DOT_NPMRC`: it writes that
     verbatim and emits a `::warning::` deprecation. Neither: it fails with `::error::`. This mirrors 34293's
     `JfrogCredentials.authMode`.
   - Callers that already receive `JFROG_TOKEN` switch at merge: `fe-release-flow` via `secrets: inherit`, and
     the mixed publish/delete jobs. The user checks every repo's `JFROG_TOKEN` for `cplace-npm` read access
     before the merge.
5. **Removal scope: everything on master in two PRs, secrets deleted elsewhere**:
   - PR 1: dual support, templates (pass `JFROG_TOKEN` instead of `DOT_NPMRC`) and the README. Callers then
     migrate repo by repo.
   - PR 2, once every default-branch caller has migrated: drop the `DOT_NPMRC` declarations from all
     reusables, drop the `dot-npmrc` input and fallback from `use-npmrc`, and make `jfrog-token` required.
   - Deleting the `DOT_NPMRC` repo secrets is a separate cleanup ticket. It waits for the last release line
     through 26.4 to go out of support and for the external direct consumers to migrate.
6. **Validation follows the 34293 process**: the user's pre-merge token check, then a live matrix on
   `clone-cplace-fe`, then two reference repos.
   - The matrix covers four input cases: token only, `DOT_NPMRC` only, both, neither. It runs install-deps,
     licenses, sonar, pr-snapshot, pr-close, cleanup-snapshots and the release flow, and includes a log check
     that the token never appears.
   - Reference repos: `cplace-remote-filesystem-fe` (34293 pilot) and `cplace-project-planning-fe` (Bryntum
     identity), green before the remaining 12 repos.

This means:
- Nothing about install auth is hidden in secret text anymore: the read registry is committed code, and the only
  secret is the token each repo already has.
- Most FE workflows switch to the generated file the moment PR 1 merges. Per-repo work is adding `JFROG_TOKEN`
  to the `install-deps`/`licenses`/`sonar` callers and deleting `DOT_NPMRC` lines.
- Repos that haven't migrated show up as deprecation warnings in their run summaries, and a misconfigured repo
  fails with an explicit error instead of an anonymous npm 401/404.
- After PR 2, master contains no reference to `DOT_NPMRC`. Release lines keep running unchanged on their own
  pinned `use-npmrc` and the still-existing repo secret.
- The cleanup-snapshots `npm view`/`npm search` E404 (D2) is expected to disappear as a side effect.

Major trade-offs we're accepting:
1. **No least-privilege split between read and publish**: read-only jobs (`fe-install-deps`, `fe-licenses`,
   `fe-sonar`) now receive a token that can deploy and delete on `cplace-npm-local`. In exchange we avoid a
   second set of secrets to provision and maintain, and avoid a special identity case for project-planning-fe.
   33675 AC1/AC3 are dropped explicitly rather than met.
2. **The token is on disk in `~/.npmrc`**, unlike the dist `.npmrc`'s placeholder style. In exchange there is no
   fragile per-step env wiring. Exposure is the same as with today's `DOT_NPMRC`.
3. **Big switch at merge instead of per-repo opt-in**: with the token winning, the release flow and the mixed jobs
   switch in all repos at once, and rollback is a master revert. In exchange there are far fewer caller edits.
   The risk is moved before the merge through the token check and the clone matrix.
4. **Strict auth scope**: lockfile entries still pointing directly at a non-proxy URL (e.g. `cplace-npm-local/`)
   are fetched without auth and fail. In exchange the token goes only to the read registry, and leftovers are
   exposed instead of masked. The 34301 audit and the warn step cover this.

What we're NOT doing (out of scope):
- Deleting `DOT_NPMRC` repo secrets (separate cleanup ticket).
- Backporting to release lines 23.1–26.4.
- Migrating direct `DOT_NPMRC` consumers outside this repo: cplace-e2e (`bduff9/use-npmrc`, no `JFROG_*`),
  cplace-fe (visual-regression, xray, Windows PR, devkit-test-template, `deploy_storybook`/`DOT_NPMRC_CONTENT`),
  and project-planning-fe (`bryntum-update.yml`, `sonar-scan.yml`). Each is a follow-up.
- A separate read token or read-scoped identity (`JFROG_READ_*`), and the org-level `ENV_CPLACE_ARTIFACTORY_*` pair.
- Adding `~/.npmrc` generation to `fe-snapshot` or `fe-check-upmerge`, which work without it today.
- Removing JFrog secrets from `fe-tag` (decided in 34293), and `dist/` / `.gitignore` test hygiene.
- Minting tokens or setting secrets (done by the user).

Success criteria:
- On `clone-cplace-fe`, all four input cases behave as specified across the full workflow set, cleanup-snapshots
  no longer fails with E404, and no log line contains the token value.
- `cplace-remote-filesystem-fe` and `cplace-project-planning-fe` (including the Bryntum packages) run CI green on
  `JFROG_TOKEN` with no `DOT_NPMRC` passed.
- After PR 2, `git grep -i dot_npmrc` on master finds no workflow, template or action reference, and all 14 FE
  repos' default-branch CI stays green.

## Design Decisions - Details

### Read credential: identity and scoping

**Chosen Approach:** Reuse each repo's existing per-repo `JFROG_TOKEN` (a JFrog reference token of the
`JFROG_USER` service account) for installs as well as publishing.

**Rationale:** The secrets comparison shows that in most repos the `DOT_NPMRC` install user already is the
`JFROG_USER` account, so the account behind `JFROG_TOKEN` already reads `cplace-npm`. A separate shared read
token would complicate project-planning-fe, whose Bryntum access is bound to `svcusr_cf_projplanning-fe`, and
that account is its `JFROG_USER`. One token per repo keeps provisioning as it is today. Repos to double-check
during the pre-merge token check: office-reports-fe and workflow-fe (`JFROG_USER` `svcusr_cf_lowcode_jfrog` vs
`.npmrc` user `svcusr_cf_cplace_docu`), and resource-management-fe (opaque token, read identity unknown).

**Alternatives Considered:**
- **Separate read token (`JFROG_READ_*`), shared identity**: rejected. project-planning-fe would need an
  override or a change to the `bryntum-readers` membership, and the provisioning effort doubles.
- **Read-scoped second token of the same service account**: rejected. It would keep 33675 AC3, but doubles
  per-repo provisioning for a least-privilege gain the user chose to forgo.
- **Org-level `ENV_CPLACE_ARTIFACTORY_ACTOR/_TOKEN`**: rejected. It collapses identities and its rights are
  unknown (as already rejected in 34293).
- **Separate read token, recommended initially**: in the problem framing, reusing `JFROG_TOKEN` was treated as
  ruled out by 34293 Decision 7 ("publish tokens may lack read on the virtual"). This was overturned by the
  user: the assumption that the publish identity differs from the install identity did not hold for most repos,
  and the project-planning-fe identity requirement favours reuse.

**Implications:**
- 33675 AC1/AC3 must be formally revised on the ticket (by the user, together with the requester).
- Read-only reusables now declare `JFROG_TOKEN`, a publish-capable credential.

---

### Generation mechanism and token handling

**Chosen Approach:** Rewrite `.github/actions/use-npmrc` in place. It gets a new `jfrog-token` input, and the
token is written literally into `~/.npmrc` with mode `600` and never echoed.

**Rationale:** Keeping the path keeps every `@master` call site and the warn-step tooling valid. A literal token
matches today's `~/.npmrc` exposure and needs no env propagation. With a `${JFROG_TOKEN}` placeholder, any npm
or npx call in the job without that env var fails with "Failed to replace env in config".

**Alternatives Considered:**
- **Placeholder `${JFROG_TOKEN}` with per-step `env:`**: rejected because it's fragile. Every npm step in about 8
  workflows would need the env var, and a forgotten line breaks only at runtime.
- **Placeholder plus export via `$GITHUB_ENV`**: rejected. It puts the token into the process env of every later
  step, including third-party actions, which is broader exposure than a file in HOME.
- **New composite / TypeScript generator next to `writeNPMRCInDist`**: not pursued. In-place keeps the contract
  stable and the shell composite already hosts both behaviours to preserve.

**Implications:**
- The `artifacts`/`snapshots` composites' `printenv` does not print files, and the token is a masked secret value.
- Comments at `action.yml:20` (prefix misattributed to `JFROG_URL`) and `:44` ("seven workflows") are corrected.

---

### Generated file content and URL source

**Chosen Approach:** A minimal file containing `registry=` set to the `cplace-npm` virtual, `_authToken` keyed to
that same path, and `replace-registry-host=never`. The URL comes from the committed `JFROG_NPM_PROXY` constant
in `tools/scripts/lockfile/lib.sh`.

**Rationale:** This matches the 34301 design's target file. The lockfile checks and the install config share
one source of truth, and the token goes only to the read registry.

**Alternatives Considered:**
- **Auth keyed at `//cplace.jfrog.io/artifactory/api/npm/`**: rejected. It relies on unverified npm parent-path
  credential matching, masks leftover non-proxy lockfile entries the audit is meant to remove, and sends the
  token to every npm repo on the host.
- **Scope lines (`@fortawesome`, own scopes)**: not needed, because all of them resolve through `cplace-npm`.

**Implications:**
- The composite must load the constant from `lib.sh` (it already reaches `tools/scripts/lockfile/` through
  `$GITHUB_ACTION_PATH`).
- Any repo with lockfile entries outside the proxy prefix fails to install. The warn step and a pre-merge
  `npm ci` per identity group catch this early.

---

### Transition: precedence during the dual-support window

**Chosen Approach:** The token wins. `DOT_NPMRC` is the fallback and emits a deprecation `::warning::`. If
neither is present, the action fails with an explicit `::error::`. Both secrets are declared `required: false`
on the reusables during the window.

**Rationale:** This is consistent with 34293's `JFROG_TOKEN`/`JFROG_BASE64_TOKEN` handling. It needs the fewest
caller edits, because the release flow (`secrets: inherit`) and the mixed jobs already receive `JFROG_TOKEN`.
Unmigrated repos are visible as warnings.

**Alternatives Considered:**
- **`DOT_NPMRC` wins while present**: rejected. `fe-release-flow` with `secrets: inherit` could never switch
  before the final removal, so the big switch would only move later. There would also be no deprecation signal,
  and precedence would be the reverse of 34293.

**Implications:**
- Mandatory pre-merge check, done by the user: every repo's `JFROG_TOKEN` can read `cplace-npm`.
- Rollback during the window is a master revert, not a per-repo edit.
- `fe-release-flow`'s nested `install-deps` call gains `JFROG_TOKEN` in its explicit secret list.

---

### Removal scope and release-line reach

**Chosen Approach:** Master only, in two PRs within this ticket. PR 1 adds dual support, templates and README.
PR 2, after all default-branch callers have migrated, removes the `DOT_NPMRC` declarations, the `dot-npmrc`
input and the fallback, and makes `jfrog-token` required. Deleting the repo secrets is a separate cleanup ticket.

**Rationale:** Release branches pin their own `use-npmrc` (`@release/X.Y` on 25.2–26.4, `bduff9/use-npmrc@v1.1`
on 23.1–25.1) and never load it from master. So master can drop the fallback entirely without affecting them.
Only the repo secret keeps release lines alive.

**Alternatives Considered:**
- **This ticket only opens the window, and a follow-up closes it (34293 style)**: rejected, because 34294 would
  close without removing anything.
- **Backport to release lines and remove everything now**: rejected. It touches 4+ release lines across 14 repos
  against the master-only practice, and still can't delete the secrets before the external consumers migrate.

**Implications:**
- The ticket stays open while 14 repos migrate. PR 2 is gated on every default-branch caller being migrated.
- Residual risk: a consumer's release branch still pointing at `@master` reusables (contrary to the README)
  would break at PR 2. A check across the 14 repos before PR 2 covers this.

---

### Validation and reference repositories

**Chosen Approach:** The user's pre-merge token check, then a live matrix on `clone-cplace-fe` (master
redirected to the feature branch) covering the four input cases across install-deps, licenses, sonar,
pr-snapshot, pr-close, cleanup-snapshots and the release flow, plus a token-leak log check. After that,
`cplace-remote-filesystem-fe` and `cplace-project-planning-fe` serve as reference repos (33675 AC4) before the
remaining 12.

**Rationale:** Under token-wins precedence the merge itself is the big switch, so every precedence branch and
the D2 path must be proven on the clone first. project-planning-fe covers the identity-sensitive Bryntum case.

**Alternatives Considered:**
- **Pilot only, no clone matrix**: rejected. A defect would surface across production repos at merge, and the
  fallback and error paths would go unproven before they're live.

**Implications:**
- A `live-test-plan.md` is created during planning, modelled on 34293's.

---

### Side issues from the research

**Chosen Approach:**
- In scope: correcting the `use-npmrc` comments, the deprecated `fe-release.yml` (still on the live path), and
  verifying D2 through the matrix without dedicated code.
- Unchanged: the warn script path, bats tests, `fe-snapshot`, `fe-check-upmerge`.
- Out of scope: `fe-tag` JFrog secrets, `dist/`/`.gitignore`.

**Rationale:** Keep the change focused on the cutover. Items already decided elsewhere (34293) or unrelated stay
out.

**Implications:**
- If D2 persists with the new token, it stays with its own ticket.

## Overall Architecture

At install time each FE job runs `use-npmrc`, which builds `~/.npmrc` from the committed read registry constant
and the repo's `JFROG_TOKEN`, appends the npm-11 mitigation, and runs the advisory lockfile warning. `npm ci` and
every later npm call in the job authenticate through that file. Publishing and deleting keep using the dist
`.npmrc` generated by the TypeScript tooling from the same `JFROG_TOKEN` passed as step env. So one per-repo
token now drives both files, and no npm configuration is stored as a secret.

### Key Components
1. **`.github/actions/use-npmrc`**: generates `~/.npmrc` from `jfrog-token`. During the window it falls back to
   `dot-npmrc` with a warning. It keeps `replace-registry-host=never` and the warn step.
2. **`JFROG_NPM_PROXY` (`tools/scripts/lockfile/lib.sh`)**: the single committed source of the read registry URL.
3. **Reusables** (`fe-install-deps`, `fe-licenses`, `fe-sonar`, `fe-pr-snapshot`, `fe-pr-close`,
   `fe-cleanup-snapshots`, `fe-release`, `fe-release-flow`): pass `JFROG_TOKEN` to `use-npmrc`. They declare
   `DOT_NPMRC` as optional during the window and drop it in PR 2.
4. **Templates (`.github/workflow-templates/fe/`) and README**: pass and document `JFROG_TOKEN` in place of
   `DOT_NPMRC`.
5. **Dist `.npmrc` writer (`nx-project.ts`)**: unchanged.

### Data Flow
`JFROG_TOKEN` repo secret → reusable `secrets.JFROG_TOKEN` → `use-npmrc` input → `~/.npmrc` (read, `cplace-npm`)
→ `npm ci` / `npm view` / `npm search`. In parallel: `JFROG_TOKEN` → `artifacts`/`snapshots` step env →
`dist/<project>/.npmrc` placeholder → `npm publish` / `dist-tag` / `unpublish` on `cplace-npm-local`.

### Integration Points
- FE consumer repos' workflow callers (templates, hand-wired `fe-sonar` callers).
- `fe-release-flow` via `secrets: inherit` (no caller edit), and its explicit secret list to `fe-install-deps`.
- JFrog: `cplace-npm` virtual (read), `cplace-npm-local` (publish), the Bryntum remote via `bryntum-readers`.

## Known Risks

1. **A repo's `JFROG_TOKEN` identity lacks read on `cplace-npm`** (suspects: office-reports-fe, workflow-fe,
   resource-management-fe). Mitigation: the user's pre-merge token check, and fixing the identity or permission
   before merge.
2. **Leftover non-proxy lockfile entries fail without auth.** Mitigation: the 34301 audit, the warn step, and an
   `npm ci` per identity group during the pre-merge check.
3. **Merge switches many repos at once.** Mitigation: the clone matrix before merge, and a fast master revert as
   the rollback.
4. **PR 2 breaks a default-branch caller that still passes `DOT_NPMRC`, or a consumer release branch on
   `@master`.** Mitigation: inventory the 14 repos' callers before PR 2 and gate PR 2 on zero remaining
   references.
5. **The token is readable by every step in jobs that run `use-npmrc`, including read-only jobs.** Accepted
   (trade-off 1). The file is `chmod 600`, and runners are ephemeral.
   - Checked 2026-12-08 (PR #193 review): every job that runs `use-npmrc` is on `ubuntu-latest`, except
     `fe-sonar` on `inputs.GITHUB_RUNNER` (default `medium`). `medium` is a GitHub-hosted larger runner
     (org hosted-runners API: 4-core, Ubuntu 22.04), not self-hosted, so it is ephemeral too. Neither of the
     org's two self-hosted runners carries a `medium` label. The "self-hosted" note in
     `specs/2026-06-05_node24-workflow-migration/research.md` is wrong on this point.

## Next Steps

1. Review this design document.
2. User actions: revise 33675 AC1/AC3 on the ticket, set the target release, and run the token read check.
3. Proceed to implementation planning: `/spec-driven-development:create_plan specs/2026-12-01_PFM-ISSUE-34294_jfrog-npmrc-secret-cutover/design.md`

## References

- Tickets: [PFM-ISSUE-34294](https://base.cplace.io/pages/chduu2mpiug4855q91t5eerdh/PFM-ISSUE-34294-Use-the-new-secrets-and-remove-the-stored-DOT-NPMRC-secret),
  [PFM-ISSUE-33675](https://base.cplace.io/pages/keq1ackt7c8iqg12ifgx9l6pa/PFM-ISSUE-33675-Standardize-JFrog-npm-read-and-publish-authentication-in-frontend-workflows)
- Research: [research.md](./research.md)
- Secrets overview: `C:/cplace-dev/secrets fe repos/secrets-comparison.md` (local, not committed)
- Prior designs: [34293 design](../2026-11-23_PFM-ISSUE-34293_jfrog-authtoken-separate-secrets/design.md),
  [34293 live-test plan](../2026-11-23_PFM-ISSUE-34293_jfrog-authtoken-separate-secrets/live-test-plan.md),
  [34301 design](../2026-11-16_PFM-ISSUE-34301_third-party-npm-registries-jfrog/design.md)
- Similar features: `tools/scripts/artifacts/jfrog-credentials.ts` (precedence/fallback pattern),
  `tools/scripts/artifacts/nx-project.ts` `writeNPMRCInDist()` (generated publish `.npmrc`)
