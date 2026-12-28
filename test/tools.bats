#!/usr/bin/env bats

@test "git, python, linux, container and tmux suite" {
  run "$BATS_TEST_DIRNAME/tools.sh"
  echo "$output"
  [ "$status" -eq 0 ]
}
