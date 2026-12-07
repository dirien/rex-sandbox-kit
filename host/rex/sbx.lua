-- sbx.lua: Rex config module. Adds a palette action that turns a folder into a
-- Docker Sandbox with the rex kit and starts a Rex session on it.
--
-- Install:
--   mkdir -p ~/.config/rex && curl -fsSL \
--     https://raw.githubusercontent.com/dirien/rex-sandbox-kit/main/host/rex/sbx.lua \
--     -o ~/.config/rex/sbx.lua
--   echo 'require("sbx")' >> ~/.config/rex/init.lua
--
-- Optional overrides, set before require("sbx"):
--   SBX = { kit = "ghcr.io/dirien/rex-kit:latest", agent = "shell",
--           bin = "/usr/local/bin/sbx", rex = "/usr/local/bin/rex" }
-- (GUI-launched Rex servers often have a short PATH, so set bin/rex if needed.)

local cfg = SBX or {}
local kit   = cfg.kit   or "ghcr.io/dirien/rex-kit:latest"
local agent = cfg.agent or "shell"
local sbx   = cfg.bin   or "sbx"
local rexb  = cfg.rex   or "rex"

local function slug(path)
  local base = path:gsub("/+$", ""):match("([^/]+)$") or "sandbox"
  return "rex-" .. base:lower():gsub("[^a-z0-9-]", "-")
end

-- The whole flow runs detached: `sbx create` plus the kit install can outlast
-- the 30s an action gets. Output goes to a log, the session appears when done.
local script = [[
set -eu
dir="$1"; name="$2"; sbx="$3"; rex="$4"; kit="$5"; agent="$6"
exec >"$7" 2>&1
"$sbx" inspect "$name" >/dev/null 2>&1 || "$sbx" create --name "$name" --kit "$kit" "$agent" "$dir"
"$rex" hosts add "$name" "ssh://$name.sbx" 2>/dev/null \
  || "$rex" hosts edit "$name" --endpoint "ssh://$name.sbx"
"$rex" -S "$name" new
]]

rex.action{
  name = "sbx_open",
  title = "Sandbox: open folder as Rex host",
  description = "Create a Docker Sandbox with the rex kit for a folder and start a Rex session in it",
  run = function(ctx)
    local dir = rex.ui.input{
      title = "Folder to open in a sandbox",
      value = os.getenv("HOME") .. "/",
    }
    if not dir or dir == "" then return end
    local name = slug(dir)
    local log = (os.getenv("TMPDIR") or "/tmp") .. "/rex-sbx-" .. name .. ".log"
    local h, err = rex.exec.start(
      { "sh", "-c", script, "sh", dir, name, sbx, rexb, kit, agent, log },
      { detach = true })
    if not h then error("could not start sbx: " .. tostring(err)) end
    rex.log("sbx: creating " .. name .. " (log: " .. log .. ")")
    return { sandbox = name, log = log }
  end,
}
