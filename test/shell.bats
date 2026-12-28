#!/usr/bin/env bats

@test "bash regression suite" {
  run "$BATS_TEST_DIRNAME/run.sh" bash
  echo "$output"
  [ "$status" -eq 0 ]
}

@test "zsh regression suite" {
  run "$BATS_TEST_DIRNAME/run.sh" zsh
  echo "$output"
  [ "$status" -eq 0 ]
}
