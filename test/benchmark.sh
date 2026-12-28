#!/usr/bin/env bash
# Time interactive Bash and Zsh startup of a dotfiles tree in a throwaway HOME.
#
# Usage: test/benchmark.sh [dotfiles-dir] [runs]
# Live profiles are never loaded, so plugin managers and prompt themes are not measured.
set -euo pipefail

repo="$(cd "$(dirname "$0")/.." && pwd)"
target="$(cd "${1:-$repo}" && pwd)"
runs="${2:-20}"

home="$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-bench.XXXXXXXX")"
trap 'rm -rf "$home"' EXIT
mkdir -p "$home/dotfiles/shell.d" "$home/dotfiles/config"
cp "$target/shellrc.sh" "$home/dotfiles/"
for module in "$target"/shell.d/*.sh; do
  [[ ${module##*/} == private.sh ]] || cp "$module" "$home/dotfiles/shell.d/"
done
cp -R "$target/config/zsh" "$home/dotfiles/config/"

median_ms() {
  local i
  for ((i = 0; i < runs; i++)); do
    perl -MTime::HiRes=time -e '
      my $start = time;
      system(@ARGV) == 0 or die "shell startup failed\n";
      printf "%.1f\n", (time - $start) * 1000;
    ' env -i HOME="$home" PATH="$PATH" TERM=xterm-256color SHELLRC_LOADED=1 "$@" 2>/dev/null
  done | sort -n | awk '{ v[NR] = $1 } END { print v[int((NR + 1) / 2)] }'
}

source_rc='source "$HOME/dotfiles/shellrc.sh"'
if command -v bash >/dev/null 2>&1; then
  median=$(median_ms bash --noprofile --norc -i -c "$source_rc")
  echo "bash median: $median ms ($runs runs)"
fi
if command -v zsh >/dev/null 2>&1; then
  median=$(median_ms zsh -d -f -i -c "$source_rc")
  echo "zsh  median: $median ms ($runs runs)"
fi
