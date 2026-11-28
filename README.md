# nvim-data

## Windows setup

With a GitHub SSH key configured, run `powershell -ExecutionPolicy Bypass -File .\bootstrap-windows.ps1` from this checkout. The script installs Neovim and its Go, JavaScript, Python, search, and Google Cloud tools, syncs plugins, and verifies Kanagawa. It clones or updates the repo at `%LOCALAPPDATA%\nvim` and leaves `%LOCALAPPDATA%\nvim-data` for plugin data. Run `gcloud init` separately for your own account.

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
- JSON and YAML use language-server schema validation. CSV/TSV opens as an aligned table automatically; Space c s toggles that view without changing the file. The header stays visible while scrolling.
- Ctrl+h/j/k/l moves left/down/up/right between editor windows, including the CSV, Avante sidebar, and a horizontal terminal. From a terminal, press Esc to enter normal mode if a shortcut is intercepted; `i` returns to typing. Space t h opens a horizontal terminal; Space t t opens a floating one.
- Space u t or `:ToggleTransparency` toggles the editor background. The floating terminal uses a light transparent blend (`winblend = 12` in `lua/fabri/plugins/terminal.lua`). The terminal app controls whether the desktop itself shows through.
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
- Kernel:   `pip install pynvim jupyter_client ipykernel jupytext`
- Plots inline (ImageMagick, backend Kitty vía Ghostty):
  `sudo apt install imagemagick`
- Dentro de Neovim, una vez: `:UpdateRemotePlugins` y reiniciar.

**Flujo:** abre un `.py` (celdas `# %%`) o un `.ipynb` →
`<leader>ji` arranca el kernel → cursor en una celda → `<leader>jc` la ejecuta.
El texto sale como *virt-text* debajo de la celda; los plots con `<leader>jo`.
Todos los atajos están documentados en which-key bajo `<leader>j`.
