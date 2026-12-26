# nvim-data

Personal Neovim IDE for data engineering.

Built from scratch for working with Go, JavaScript/TypeScript, Python, SQL, dbt, Terraform and Docker.
No distributions, no abstractions — just Lua.

## Stack
- **Editor**: Neovim 0.11+
- **Languages**: Go · JavaScript/TypeScript · HTML/CSS · Python · SQL · Terraform · Bash · YAML
- **Database**: DuckDB · Snowflake · Postgres (via dadbod)
- **AI**: Codex chat (Avante + ACP); Supermaven for inline suggestions

## Requirements
- Neovim 0.11+
- git · lazygit · lazydocker · yazi
- pip install black debugpy sqlfmt
- Go: `go`, `gopls`, `dlv`, `goimports`
- JavaScript/TypeScript: `node`, `typescript-language-server`, `prettier`, and Mason's `js-debug-adapter`
- YAML: Mason installs yaml-language-server automatically; retry with :MasonInstall yaml-language-server if needed.
- Codex chat: install the ACP adapter with npm install -g @agentclientprotocol/codex-acp; verify codex login status.
- Google Cloud: Google Cloud CLI (`gcloud` and `bq`); run `gcloud init` to choose your project

## Theme and data validation

- Gruvbox Dark is the default theme. Use `<leader>uk` to toggle Kanagawa/Gruvbox or `<leader>uc` to select a theme.
- Press F1 or Space h (or run `:KeymapHelp`) for a searchable list of keyboard shortcuts. Type a key or action to filter; Enter runs the selected shortcut; Esc closes the list. The list includes mappings active for the current file.
- JSON and YAML use language-server schema validation. CSV/TSV opens as an aligned table automatically; Space c s toggles that view without changing the file. The header stays visible while scrolling.
- Ctrl+h/j/k/l moves left/down/up/right between editor windows, including the CSV, Avante sidebar, and a horizontal terminal. From a terminal, press Esc to enter normal mode if a shortcut is intercepted; `i` returns to typing. Space t h opens a horizontal terminal; Space t t opens a floating one.
- Transparent backgrounds are on by default. Space u t or `:ToggleTransparency` toggles them. ToggleTerm shading is disabled so horizontal terminal panes also remain transparent; the floating terminal uses `winblend = 35`. Windows Terminal controls desktop opacity; on this machine Nushell inherits the shared 53% setting. Restart Neovim after editing these settings.
- In a SQL buffer, `<leader>Gv` runs a BigQuery dry run to validate the query without executing it.
- `<leader>Gp` lists Google Cloud projects; `<leader>Gc` shows the active CLI configuration.

## Markdown and Codex chat

- Open a .md file to see rendered headings, lists, links, and code blocks in normal mode. Insert mode shows the Markdown syntax for editing.
- Space m v opens or closes the rendered Markdown pane (also works from that pane); Space m T toggles inline rendering.
- Space m p uses the existing browser preview.
- Space a a opens Avante with Codex for the current file. :AvanteChat starts a chat. In the input, Ctrl+D closes the panel; in normal mode press q. Space a t toggles the panel from your code. Space a f focuses Avante; Tab cycles through its panes. Esc leaves insert mode before using Ctrl+h/j/k/l to reach another editor window. The ACP adapter uses your Codex CLI ChatGPT login, so no API key belongs in this config. This is a separate chat from the desktop app.

## Go and JavaScript debugging

- Open a Go file and press `<F5>` to launch Delve, or `<leader>dT` to debug the current test.
- Open a JavaScript/TypeScript file and press `<F5>` to choose a Node launch, Node attach, or local browser session.
- Use `<leader>dt` for breakpoints, `<F10>` to step over, `<F11>` to step in, and `<F12>` to step out.
- Go files use tabs and `goimports` on save. JavaScript, TypeScript, HTML, and CSS use Prettier on save.

### Notebooks / Jupyter (Molten)

- Install the Python kernel packages: `pip install pynvim jupyter_client ipykernel jupytext`.
- Run `:UpdateRemotePlugins` once, then restart Neovim.
- Open a `.py` file with `# %%` cells or an `.ipynb`, start a kernel with Space j i, then run the current cell with Space j c.
- Cell output appears in a floating window; Space j o reopens it. Plot rendering needs ImageMagick and a terminal that supports the configured image protocol.
- Press F1 and search for `Jupyter` to see the remaining shortcuts.

## Watching Claude Code edit, live

Three modules turn Neovim into the surface where the agent's edits happen,
instead of something you check afterwards:

| Module | Job |
|---|---|
| `core/agentserver.lua` | Publishes this instance's RPC address so Claude Code can reach it, and exposes `ClaudeAgentOpen` / `ClaudeAgentSync` |
| `core/autoreload.lua` | Re-reads a buffer when the file changed on disk |
| `core/editflash.lua` | Replays the change character by character, then fades the touched lines |

The agent side is `~/.claude/hooks/nvim-sync.ps1`, wired as PreToolUse and
PostToolUse hooks in `~/.claude/settings.json`. Before each write it opens the
file in a tab; after each write it forces the reload so the animation plays
even while Neovim sits unfocused in another window.

**A file that does not exist yet is opened after the write, not before.** This
is deliberate and worth not "fixing": a buffer sitting on a nonexistent file
makes Neovim raise W13 the moment the file appears, and W13 is a modal prompt
that freezes the editor. It cannot be answered programmatically either — the
W13 branch skips `FileChangedShell` entirely, so `v:fcs_choice` is never read,
and the warning fires only once per buffer (`BF_NEW_W`), after which no
`checktime` will ever reload that file again. Deferring the open sidesteps all
of it; `editflash.seed()` supplies the empty "before" so the animation still
starts from nothing.

**The address file is `nvim-data/claude-nvim-server.txt`.** With several Neovim
instances open, the last one focused wins. `:ClaudeAgentClaim` takes it back.

| Keymap / command | Does |
|---|---|
| `<leader>ao` | Toggle automatic opening by the agent |
| `<leader>as` / `:ClaudeAgentStatus` | Who the agent is talking to right now |
| `<leader>au` / `:ClaudeAgentClaim` | Make the agent use *this* instance |
| `<leader>ag` | Jump between the agent's changes in the buffer |
| `<leader>af` | Toggle follow-the-cursor while it types |
| `<leader>ap` | Toggle the typing replay |
| `<leader>ar` | Force a disk check |
| `:EditflashDemo` | See the effect without waiting for the agent |

### Switching agents

Claude Code and Codex each get their own key, so alternating is one keystroke.
Lowercase opens the Avante chat sidebar, uppercase the raw CLI in a float.

| Keymap | Does |
|---|---|
| `<leader>ac` / `<leader>ax` | Claude Code / ChatGPT (Codex) chat sidebar |
| `<leader>aC` / `<leader>aX` | Claude Code / ChatGPT (Codex) terminal |
| `<leader>am` | Choose the model for the current agent |
| `<leader>av` | Show or hide the sidebar |
| `<leader>a?` | Which agent is active |

Avante's own `<leader>a*` defaults are off (`auto_set_keymaps = false`): they
used to overwrite `<leader>ar`, `<leader>af`, `<leader>as` and `<leader>ac`.
`<leader>aX` uses `codex` from PATH, or the copy bundled inside codex-acp.

Honest about the limits: the agent writes whole files at once, so the typing is
a reconstruction between the known before and after, not a keystroke feed.
Content and positions are real, the rhythm is invented. Changes over 600 touched
lines skip the replay. And `CLAUDE_NVIM_PACE_MS=0` removes the ~1.9s the hook
waits between files, at the cost of edits outrunning the animation.
