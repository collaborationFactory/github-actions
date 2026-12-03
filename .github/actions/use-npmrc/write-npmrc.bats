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
