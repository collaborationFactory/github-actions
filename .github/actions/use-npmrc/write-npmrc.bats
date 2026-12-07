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

# GNU stat takes -c, BSD stat (macOS) takes -f.
file_mode() {
  stat -c %a "$1" 2>/dev/null || stat -f %Lp "$1"
}

@test "writes registry, auth token and mitigation when only JFROG_TOKEN is set" {
  export JFROG_TOKEN='test-token'

  run "${WRITE}"

  [ "${status}" -eq 0 ]
  [ "$(cat "${NPMRC}")" = "registry=https://cplace.jfrog.io/artifactory/api/npm/cplace-npm/
//cplace.jfrog.io/artifactory/api/npm/cplace-npm/:_authToken=test-token
replace-registry-host=never" ]
}

@test "prints neither the token nor an annotation when only JFROG_TOKEN is set" {
  export JFROG_TOKEN='secret-token-value'

  run "${WRITE}"

  [ "${status}" -eq 0 ]
  [[ "${output}" != *'secret-token-value'* ]]
  [[ "${output}" != *'::'* ]]
}

@test "makes the written file readable by its owner only" {
  [[ "$(uname -s)" != MINGW* && "$(uname -s)" != MSYS* ]] || skip 'NTFS has no Unix file modes'
  export JFROG_TOKEN='test-token'

  run "${WRITE}"

  [ "${status}" -eq 0 ]
  [ "$(file_mode "${NPMRC}")" = '600' ]
}

@test "tightens a pre-existing ~/.npmrc to owner-only" {
  [[ "$(uname -s)" != MINGW* && "$(uname -s)" != MSYS* ]] || skip 'NTFS has no Unix file modes'
  printf 'stale=content\n' >"${NPMRC}"
  chmod 644 "${NPMRC}"
  export JFROG_TOKEN='test-token'

  run "${WRITE}"

  [ "${status}" -eq 0 ]
  [ "$(file_mode "${NPMRC}")" = '600' ]
}

@test "uses JFROG_NPM_PROXY from lib.sh as the registry" {
  # shellcheck source=tools/scripts/lockfile/lib.sh
  source "${BATS_TEST_DIRNAME}/../../../tools/scripts/lockfile/lib.sh"
  export JFROG_TOKEN='test-token'

  run "${WRITE}"

  [ "${status}" -eq 0 ]
  [ "$(head -n 1 "${NPMRC}")" = "registry=${JFROG_NPM_PROXY}" ]
}

@test "prefers JFROG_TOKEN over DOT_NPMRC and says so in a notice" {
  export JFROG_TOKEN='test-token'
  export DOT_NPMRC='registry=https://legacy.example/npm/'

  run "${WRITE}"

  [ "${status}" -eq 0 ]
  grep -q '_authToken=test-token' "${NPMRC}"
  [[ "$(cat "${NPMRC}")" != *'legacy.example'* ]]
  [[ "${output}" == *'::notice::'* ]]
  [[ "${output}" != *'::warning::'* ]]
}

@test "writes DOT_NPMRC verbatim plus the mitigation, with a deprecation warning, when only it is set" {
  export DOT_NPMRC='registry=https://legacy.example/npm/
//legacy.example/npm/:_auth=abc'

  run "${WRITE}"

  [ "${status}" -eq 0 ]
  [ "$(cat "${NPMRC}")" = "registry=https://legacy.example/npm/
//legacy.example/npm/:_auth=abc
replace-registry-host=never" ]
  [[ "${output}" == *'::warning::'* ]]
  [[ "${output}" == *'DOT_NPMRC is deprecated'* ]]
}

@test "fails without writing a file when neither secret is set" {
  run "${WRITE}"

  [ "${status}" -ne 0 ]
  [[ "${output}" == *'::error::'* ]]
  [[ "${output}" == *'No npm credentials'* ]]
  [ ! -e "${NPMRC}" ]
}

@test "treats empty strings as not set, as a composite passes an omitted input" {
  export JFROG_TOKEN='' DOT_NPMRC=''

  run "${WRITE}"

  [ "${status}" -ne 0 ]
  [[ "${output}" == *'::error::'* ]]
  [[ "${output}" == *'No npm credentials'* ]]
  [ ! -e "${NPMRC}" ]
}

@test "rejects a token containing a space, without printing it or writing a file" {
  export JFROG_TOKEN='secret-part other-part'

  run "${WRITE}"

  [ "${status}" -ne 0 ]
  [[ "${output}" == *'::error::'* ]]
  [[ "${output}" != *'secret-part'* ]]
  [ ! -e "${NPMRC}" ]
}

@test "rejects a token containing a newline, without printing it or writing a file" {
  export JFROG_TOKEN='secret-part
other-part'

  run "${WRITE}"

  [ "${status}" -ne 0 ]
  [[ "${output}" == *'::error::'* ]]
  [[ "${output}" != *'secret-part'* ]]
  [ ! -e "${NPMRC}" ]
}

@test "replaces an existing ~/.npmrc instead of appending to it" {
  printf 'stale=content\n' >"${NPMRC}"
  export JFROG_TOKEN='test-token'

  run "${WRITE}"

  [ "${status}" -eq 0 ]
  [[ "$(cat "${NPMRC}")" != *'stale=content'* ]]
  [ "$(wc -l <"${NPMRC}")" -eq 3 ]
}
