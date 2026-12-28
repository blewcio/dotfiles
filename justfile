# Project commands for the dotfiles repo; nothing here deploys or installs anything.

# Lint and test
check: lint test

# Syntax-check the shell files and run ShellCheck on the scripts written for it
lint:
    #!/usr/bin/env bash
    set -euo pipefail
    for f in shellrc.sh shell.d/*.sh; do
      bash -n "$f"
      zsh -n "$f"
    done
    scripts=(bin/clip-copy bin/link-skills deploy.sh update.sh lib/*.sh test/run.sh test/deploy.sh test/benchmark.sh)
    for f in "${scripts[@]}" linux/*.sh; do bash -n "$f"; done
    if command -v shellcheck >/dev/null; then
      shellcheck -x --severity=warning "${scripts[@]}"
    else
      echo "shellcheck not installed: skipped"
    fi

# Run the isolated shell and deployment tests (through Bats when installed)
test:
    #!/usr/bin/env bash
    set -e
    if command -v bats >/dev/null; then
      bats test/shell.bats test/deploy.bats
    else
      status=0
      test/run.sh || status=1
      test/deploy.sh || status=1
      exit "$status"
    fi

# Time Bash and Zsh startup in a throwaway HOME
benchmark runs="20":
    test/benchmark.sh . {{runs}}

# Report which tools used by the shell config and tests are available
doctor:
    #!/usr/bin/env bash
    for tool in bash zsh git fzf fd rg bat eza tmux zoxide fasd direnv glow just bats shellcheck; do
      if path=$(command -v "$tool"); then
        printf 'ok       %-10s %s\n' "$tool" "$path"
      else
        printf 'missing  %s\n' "$tool"
      fi
    done
