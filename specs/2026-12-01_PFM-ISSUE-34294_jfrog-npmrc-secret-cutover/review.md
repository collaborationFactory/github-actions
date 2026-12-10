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

## Iteration 2 — 2026-12-04

*Reviewed `origin/master...HEAD` (25 files) against `plan.md`. Agents: plan-conformance, correctness,
craft, test, security; plan-conformance and security returned nothing. 4 findings kept, 0 dropped in
verification, 0 merged.*

### [2.1] 💡 writeNPMRCInDist now runs on the promote and delete paths but still logs "Publishing as JFrog user"

- [x] Resolved — reworded the token-mode log line in writeNPMRCInDist to "Authenticating as JFrog user … with JFROG_TOKEN", which holds on the publish, promote and delete paths alike.

**Agent(s):** craft

**File(s):**
- [nx-project.ts:249](/tools/scripts/artifacts/nx-project.ts#L249)
- [nx-project.ts:391](/tools/scripts/artifacts/nx-project.ts#L391)

**Reference(s):**
- [nx-project.ts:305](/tools/scripts/artifacts/nx-project.ts#L305)

`deleteArtifact` and `promote` now always call `writeNPMRCInDist`, and `deleteSnapshots` calls
`deleteArtifact` once per snapshot. A promote or a snapshot cleanup therefore prints "Publishing as JFrog
user …" once per project or per snapshot, even though nothing is published. Reword the line to describe
authentication (for example "Authenticating as JFrog user … with JFROG_TOKEN"), or move it into the
publish path.

### [2.2] 💡 The three new dist-.npmrc tests copy the same credential setup and call-order assertion

- [x] Resolved — added file-level givenJfrogTokenEnv(url?) and expectDistNpmrcWrittenBeforeNpm(writeFileSync) helpers; the three dist-.npmrc tests and the token test use them.

**Agent(s):** craft

**File(s):**
- [nx-project.test.ts:262](/tools/scripts/artifacts/nx-project.test.ts#L262)
- [nx-project.test.ts:285](/tools/scripts/artifacts/nx-project.test.ts#L285)
- [nx-project.test.ts:350](/tools/scripts/artifacts/nx-project.test.ts#L350)

**Reference(s):**
- [nx-project.test.ts:129](/tools/scripts/artifacts/nx-project.test.ts#L129)

Each of the three new tests sets the same three `process.env.JFROG_*` values and repeats the same
"`.npmrc` written before the first `execSync`" assertion. The existing token test already holds a fourth
copy of the setup. A file-level `givenJfrogTokenEnv()` and `expectDistNpmrcWrittenBeforeNpm(writeFileSync)`,
in the style of the existing `anApp`/`npmShowFails` helpers, would leave each test showing only its
scenario.

### [2.3] 💡 The "rebuild removed it" deleteArtifact test cannot fail differently from the "overwrites an existing" one

- [x] Resolved — replaced the duplicate test with a distMissing test: with the project's dist directory absent, it asserts that the dist .npmrc and a generated package.json (name, version) are both written before the npm lookup.

**Agent(s):** test

**File(s):**
- [nx-project.test.ts:256](/tools/scripts/artifacts/nx-project.test.ts#L256)
- [nx-project.test.ts:260](/tools/scripts/artifacts/nx-project.test.ts#L260)
- [nx-project.test.ts:283](/tools/scripts/artifacts/nx-project.test.ts#L283)

**Reference(s):**
- [nx-project.ts:321](/tools/scripts/artifacts/nx-project.ts#L321)

The [1.1] fix removed the only `existsSync` check on the `.npmrc` path, so the first test's mock (the
`.npmrc` is absent, everything else exists) no longer selects a different code path. Both tests now run
the same code and make the same assertions. Delete the first test, or turn it into a test of the case the
code still separates: the `distMissing` branch, where the dist directory is absent. That branch has no
test.

### [2.4] 💡 The mode tests use GNU-only `stat -c`, so they fail on macOS instead of being skipped

- [x] Resolved — added a file_mode() helper to the bats file that falls back from GNU `stat -c %a` to BSD `stat -f %Lp`; both mode tests use it.

**Agent(s):** correctness

**File(s):**
- [write-npmrc.bats:43](/.github/actions/use-npmrc/write-npmrc.bats#L43)
- [write-npmrc.bats:55](/.github/actions/use-npmrc/write-npmrc.bats#L55)

**Reference(s):**
- [lib.sh:123](/tools/scripts/lockfile/lib.sh#L123)

The two chmod tests skip only on MINGW/MSYS. BSD `stat` on macOS has no `-c` option, so the command
substitution is empty and both tests fail even though the mode is correct. `lib.sh` treats macOS as a
supported developer platform. Fall back to `stat -f %Lp` when `stat -c` fails, or skip on `Darwin` as well.

## Iteration 3 — 2026-12-07

*Reviewed `origin/master...HEAD` (25 files) against `plan.md`. Agents: plan-conformance, correctness,
craft, best-practices, test, security; plan-conformance, correctness, best-practices, test and security
returned nothing. 2 findings kept, 0 dropped in verification, 0 merged.*

### [3.1] 💡 packageExists still guards its cwd on the dist directory existing, which deleteArtifact now always creates first

- [x] Resolved — packageExists now passes cwd: pathToProjectInDist unconditionally; the existsSync-guarded spread is gone.

**Agent(s):** craft

**File(s):**
- [nx-project.ts:249](/tools/scripts/artifacts/nx-project.ts#L249)

**Reference(s):**
- [nx-project.ts:197](/tools/scripts/artifacts/nx-project.ts#L197)

`deleteArtifact` is the only caller of `packageExists`, and it now calls `writeNPMRCInDist`
unconditionally before the lookup. `writeNPMRCInDist` creates the dist directory (`mkdirSync`,
recursive), so the conditional spread at line 197 can no longer take its `{}` branch. A reader is left
assuming the lookup may still run from the repo root without the dist `.npmrc`, which is exactly the
anonymous-404 case the new comment at line 247 says is prevented. Pass `{ cwd: pathToProjectInDist }`
directly, or note that the caller guarantees the directory.

### [3.2] 💡 The "masked as ***" wording was qualified in two places but not in the lockfile README's npm table

- [x] Resolved — the npm 11 row of the README's version table now reads "masked as `***` when from `DOT_NPMRC`".

**Agent(s):** craft

**File(s):**
- [README.md:19](/tools/scripts/lockfile/README.md#L19)

**Reference(s):**
- [README.md:66](/tools/scripts/lockfile/README.md#L66)

The [1.7] fix now says the E404 is masked only when the registry comes from `DOT_NPMRC`: line 19, the
job-summary advisory and the `write-npmrc.sh` comment. The npm version table in the same README still
reads "**`E404`**, masked as `***`" with no condition. Someone debugging this E404 with the generated
`~/.npmrc` expects a masked URL they will not see. Add the same "(when from `DOT_NPMRC`)" condition to
the table cell.

## Iteration 4 — 2026-12-07

*Reviewed `origin/master...HEAD` (25 files) against `plan.md`. Agents: plan-conformance, correctness,
craft, test, security; plan-conformance, correctness and security returned nothing. 3 findings kept,
0 dropped in verification, 0 merged.*

### [4.1] 💡 The PR-snapshot path writes the dist .npmrc twice in a row and logs "Authenticating as JFrog user" twice

- [ ] Resolved

**Agent(s):** craft

**File(s):**
- [nx-project.ts:247](/tools/scripts/artifacts/nx-project.ts#L247)
- [artifacts-handler.ts:177](/tools/scripts/artifacts/artifacts-handler.ts#L177)

**Reference(s):**
- [artifacts-handler.ts:170](/tools/scripts/artifacts/artifacts-handler.ts#L170)

`deleteArtifact` now always writes the dist `.npmrc` itself. In `buildAndPublishProjects`, the handler
has already written the same file a few lines earlier, so every PR-snapshot project writes it twice and
logs the authentication and "wrote .npmrc to:" lines twice. Either keep the handler's write only for
the publish step and let `deleteArtifact` handle the write before the lookup, or add a short comment
that the second write is deliberate.

### [4.2] 💡 deleteArtifact logs "created it" about a directory that only writeNPMRCInDist creates, as a side effect

- [ ] Resolved

**Agent(s):** craft

**File(s):**
- [nx-project.ts:244](/tools/scripts/artifacts/nx-project.ts#L244)
- [nx-project.ts:250](/tools/scripts/artifacts/nx-project.ts#L250)

**Reference(s):**
- [nx-project.ts:320](/tools/scripts/artifacts/nx-project.ts#L320)

`deleteArtifact` records `distMissing` and then logs that the directory was "created", but nothing in
`deleteArtifact` creates it. The `mkdirSync` inside `writeNPMRCInDist` does. The package.json
generation in the `distMissing` branch depends on that hidden side effect too. Create the directory
explicitly in `deleteArtifact`, or extend the comment to say that `writeNPMRCInDist` creates it.

### [4.3] 💡 The missing-dist test does not check the lookup's cwd, so the now-unconditional `cwd` is not tested

- [ ] Resolved

**Agent(s):** test

**File(s):**
- [nx-project.ts:197](/tools/scripts/artifacts/nx-project.ts#L197)
- [nx-project.test.ts:271](/tools/scripts/artifacts/nx-project.test.ts#L271)
- [nx-project.test.ts:286](/tools/scripts/artifacts/nx-project.test.ts#L286)

**Reference(s):**
- [nx-project.test.ts:216](/tools/scripts/artifacts/nx-project.test.ts#L216)

The removed `existsSync` guard behaved differently only when the dist directory was absent, and the new
missing-dist test sets up exactly that case. But it asserts only the `writeFileSync` calls and their
order, never `execSync.mock.calls[0][1].cwd`. The only `cwd` assertion (line 216) runs with `existsSync`
mocked to `true`, so it passes either way. If the conditional spread came back, `npm show` would run
from the repo root without the dist `.npmrc` and this test would still pass. Add
`expect((execSync as jest.Mock).mock.calls[0][1].cwd).toContain(distDir)`.
