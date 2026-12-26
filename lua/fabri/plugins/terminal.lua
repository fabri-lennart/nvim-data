return {
	-- =====================
	-- TERMINAL FLOTANTE + LAZYGIT + LAZYDOCKER
	-- =====================
	{
		"akinsho/toggleterm.nvim",
		version = "*",
		event = "VeryLazy",
		config = function()
			require("toggleterm").setup({
				size = function(term)
					if term.direction == "horizontal" then
						return 15
					elseif term.direction == "vertical" then
						return math.floor(vim.o.columns * 0.4)
					end
				end,
				open_mapping = [[<c-\>]],
				shell = vim.o.shell,
				hide_numbers = true,
				shade_terminals = false,
				start_in_insert = true,
				persist_size = true,
				persist_mode = true,
				direction = "float",
				close_on_exit = false,
				float_opts = {
					border = "curved",
					width = function() return math.floor(vim.o.columns * 0.85) end,
					height = function() return math.floor(vim.o.lines * 0.85) end,
					winblend = 35,
				},
			})

			local Terminal = require("toggleterm.terminal").Terminal

			-- General-purpose floating terminal
			local float_term = Terminal:new({ direction = "float", hidden = true })

			-- LazyDocker (gestión visual de contenedores, logs y volúmenes)
			-- NOTA: LazyGit vive en git.lua (<leader>gg) para no duplicarlo.
			local lazydocker = Terminal:new({
				cmd = "lazydocker",
				direction = "float",
				hidden = true,
				on_open = function() vim.cmd("startinsert!") end,
			})

			-- AI agent CLIs, raw, in a floating terminal. No Avante, no ACP: the
			-- binary as-is. The chat sidebars live in ai.lua (<leader>ac / <leader>ax);
			-- these are the uppercase twins (<leader>aC / <leader>aX).
			local function agent_terminal(name, cmd)
				return Terminal:new({
					cmd = cmd,
					direction = "float",
					hidden = true,
					close_on_exit = true,
					on_open = function(term)
						vim.cmd("startinsert!")
						-- Both CLIs use <Esc> to interrupt, so don't let toggleterm's
						-- global <Esc> steal it. To get to normal mode: <C-\><C-n>.
						vim.schedule(function()
							if vim.api.nvim_buf_is_valid(term.bufnr) then
								vim.keymap.set("t", "<esc>", "<esc>", {
									buffer = term.bufnr,
									desc = name .. ": Esc goes to the CLI (leave: Ctrl+\\ Ctrl+n)",
								})
							end
						end)
					end,
				})
			end

			-- Codex isn't installed globally, but codex-acp (the sidebar backend)
			-- ships its own copy of the CLI. Prefer a `codex` on PATH, fall back to
			-- that bundled one so the shortcut works without a second install.
			local function codex_cmd()
				if vim.fn.executable("codex") == 1 then
					return "codex"
				end
				-- Forward slashes so the path survives both Git Bash and cmd quoting.
				local bundled = vim.fs.normalize(vim.fs.joinpath(
					vim.fn.getenv("APPDATA"),
					"npm", "node_modules", "@agentclientprotocol", "codex-acp",
					"node_modules", "@openai", "codex", "bin", "codex.js"
				))
				if vim.fn.filereadable(bundled) == 1 and vim.fn.executable("node") == 1 then
					return ("node %s"):format(vim.fn.shellescape(bundled))
				end
				return nil
			end

			local claude_code = agent_terminal("Claude Code", "claude")
			local codex -- built on first use, once we know which command to run

			local map = vim.keymap.set
			map("n", "<leader>tt", function() float_term:toggle() end, { desc = "Floating terminal" })
			map("n", "<leader>td", function() lazydocker:toggle() end, { desc = "LazyDocker (containers)" })
			map("n", "<leader>aC", function()
				if vim.fn.executable("claude") == 0 then
					vim.notify("claude is not on Neovim's PATH", vim.log.levels.ERROR)
					return
				end
				claude_code:toggle()
			end, { desc = "Claude: terminal" })
			map("n", "<leader>aX", function()
				if not codex then
					local cmd = codex_cmd()
					if not cmd then
						vim.notify("codex not found: install it or reinstall codex-acp", vim.log.levels.ERROR)
						return
					end
					codex = agent_terminal("Codex", cmd)
				end
				codex:toggle()
			end, { desc = "ChatGPT (Codex): terminal" })
			map("n", "<leader>th", "<cmd>ToggleTerm direction=horizontal<cr>", { desc = "Horizontal terminal" })
			map("n", "<leader>tv", "<cmd>ToggleTerm direction=vertical<cr>", { desc = "Vertical terminal" })

			-- Handy keys inside terminal mode
			local function set_terminal_keymaps()
				local function term_opts(desc) return { buffer = 0, desc = desc } end
				map("t", "<esc>", [[<C-\><C-n>]], term_opts("Leave terminal input mode"))
				map("t", "<C-h>", [[<Cmd>wincmd h<CR>]], term_opts("Ctrl+h: move to left panel"))
				map("t", "<C-j>", [[<Cmd>wincmd j<CR>]], term_opts("Ctrl+j: move to panel below"))
				map("t", "<C-k>", [[<Cmd>wincmd k<CR>]], term_opts("Ctrl+k: move to panel above"))
				map("t", "<C-l>", [[<Cmd>wincmd l<CR>]], term_opts("Ctrl+l: move to right panel"))
				map("t", "<C-Up>", [[<Cmd>resize +2<CR>]], { buffer = 0, desc = "Make terminal taller" })
				map("t", "<C-Down>", [[<Cmd>resize -2<CR>]], { buffer = 0, desc = "Make terminal shorter" })
				map("t", "<C-Left>", [[<Cmd>vertical resize -2<CR>]], { buffer = 0, desc = "Make terminal narrower" })
				map("t", "<C-Right>", [[<Cmd>vertical resize +2<CR>]], { buffer = 0, desc = "Make terminal wider" })
			end

			vim.api.nvim_create_autocmd("TermOpen", {
				pattern = "term://*toggleterm#*",
				callback = set_terminal_keymaps,
			})
		end,
	},
}
