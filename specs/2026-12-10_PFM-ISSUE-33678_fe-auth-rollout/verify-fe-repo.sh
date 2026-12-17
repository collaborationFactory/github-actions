#!/usr/bin/env bash
# Checks a FE repo checkout against the PFM-ISSUE-33678 / 34960 target shape.
# Usage: verify-fe-repo.sh <repo-dir> [--allow <workflow-file>]...
#   --allow: a repo-local workflow that may still reference DOT_NPMRC (cplace-fe between Phase 6 and 7 only).
set -euo pipefail

[[ $# -ge 1 ]] || { echo "usage: $0 <repo-dir> [--allow <workflow-file>]..."; exit 2; }
dir=$1; shift
allow=()
while [[ $# -gt 0 ]]; do
  if [[ $1 == --allow && $# -ge 2 ]]; then
    allow+=("$2")
    shift 2
  else
    echo "unknown arg $1"
    exit 2
  fi
done
wf="$dir/.github/workflows"
[[ -d $wf ]] || { echo "no workflows directory: $wf"; exit 2; }
shopt -s nullglob
files=("$wf"/*.yml "$wf"/*.yaml)
[[ ${#files[@]} -gt 0 ]] || { echo "no workflow files in $wf"; exit 2; }
fail=0
err() { echo "FAIL: $*"; fail=1; }

# 1. no legacy credentials
while IFS= read -r hit; do
  rel=${hit#"$wf"/}
  base=${rel%%:*}
  [[ " ${allow[*]-} " == *" $base "* ]] || err "legacy secret: $rel"
done < <(grep -HnE '\bDOT_NPMRC\b|JFROG_BASE64_TOKEN|GIT_USER' "${files[@]}" || true)

# 2. no old release callers (same pattern as the fe-release-flow guard)
old=$(grep -lE '^[^#]*github-actions/\.github/workflows/(fe-release|fe-tag)\.yml@' "${files[@]}" || true)
[[ -z $old ]] || err "old release callers: $old"

# 3. every caller of a github-actions FE reusable has a canonical name
canonical='fe-main.yml fe-pr.yml fe-pr-snapshot.yml fe-pr-close.yml fe-licenses.yml fe-cleanup-snapshots.yml fe-check-upmerge.yml fe-release.yml fe-sonar-scan.yml'
# the callers marked "required: yes" in the README's FE repository layout
required='fe-main.yml fe-pr.yml fe-pr-snapshot.yml fe-pr-close.yml fe-licenses.yml fe-cleanup-snapshots.yml fe-release.yml'
for r in $required; do [[ -f $wf/$r ]] || err "missing required caller: $r"; done
while IFS= read -r f; do
  [[ " $canonical " == *" $(basename "$f") "* ]] || err "non-canonical caller name: $(basename "$f")"
done < <(grep -lE 'collaborationFactory/github-actions/\.github/workflows/fe-' "${files[@]}" || true)
if ! { [[ -f $wf/fe-release.yml ]] && grep -q 'fe-release-flow.yml@' "$wf/fe-release.yml"; }; then
  err "fe-release.yml does not call fe-release-flow"
fi

# 4. required check and permissions (canonical callers only: repo-local workflows keep their permissions)
if ! grep -qE '^\s+name: PR Checks\s*$' "$wf/fe-pr.yml" 2>/dev/null; then
  err "fe-pr.yml has no job named 'PR Checks'"
fi
callers=()
for c in $canonical; do [[ -f $wf/$c ]] && callers+=("$wf/$c"); done
wa=
if [[ ${#callers[@]} -gt 0 ]]; then
  wa=$(grep -lE '^permissions:\s*write-all' "${callers[@]}" || true)
fi
[[ -z $wa ]] || err "write-all: $wa"

# 5. syntax (ubuntu-slim is a GitHub-hosted runner label newer than actionlint 1.7.7).
# Canonical callers must lint clean; findings in repo-local workflows, which the rollout leaves as they are, are warnings.
lint=(actionlint -ignore 'label "ubuntu-slim" is unknown')
local_files=()
for f in "${files[@]}"; do [[ " $canonical " == *" $(basename "$f") "* ]] || local_files+=("$f"); done
if [[ ${#callers[@]} -gt 0 ]]; then
  "${lint[@]}" "${callers[@]}" || err "actionlint"
fi
if [[ ${#local_files[@]} -gt 0 ]]; then
  "${lint[@]}" "${local_files[@]}" || echo "WARN: actionlint findings in repo-local workflows (not a failure)"
fi

if [[ $fail -ne 0 ]]; then
  exit 1
fi
echo "OK: $dir"
