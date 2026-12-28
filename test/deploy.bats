#!/usr/bin/env bats

@test "deploy, restore and update suite" {
  run "$BATS_TEST_DIRNAME/deploy.sh"
  echo "$output"
  [ "$status" -eq 0 ]
}
