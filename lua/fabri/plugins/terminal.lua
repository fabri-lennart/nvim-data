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

			-- Terminal flotante de propósito general
			local float_term = Terminal:new({ direction = "float", hidden = true })

			-- LazyDocker (gestión visual de contenedores, logs y volúmenes)
			-- NOTA: LazyGit vive en git.lua (<leader>gg) para no duplicarlo.
			local lazydocker = Terminal:new({
				cmd = "lazydocker",
				direction = "float",
				hidden = true,
				on_open = function() vim.cmd("startinsert!") end,
			})

			-- Claude Code — CLI directo, sin Avante ni ACP.
			-- Alternativa cruda al sidebar (<leader>aa): el binario tal cual,
			-- en ventana flotante. Vive en <leader>at.
			local claude_code = Terminal:new({
				cmd = "claude",
				direction = "float",
				hidden = true,
				close_on_exit = true,
				on_open = function(term)
					vim.cmd("startinsert!")
					-- Claude Code usa <Esc> para interrumpir: no se lo robamos
					-- con el mapeo global de toggleterm. Para salir a normal: <C-\><C-n>.
					vim.schedule(function()
						if vim.api.nvim_buf_is_valid(term.bufnr) then
							vim.keymap.set("t", "<esc>", "<esc>", {
								buffer = term.bufnr,
								desc = "Claude Code: Esc va al CLI (salir: Ctrl+\\ Ctrl+n)",
							})
						end
					end)
				end,
			})

			local map = vim.keymap.set
			map("n", "<leader>tt", function() float_term:toggle() end, { desc = "Floating terminal" })
			map("n", "<leader>td", function() lazydocker:toggle() end, { desc = "LazyDocker (containers)" })
			map("n", "<leader>at", function()
				if vim.fn.executable("claude") == 0 then
					vim.notify("claude no esta en el PATH de nvim", vim.log.levels.ERROR)
					return
				end
				claude_code:toggle()
			end, { desc = "Claude Code (terminal flotante)" })
			map("n", "<leader>th", "<cmd>ToggleTerm direction=horizontal<cr>", { desc = "Horizontal terminal" })
			map("n", "<leader>tv", "<cmd>ToggleTerm direction=vertical<cr>", { desc = "Vertical terminal" })

			-- Atajos cómodos dentro del modo terminal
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
