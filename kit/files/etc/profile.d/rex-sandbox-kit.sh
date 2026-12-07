# rex-sandbox-kit: start interactive login shells in the sandbox workspace.
# POSIX sh (the Rex terminal runs dash). Does nothing for scripts or
# non-interactive ssh commands, and never overrides a directory you chose.
case $- in *i*) ;; *) return 0 2>/dev/null || exit 0 ;; esac
[ "${REX_KIT_NO_CD:-0}" = "1" ] && return 0
[ "$PWD" = "$HOME" ] || return 0

_rexkit_ws="${WORKSPACE_DIR:-}"
if [ -z "$_rexkit_ws" ] || [ ! -d "$_rexkit_ws" ]; then
  # Fall back to the first host bind mount that is not part of the agent's home.
  _rexkit_ws="$(awk '{
      for (i = 1; i <= NF; i++) if ($i == "-") break
      if ($(i + 2) == "host" && $5 !~ "^/home/agent/") { print $5; exit }
    }' /proc/self/mountinfo 2>/dev/null)"
fi
[ -n "$_rexkit_ws" ] && [ -d "$_rexkit_ws" ] && cd "$_rexkit_ws"
unset _rexkit_ws
