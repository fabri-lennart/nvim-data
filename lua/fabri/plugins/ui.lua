return {
	{
		"rebelot/kanagawa.nvim",
		priority = 1100,
		config = function()
			require("kanagawa").setup({ theme = "wave", background = { dark = "wave" } })
		end,
	},

	-- =====================
	-- COLORSCHEMES + THEME MANAGER
	-- Los temas solo se REGISTRAN aquí (setup); la carga, el cambio entre
	-- temas y la transparencia los gestiona lua/fabri/core/theme.lua.
	--   <leader>uc → cambiar tema   |   <leader>ut → toggle transparencia
	-- =====================

	-- Nordic (registrado, disponible en el selector)
	{
		"AlexvZyl/nordic.nvim",
		priority = 1000,
		config = function()
			require("nordic").setup({
				bold_keywords = false,
				italic_comments = true,
				transparent = {
					bg = false,
					float = false,
				},
				reduced_blue = true,
				cursorline = {
					theme = "dark",
					blend = 0.85,
				},
				telescope = { style = "flat" },
			})
		end,
	},

	-- Gruvbox (tema activo por defecto). Carga después de Nordic para que
	-- ambos queden registrados antes de aplicar el tema por defecto.
	{
		"ellisonleao/gruvbox.nvim",
		priority = 1000,
		dependencies = { "AlexvZyl/nordic.nvim", "rebelot/kanagawa.nvim" },
		config = function()
			require("gruvbox").setup({
				contrast = "hard",
				bold = true,
				italic = {
					strings = false,
					comments = true,
					folds = true,
				},
				transparent_mode = false,
			})

			-- Registra comandos/keymaps y aplica Gruvbox despues de cargarlo.
			require("fabri.core.theme").setup()
		end,
	},

	-- =====================
	-- STATUS LINE
	-- =====================
	{
		"nvim-lualine/lualine.nvim",
		dependencies = { "nvim-tree/nvim-web-devicons" },
		config = function()
			require("lualine").setup({
				options = {
					theme = "auto",
					component_separators = "|",
					section_separators = { left = "", right = "" },
					globalstatus = true,
				},
				sections = {
					lualine_a = { "mode" },
					lualine_b = { "branch", "diff", "diagnostics" },
					lualine_c = { { "filename", path = 1 } },
					lualine_x = { "encoding", "filetype" },
					lualine_y = { "progress" },
					lualine_z = { "location" },
				},
			})
		end,
	},

	-- =====================
	-- BUFFER TABS
	-- =====================
	{
		"akinsho/bufferline.nvim",
		version = "*",
		dependencies = { "nvim-tree/nvim-web-devicons" },
		config = function()
			require("bufferline").setup({
				options = {
					mode = "buffers",
					style_preset = require("bufferline").style_preset.minimal,
					-- "ordinal" = la posicion visual en la barra (1, 2, 3...),
					-- que es la que usa BufferLineGoToBuffer en <leader>1-9.
					-- Con "buffer_id" saldria el numero interno del buffer, que
					-- no coincide con el orden y no sirve para saltar.
					numbers = "ordinal",
					-- Marca de "estas aqui": un circulo relleno delante de la
					-- pestaña activa. Es un caracter Unicode normal, no de nerd
					-- font, asi que se ve aunque la fuente no tenga glifos.
					indicator = { icon = "● ", style = "icon" },
					show_buffer_icons = false,
					separator_style = "thin",
					always_show_bufferline = false,
					show_buffer_close_icons = false,
					show_close_icon = false,
					color_icons = false,
					diagnostics = false,
					offsets = {
						{
							filetype = "neo-tree",
							text = "",
							highlight = "Directory",
							separator = false,
						},
					},
				},
				-- style_preset.minimal apaga negritas, asi que la pestaña activa
				-- quedaba casi igual que el resto. Las devolvemos solo para la
				-- seleccionada (nombre, numero y circulo) sin tocar colores, que
				-- siguen saliendo del tema.
				highlights = {
					buffer_selected = { bold = true, italic = false },
					numbers_selected = { bold = true, italic = false },
					indicator_selected = { bold = true },
				},
			})

			local map = vim.keymap.set
			local function opts(desc)
				return { noremap = true, silent = true, desc = desc }
			end

			-- Moverse una pestaña adelante / atrás
			map("n", "<Tab>", "<cmd>BufferLineCycleNext<cr>", opts("Next tab"))
			map("n", "<S-Tab>", "<cmd>BufferLineCyclePrev<cr>", opts("Previous tab"))

			-- Salto directo a la pestaña N, el numero que sale en la barra.
			-- Evita tener que encadenar <Tab> hasta llegar.
			for i = 1, 9 do
				map("n", "<leader>" .. i, "<cmd>BufferLineGoToBuffer " .. i .. "<cr>",
					opts("Go to tab " .. i))
			end
			-- -1 en bufferline significa "la ultima", sean las que sean.
			map("n", "<leader>0", "<cmd>BufferLineGoToBuffer -1<cr>", opts("Go to last tab"))

			-- Un unico comando para el numero, en vez de nueve entradas en el
			-- menu de which-key:  :Tab 7  salta a la 7, y  :Tab  a secas lo
			-- pregunta. Acepta tambien -1 para la ultima.
			vim.api.nvim_create_user_command("Tab", function(o)
				local n = tonumber(o.args)
				if not n then
					local answer = vim.fn.input("Ir a la tab numero: ")
					vim.cmd("redraw")
					n = tonumber(answer)
					if not n then
						return vim.notify("Tab: hace falta un numero", vim.log.levels.WARN)
					end
				end
				vim.cmd("BufferLineGoToBuffer " .. n)
			end, { nargs = "?", desc = "Ir a la pestaña N de la barra" })

			map("n", "<leader>p", "<cmd>Tab<cr>", opts("Go to tab by number"))

			-- Cuando hay mas de 9: marca cada pestaña con una letra y saltas a ella.
			map("n", "<leader>P", "<cmd>BufferLinePick<cr>", opts("Pick a tab by letter"))

			-- Reordenar la pestaña actual dentro de la barra.
			map("n", "<leader>>", "<cmd>BufferLineMoveNext<cr>", opts("Move tab right"))
			map("n", "<leader><", "<cmd>BufferLineMovePrev<cr>", opts("Move tab left"))

			map("n", "<leader>x", "<cmd>bdelete<cr>", opts("Close tab"))
			map("n", "<leader>X", "<cmd>bdelete!<cr>", opts("Close tab (discard changes)"))
		end,
	},

	-- =====================
	-- INDENT GUIDES
	-- =====================
	{
		"lukas-reineke/indent-blankline.nvim",
		main = "ibl",
		config = function()
			require("ibl").setup({
				indent = {
					char = "│",
				},
				scope = {
					enabled = true,
					show_start = true,
				},
				exclude = {
					filetypes = { "alpha", "lazy", "mason", "help" },
				},
			})
		end,
	},

	-- =====================
	-- AUTO DETECT TABS VS SPACES
	-- =====================
	{
		"tpope/vim-sleuth",
		-- No config needed, works automatically
		-- Detects indentation style from the file and surrounding files
	},

	-- =====================
	-- DASHBOARD
	-- =====================
	{
		"goolord/alpha-nvim",
		lazy = false,
		dependencies = { "nvim-tree/nvim-web-devicons" },
		config = function()
			local alpha = require("alpha")
			local dashboard = require("alpha.themes.dashboard")

			-- Colores del dashboard con la paleta de Nord (frost + aurora)
			vim.api.nvim_set_hl(0, "AlphaHeader", { fg = "#88C0D0" })
			vim.api.nvim_set_hl(0, "AlphaButtons", { fg = "#81A1C1" })
			vim.api.nvim_set_hl(0, "AlphaFooter", { fg = "#EBCB8B" })

			dashboard.section.header.val = {
				"",
				"  ███╗   ██╗███████╗ ██████╗ ██╗   ██╗██╗███╗   ███╗",
				"  ████╗  ██║██╔════╝██╔═══██╗██║   ██║██║████╗ ████║",
				"  ██╔██╗ ██║█████╗  ██║   ██║██║   ██║██║██╔████╔██║",
				"  ██║╚██╗██║██╔══╝  ██║   ██║╚██╗ ██╔╝██║██║╚██╔╝██║",
				"  ██║ ╚████║███████╗╚██████╔╝ ╚████╔╝ ██║██║ ╚═╝ ██║",
				"  ╚═╝  ╚═══╝╚══════╝ ╚═════╝   ╚═══╝  ╚═╝╚═╝     ╚═╝",
				"",
			}

			dashboard.section.buttons.val = {
				dashboard.button("f", "  Find File", "<cmd>Telescope find_files<cr>"),
				dashboard.button("r", "  Recent Files", "<cmd>Telescope oldfiles<cr>"),
				dashboard.button("g", "  Find Word", "<cmd>Telescope live_grep<cr>"),
				dashboard.button("d", "  Database", "<cmd>DBUIToggle<cr>"),
				dashboard.button("G", "  LazyGit", "<cmd>LazyGit<cr>"),
				dashboard.button("c", "  Config", "<cmd>e $MYVIMRC<cr>"),
				dashboard.button("q", "  Quit", "<cmd>qa<cr>"),
			}

			dashboard.section.footer.val = "fabri's data engineering IDE"

			dashboard.section.header.opts.hl = "AlphaHeader"
			dashboard.section.buttons.opts.hl = "AlphaButtons"
			dashboard.section.footer.opts.hl = "AlphaFooter"

			-- Centrar el dashboard verticalmente (padding superior dinámico)
			local function alpha_content_height()
				local h = 0
				for i = 2, #dashboard.opts.layout do
					local el = dashboard.opts.layout[i]
					if el.type == "padding" then
						h = h + (type(el.val) == "function" and el.val() or el.val)
					elseif el.type == "text" then
						h = h + (type(el.val) == "table" and #el.val or 1)
					elseif el.type == "group" then
						local n = #el.val
						local sp = (el.opts and el.opts.spacing) or 0
						h = h + n + math.max(0, n - 1) * sp
					else
						h = h + 1
					end
				end
				return h
			end

			dashboard.opts.layout[1].val = function()
				return math.max(1, math.floor((vim.api.nvim_win_get_height(0) - alpha_content_height()) / 2))
			end

			alpha.setup(dashboard.opts)

			-- Re-centrar el dashboard al redimensionar la ventana
			vim.api.nvim_create_autocmd("VimResized", {
				callback = function()
					if vim.bo.filetype == "alpha" then
						vim.cmd("AlphaRedraw")
					end
				end,
			})

			-- Hide statusline and tabline on dashboard
			vim.api.nvim_create_autocmd("User", {
				pattern = "AlphaReady",
				callback = function()
					vim.opt.showtabline = 0
					vim.opt.laststatus = 0
					vim.cmd("AlphaRedraw")
				end,
			})

			-- Restore them when leaving dashboard
			vim.api.nvim_create_autocmd("BufUnload", {
				buffer = 0,
				callback = function()
					vim.opt.showtabline = 2
					vim.opt.laststatus = 3
				end,
			})
		end,
	},

	-- =====================
	-- FILE EXPLORER (NEO-TREE, lado derecho)
	-- =====================
	{
		"nvim-neo-tree/neo-tree.nvim",
		branch = "v3.x",
		dependencies = {
			"nvim-lua/plenary.nvim",
			"nvim-tree/nvim-web-devicons",
			"MunifTanjim/nui.nvim",
		},
		config = function()
			require("neo-tree").setup({
				close_if_last_window = true,
				window = {
					position = "right", -- explorador en el lado derecho
					width = 35,
				},
				filesystem = {
					follow_current_file = { enabled = true },
					use_libuv_file_watcher = true,
					filtered_items = {
						hide_dotfiles = false,
						hide_gitignored = false,
					},
				},
			})

			-- Toggle del explorador (Espacio + e)
			vim.keymap.set("n", "<leader>e", "<cmd>Neotree toggle<cr>", { desc = "Explorer (Neo-tree)" })
		end,
	},
}
