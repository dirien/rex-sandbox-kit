# rex-sandbox-kit

A [Docker Sandboxes](https://docs.docker.com/ai/sandboxes/) kit that turns any
sandbox into a [Rex](https://www.superlogical.com/rex/docs) host. Open a folder
as a sandbox, then attach to it from the Rex app on your machine over
`ssh://<sandbox>.sbx`. No published ports, no anonymous listener, no Tailscale.

How it works:

- `sbx setup ssh` gives every sandbox an SSH alias, `<name>.sbx`, through the
  sbx gateway on your host.
- Rex speaks SSH natively. On an `ssh://` connection it finds your personal
  Rex server on the remote, or starts one if none is running. It only needs
  `rex` on the PATH or in `~/.local/bin`.
- This kit installs `rex` into the agent's `~/.local/bin` when the sandbox is
  created, re-checks it on every start, and keeps the sandbox running between
  attaches so Rex sessions survive.

The kit is a kit-spec v3 mixin, so it layers onto any workload: the plain
`shell` agent, `claude`, or your own.

## Prerequisites

- [`sbx`](https://github.com/docker/sbx-releases) and Rex on your host.
- SSH access to sandboxes, once:

  ```bash
  sbx setup ssh
  ```

- Allow the GHCR kit source, once (local `./kit` paths are allowed by default):

  ```bash
  sbx settings set kit.allowedSources '["docker.io/","ghcr.io/dirien/"]'
  ```

## Run it

```bash
# A sandbox for the current folder, with the published kit
sbx create --name rex-docs --kit ghcr.io/dirien/rex-kit:latest shell .

# Register it in Rex (Rex autostarts its server on first connect)
rex hosts add rex-docs ssh://rex-docs.sbx
rex -S rex-docs new
```

Then open `ssh://rex-docs.sbx` in the Rex app.

Other kit sources work the same way:

```bash
# Straight from this repo over git
sbx create --name rex-docs --kit "git+https://github.com/dirien/rex-sandbox-kit.git#dir=kit" shell .

# From a local clone
sbx create --name rex-docs --kit ./rex-sandbox-kit/kit shell .   # or: make run-kit WORKDIR=~/repos/docs
```

A kit can only be added when a sandbox is created, so pick a name that isn't
taken (or `sbx rm` the old sandbox first).

### `rexsbx`: one command per folder

[`host/rexsbx`](host/rexsbx) is a standalone script that wraps the steps above.
No clone needed. Install it once:

```bash
curl -fsSL https://raw.githubusercontent.com/dirien/rex-sandbox-kit/main/host/rexsbx \
  -o ~/.local/bin/rexsbx && chmod +x ~/.local/bin/rexsbx
```

```bash
rexsbx                            # current folder, sandbox "rex-<folder>"
rexsbx ~/repos/docs               # a specific folder
rexsbx ~/repos/docs docs-agent    # custom name
REX_AGENT=claude rexsbx .         # run on the claude workload instead of shell
REX_KIT=./kit rexsbx .            # use a local kit checkout instead of the published one
```

It creates the sandbox once with that folder as its workspace, registers or
repoints the Rex host, and checks the connection.

### From inside Rex (Lua)

[`host/rex/sbx.lua`](host/rex/sbx.lua) is a Rex config module that adds a
command-palette action, **Sandbox: open folder as Rex host**. It asks for a
folder, creates the sandbox with the kit, registers the `ssh://<name>.sbx` host
and starts a Rex session on it, all in the background.

```bash
mkdir -p ~/.config/rex
curl -fsSL https://raw.githubusercontent.com/dirien/rex-sandbox-kit/main/host/rex/sbx.lua \
  -o ~/.config/rex/sbx.lua
echo 'require("sbx")' >> ~/.config/rex/init.lua
```

Progress goes to `$TMPDIR/rex-sbx-<name>.log`. If Rex was launched from the
GUI and can't find `sbx`, set `SBX = { bin = "/path/to/sbx", rex = "/path/to/rex" }`
before the `require`. Untested against the real app so far.

## Layout

```
rex-sandbox-kit/
├── kit/rex.yaml                  # kit-spec v3 mixin descriptor
├── kit/rex.dockerfile            # overlay: /opt/rex-sandbox-kit/install-rex.sh
├── kit/files/opt/install-rex.sh  # idempotent Rex install into ~/.local/bin
├── host/rex/sbx.lua              # Rex config module: palette action
├── host/rexsbx                   # host helper: folder -> sandbox -> Rex host
├── scripts/push-kit.sh           # publish the kit to GHCR (multi-arch, buildx)
└── Makefile                      # validate / build-kit / publish-kit / run-kit
```

## Kit options

| Arg | Default | What |
|---|---|---|
| `channel` | `stable` | Rex release channel (`stable`, `preview`, `snapshot`). Override with `--kit-arg channel=preview`. |

To force a reinstall inside a sandbox: `REX_KIT_FORCE=1 /opt/rex-sandbox-kit/install-rex.sh`.

## Notes

- Rex is a commercial product from Superlogical. The kit never ships the Rex
  binary: it downloads it at create time with Superlogical's official installer,
  which verifies the SHA-256 from the release metadata. The network allow list
  covers only `pkgs.superlogical.com`, `dl.superlogical.com` and
  `blob.superlogical.com`.
- If the sandbox stops anyway, connecting to `ssh://<name>.sbx` again restarts
  the Rex server. Sessions are restored from Rex's snapshot when possible.
- Kits are experimental and the v3 grammar may change. `make validate` checks
  the kit against your installed `sbx`.

## License

MIT. See [`LICENSE`](LICENSE).
