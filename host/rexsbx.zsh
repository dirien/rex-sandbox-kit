# rexsbx: open a folder as a Docker Sandbox that is also a Rex host.
#
#   rexsbx                            # current folder, sandbox named after it
#   rexsbx ~/repos/docs               # a specific folder
#   rexsbx ~/repos/docs docs-agent    # custom sandbox name
#   REX_AGENT=claude rexsbx .         # another workload (default: shell)
#
# One-time host setup: `sbx setup ssh`, and allow the kit source:
#   sbx settings set kit.allowedSources '["docker.io/","ghcr.io/dirien/"]'
#
# Source this file from ~/.zshrc (works in bash too).

: "${REX_KIT:=ghcr.io/dirien/rex-kit:latest}"   # or a local path like ~/repos/rex-sandbox-kit/kit
: "${REX_AGENT:=shell}"

rexsbx() {
  local dir name
  dir="$(cd "${1:-$PWD}" && pwd)" || return 1
  name="${2:-rex-$(basename "$dir" | tr '[:upper:]' '[:lower:]' | tr -c 'a-z0-9-\n' '-')}"

  # A kit can only be added when the sandbox is created.
  if ! sbx inspect "$name" >/dev/null 2>&1; then
    sbx create --name "$name" --kit "$REX_KIT" "$REX_AGENT" "$dir" || return 1
  fi

  # Register (or repoint) the Rex host. Rex autostarts its server over SSH.
  rex hosts add "$name" "ssh://$name.sbx" 2>/dev/null \
    || rex hosts edit "$name" --endpoint "ssh://$name.sbx" >/dev/null

  rex -S "$name" ls >/dev/null 2>&1 || true   # first connect starts the server
  rex hosts check "$name"
  echo "Rex: open ssh://$name.sbx, or run: rex -S $name new"
}
