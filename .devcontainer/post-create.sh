#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

echo "==> installing toolchain via mise"
mise trust
mise install

# Put mise shims on PATH for the rest of THIS script. /etc/bash.bashrc is not
# sourced in non-interactive shells, so without this `quint`, `claude` etc.
# would not be resolvable below.
eval "$(mise activate bash)"

for bin in node quint claude; do
  if ! command -v "$bin" >/dev/null 2>&1; then
    echo "!! $bin not on PATH after 'mise install' — check mise.toml" >&2
    exit 1
  fi
done

echo "==> installing Apalache (model checker for \`quint verify\`)"
APALACHE_DIR="${APALACHE_DIST:-$HOME/apalache}"
if [ ! -x "$APALACHE_DIR/bin/apalache-mc" ]; then
  mkdir -p "$APALACHE_DIR"
  URL=$(curl -fsSL https://api.github.com/repos/apalache-mc/apalache/releases/latest \
    | grep -oE 'https://[^"]+/apalache\.tgz')
  curl -fsSL "$URL" | tar xz -C "$APALACHE_DIR" --strip-components=1
fi

quint --version
"$APALACHE_DIR/bin/apalache-mc" version
claude --version
