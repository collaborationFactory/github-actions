---
date: 2026-12-01T13:14:08+01:00
git_commit: 87b8f01daa0c99062b6701e150f1daabb8d5e501
branch: master
topic: "PFM-ISSUE-34294 + PFM-ISSUE-33675: runtime-generated read .npmrc, separate JFrog read/publish credentials, removal of DOT_NPMRC / use-npmrc"
tags: [research, codebase, dot-npmrc, use-npmrc, jfrog, npmrc, secrets, fe-workflows, workflow-templates, artifacts]
status: complete
last_updated: 2026-12-01
---

# Research: Runtime-generated `.npmrc` and the `DOT_NPMRC` cutover (PFM-ISSUE-34294 + PFM-ISSUE-33675)

**Date**: 2026-12-01T13:14:08+01:00
**Git Commit**: 87b8f01daa0c99062b6701e150f1daabb8d5e501
**Branch**: master

## Research Question

For both related issues, PFM-ISSUE-34294 ("Use the new secrets and remove the stored DOT_NPMRC secret") and PFM-ISSUE-33675 ("Standardize JFrog npm read and publish authentication in frontend workflows"):

- Where is `DOT_NPMRC` / `use-npmrc` used?
- How is `.npmrc` produced today for install (read) and for publish?
- How are the 34293 secrets wired in?
- What does the codebase need so that:
  - the read `.npmrc` is generated at runtime,
  - read-only jobs cannot reach the publish credential, and
  - `DOT_NPMRC` can be removed?

The scope also includes the unmerged blocker PFM-ISSUE-34301, to judge whether the removal gate is met.

## PFM Ticket Context

### PFM-ISSUE-34294 (primary, used for the folder name)
- **Ticket**: [PFM-ISSUE-34294](https://base.cplace.io/pages/chduu2mpiug4855q91t5eerdh/PFM-ISSUE-34294-Use-the-new-secrets-and-remove-the-stored-DOT-NPMRC-secret)
- **Title**: Use the new secrets and remove the stored DOT_NPMRC secret
- **Type**: PFM-ISSUE, groundwork. Priority high. Status 50.working. The impediment attribute says "Blocked".
- **Target Release**: not set
- **Assignee**: Vladimir Arsov
- **Epic**: WP-1963 Modernize FE 2.0 Frontend Workflow Authentication
- **Links**:
  - Blocked by PFM-ISSUE-34293. That ticket is merged as `87b8f01` (#191).
  - Blocked by PFM-ISSUE-34301. That ticket is in progress.
  - Relates to PFM-ISSUE-33675.
- **Suggested Branch**: `improvement/PFM-ISSUE-34294-Use-the-new-secrets-and-remove-the-stored-DOT_NPMRC` (does not exist yet, locally or on origin)
- **Description**:
  > ## Description
  > Complete the credential cutover: once the new separate user/token secrets are in use, remove the full `.npmrc` that is currently stored as a GitHub Actions secret (`DOT_NPMRC`).
  > ## Requirements
  > - Generate the read/install `.npmrc` at build time from the new secrets (publishing already regenerates `.npmrc` in `dist`).
  > - Remove `DOT_NPMRC` and its `use-npmrc` usage **completely** once covered.
  > - Execute as one coordinated cutover with the new-secrets issue (add new secrets → use them → remove `DOT_NPMRC`).
  > ## Acceptance Criteria
  > - No FE workflow relies on a stored `DOT_NPMRC` secret.
  > - Installs and publishes succeed using the build-time-generated `.npmrc`.
  > ## Dependencies
  > Tightly coupled with (and follows) the new-secrets issue. Gated by the registry work — all third-party registries proxied through JFrog and the registry audit signed off — so removal breaks nothing. Relates to PFM-ISSUE-33675.

### PFM-ISSUE-33675 (related parent story)
- **Ticket**: [PFM-ISSUE-33675](https://base.cplace.io/pages/keq1ackt7c8iqg12ifgx9l6pa/PFM-ISSUE-33675-Standardize-JFrog-npm-read-and-publish-authentication-in-frontend-workflows)
- **Title**: Standardize JFrog npm read and publish authentication in frontend workflows
- **Type**: PFM-ISSUE, groundwork. Priority high. Status 50.working. Topic JFrog Artifactory.
- **Target Release**: not set
- **Assignee**: Vladimir Arsov. Requested by Christian Kaltenbach.
- **Epic**: WP-1963
- **Links**: relates to PFM-ISSUE-34293
- **Suggested Branch**: `improvement/PFM-ISSUE-33675-Standardize-JFrog-npm-read-and-publish-authentication` (does not exist yet)
- **Description**:
  > **User Story**: As a developer maintaining a FE 2.0 frontend repository, I want JFrog npm read and publish credentials stored as separate GitHub Actions secrets with the `.npmrc` generated at workflow runtime, so that credential maintenance is straightforward and read-only jobs cannot accidentally use publish credentials.
  >
  > **Description**: Replace the current pattern of storing a full `.npmrc` in a single GitHub Actions secret. Each JFrog technical user (read and publish) is stored as its own GitHub Actions secret; the `.npmrc` is generated at workflow runtime from those secrets. Read-only jobs do not get access to the publish credential.
  >
  > **Open Questions (decide at implementation start)**: Read user as GitHub organization-level secret vs repository/environment secret; publish user scoping. Whether additional npm scopes need to be added beyond what the current `.npmrc` covers.
  >
  > **Acceptance Criteria**: (1) Read and publish JFrog technical users are stored as separate GitHub Actions secrets. (2) The `.npmrc` file is generated at workflow runtime from those secrets. (3) Read-only jobs do not have access to the publish credential. (4) At least one reference frontend repository runs CI on the new pattern.

## Summary

1. **34293 added only the publish side. No read credential exists.**
   - Commit `87b8f01` added `JFROG_TOKEN`, a JFrog reference token for `JFROG_USER` with deploy, delete and annotate rights on `cplace-npm-local`. It is used as a plain `_authToken` in the generated **dist** `.npmrc`. `JFROG_BASE64_TOKEN` became deprecated.
   - There is no `JFROG_READ_*` or similar read secret anywhere in the repo.
   - 34294's phrase "the new secrets" therefore has no read-side counterpart yet. 33675 AC1 (separate read **and** publish secrets) is only half done.
   - The 34293 design explicitly rejected deriving install auth from `JFROG_USER`/`JFROG_TOKEN`. Two reasons: publish tokens are not guaranteed to have read rights on the `cplace-npm` virtual repo, and it would hand the publish credential to every `npm ci`.
2. **The read/install `.npmrc` has no generator today.**
   - `.github/actions/use-npmrc/action.yml:15` writes the `DOT_NPMRC` secret verbatim to `~/.npmrc`.
   - It then appends `replace-registry-host=never` (`:31`), the PFM-ISSUE-34453 npm-11 mitigation.
   - It then runs `warn-foreign-registry.sh || true` (`:47`).
   - Whatever replaces it must keep both of those behaviours.
3. **`DOT_NPMRC` is declared by 8 reusables and passed by 6 templates.**
   - `fe-release.yml` (template) passes it via `secrets: inherit`.
   - Consumers wire `fe-sonar` by hand.
   - Four publish/delete jobs hold **both** credentials in the same job: `fe-pr-snapshot`, `fe-pr-close`, `fe-cleanup-snapshots`, and `fe-release` / the `fe-release-flow` `release` job.
   - The separation today is per **step**: `JFROG_*` is passed as `env:` on the `artifacts`/`snapshots` step only. Read access goes through `~/.npmrc`, publish access through `dist/<project>/.npmrc`.
4. **The target read `.npmrc` is small.**
   - According to the 34301 design, it is `registry=https://cplace.jfrog.io/artifactory/api/npm/cplace-npm/` plus `//cplace.jfrog.io/artifactory/api/npm/cplace-npm/:_authToken=${<READ_TOKEN>}`, with no scope lines.
   - This holds because the `cplace-npm` virtual includes `cplace-npm-local` and, once 34301 Phase 1 is done, Bryntum.
   - The proxy URL already exists as a hard-coded constant in `tools/scripts/lockfile/lib.sh:20` (`JFROG_NPM_PROXY`). It is not `JFROG_URL`, which is the publish target `cplace-npm-local`.
5. **The removal gate (34301) is not yet met.**
   - Phase 1 (Bryntum remote in JFrog) is done.
   - Phase 2 (the project-planning-fe secret switch, Option B lockfile PRs #476–#480) is paused or pending.
   - Phases 3 and 4 (merge, `audit.md`, README policy section, sign-off) are open.
   - Residual non-JFrog lockfile entries remain on release branches: primeng `git+ssh`, and cplace-e2e `release/26.1` with npmjs.
6. **Release branches and `@master` coupling are the main compatibility constraint.**
   - Templates pin reusables at `@master`, and consumers rewrite that to `@release/X.Y` per branch.
   - Removing the `DOT_NPMRC` declaration or `use-npmrc` from master breaks callers that still pass the secret: undeclared secrets are a validation error for explicit callers.
   - It also breaks branches that still depend on its contents.
   - There is precedent from 34293 and 34282: drop the declaration in master, keep repo secrets until the last dependent release line is out of support.
7. **There are direct `DOT_NPMRC` consumers outside this repo**, which must migrate before the secret can be deleted:
   - cplace-e2e: `bduff9/use-npmrc`
   - cplace-fe: visual-regression, xray, Windows PR, devkit-test-template, `deploy_storybook` with `DOT_NPMRC_CONTENT`
   - project-planning-fe: `bryntum-update.yml` and `sonar-scan.yml`

## Detailed Findings

### 1. The `use-npmrc` composite (current read path)
- Single required input `dot-npmrc` (`.github/actions/use-npmrc/action.yml:3-6`). It has no registry, scope or URL input, so all routing lives inside the secret text.
- `echo "$DOT_NPMRC" > ~/.npmrc` (`:15`) overwrites the runner HOME `.npmrc`.
- `echo 'replace-registry-host=never' >> ~/.npmrc` (`:31`). This is the PFM-ISSUE-34453 mitigation: npm 11.3 drops the proxy path prefix when it rewrites npmjs `resolved` URLs.
  - The comment at `:20` says "the prefix is the JFROG_URL secret". That is inaccurate. The read prefix comes from the `registry=` line inside `DOT_NPMRC` (the `cplace-npm` virtual), while `JFROG_URL` is the publish target.
- `bash ".../tools/scripts/lockfile/warn-foreign-registry.sh" || true` (`:47`) is advisory only. The comment at `:44` says "all seven workflows"; the real count is eight.
- Callers load it as `collaborationFactory/github-actions/.github/actions/use-npmrc@master`, an external ref. Every caller therefore gets master behaviour regardless of its own ref.

### 2. Per-workflow credential map (reusables in `.github/workflows/`)

| Workflow | Job | Credential today | Kind | Notes |
|---|---|---|---|---|
| `fe-install-deps.yml` | install-deps | `DOT_NPMRC` → use-npmrc (`:32-35`), `npm ci` (`:39`) | read | `DOT_NPMRC` is `required: true` (`:10`). use-npmrc runs always. Only `npm ci` is gated on a cache miss. |
| `fe-build.yml` | build | none | read | Uses the node_modules cache. `run-many` runs `npm ci` in the actions repo with no `~/.npmrc`. |
| `fe-e2e.yml` | e2e | `PERCY_TOKEN` (optional) | read | Cache only |
| `fe-code-quality.yml` | code-quality / sonar | `SONAR_CLOUD_TOKEN` (optional) | read | No npm install |
| `fe-sonar.yml` | sonarqube-scan | `DOT_NPMRC` → use-npmrc (`:56-61`), `npm ci` (`:65`) | read | `DOT_NPMRC` required (`:10`). This is the only workflow that gates use-npmrc on a cache miss (`:57`). It has no template; consumers wire it by hand. |
| `fe-licenses.yml` | check-licenses | `DOT_NPMRC` → use-npmrc (`:38-41`), `npm ci` (`:45`) | read | `DOT_NPMRC` required (`:13`) |
| `fe-pr-snapshot.yml` | publish-pr-snapshot | `DOT_NPMRC` → use-npmrc (`:59-62`), `npm ci` (`:66`), then `JFROG_*` env on `artifacts` (`:68-77`) | **publish** | Both credentials in one job |
| `fe-snapshot.yml` | snapshot | `JFROG_*` env on `artifacts` (`:44-53`) | **publish** | No `DOT_NPMRC`. Relies on the install-deps cache. |
| `fe-pr-close.yml` | remove-artifacts | `DOT_NPMRC` → use-npmrc (`:41-44`), `npm ci` (`:48`), `JFROG_*` on `artifacts` with `ONLY_DELETE_ARTIFACTS` (`:50-60`) | **delete** | Both credentials in one job |
| `fe-cleanup-snapshots.yml` | build | `DOT_NPMRC` → use-npmrc (`:39-42`), then `JFROG_*` env on `snapshots` (`:44-50`) | **delete** | `cleanup-snapshots.ts:33,71` runs `npm view` and `npm search` through `~/.npmrc` (`DOT_NPMRC`) |
| `fe-release.yml` (deprecated) | release-version | `DOT_NPMRC` → use-npmrc (`:45-48`), `npm ci \|\| yarn` (`:52`), `JFROG_*` (`:54-61`) | **publish** | Deprecation warning at `:27` |
| `fe-tag.yml` (deprecated) | tag | `JFROG_*` (`:56-65`), `GIT_USER_TOKEN` | bump/tag | No `DOT_NPMRC`. The JFrog secrets are likely unnecessary because bump-only needs no credentials. |
| `fe-check-upmerge.yml` | check-upmerge | none (Slack and git) | read | `upmerge/action.yml:8,10` runs `npm ci` and `npm install -g @cplace/cli` without an `.npmrc` |
| `pr-checks.yml` | lockfile, scripts | none | n/a | `check-lockfile.sh --prefix-only`, shellcheck, bats |
| `fe-release-flow.yml` | guard | none | read | `contents: read` |
| `fe-release-flow.yml` | install-deps | `DOT_NPMRC` passed explicitly (`:78-79`) → fe-install-deps | read | Explicit secret list. A new read secret must be added here. |
| `fe-release-flow.yml` | build, e2e | none / `PERCY_TOKEN` (`:99-100`) | read | |
| `fe-release-flow.yml` | release | `DOT_NPMRC` → use-npmrc (`:134-137`), `npm ci` (`:141`), `JFROG_*` on `artifacts` (`:151-160`), plus a failure-cleanup delete (`:189-198`) | **publish + tag** | `contents: write` (`:112`). The inline job sees every declared secret. |
| `fe-release-flow.yml` | github-release | `github.token` | release | No npm |

**Declared `workflow_call.secrets`:**
- `DOT_NPMRC` is required in `fe-install-deps`, `fe-licenses`, `fe-sonar`, `fe-pr-snapshot`, `fe-pr-close`, `fe-cleanup-snapshots`, `fe-release` and `fe-release-flow`.
- `JFROG_URL` and `JFROG_USER` are required, and `JFROG_TOKEN` and `JFROG_BASE64_TOKEN` are optional, in `fe-snapshot`, `fe-pr-snapshot`, `fe-pr-close`, `fe-cleanup-snapshots`, `fe-release`, `fe-tag` and `fe-release-flow`.

### 3. Publish-side `.npmrc` generation (TypeScript, already runtime-generated)
- `tools/scripts/artifacts/jfrog-credentials.ts`:
  - Reads `JFROG_URL`, `JFROG_USER`, `JFROG_BASE64_TOKEN` and `JFROG_TOKEN` (`:21-31`), each defaulting to `''`.
  - `authMode` (`:34-38`) is TOKEN, LEGACY or NONE, decided by truthiness. Unset optional secrets arrive as `''`.
  - `requireForPublishing()` (`:41-52`): LEGACY logs `::warning::`, NONE logs `::error::` and throws.
  - `getJfrogUrlNoHttp()` (`:54`) strips `https:`.
  - `toJSON()` (`:59`) redacts secrets.
  - `TOKEN_PLACEHOLDER = '${JFROG_TOKEN}'` (`:9`) is written literally, and npm expands it from the step env.
- `tools/scripts/artifacts/nx-project.ts:293-324` `writeNPMRCInDist()` writes `dist/<apps|libs>/<project>/.npmrc`:
  - TOKEN mode: `<scope>:registry=<JFROG_URL>` and `//<host>/<path>/:_authToken=${JFROG_TOKEN}`.
  - LEGACY mode: the four-line `_auth` / `always-auth` / `email` format.
  - It has no default `registry=` and no `replace-registry-host`.
  - Call sites: `artifacts-handler.ts:170` (build → write → publish) and `nx-project.ts:247` (`deleteArtifact` when the dist path is missing; cleanup and `ONLY_DELETE_ARTIFACTS`).
- `tools/scripts/artifacts/configuration.ts:1-5` `getJfrogUrl()` defaults to `https://cplace.jfrog.io/artifactory/cplace-npm-local`. `JFROG_URL` must end with `/` (README).
- Reads that rely on the **ambient** `~/.npmrc` (that is, `DOT_NPMRC`), not on the dist file:
  - `utils.ts:338` (`npm view <scope>/<pkg>`)
  - `cleanup-snapshots.ts:31-33` (`npm view`)
  - `cleanup-snapshots.ts:69-71` (`npm search`)
  - A runtime read `.npmrc` must cover these too.
  - 34293's live test T5 already fails here with E404 via `DOT_NPMRC`. This is pre-existing defect D2, failing since 2026-07.
- The `artifacts` and `snapshots` composites run `printenv` first (`artifacts/action.yml:16`, `snapshots/action.yml:6`). Secret values are masked, but derived values are not. Any token written to a file must not be echoed, or must be registered via `::add-mask::`.
- Tests:
  - `jfrog-credentials.test.ts` covers modes, empty strings and redaction.
  - `nx-project.test.ts:141-152` covers the TOKEN content.
  - `artifacts-handler.test.ts:103-104`, `:161-162` and `:198-199` cover npmrc content expectations.
- No reusable function produces an install `.npmrc`. The closest building blocks are `JfrogCredentials` with its placeholder pattern, and `JFROG_NPM_PROXY` in bash (`lib.sh:20`, deliberately hard-coded, documented at `lib.sh:10-19`).
- Untracked `dist/apps/cf-components/{.npmrc,package.json}` is a jest side effect: a LEGACY-format file with empty values, produced by `artifacts-handler*.test.ts` running with an empty env. It is not a build artifact, and `.gitignore` has no `dist` entry.

### 4. Lockfile tooling (relevant constraints)
- `tools/scripts/lockfile/lib.sh:20`: `JFROG_NPM_PROXY='https://cplace.jfrog.io/artifactory/api/npm/cplace-npm/'`. This is the read proxy. It is hard-coded on purpose and is not `JFROG_URL`.
- `check-lockfile.sh:146-184` asserts a single registry prefix equal to the proxy.
- `normalize-lockfile.sh` rewrites `resolved` URLs onto the proxy, and must not depend on `npm ci`.
- `warn-foreign-registry.sh` references the `replace-registry-host=never` behaviour. It is exercised by bats tests in `pr-checks.yml:57-61`. If the warn step moves out of `use-npmrc`, the comments and tests that name `use-npmrc` must follow.

### 5. Consumer templates (`.github/workflow-templates/fe/`)
All `uses:` are `@master`. Consumers rewrite them to `@release/X.Y` per branch (README `:48-49`).

| Template | `DOT_NPMRC` | JFrog | Other |
|---|---|---|---|
| `fe-main.yml` | install-deps (`:27-28`) | snapshot gets `JFROG_TOKEN`/`URL`/`USER` (`:53-56`) | e2e gets `PERCY_TOKEN` |
| `fe-pr.yml` | install-deps (`:27-28`) | n/a | code-quality gets no secrets |
| `fe-pr-snapshot.yml` | yes (`:19-23`) | yes | n/a |
| `fe-pr-close.yml` | yes (`:19-23`) | yes | n/a |
| `fe-cleanup-snapshots.yml` | yes (`:16-20`) | yes | n/a |
| `fe-licenses.yml` | yes (`:24-25`) | n/a | n/a |
| `fe-release.yml` | via `secrets: inherit` (`:32`) | via inherit | `permissions: contents: write` |
| `fe-check-upmerge.yml` | n/a | n/a | Slack and git |

- README: `:12` describes `use-npmrc` / `dot-npmrc`, `:85-87` lists the required secrets, `:93-109` is the JFrog and npm secrets table (`:101` says `DOT_NPMRC` is "a complete .npmrc … never used for publishing"), and `:103-109` covers the `JFROG_TOKEN` migration and the `@release/26.4`-and-older compatibility split.
- The README has no org-level vs repo-level secret guidance and no "Third-party npm registries" section yet. 34301 Phase 4 plans one.
- `CODEOWNERS` (repo root): `/* @slaven3kopic @alekhya-cplace @senthanal`. Every change needs a Frontend Core approval.

### 6. Least-privilege constraint ("read-only jobs must not get the publish credential")
- `workflow_call` secrets are workflow-wide. Inside one reusable, isolation is possible only per **job** (via the secrets passed to nested `uses:` jobs) or per **step** (via `env:`). The jobs below cannot be isolated at the workflow level.
- Read-only reusables (`fe-install-deps`, `fe-licenses`, `fe-sonar`) declare only `DOT_NPMRC` today. Swapping it for a read-token secret keeps them free of publish credentials.
- In the mixed publish jobs (`fe-pr-snapshot`, `fe-pr-close`, `fe-cleanup-snapshots`, the `fe-release-flow` `release` job), the publish token is already confined to the `artifacts`/`snapshots` step `env:`. The install step would use the read token. This is step-level isolation inside a job that holds both credentials.
- `fe-release-flow` is called with `secrets: inherit` (34283 Decision 6, accepted trade-off). Its nested `install-deps` job gets only explicitly passed secrets (`:78-79`). The inline `release` job sees all of them.
- `fe-snapshot` has no install step. It relies on the cache and needs no read credential, unless a cache miss requires an install, which it does not do today.

### 7. Blocker status: PFM-ISSUE-34301 (unmerged spec folder plus test branch)
- Folder: `specs/2026-11-16_PFM-ISSUE-34301_third-party-npm-registries-jfrog/` (untracked).
  - research.md is complete, design.md is still `draft`, and plan.md is partially executed.
- **Done**: Phase 1 (2026-11-17).
  - JFrog remote `bryntum-remote` (the design says `bryntum-npm-remote`), with includes `@bryntum/**` and `.npm/@bryntum/**`, placed before npmjs in the `cplace-npm` virtual.
  - `cplace-npm-org-proxy` excludes Bryntum.
  - `svcusr_cf_projplanning-fe` has Deploy/Cache rights and is in `bryntum-readers`.
  - `squad_fe` and anonymous access are denied.
- **Paused**: Phase 2.
  - An in-place edit of project-planning-fe's live `DOT_NPMRC` produced E403 from npm.bryntum.com and was reverted.
  - Decision change on 2026-11-18, Option B: re-resolve the Bryntum lock entries on all supported branches. The PRs are project-planning-fe #476 (master), #477 (26.4), #478 (26.3), #479 (26.2) and #480 (26.1).
  - The order is to merge the PRs, then switch the secret.
  - design.md has not been updated for Option B.
- **Open**: Phase 3 (merge) and Phase 4 (`audit.md`, the README "Third-party npm registries" section, sign-off by Vladimir Arsov and Philip). Philip has not yet confirmed the `bryntum-readers` members.
- **Test branch** `origin/test/PFM-ISSUE-34301-dot-npmrc-test` (`5d06eca`, based on `3e8a45b`, before 34293):
  - It switches only `fe-install-deps.yml` and `fe-sonar.yml` to `DOT_NPMRC_TEST`, paired with project-planning-fe's `test/PFM-ISSUE-34301-bryntum-via-jfrog`.
  - Main CI run 44277324607 and Bryntum Update Check 44277343429 succeeded.
  - It is throwaway: it predates `JFROG_TOKEN` handling and must not be merged.
- **What 34301 says the generated read `.npmrc` should be** (design "Overall Architecture"): `registry=https://cplace.jfrog.io/artifactory/api/npm/cplace-npm/` plus `//cplace.jfrog.io/artifactory/api/npm/cplace-npm/:_authToken=…`. No scope lines are needed:
  - `@fortawesome` is redundant.
  - Own scopes (`@cplace-next`, `@cplace-project-planning-fe`) resolve via `cplace-npm`, which includes `cplace-npm-local`.
  - Bryntum resolves via the new remote.
- **Identity constraint**: project-planning-fe's read `.npmrc` must authenticate as `svcusr_cf_projplanning-fe`, the only build identity in `bryntum-readers`. It cannot use the shared `squad_fe` that the other repos use. A single org-level read secret therefore cannot serve project-planning-fe unless that identity changes.
- **Residual gate blockers** (release branches only):
  - primeng-sass-theme `git+ssh` on cplace-fe and resource-management 26.1–26.3.
  - cplace-e2e `release/26.1` with 328 `registry.npmjs.org` entries. It uses `bduff9/use-npmrc`, so it does not get `replace-registry-host=never`, and its replacement must keep a default `registry=` without that line.
  - Neither 34301 doc says whether sign-off covers all supported branches or only default branches.

### 8. Current `DOT_NPMRC` contents across repos (from the 34293/34301 research)
- It is an opaque per-repo whole `.npmrc`.
  - Most repos use `_auth` (basic `user:password`). `cplace-e2e` and `resource-management-fe` use `_authToken`.
  - All have `registry=…/api/npm/cplace-npm/`.
  - Some have redundant scope lines.
  - project-planning-fe, plus a dead entry in cplace-fe, have `@bryntum:registry=https://npm.bryntum.com` plus a **personal** Bryntum JWT.
- All current secrets are **per-repo**. There are no org-level `JFROG_*` or `DOT_NPMRC` secrets.
  - The org does have `ENV_CPLACE_ARTIFACTORY_ACTOR` / `ENV_CPLACE_ARTIFACTORY_TOKEN`, visible to the 15 repos and used by cplace-fe xray and devkit.
  - 34293 rejected that pair for publish because it collapses identities and has unknown rights.
- `JFROG_TOKEN` was set on all FE repos and on `clone-cplace-fe` on 2026-11-24 (34293 live-test-plan §2.1).
  - The callers' switch from `JFROG_BASE64_TOKEN` to `JFROG_TOKEN` is rolling out per repo, starting with the pilot `cplace-remote-filesystem-fe`.

## Code References
- `.github/actions/use-npmrc/action.yml:3-6`: the single `dot-npmrc` input
- `.github/actions/use-npmrc/action.yml:15`: writes the secret verbatim to `~/.npmrc`
- `.github/actions/use-npmrc/action.yml:31`: appends `replace-registry-host=never` (PFM-ISSUE-34453)
- `.github/actions/use-npmrc/action.yml:47`: the advisory `warn-foreign-registry.sh` call
- `.github/actions/artifacts/action.yml:16-21`: `printenv`, `npm ci` in the actions repo, `ts-node main.ts`
- `.github/workflows/fe-install-deps.yml:10,32-35,39`: required `DOT_NPMRC`, then use-npmrc, then `npm ci`
- `.github/workflows/fe-sonar.yml:10,56-61,65`: the cache-gated use-npmrc
- `.github/workflows/fe-licenses.yml:13,38-41,45`
- `.github/workflows/fe-pr-snapshot.yml:19,59-62,66,68-77`: mixed read and publish job
- `.github/workflows/fe-pr-close.yml:19,41-44,48,50-60`: mixed read and delete job
- `.github/workflows/fe-cleanup-snapshots.yml:15,39-42,44-50`: mixed read and delete job
- `.github/workflows/fe-release.yml:15,27,45-48,52,54-61`: deprecated
- `.github/workflows/fe-release-flow.yml:25,78-79,112,134-137,141,151-160,189-198`
- `.github/workflows/fe-snapshot.yml:44-53`: publish, no `DOT_NPMRC`
- `.github/workflows/fe-tag.yml:56-65`: deprecated, JFrog secrets likely unnecessary
- `tools/scripts/artifacts/jfrog-credentials.ts:9,21-31,34-38,41-52,54,59`
- `tools/scripts/artifacts/nx-project.ts:247,293-324,430`: the dist `.npmrc` writer
- `tools/scripts/artifacts/artifacts-handler.ts:130,148-155,170`
- `tools/scripts/artifacts/cleanup-snapshots.ts:14,31-33,69-71,79,102`
- `tools/scripts/artifacts/utils.ts:338`: `npm view` through the ambient `.npmrc`
- `tools/scripts/artifacts/configuration.ts:1-5`: the `JFROG_URL` default (`cplace-npm-local`)
- `tools/scripts/lockfile/lib.sh:10-20`: the hard-coded `JFROG_NPM_PROXY` read proxy
- `tools/scripts/lockfile/check-lockfile.sh:146-184`
- `.github/workflow-templates/fe/*.yml`: consumer callers (see section 5)
- `README.md:12,85-87,93-109`: documentation to update
- `.github/workflows/pr-checks.yml:39-40,57-61`: lockfile check and bats

## Architecture Insights
- **Two `.npmrc` files with different lifetimes.**
  - `~/.npmrc` (read) comes from a secret, today via `use-npmrc`.
  - `dist/<project>/.npmrc` (publish) is generated in TypeScript from `JFROG_*`.
  - npm uses the dist file for `publish`, `dist-tag` and `show` with `cwd` in dist.
  - The ticket's "generate the read `.npmrc` at build time" adds generation for the first file only. The second is already done.
- **The placeholder pattern** (`_authToken=${VAR}`, written literally and expanded by npm from the step env) keeps tokens out of files and logs. It is the established pattern to reuse for the read file. The read step would set the read token as step `env:` for `npm ci` / `npm view` / `npm search`.
  - Caveat: npm expands `${VAR}` when it reads the config. Every later npm invocation in the job that needs the read registry (for example, `npm view` inside the `artifacts`/`snapshots` steps) must also have that env var set. Otherwise npm fails on an unset variable or sends an empty token.
- **The read URL is a constant, not a secret.** `JFROG_NPM_PROXY` is deliberately hard-coded and committed. A read generator can use the same constant, or share it with `lib.sh`, instead of introducing a `JFROG_READ_URL` secret.
- **Secret-contract changes ripple through `@master`.** Reusables and composites are loaded at `@master` (nested calls and `use-npmrc@master`).
  - Removing a declared secret breaks explicit callers that still pass it.
  - Adding a required secret breaks callers that don't pass it.
  - Precedent from 34293/34282: add new secrets as `required: false`, drop old declarations only when callers are migrated, and keep repo secrets until the last release line using them is out of support.
- **`secrets: inherit` for the release flow** (34283) means release callers need no edits for the secret swap, but least privilege comes only from per-job or per-step wiring inside the reusable.
- **Per-repo secrets and identities** are the norm (34293). project-planning-fe needs its own read identity, `svcusr_cf_projplanning-fe`, for Bryntum.

## Historical Context (from specs/)
- `specs/2026-11-23_PFM-ISSUE-34293_jfrog-authtoken-separate-secrets/design.md`:
  - Introduced `JFROG_TOKEN` (optional), kept `JFROG_USER`/`JFROG_URL` required, and deprecated `JFROG_BASE64_TOKEN`.
  - Kept per-repo secrets.
  - Rejected `JFROG_NPM_*` naming and the org-level `ENV_CPLACE_ARTIFACTORY_*` pair.
  - **Explicitly deferred** `DOT_NPMRC`, `use-npmrc` and install auth to 33675 ("What we're NOT doing", Decision 7).
  - Rejected deriving install auth from the publish token.
- `specs/2026-11-23_PFM-ISSUE-34293_jfrog-authtoken-separate-secrets/plan.md` (Migration Notes): the master-only merge, then the pilot repo, then 13 repos. The cleanup ticket that removes the legacy fallback is "to be created".
- `specs/2026-11-23_PFM-ISSUE-34293_jfrog-authtoken-separate-secrets/live-test-plan.md`:
  - Test on `clone-cplace-fe` against `cplace-npm-test`, never on real `release/*`.
  - Secret changes need user consent.
  - T5 fails because of the pre-existing `DOT_NPMRC` E404 in cleanup (D2).
- `specs/2026-11-23_PFM-ISSUE-34293_jfrog-authtoken-separate-secrets/review.md`: open findings 1.1 (test gap for gate paths) and 1.2 (duplicated gate logic).
- `specs/2026-11-16_PFM-ISSUE-34301_third-party-npm-registries-jfrog/{research,design,plan}.md`:
  - The generated read `.npmrc` shape.
  - The Bryntum remote.
  - Option B.
  - The direct-consumer inventory.
  - Known Risk 4: master removal breaks release branches.
  - The replacement for `use-npmrc` must keep `warn-foreign-registry.sh`.
- `specs/2026-10-12_PFM-ISSUE-34283_consolidate-fe-release-workflow/design.md`:
  - Decision 6 and "Secrets and permissions contract" (`:228-245`): `secrets: inherit` was chosen so later secret changes, explicitly including the `DOT_NPMRC` removal, need no caller edits.
  - `:119`: one install definition for later npmrc changes.
- `specs/2026-10-26_PFM-ISSUE-34282_github-token-scoped-permissions/{research,design}.md`: precedent for retiring a secret. Drop the callee declaration and keep repo secrets until no branch needs them. It also shows the hazard of callers passing undeclared secrets, for example cplace-fe `push_main.yaml` with `GIT_USER_TOKEN`.
- External: `C:/cplace-dev/FE2.0-initiative/PFM-Issues-FE2.0-Build-Integration.md:63-123` (FE-B02). It was not read in this session; the 34301 research references it.

## Related Research
- `specs/2026-11-23_PFM-ISSUE-34293_jfrog-authtoken-separate-secrets/research.md`
- `specs/2026-11-16_PFM-ISSUE-34301_third-party-npm-registries-jfrog/research.md`
- `specs/2026-10-26_PFM-ISSUE-34282_github-token-scoped-permissions/research.md`
- `specs/2026-10-12_PFM-ISSUE-34283_consolidate-fe-release-workflow/research.md`
- `specs/2026-06-05_node24-workflow-migration/research.md`: mentions `DOT_NPMRC` in the Node 24 rollout context

## Open Questions
1. **Which secret is the read credential?**
   - 34294 says "use the new secrets", but 34293 delivered only a publish token.
   - Option (a): a new read pair (`JFROG_READ_USER` / `JFROG_READ_TOKEN`, or similar), which satisfies 33675 AC1 and AC3.
   - Option (b): reuse `JFROG_TOKEN`. This contradicts 33675 AC3 and the 34293 Decision 7 rationale.
   - Naming has to be decided.
2. **Scoping of the read secret** (33675 open question): org-level, repo-level or environment-level.
   - An org-level read secret is simplest, but project-planning-fe needs `svcusr_cf_projplanning-fe` for Bryntum.
   - Either the org secret is overridden per repo (a repo secret with the same name takes precedence), or the Bryntum readers group gains the shared read identity.
   - Should `ENV_CPLACE_ARTIFACTORY_ACTOR/_TOKEN` be reused or replaced?
3. **Scopes** (33675 open question): the 34301 design says no scope lines are needed. This needs confirmation for no-lockfile installs (`upmerge` `npm install -g @cplace/cli`, cplace-fe `pull_request_windows` and `devkit-test-template`) and for the `@fortawesome` line.
4. **Where generation lives**:
   - Rewrite `use-npmrc` in place with new inputs, keeping the path stable for `@master` callers.
   - Or add a new composite and delete `use-npmrc` later.
   - Or generate in TypeScript next to `writeNPMRCInDist`.
   - Whichever is chosen must keep `replace-registry-host=never` and the `warn-foreign-registry.sh` step.
5. **Release-branch compatibility.** How long must `use-npmrc` and the `DOT_NPMRC` declaration stay on master (as optional) for `@release/26.x` callers? Is "remove completely" (34294) achievable now, or only after the last supported release line migrates? Who updates the release branches' callers?
6. **Is the 34301 gate met?**
   - Phases 2–4 are open, and the Option B PRs #476–#480 are not yet confirmed merged.
   - The audit scope (all supported branches vs default branch) is undecided.
   - cplace-e2e `release/26.1` (npmjs) and the primeng `git+ssh` entries are unresolved.
7. **Direct consumers outside github-actions** (cplace-e2e, cplace-fe including `deploy_storybook` and `DOT_NPMRC_CONTENT`, project-planning-fe `bryntum-update.yml` / `sonar-scan.yml`): are they in scope for 34294, or tracked separately? The secret can only be deleted per repo after these migrate.
8. **The "coordinated cutover" wording** (34294) vs 34293 Decision 7, which dropped the coordinated cutover. 34293 is merged on its own, so the sequence is now: add the read secret, switch the workflows, then remove `DOT_NPMRC`.
9. **Reference repository** for 33675 AC4: `clone-cplace-fe` (the test clone) or the 34293 pilot `cplace-remote-filesystem-fe`?
10. **Pre-existing D2** (cleanup `npm view`/`npm search` E404 via `DOT_NPMRC`): fix it as part of the new read `.npmrc`, or leave it to its separate ticket?
11. **Housekeeping found along the way**:
    - The `use-npmrc` comment at `:20` misattributes the prefix to `JFROG_URL`.
    - The comment at `:44` says "seven workflows" instead of eight.
    - `fe-tag` passes JFrog secrets it doesn't need.
    - Untracked `dist/` is jest output with no `.gitignore` entry.
    - The target release is not set on either ticket.
