# Installing cdw

## Requirements

- macOS or Linux. On Windows, host mode (Kiro IDE, Claude Code, Codex) installs from PowerShell or from a [git clone](#from-a-git-clone-macos-linux-windows): see [Windows](#windows). The tmux mode (`/dw`) needs WSL there.
- Node.js 20 or newer, with npm
- Claude Code, with **Dynamic workflows** enabled in `/config` (without it Claude Code has no `Workflow` tool)
- `curl` and `tar` for the install script (not needed for the plugin)

## As a Claude Code plugin (recommended)

The repository is a Claude Code plugin and its own marketplace.

```text
/plugin marketplace add dungtv0805/cdw
/plugin install cdw@cdw
```

From the shell, choose the scope:

```bash
# every project on this machine (user scope, the default)
claude plugin install cdw --marketplace dungtv0805/cdw --scope user

# this repository, for the whole team: both entries land in .claude/settings.json; commit it
claude plugin marketplace add dungtv0805/cdw --scope project
claude plugin install cdw@cdw --scope project

# this repository, only for you
claude plugin install cdw --marketplace dungtv0805/cdw --scope local
```

What the plugin brings:
- the `/cdw:dw` and `/cdw:dw-inbox` commands;
- one saved workflow per template, for example `/cdw:dw-feature-delivery`;
- the `workflow-bus` MCP server, shown as `plugin:cdw:workflow-bus` in `/mcp`.

Every path goes through `${CLAUDE_PLUGIN_ROOT}`, and each project keeps its runs in its own `.dw/`. The programs are bundled, so nothing is installed with npm. Run `/reload-plugins` or restart Claude Code after installing.

- **Update:** `/plugin marketplace update cdw`, then reinstall or update the plugin from `/plugin`.
- **Remove:** `claude plugin uninstall cdw@cdw`.

## One-line install script

```bash
# every project on this machine (user scope, the default)
curl -fsSL https://raw.githubusercontent.com/dungtv0805/cdw/main/install.sh | bash

# only the project you are in (project scope)
curl -fsSL https://raw.githubusercontent.com/dungtv0805/cdw/main/install.sh | bash -s -- --scope project

# only the dw CLI, wire projects later with dw setup or dw init
curl -fsSL https://raw.githubusercontent.com/dungtv0805/cdw/main/install.sh | bash -s -- --scope none

# the dw CLI, and the project you are in wired for Kiro IDE, Codex or Claude Code subagents (host mode, below)
curl -fsSL https://raw.githubusercontent.com/dungtv0805/cdw/main/install.sh | bash -s -- --host kiro
```

Every scope installs the package into `~/.cdw/app` (the programs are bundled: no npm install) and links `dw` and `dw-bus` into `~/.local/bin`. What happens next depends on the scope:

- **`user`:**
  - `dw setup` writes `/dw` and `/dw-inbox` into `~/.claude/commands/` (or `$CLAUDE_CONFIG_DIR/commands/`).
  - The installer registers the MCP server: `claude mcp add-json workflow-bus "$(dw setup --mcp-json)" --scope user`.
  - The server has no fixed store, so every project keeps its runs in its own `.dw/`.
- **`project`:** `dw init` runs in the current directory and writes, in that directory:
  - `.mcp.json`, with the `workflow-bus` server pinned to `./.dw`;
  - `.claude/commands/dw.md` and `.claude/commands/dw-inbox.md`;
  - `.gitignore` entries for `.dw/` and the generated workflow scripts;
  - the saved workflows, in `.claude/workflows/`.

  These files hold absolute paths of this machine (the installed `dw-bus`, the project's store), so do not commit them. Each teammate runs the installer. If your `.mcp.json` is already committed, prefer the user scope.
- **`none`:** nothing beyond the CLI.

A project's `.mcp.json` takes precedence over the user-scope server, so the two scopes can coexist.

Options, as environment variables placed before `bash`:

| Variable | Default | Meaning |
|----------|---------|---------|
| `CDW_SCOPE` | `user` (`none` with `--host`) | `user`, `project` or `none` (`--scope` wins) |
| `CDW_HOST` | none | `claude`, `kiro` or `codex`: wire the current project for host mode (`--host` wins) |
| `CDW_HOME` | `~/.cdw` | install directory |
| `CDW_BIN_DIR` | `~/.local/bin` | where `dw` and `dw-bus` are linked |
| `CDW_REF` | `main` | branch or tag to install |
| `CDW_REPO` | `dungtv0805/cdw` | GitHub repository to install from |
| `CDW_ARCHIVE` | the GitHub archive of `CDW_REPO` at `CDW_REF` | a `.tar.gz` URL or a local file, for offline installs |

Then restart Claude Code (or reconnect `workflow-bus` with `/mcp`).

## From a git clone (macOS, Linux, Windows)

A clone of the repository is a complete install: the programs are bundled, so there is nothing to build and no npm install. Node.js runs them from the clone, with the same command on every system.

1. Clone the repository once, into a folder that stays (the examples use `cdw` in your home folder):

   ```bash
   git clone https://github.com/dungtv0805/cdw.git ~/cdw           # macOS, Linux
   git clone https://github.com/dungtv0805/cdw.git $HOME\cdw        # Windows (PowerShell)
   ```

2. In each project, wire the agent host you use:

   ```bash
   cd /path/to/your/project
   node ~/cdw/dist/dw/main.js host kiro                              # or: claude, codex
   node $HOME\cdw\dist\dw\main.js host kiro                          # Windows (PowerShell; in cmd, %USERPROFILE% for $HOME)
   ```

   The project's files point at the clone: keep the clone where it is, or run this again after you move it. Then follow the steps of your host: [Kiro IDE](#kiro-ide), [Claude Code](#claude-code) or [Codex](#codex-experimental).

**A `dw` command (optional),** so you need not type the path to `main.js`:
- macOS, Linux: `ln -sf ~/cdw/bin/dw ~/.local/bin/dw`, with `~/.local/bin` on your PATH. It is the whole dw CLI, the tmux mode included (`dw run`, `dw setup`, `dw init`).
- Windows (PowerShell): a `dw.cmd` on your user PATH. Open a new window afterwards.

  ```powershell
  New-Item -ItemType Directory -Force $HOME\.cdw\bin | Out-Null
  Set-Content $HOME\.cdw\bin\dw.cmd "@node `"$HOME\cdw\dist\dw\main.js`" %*" -Encoding ASCII
  [Environment]::SetEnvironmentVariable('Path', [Environment]::GetEnvironmentVariable('Path', 'User') + ";$HOME\.cdw\bin", 'User')
  ```

**Update to a new version:**
1. Pull: `git -C ~/cdw pull` (Windows: `git -C $HOME\cdw pull`).
2. Run step 2 again in **each** project. The agents' instructions are copied into the project when you wire it, and only this rewrites them.
3. Start a new session in the host: in Kiro, a new chat session with the `dw` agent (Kiro restarts `workflow-bus` by itself when its configuration changes); in Claude Code, a new session; Codex, start it again.

A project you leave out at step 2 keeps the old files: the conductor's `dw_start` then refuses new runs and names the command to run. On Windows, a clone made before the repository had `.gitattributes` (cdw 0.2.0, or 0.2.1 as first published) needs [one more step](#from-a-git-clone-on-windows), once.

## Agent hosts (host mode)

Host mode runs a team on the subagents of the agent host you already work in: **Kiro IDE**, **Codex** or **Claude Code**. It needs no tmux and no Claude Code workflow tool:

- the dw engine runs in the background and decides every step: phases, rounds, reviews, gates;
- the host's main session, the *conductor*, starts the subagents the engine names, several at once, and brings you the team's blocking questions;
- each subagent reads its task from a file, talks to its team on the `workflow-bus` MCP server, and hands its result back with the `dw_submit` tool, which checks it against the step's result schema;
- the documents land in the project's `.dw/runs/<run>/artifacts/`.

One MCP server, `bin/dw-mcp`, serves the bus tools and the conductor's tools (`dw_start`, `dw_next`, `dw_submit`, `dw_answer`, `dw_status`).

### Install

Requirements: Node.js 20 or newer, a project folder that is a git repository, and the agent host. From inside the project:

```bash
# the dw CLI and the files for one host
curl -fsSL https://raw.githubusercontent.com/dungtv0805/cdw/main/install.sh | bash -s -- --host kiro    # or: claude, codex

# the same, with dw already installed
dw host kiro
```

On Windows, in PowerShell (details in [Windows](#windows)):

```powershell
$env:CDW_HOST = 'kiro'; irm https://raw.githubusercontent.com/dungtv0805/cdw/main/install.ps1 | iex    # or: claude, codex
```

From a git clone, on any system: `node <clone>/dist/dw/main.js host kiro` (see [From a git clone](#from-a-git-clone-macos-linux-windows)).

- `--host` installs the CLI as `--scope none` does. Add `--scope user` or `--scope project` to get the `/dw` commands as well.
- It then runs `dw host <host>` in the current directory. Run it in each project, and again after every update: the agents' instructions are copied into the project.
- `dw host` adds its server to an existing MCP configuration and leaves the other servers as they are.

The files `dw host` writes hold this machine's paths: the installed `dw-mcp`, the node that runs it, and the project's `.dw`. Keep them out of git, and let each teammate run the command.

### Kiro IDE

**Words used here.** A *dw template* (`design-debate`, `feature-delivery`, …; the README calls them workflow templates) is a team process that dw defines, and a *dw run* is one run of it by the dw engine, with its files in `.dw/runs/<run>/`. In Kiro, each agent of the team runs as a **Kiro workflow** of one agent: the `dw` agent starts it with `run_workflow` on `agent://dw-member`, and you follow it under **Workflows** above the chat. A dw template is not a Kiro workflow recipe: the dw engine decides every step, so the `dw` agent writes no recipe in `.kiro/workflows/` and starts no sub-agent.

`dw host kiro` writes:

| File | What it is |
|------|------------|
| `.kiro/settings/mcp.json` | The `workflow-bus` server: dw's MCP server, despite its name not a Kiro workflow. Every dw tool is in `autoApprove`. `requestTimeout` is long enough for a subagent that waits on the bus for minutes (Kiro's default is 120 s per call). |
| `.kiro/agents/dw.json` | The conductor, a custom agent. Its tools: Kiro's built-in tools without those that write, run commands, fetch, start sub-agents, change a workflow or make a hook (`excludedTools`), so it reads and starts the team's agents with `run_workflow`; and the dw tools. |
| `.kiro/agents/dw-member.json` | The agent every member of the team runs as, one Kiro workflow run per call. Its tools: Kiro's read, write, shell and web tools and the dw tools; it starts no agent. |
| `.kiro/agents/dw-navigator.json` | The read-only reviewer of the delivery templates: read and shell tools only. |

Then:

1. Open the folder in Kiro and **trust** it. An untrusted workspace does not load its custom agents or its MCP configuration, and asks before every MCP tool call. An open window picks up the new files on its own, between two turns.
2. In the Kiro panel, the **MCP Servers** view shows `workflow-bus` as connected. Saving `.kiro/settings/mcp.json` (Cmd+S) reconnects it.
3. Turn Kiro's **Workflows** on for this workspace: in Workspace Configuration > Workflows, turn on *Enable workflows*, then start a new chat session (a change applies to new sessions). Each agent of the team runs as a Kiro workflow; without Workflows the `dw` agent cannot start one, and tells you so.
4. In the chat, click the agent name (for example "Default") at the bottom of the chat input to open the agent picker, and pick **dw**. The switch applies to the current session from your next message.
5. Write a dw template and your request, for example `design-debate Should this CLI keep its settings in a JSON file or in environment variables?`. Add `--unattended` when nobody will answer the team's questions; the team then decides each one by its recommendation.
6. If Kiro asks you to approve a workflow (a permission card), choose **Always allow**, so that the team's next agents start without asking.

The conductor answers with the run id and the team. It then starts each batch of the team's agents as Kiro workflow runs, several at once: follow them under **Workflows** above the chat, where a step's tab shows that agent's session. The `dw` chat stays busy while the team works, and the team's questions for you come back there. When the run ends, it reports the status, the decisions and where the documents are.

After every cdw update, run `dw host kiro` in the project again and start a new chat session with `dw`: the agents' instructions live in `.kiro/agents/`, and only `dw host` rewrites them.

### Claude Code

`dw host claude` writes:

| File | What it is |
|------|------------|
| `.mcp.json` | The `workflow-bus` server. |
| `.claude/agents/dw-member.md` | The subagent every member runs as. |
| `.claude/commands/dw-host.md` | The `/dw-host` command: the conductor. |
| `.claude/settings.local.json` | Approves the project's `workflow-bus` server, gives MCP calls a long timeout and keeps them in the foreground. |

Then start a new Claude Code session in the project and run `/dw-host design-debate <question>`. Add `--unattended` as above.

Claude Code runs subagents in the background. The conductor waits until each one has finished before it asks dw for the next step.

### Codex (experimental)

`dw host codex` writes:

| File | What it is |
|------|------------|
| `.codex/config.toml` | A `[mcp_servers.workflow-bus]` table, with its startup and tool timeouts. |
| `.codex/agents/dw-member.toml` | The custom agent `dw_member`, which every member runs as. |
| `.codex/agents/dw-navigator.toml` | The custom agent `dw_navigator`: the read-only reviewer, in a read-only sandbox. |
| `AGENTS.md` | A dw section: the conductor's instructions. |

Then start Codex in the project and ask: `run dw design-debate <question>`. Host mode has not been tested on Codex yet. Please report what you see.

### Templates

Every template runs in host mode. Try `design-debate` first: it changes no code. The delivery templates (`feature-delivery`, `quick-delivery`, `bugfix`) let the subagents edit files and run commands in your project, under the host's permissions.

### Follow a run

- `dw status <run>` shows the team and its messages. `dw tail <run> --follow` streams the conversation.
- The engine's log is `.dw/runs/<run>/engine.log`.
- Each subagent call is a folder under `.dw/runs/<run>/agents/`, with its task (`prompt.md`) and its result.

### Troubleshooting host mode

| Problem | Fix |
|---------|-----|
| `workflow-bus` is not connected | Run `dw host <host>` again in the project, with Node.js 20+ on your PATH. The server records that node, so a host started from the Dock finds it. |
| Kiro: `dw` is not in the agent picker | Trust the workspace, and check that `.kiro/agents/dw.json` exists. |
| Kiro: every bus call asks for approval | Trust the workspace. An untrusted one asks before every MCP tool call, even for tools in `autoApprove`. |
| Kiro: the `dw` agent says it has no `run_workflow` tool | Turn Workflows on (Workspace Configuration > Workflows > *Enable workflows*), then start a new chat session with `dw`. |
| Kiro: the `dw` agent writes a recipe in `.kiro/workflows/`, or starts the team as sub-agents | The project has the agent files of an older cdw: 0.2.1 told the conductor to run "the workflow" of a template, 0.2.2 started sub-agents. Update cdw, run `dw host kiro` again, turn Workflows on, and start a new chat session with `dw`. Delete the recipe it wrote if you do not want it. |
| Kiro: a team agent's run waits for you (*Needs input*) | The agent asked you through Kiro instead of through its team. Answer in its step's tab, or stop that run: the `dw` agent tells dw it ended, and dw starts that call again. |
| `dw_start` refuses: the project's dw files come from another version of cdw | cdw was updated, the project's files were not. Run `dw host <host>` in the project again (from a clone: `node <clone>/dist/dw/main.js host <host>`), then start a new session. A run already going on can still be resumed. |
| A subagent ended without its result | dw starts it once more, with a note. If that fails too, it counts the call as failed, as it does for any agent that stops without a result. |
| The conductor reports that the engine stopped | Ask it to resume: it calls `dw_start` with the run id. The engine's log is `.dw/runs/<run>/engine.log`. |
| Windows: no `.kiro` folder, or the server does not start | Install with `install.ps1` ([Windows](#windows)). `install.sh` does not run there, and cdw before 0.2.1 wrote a server Windows cannot start. |

## Windows

On Windows cdw runs in host mode: a team runs on the subagents of Kiro IDE, Claude Code or Codex. The tmux mode (`/dw`, `dw run`) needs macOS, Linux or WSL.

Requirements: Windows 10 (1803 or newer) or 11, Node.js 20 or newer (the nodejs.org installer, nvm-windows, fnm, Volta or Scoop), and the agent host.

### Install

Open PowerShell (not cmd) in your project folder and run:

```powershell
$env:CDW_HOST = 'kiro'; irm https://raw.githubusercontent.com/dungtv0805/cdw/main/install.ps1 | iex    # or: claude, codex
```

The installer:
- puts cdw into `%USERPROFILE%\.cdw\app` (the programs are bundled: no npm install);
- writes `dw.cmd` into `%USERPROFILE%\.cdw\bin` and adds that folder to your user PATH, so new windows find `dw`;
- runs `dw host <host>` in the current folder. The files land in the project, for example `.kiro\settings\mcp.json` and `.kiro\agents\` for Kiro, never in your user folder.

Then follow the steps of your host: [Kiro IDE](#kiro-ide), [Claude Code](#claude-code) or [Codex](#codex-experimental). For another project, open a new PowerShell window in it and run `dw host kiro`.

`irm | iex` needs no script execution policy. If you saved the file instead, run it with `powershell -ExecutionPolicy Bypass -File install.ps1 -HostName kiro`.

### From a git clone on Windows

[From a git clone](#from-a-git-clone-macos-linux-windows) works on Windows as written, update included. On Windows:

- In cmd, write `%USERPROFILE%` in place of `$HOME`.
- Do not run `install.ps1` from the clone. It would install a second copy into `%USERPROFILE%\.cdw\app`, and Windows PowerShell's default execution policy refuses to run a script file.
- The project's files point at the clone: `.kiro\settings\mcp.json` runs `$HOME\cdw\dist\dw\mcp.js` with the node that ran `dw host`.
- The repository's `.gitattributes` turns off line-ending conversion, so a clone holds the same bytes as the installer's archive.
- A clone made before `.gitattributes` came in (cdw 0.2.0, or 0.2.1 as first published) keeps its converted files after `git pull`, and a later pull can refuse to overwrite them. Run once, after the pull: `git -C $HOME\cdw rm -rq --cached .` then `git -C $HOME\cdw reset -q --hard`. Every tracked file is written again as published; untracked files stay. Not sure which version you cloned? The two commands are safe on any clone you have not edited.

### What differs on Windows

Windows cannot run the `sh` launchers in `bin/`, so the server entry runs node with the server's bundle:

```json
"workflow-bus": {
  "command": "C:\\Program Files\\nodejs\\node.exe",
  "args": ["C:\\Users\\you\\.cdw\\app\\dist\\dw\\mcp.js"],
  "env": { "DW_PROJECT": "C:\\path\\to\\your\\project", "DW_HOME": "C:\\path\\to\\your\\project\\.dw", "DW_HOST": "kiro" }
}
```

The node is the one that ran `dw host`. With fnm, it is the version's own `node.exe`, not the link fnm makes for one window. If you remove that Node version, run `dw host <host>` again. The server starts the engine the same way: node with `dist\dw\main.js`, in the background, with no window.

### Options

Set them in the same window before the `irm` line, as `$env:NAME = 'value'`:

| Variable | Default | Meaning |
|----------|---------|---------|
| `CDW_HOST` | none | `kiro`, `claude` or `codex`: wire the current folder (`-HostName` wins) |
| `CDW_HOME` | `%USERPROFILE%\.cdw` | install folder |
| `CDW_REF` | `main` | branch or tag to install |
| `CDW_REPO` | `dungtv0805/cdw` | GitHub repository to install from |
| `CDW_ARCHIVE` | the GitHub archive of `CDW_REPO` at `CDW_REF` | a `.tar.gz` URL or a local file, for offline installs |

### Update and uninstall on Windows

- **Update:** run the install line again in a project. It replaces `%USERPROFILE%\.cdw\app` and runs `dw host` in that project. Close the host first if Windows reports a file in use. Then run `dw host <host>` in each of your other projects, and start a new session in the host.
- **Uninstall:** `$env:CDW_UNINSTALL = '1'; irm https://raw.githubusercontent.com/dungtv0805/cdw/main/install.ps1 | iex`. It removes `%USERPROFILE%\.cdw\app`, `dw.cmd` and the PATH entry, and leaves your projects' files as they are.

### Troubleshooting on Windows

| Problem | Fix |
|---------|-----|
| `irm` or `iex` is not recognized | You are in cmd: open PowerShell. |
| `Node.js 20 or newer is required` | Install Node.js, then open a new window, so it is on PATH. |
| `dw` is not recognized | Open a new window: the PATH change reaches new windows only. |
| Kiro: `workflow-bus` fails to start | Open the Output panel and pick **Kiro - MCP Logs**. Check that `command` and `args` in `.kiro\settings\mcp.json` exist, then run `dw host kiro` again. Kiro's logs are in `%APPDATA%\Kiro\logs`. |
| `could not replace ...\.cdw\app` | A host still runs the old server: close it and run the installer again. |
| `git pull` in the clone: `Your local changes to the following files would be overwritten` | The clone holds files with Windows line endings from before `.gitattributes`, or files edited in it. Run `git -C $HOME\cdw rm -rq --cached .` then `git -C $HOME\cdw reset -q --hard` (it discards edits made in the clone; untracked files stay), then pull again. |

## From a tarball

Build or download `claude-dynamic-workflow-<version>.tgz`, then:

```bash
npm install -g claude-dynamic-workflow-<version>.tgz

# every project:
dw setup
claude mcp add-json workflow-bus "$(dw setup --mcp-json)" --scope user

# or one project, from inside it:
dw init
```

## Verify

```bash
dw --help
cd your-project && dw doctor       # dw doctor --json for scripts and CI
```

`dw doctor` checks four things:
- `workflow-bus` is registered, for this project or for every project;
- the project's store (`.dw`) exists or can be created on the first run;
- the templates load, and every bus call their text writes out (`mcp__workflow-bus__bus_…({…})`) takes what the bus
  accepts (a wrong one is a `!` warning, not a failure);
- the bus store works.

## Update and uninstall

- **Update:**
  - install script: run the install command again. It replaces `~/.cdw/app` and keeps your projects' `.dw/` folders;
  - plugin: see [As a Claude Code plugin](#as-a-claude-code-plugin-recommended);
  - git clone: see [From a git clone](#from-a-git-clone-macos-linux-windows);
  - Windows installer: see [Update and uninstall on Windows](#update-and-uninstall-on-windows).
- **Uninstall:**

  ```bash
  curl -fsSL https://raw.githubusercontent.com/dungtv0805/cdw/main/install.sh | bash -s -- --uninstall
  ```

  It removes `~/.cdw/app`, the `dw` and `dw-bus` links, the user-level `/dw` commands, and the user-scope MCP server. It does not touch any project: delete a project's `.dw/`, its generated `.claude/workflows/dw-*.js` and its `workflow-bus` entry in `.mcp.json` yourself if you want them gone. The same goes for the files `dw host` wrote (listed under [Agent hosts](#agent-hosts-host-mode)).
- **Host mode after an update:** run `dw host <host>` again in each project, then start a new session in the host. Its files point at the installed `dw-mcp` and the node you ran it with, and hold the agents' instructions of the version that wrote them. Until you run it, the conductor's `dw_start` refuses new runs and says so; a run already going on can still be resumed.

## Troubleshooting

| Problem | Fix |
|---------|-----|
| `dw: command not found` | add `~/.local/bin` to `PATH`: `export PATH="$HOME/.local/bin:$PATH"` (fish: `fish_add_path ~/.local/bin`) |
| `/cdw:dw` or `/dw` is not offered | `/reload-plugins` or restart Claude Code; plugin: `claude plugin list`; script: check `~/.claude/commands/dw.md` (user scope) or `.claude/commands/dw.md` (project scope) |
| no `Workflow` tool | enable **Dynamic workflows** in `/config` |
| `workflow-bus` tools missing | `claude mcp list` should list it; reconnect it with `/mcp`; re-register with the command `dw setup` prints |
| `dw doctor` reports a problem | follow the `Fix:` line under the failed check |
| `dw doctor` warns (`!`) about a bus call in a template | the template writes out a call the bus refuses, for example one without `runId` or with a parameter the tool does not take; the warning names the file, the place in it and the problem. Correct the call in the template; runs still start, but an agent that copies that call gets an error |
| agents stop at permission prompts | background agents need permission to edit files and run commands; use a permission mode that allows them |

## Building from source (maintainers)

```bash
npm ci
npm run release          # typecheck, lint, test, then npm pack (prepack builds the minified dist)
npm run smoke            # installs the tarball into a temporary prefix and exercises dw and dw-bus
npm run export -- ~/code/cdw   # the distribution repository the installer downloads
```
