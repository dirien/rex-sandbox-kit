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
sbx create --name rex-docs --kit ghcr.io/dirien/rex-kit:latest claude .
```

Then in the Rex app, add a host with the endpoint `ssh://rex-docs.sbx` and open
it. Rex autostarts its server on the sandbox over SSH on first connect. You only
need the Rex app on your machine, not the `rex` CLI.

If you do have the CLI, you can register the host from a terminal instead:

```bash
rex hosts add rex-docs ssh://rex-docs.sbx
rex -S rex-docs new
```

Other kit sources work the same way:

```bash
# Straight from this repo over git
sbx create --name rex-docs --kit "git+https://github.com/dirien/rex-sandbox-kit.git#dir=kit" shell .

# From a local clone
sbx create --name rex-docs --kit ./rex-sandbox-kit/kit shell .   # or: make run-kit WORKDIR=~/repos/docs
```

A kit can only be added when a sandbox is created, so pick a name that isn't
taken (or `sbx rm` the old sandbox first).

### `rexsbx`: one command per folder (needs the `rex` CLI)

[`host/rexsbx`](host/rexsbx) is a standalone script that wraps the steps above, including the CLI ones.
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

## Layout

```
rex-sandbox-kit/
├── kit/rex.yaml                  # kit-spec v3 mixin descriptor
├── kit/rex.dockerfile            # overlay: /opt/rex-sandbox-kit/install-rex.sh
├── kit/files/opt/install-rex.sh  # idempotent Rex install into ~/.local/bin
├── kit/files/etc/profile.d/      # login snippet: workspace + Claude autostart
├── host/rexsbx                   # host helper: folder -> sandbox -> Rex host
├── scripts/push-kit.sh           # publish the kit to GHCR (multi-arch, buildx)
└── Makefile                      # validate / build-kit / publish-kit / run-kit
```

## Kit options

| Arg | Default | What |
|---|---|---|
| `channel` | `stable` | Rex release channel (`stable`, `preview`, `snapshot`). Override with `--kit-arg channel=preview`. |
| `autostart` | `true` | Start Claude Code in the first terminal of a Rex session. `--kit-arg autostart=false` gives you a shell. |

### Rex terminals

On the `claude` workload, a new Rex session opens Claude Code in your workspace,
like `sbx run` does. Quit Claude and you are in a shell. More tabs and splits in
the same session are plain shells in the workspace, and the `shell` workload
always gives you a shell. Rex drops most of the sandbox's environment, so the
kit's login snippet restores it first.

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
