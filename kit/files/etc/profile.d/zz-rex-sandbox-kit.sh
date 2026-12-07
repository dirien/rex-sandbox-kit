# rex-sandbox-kit: make a Rex terminal feel like `sbx run`.
#
# A new Rex session starts in the workspace with the agent running. Quit the
# agent and you are in a shell; further tabs and splits are plain shells.
# POSIX sh, because Rex runs the agent user's /bin/sh (dash). Named zz- so it
# runs after sandbox-persistent.sh. Scripts and one-off commands are untouched.
case $- in *i*) ;; *) return 0 ;; esac

# Rex passes on only a few variables. Take the rest of the sandbox's
# environment from PID 1 (workspace, CA and credential placeholders, model),
# without overriding anything already set. Multi-line values are skipped.
if [ -n "${REX_BLOCK:-}" ] && [ -r /proc/1/environ ]; then
  eval "$(tr '\n\0' '\001\n' </proc/1/environ | sed -n "/$(printf '\001')/d
    s/'/'\\\\''/g
    s/^\([A-Za-z_][A-Za-z0-9_]*\)=\(.*\)\$/[ -n \"\${\1+x}\" ] || export \1='\2'/p")"
fi

if [ "$PWD" = "$HOME" ] && [ "${REX_KIT_NO_CD:-0}" != "1" ]; then
  _rexkit="${WORKSPACE_DIR:-}"
  if [ ! -d "$_rexkit" ]; then
    # Fall back to the first host bind mount outside the agent's home.
    _rexkit="$(awk '{
        for (i = 1; i <= NF; i++) if ($i == "-") break
        if ($(i + 2) == "host" && $5 !~ "^/home/agent/") { print $5; exit }
      }' /proc/self/mountinfo 2>/dev/null)"
  fi
  if [ -d "$_rexkit" ]; then cd "$_rexkit" || true; fi
  unset _rexkit
fi

# Start the agent once per terminal. The marker is also set when Rex resumes a
# program, so quitting a resumed agent gives a shell and not another agent.
[ -n "${REX_BLOCK:-}" ] && [ -z "${REX_KIT_STARTED:-}" ] || return 0
export REX_KIT_STARTED=1
case $- in *s*) ;; *) return 0 ;; esac # "s": a real shell, not `rex run -- cmd`
[ "${REX_KIT_AUTOSTART:-true}" = "true" ] && [ "${SBX_AGENT:-}" = "claude" ] || return 0
command -v claude >/dev/null 2>&1 || return 0
# Only in the first terminal of a session.
[ "$("$HOME/.local/bin/rex" --timeout 3s block ls -s "$REX_BLOCK" -q 2>/dev/null | wc -l)" -le 1 ] || return 0
# Same command as the claude workload's entrypoint. Not exec: Rex can only
# resume an agent that runs under a shell.
claude --dangerously-skip-permissions || true
