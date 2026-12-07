#!/bin/sh
# install-rex.sh: install the Rex CLI into ~/.local/bin for the agent user.
# Rex checks ~/.local/bin explicitly for SSH connections, so no PATH edits or
# sudo are needed. Idempotent: does nothing when rex is already installed.
set -eu
tag="[rex-sandbox-kit]"
bin="$HOME/.local/bin/rex"
channel="${REX_KIT_CHANNEL:-stable}"

if [ -x "$bin" ] && [ "${REX_KIT_FORCE:-0}" != "1" ]; then
  echo "$tag rex present: $("$bin" -v 2>/dev/null | head -n 1)" >&2
  exit 0
fi

mkdir -p "$HOME/.local/bin"
tmp="$(mktemp)"
trap 'rm -f "$tmp"' EXIT

echo "$tag installing rex ($channel) into $HOME/.local/bin" >&2
# Download first, then run: a failed curl must fail the script (no pipefail in sh).
if ! curl --proto '=https' --tlsv1.2 -fsSL --retry 3 --retry-delay 2 \
    -o "$tmp" https://pkgs.superlogical.com/rex/install.sh; then
  echo "$tag could not download the Rex installer (network/proxy not ready?)" >&2
  exit 1
fi
sh "$tmp" --tarball --user --channel "$channel"

"$bin" -v >&2
