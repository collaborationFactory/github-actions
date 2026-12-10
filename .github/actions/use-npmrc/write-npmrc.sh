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
  # A pre-existing ~/.npmrc keeps its mode when truncated, so a world-readable
  # one would hold the credential until the chmod below. Removing it first
  # makes the write create a new file under the umask.
  rm -f "${npmrc}"
  if [[ -n "${token}" ]]; then
    if [[ "${token}" =~ [[:space:]] ]]; then
      echo '::error::JFROG_TOKEN contains whitespace; check the repository secret.'
      return 1
    fi
    printf 'registry=%s\n%s:_authToken=%s\n' \
      "${JFROG_NPM_PROXY}" "${JFROG_NPM_PROXY#https:}" "${token}" >"${npmrc}"
    if [[ -n "${dot_npmrc}" ]]; then
      echo '::notice::DOT_NPMRC is passed but ignored, because JFROG_TOKEN is set. Remove the DOT_NPMRC line from this caller; with secrets: inherit there is nothing to do until the DOT_NPMRC repository secret is deleted.'
    fi
  elif [[ -n "${dot_npmrc}" ]]; then
    printf '%s\n' "${dot_npmrc}" >"${npmrc}"
    echo '::warning::DOT_NPMRC is deprecated. Pass JFROG_TOKEN instead, see "JFrog and npm secrets" in the github-actions README.'
  else
    echo '::error::No npm credentials: pass the JFROG_TOKEN secret (see "JFrog and npm secrets" in the github-actions README).'
    return 1
  fi

  # PFM-ISSUE-34453 mitigation. npm's default `replace-registry-host=npmjs`
  # rewrites a lockfile's registry.npmjs.org URLs onto the configured
  # registry. npm 10.2.4 does that correctly and the entry resolves through
  # the proxy; npm 11.3.0 DROPS that registry's path prefix (the
  # `/artifactory/api/npm/cplace-npm/` part of the `registry=` URL), producing
  # an E404. In the generated file that URL is committed, not secret; in the
  # DOT_NPMRC fallback it comes from the secret, so the E404 is masked as ***.
  # Measured 2026-08-14 on a runner and locally with the same one-package
  # fixture.
  #
  # `never` makes npm fetch each `resolved` URL verbatim, which survives
  # both versions - at a cost: an entry still on npmjs is then fetched FROM
  # npmjs, outside the proxy. This line buys npm-11 compatibility and
  # spends proxy routing; normalizing the lockfile buys both.
  #
  # This is a no-op on a lockfile that already resolves entirely through
  # the proxy, so it is safe to leave in place, and it is removable once
  # the lockfile advisory in use-npmrc stops firing anywhere.
  echo 'replace-registry-host=never' >>"${npmrc}"
  # Redundant after the rm above, kept as the explicit guarantee.
  chmod 600 "${npmrc}"
}

main "$@"
