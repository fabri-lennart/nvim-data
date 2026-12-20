-- =====================================================================
-- KEYMAPS  —  which-key centralizado (menú de atajos)
-- Los grupos se declaran aquí; las descripciones de cada atajo viven
-- junto a su plugin (desc = "...") y which-key las muestra automáticamente.
-- =====================================================================
return {
	{
		"folke/which-key.nvim",
		event = "VeryLazy",
		config = function()
			local wk = require("which-key")

			wk.setup({
				preset = "modern",
				-- El menú aparece al instante al pulsar <leader> (espacio)
				delay = 0,
			})

			wk.add({
				-- ---------- Grupos (prefijos <leader>) ----------
				{ "<leader>f", group = "Find files and text", icon = "" },
				{ "<leader>s", group = "Panels: Ctrl+h/j/k/l move; Ctrl+arrows resize", icon = "" },
				{ "<leader>g", group = "Git and history", icon = "" },
				{ "<leader>d", group = "Debugger", icon = "" },
				{ "<leader>b", group = "Database", icon = "" },
				{ "<leader>l", group = "Language tools", icon = "" },
				{ "<leader>t", group = "Terminals", icon = "" },
				{ "<leader>c", group = "Code and formatting", icon = "" },
				{ "<leader>m", group = "dbt and Markdown", icon = "" },
				{ "<leader>R", group = "HTTP requests", icon = "󱂛" },
				{ "<leader>i", group = "Terraform", icon = "󱁢" },
				{ "<leader>j", group = "Jupyter cells", icon = "" },
				{ "<leader>a", group = "AI chat", icon = "󰚩" },
				{ "<leader>e", group = "File explorer", icon = "" },
				{ "<leader>u", group = "Appearance", icon = "" },
				{ "<leader>h", desc = "Search all keyboard shortcuts", icon = "" },

				-- ---------- Pestañas (bufferline) ----------
				-- Dos lineas, no trece. Los atajos <leader>2-9, 0, P, < y >
				-- siguen funcionando: solo se ocultan del menu, que es donde
				-- estorbaban. La linea del 1 los resume y :Tab cubre el resto.
				{ "<leader>p", desc = "Tab: ir a la número…", icon = "󰎠" },
				{ "<leader>1", desc = "Tab 1…9 directo  ·  Tab/Shift+Tab = sig/ant", icon = "󰓩" },
				{ "<leader>2", hidden = true },
				{ "<leader>3", hidden = true },
				{ "<leader>4", hidden = true },
				{ "<leader>5", hidden = true },
				{ "<leader>6", hidden = true },
				{ "<leader>7", hidden = true },
				{ "<leader>8", hidden = true },
				{ "<leader>9", hidden = true },
				{ "<leader>0", hidden = true },
				{ "<leader>P", hidden = true },
				{ "<leader><", hidden = true },
				{ "<leader>>", hidden = true },

				{ "<leader>uc", desc = "Choose color theme", icon = "" },
				{ "<leader>ut", desc = "Toggle transparent background", icon = "" },
				{ "<leader>ar", desc = "Reload file from disk (Claude edits)", icon = "" },
				{ "<leader>ag", desc = "Ir al siguiente cambio del agente", icon = "" },
				{ "<leader>af", desc = "Seguir ediciones del agente (auto-scroll)", icon = "" },

				-- ---------- Debug: iconografía explícita para el popup ----------
				{ "<leader>dt", desc = "Toggle breakpoint", icon = "" },
				{ "<leader>dc", desc = "Start or continue debugging", icon = "" },
				{ "<leader>di", desc = "Step into", icon = "" },
				{ "<leader>do", desc = "Step over", icon = "" },
				{ "<leader>dO", desc = "Step out", icon = "" },
				{ "<leader>dr", desc = "Open debug console", icon = "" },
				{ "<leader>dB", desc = "Set conditional breakpoint", icon = "" },
				{ "<leader>dP", desc = "Log point", icon = "" },
				{ "<leader>dx", desc = "Stop debugging", icon = "" },
				{ "<leader>du", desc = "Toggle debug panel", icon = "" },

				-- ---------- Jupyter / celdas (Molten): iconografía + guía en el popup ----------
				-- Flujo: <leader>ji (kernel) → cursor en celda → <leader>jc (ejecutar).
				-- La salida (texto y plots) sale en ventana flotante de la celda actual.
				{ "<leader>ji", desc = "Start notebook kernel (shared environment)", icon = "" },
				{ "<leader>jV", desc = "Create shared notebook environment and kernel", icon = "" },
				{ "<leader>jP", desc = "Install package in shared notebook environment", icon = "" },
				{ "<leader>jI", desc = "Install package in project environment", icon = "" },
				{ "<leader>jk", desc = "Restart kernel", icon = "" },
				{ "<leader>jx", desc = "Interrupt execution", icon = "" },
				{ "<leader>jc", desc = "Run current cell (# %%)", icon = "" },
				{ "<leader>jl", desc = "Run current line", icon = "" },
				{ "<leader>je", desc = "Run motion selection (for example, jeip)", icon = "" },
				{ "<leader>jv", desc = "Run visual selection", icon = "" },
				{ "<leader>jr", desc = "Rerun current cell", icon = "" },
				{ "<leader>ja", desc = "Run all code cells from the start", icon = "" },
				{ "<leader>jA", desc = "Rerun previously executed cells", icon = "" },
				{ "<leader>jn", desc = "Go to next cell", icon = "" },
				{ "<leader>jp", desc = "Go to previous cell", icon = "" },
				{ "<leader>jb", desc = "Insert cell marker (# %%)", icon = "" },
				{ "<leader>jN", desc = "Create notebook and choose kernel", icon = "" },
				{ "<leader>jo", desc = "Show cell output and plots", icon = "" },
				{ "<leader>jh", desc = "Hide cell output", icon = "" },
				{ "<leader>jd", desc = "Delete cell output", icon = "" },
				{ "<leader>jF", desc = "Save figures beside notebook", icon = "" },

				-- ---------- Git: quick launch ----------
				{ "<leader>gg", desc = "Open LazyGit", icon = "" },

				-- ---------- Terminal: docker ----------
				{ "<leader>td", desc = "Open LazyDocker", icon = "" },
				{ "<leader>tt", desc = "Open floating terminal", icon = "" },

				-- ---------- AI ----------
				{ "<leader>aa", desc = "Claude Code (sidebar)", icon = "󰚩" },
				{ "<leader>ax", desc = "Codex (sidebar)", icon = "󰚩" },
				{ "<leader>at", desc = "Claude Code (terminal flotante)", icon = "" },
				{ "<leader>av", desc = "Avante: toggle sidebar", icon = "󰚩" },
				{ "<leader>a?", desc = "Avante: provider activo", icon = "󰚩" },

				-- ---------- Splits ----------
				{ "<leader>sv", desc = "Split window vertically", icon = "" },
				{ "<leader>sh", desc = "Split window horizontally", icon = "" },

				-- ---------- Navegación entre ventanas (Ctrl + hjkl / flechas) ----------
				-- Documentadas para tenerlas siempre visibles como sugerencia.
				{
					mode = { "n" },
					{ "<C-h>", desc = "Move to left window", icon = "" },
					{ "<C-j>", desc = "Move to window below", icon = "" },
					{ "<C-k>", desc = "Move to window above", icon = "" },
					{ "<C-l>", desc = "Move to right window", icon = "" },
					{ "<C-Up>", desc = "Increase window height", icon = "" },
					{ "<C-Down>", desc = "Decrease window height", icon = "" },
					{ "<C-Left>", desc = "Decrease window width", icon = "" },
					{ "<C-Right>", desc = "Increase window width", icon = "" },
				},
			})
		end,
	},
}
