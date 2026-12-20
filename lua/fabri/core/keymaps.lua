local map = vim.keymap.set

-- Build a { noremap, silent, desc } table so which-key picks up the label
local function opts(desc)
  return { noremap = true, silent = true, desc = desc }
end

-- Leader key (must match init.lua load order)
vim.g.mapleader = " "
vim.g.maplocalleader = " "

-- Better escape
map("i", "jk", "<Esc>", opts("Escape insert mode"))

-- Save
map("n", "<leader>w", ":w<CR>", opts("Save file"))
map("n", "<leader>q", ":q<CR>", opts("Quit window"))

-- Reload config
map("n", "<leader>r", ":source %<CR>", opts("Reload current file"))

-- Move between splits (windows)
map("n", "<C-h>", "<C-w>h", opts("Window: move left"))
map("n", "<C-l>", "<C-w>l", opts("Window: move right"))
map("n", "<C-j>", "<C-w>j", opts("Window: move down"))
map("n", "<C-k>", "<C-w>k", opts("Window: move up"))

-- F1 opens a searchable list of the current buffer's shortcuts and global mappings.
local function show_keymap_help()
  require("telescope.builtin").keymaps({
    show_plug = false,
    modes = { "n", "i", "x", "t" },
    layout_strategy = "vertical",
    layout_config = { width = 0.95, height = 0.9 },
  })
end

vim.api.nvim_create_user_command("KeymapHelp", show_keymap_help, { desc = "Search all keyboard shortcuts" })
map("n", "<F1>", show_keymap_help, opts("Search all keyboard shortcuts"))
map("n", "<leader>h", show_keymap_help, opts("Search all keyboard shortcuts"))

-- Resize splits
map("n", "<C-Up>", ":resize +2<CR>", opts("Window: increase height"))
map("n", "<C-Down>", ":resize -2<CR>", opts("Window: decrease height"))
map("n", "<C-Left>", ":vertical resize -2<CR>", opts("Window: decrease width"))
map("n", "<C-Right>", ":vertical resize +2<CR>", opts("Window: increase width"))

-- Create splits
map("n", "<leader>sv", ":vsplit<CR>", opts("Split vertically"))
map("n", "<leader>sh", ":split<CR>", opts("Split horizontally"))

-- Discoverable window controls in the Space s menu.
map("n", "<leader>sa", "<C-w>h", opts("Ctrl+h: move to left panel"))
map("n", "<leader>sd", "<C-w>l", opts("Ctrl+l: move to right panel"))
map("n", "<leader>sj", "<C-w>j", opts("Ctrl+j: move to panel below"))
map("n", "<leader>sk", "<C-w>k", opts("Ctrl+k: move to panel above"))
map("n", "<leader>s+", ":resize +2<CR>", opts("Ctrl+Up: make panel taller"))
map("n", "<leader>s-", ":resize -2<CR>", opts("Ctrl+Down: make panel shorter"))
map("n", "<leader>s<", ":vertical resize -2<CR>", opts("Ctrl+Left: make panel narrower"))
map("n", "<leader>s>", ":vertical resize +2<CR>", opts("Ctrl+Right: make panel wider"))
-- Moverse entre pestañas: <Tab>, <S-Tab>, <leader>1-9, <leader>0, <leader>p.
-- Viven en plugins/ui.lua junto a bufferline, que es quien manda el orden de
-- la barra. Antes estaban duplicados aqui con :bnext/:bprevious, pero ui.lua
-- carga despues y los pisaba, asi que esta copia no hacia nada.

-- Better indent in visual mode (stays selected)
map("v", "<", "<gv", opts("Indent left"))
map("v", ">", ">gv", opts("Indent right"))

-- Move lines up/down in visual mode
map("v", "J", ":m '>+1<CR>gv=gv", opts("Move selection down"))
map("v", "K", ":m '<-2<CR>gv=gv", opts("Move selection up"))

-- Clear search highlight
map("n", "<Esc>", ":nohl<CR>", opts("Clear search highlight"))
