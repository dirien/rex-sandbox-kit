<div align="center">

# 🦖 rex-sandbox-kit

**Claude Code in a Docker Sandbox, in your Rex tabs.**

[![Publish kit](https://github.com/dirien/rex-sandbox-kit/actions/workflows/publish-kit.yaml/badge.svg)](https://github.com/dirien/rex-sandbox-kit/actions/workflows/publish-kit.yaml)
[![Validate kit](https://github.com/dirien/rex-sandbox-kit/actions/workflows/validate-kit.yaml/badge.svg)](https://github.com/dirien/rex-sandbox-kit/actions/workflows/validate-kit.yaml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

[Quick start](#-quick-start) · [Everyday use](#-everyday-use) · [Options](#%EF%B8%8F-options) · [Troubleshooting](#-troubleshooting) · [How it works](#-how-it-works)

</div>

A kit for [Docker Sandboxes](https://docs.docker.com/ai/sandboxes/) (`sbx`) that
lets the [Rex](https://www.superlogical.com/rex/docs) app open a sandbox like any
other remote host:

| In Rex, you… | You get… |
|---|---|
| open a **session** or **tab** | 🤖 Claude Code, already in your project |
| **split** a tab | 🐚 a shell in the sandbox, next to Claude |
| **quit** Claude | 🐚 a shell in the same folder |

No published ports, no SSH keys, no `rex` CLI to install on your machine.

## 🚀 Quick start

You need [`sbx`](https://github.com/docker/sbx-releases) and the Rex app.

### 1. Set up your machine (once)

```bash
sbx setup ssh
sbx settings set kit.allowedSources '["docker.io/","ghcr.io/dirien/"]'
```

> [!NOTE]
> The second command replaces the list of allowed kit sources. If you already
> allow others, include them too.

### 2. Create a sandbox for your project

```bash
cd ~/path/to/my-project
sbx create --name my-project --kit ghcr.io/dirien/rex-kit:latest claude "$PWD"
```

### 3. Open it in Rex

1. Open the command palette and choose **Add Remote Host…**
2. Enter `ssh://my-project.sbx`
3. Start a new session on that host

Claude Code opens in your project. 🎉

## 💡 Everyday use

| I want to… | Do this |
|---|---|
| Open another Claude | New tab in Rex |
| Run git or tests next to Claude | Split the tab |
| Continue an earlier chat | `/resume` in Claude |
| Stop the sandbox | `sbx stop my-project` |
| Start it again | Connect to it in Rex |
| List my sandboxes | `sbx ls` |
| Delete it | `sbx rm my-project` |

> [!WARNING]
> `sbx rm` deletes everything inside the sandbox, including Claude's chat
> history. Your project folder stays, because it lives on your machine.

Claudes in the same sandbox share the same files, so give them separate tasks.

### Update the kit

A kit is added when a sandbox is created, so recreate the sandbox to update it:

```bash
sbx rm my-project
sbx create --name my-project --kit ghcr.io/dirien/rex-kit:latest claude "$PWD"
```

## ⚙️ Options

Pass these to `sbx create` with `--kit-arg name=value`:

| Name | Default | What it does |
|---|---|---|
| `autostart` | `true` | Start Claude Code in new sessions and tabs. `false` gives you a shell. |
| `channel` | `stable` | Rex release installed in the sandbox: `stable`, `preview` or `snapshot`. |

### Other agents

Only the `claude` agent starts by itself. With `shell`, you get a shell. Other
agents, such as `codex`, are untested: expect a shell where you start the agent
yourself.

## 🔧 Troubleshooting

<details>
<summary><b>I get a shell instead of Claude</b></summary>

Splits always open a shell. If a new tab does too, check that you created the
sandbox with `claude` and not `shell`, then check for an outdated kit (below).

</details>

<details>
<summary><b><code>I have no name!</code> or <code>Could not resolve proxy</code></b></summary>

You have an early, broken version of the kit. Recreate the sandbox. If it still
happens, `sbx` is using a cached copy, so create it straight from this repo:

```bash
sbx rm my-project
sbx create --name my-project \
  --kit "git+https://github.com/dirien/rex-sandbox-kit.git#dir=kit" claude "$PWD"
```

</details>

<details>
<summary><b>Rex can't connect</b></summary>

Check each step from your machine:

```bash
sbx ls                                                # is the sandbox there?
ssh my-project.sbx whoami                             # prints "agent"
sbx exec my-project ls /home/agent/.local/bin/rex     # is Rex installed?
```

If `ssh` fails, run `sbx setup ssh` again and make sure you're signed in to
Docker. If Rex is missing, look at the log:

```bash
sbx exec my-project cat /var/log/sbx-kit-startup.log
```

</details>

<details>
<summary><b>Claude asks me to log in</b></summary>

The sandbox uses the Anthropic credentials you've set up in `sbx`. Without any,
Claude asks you to sign in, as it does with plain `sbx run`.

</details>

## 🧩 How it works

```mermaid
flowchart LR
  subgraph mac["Your machine"]
    app["Rex app"] -->|"ssh://my-project.sbx"| gw["sbx"]
    files["Project folder"]
  end
  subgraph box["Docker Sandbox"]
    server["Rex server"] --> claude["Claude Code"]
    server --> shell["Shell"]
  end
  gw --> server
  files <-->|mounted| box
```

- **Connection:** `sbx setup ssh` gives every sandbox a `<name>.sbx` address. Rex
  connects over SSH and starts its own server in the sandbox.
- **Install:** the kit downloads Rex with Superlogical's official installer,
  which verifies the checksum. Rex is a commercial product, so the kit never
  ships the binary.
- **Network:** the kit only adds `pkgs.superlogical.com`, `dl.superlogical.com`
  and `blob.superlogical.com` to what the sandbox may reach.
- **Claude:** a login script moves to your project, restores the sandbox
  environment that Rex drops, and runs the same command as `sbx run`:
  `claude --dangerously-skip-permissions`. The sandbox is the safety boundary.
- **Always on:** the sandbox keeps running when you disconnect, and so does
  Claude.

## 🛠️ Development

```
kit/rex.yaml                  kit descriptor (kit-spec v3 mixin)
kit/rex.dockerfile            files the kit adds to the sandbox
kit/files/opt/                Rex installer
kit/files/etc/profile.d/      login script: project folder + Claude autostart
host/rexsbx                   optional script: create + register with the rex CLI
scripts/push-kit.sh           publish to GHCR
```

```bash
make validate                                              # check the kit with sbx
sbx create --name kit-test --kit ./kit claude ~/some/repo  # try local changes
```

Every push to `main` that changes `kit/` publishes `ghcr.io/dirien/rex-kit:latest`.
Kits are experimental in `sbx`, so the format may still change.

## 📄 License

[MIT](LICENSE). Rex and Claude Code have their own licenses.
