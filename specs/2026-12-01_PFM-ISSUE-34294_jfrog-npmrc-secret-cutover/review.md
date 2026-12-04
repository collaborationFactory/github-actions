# Code Review: Runtime-generated `.npmrc` and `DOT_NPMRC` deprecation

## Iteration 1 — 2026-12-04

*Reviewed `origin/master...HEAD` (22 files) against `plan.md`. Agents: plan-conformance, correctness,
craft, test, security. 7 findings kept, 0 dropped in verification, 0 merged.*

### [1.1] 💡 restoreNpmrcInDist copies the mkdir-and-write tail of writeNPMRCInDist

- [x] Resolved — removed restoreNpmrcInDist: promote() and deleteArtifact() now take the JFrog credentials (passed by the handler and deleteSnapshots) and always overwrite the dist .npmrc via writeNPMRCInDist, which no longer logs the file content.

**Agent(s):** craft

**File(s):**
- [nx-project.ts:342](/tools/scripts/artifacts/nx-project.ts#L342)
- [nx-project.ts:343](/tools/scripts/artifacts/nx-project.ts#L343)

**Reference(s):**
- [nx-project.ts:323](/tools/scripts/artifacts/nx-project.ts#L323)

Two places in the class now write `this.npmrcContent` to the dist path, creating the directory first:
`writeNPMRCInDist` and `restoreNpmrcInDist`. A small private `persistNpmrcInDist()` called by both would
leave one place to change if the path or the file mode changes later, for example a `0600` mode for a file
that holds `_auth`.

### [1.2] 💡 deleteArtifact now writes the dist .npmrc in two places, and its if/else hides a no-op branch

- [x] Resolved — no separate change: the [1.1] fix replaced both write paths and the braceless if/else with one unconditional writeNPMRCInDist call before the lookup.

**Agent(s):** craft

**File(s):**
- [nx-project.ts:260](/tools/scripts/artifacts/nx-project.ts#L260)
- [nx-project.ts:262](/tools/scripts/artifacts/nx-project.ts#L262)

**Reference(s):**
- [nx-project.ts:247](/tools/scripts/artifacts/nx-project.ts#L247)

The `else` branch covers two cases. When the file already exists, `restoreNpmrcInDist` returns at once.
When no credentials were passed, the restore actually runs. The dist `.npmrc` is also written in two
places: the existing block for a missing dist directory, and this new block. A single
`ensureNpmrcInDist(jfrogCredentials)` called once before the lookup would show the intent and remove the
duplicate write path. The multi-line if/else has no braces, so the `else` can be misread as falling under
the comment above it.

### [1.3] 💡 write-npmrc.sh sources the lockfile-tooling lib for one constant, and lib.sh still describes itself as lockfile-only

- [x] Resolved — lib.sh's header now names write-npmrc.sh as a consumer, and the JFROG_NPM_PROXY comment says it is also the generated ~/.npmrc registry for every FE workflow.

**Agent(s):** craft

**File(s):**
- [write-npmrc.sh:19](/.github/actions/use-npmrc/write-npmrc.sh#L19)

**Reference(s):**
- [lib.sh:3](/tools/scripts/lockfile/lib.sh#L3)
- [lib.sh:11](/tools/scripts/lockfile/lib.sh#L11)

Reusing `JFROG_NPM_PROXY` is right. But `lib.sh` now has a consumer outside the lockfile tools, and the file
doesn't say so. Someone who edits the constant as "the lockfile invariant" would not know that it also sets
the registry in every consumer's `~/.npmrc`. Name `write-npmrc.sh` as a consumer in the `lib.sh` header and
in the `JFROG_NPM_PROXY` comment.

### [1.4] 💡 No test covers the chmod 600 for a pre-existing ~/.npmrc

- [x] Resolved — added the bats test "tightens a pre-existing ~/.npmrc to owner-only", which starts from a 644 file and asserts 600, with the same MINGW/MSYS skip.

**Agent(s):** test

**File(s):**
- [write-npmrc.sh:67](/.github/actions/use-npmrc/write-npmrc.sh#L67)
- [write-npmrc.bats:36](/.github/actions/use-npmrc/write-npmrc.bats#L36)
- [write-npmrc.bats:127](/.github/actions/use-npmrc/write-npmrc.bats#L127)

The `chmod` is there for an `~/.npmrc` that already exists, because `umask 077` only applies to a new file.
The mode test writes into an empty `HOME`, so it would still pass with the `chmod` line deleted. The
overwrite test starts from an existing file but never checks the mode. Add a test that creates the file
first with `chmod 644`, runs the script, and asserts that `stat -c %a` is `600`. It needs the same
MINGW/MSYS skip as the existing mode test.

### [1.5] 💡 The new else-restore branch in deleteArtifact is never tested

- [x] Resolved — the no-credentials restore branch no longer exists after the [1.1] fix; added "overwrites an existing dist .npmrc before the lookup" to pin the always-write behaviour that replaced it.

**Agent(s):** test

**File(s):**
- [nx-project.ts:260](/tools/scripts/artifacts/nx-project.ts#L260)
- [nx-project.ts:262](/tools/scripts/artifacts/nx-project.ts#L262)

**Reference(s):**
- [nx-project.test.ts:179](/tools/scripts/artifacts/nx-project.test.ts#L179)
- [artifacts-handler.ts:177](/tools/scripts/artifacts/artifacts-handler.ts#L177)

The only new `deleteArtifact` test covers credentials passed with the file missing. Two outcomes are not
pinned. With no credentials, the `npmrcContent` set and the file missing, the file should be restored
before `npm show`. That is the PR-snapshot path. With credentials passed and the file present, the file
should not be rewritten, which is new behaviour. Add one test per case, following the `writeFileSync`/
`execSync` call-order pattern of the existing test.

### [1.6] ❓ The notice wording for secrets: inherit callers is unchanged; the plan's "decide before the merge" item has no recorded outcome

- [x] Resolved — decided with the user to reword: the notice now tells explicit callers to remove their DOT_NPMRC line and secrets: inherit callers that there is nothing to do until the repository secret is deleted.

**Agent(s):** plan-conformance

**File(s):**
- [write-npmrc.sh:37](/.github/actions/use-npmrc/write-npmrc.sh#L37)

**Reference(s):**
- [plan.md:614](/specs/2026-12-01_PFM-ISSUE-34294_jfrog-npmrc-secret-cutover/plan.md#L614)

The notice still says "Remove the DOT_NPMRC line from this caller". A `secrets: inherit` caller, which
every repo's release flow is, has no such line. Under token-wins, every release run in all 14 repos will
show a notice its caller cannot act on until the repository secret is deleted. The plan asks to decide
the wording with the user before the merge. Was keeping it an explicit decision, or is the item still open?

### [1.7] ℹ️ The "E404 masked as ***" explanation now holds only for the DOT_NPMRC fallback

- [x] Resolved — the job-summary advisory and the lockfile README now say the E404 is masked as *** only when the registry comes from the DOT_NPMRC secret; the README no longer blames JFROG_URL.

**Agent(s):** craft

**File(s):**
- [write-npmrc.sh:52](/.github/actions/use-npmrc/write-npmrc.sh#L52)
- [write-npmrc.sh:53](/.github/actions/use-npmrc/write-npmrc.sh#L53)

**Reference(s):**
- [warn-foreign-registry.sh:89](/tools/scripts/lockfile/warn-foreign-registry.sh#L89)
- [README.md:19](/tools/scripts/lockfile/README.md#L19)

The new comment correctly says that the failing URL is visible with the generated file. The job-summary
advisory and the lockfile README still say the E404 is always masked, and the README still blames the
`JFROG_URL` secret. A developer reads that text while debugging exactly this E404, and it is wrong for
every caller that switches to `JFROG_TOKEN`. Qualify both as "masked as `***` when the registry comes from
the `DOT_NPMRC` secret".
