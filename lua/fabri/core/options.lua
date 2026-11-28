# vim.opt  is what we use to setup options
local opt = vim.opt
-- Native Windows Neovim keeps cmd.exe flags even when launched from MSYS2 zsh.
-- Match the command flags to zsh so embedded terminals do not receive /s /c.
if vim.fn.has("win32") == 1 and vim.fn.executable("C:/msys64/usr/bin/zsh.exe") == 1 then
  opt.shell = "C:/msys64/usr/bin/zsh.exe"
  opt.shellcmdflag = "-c"
  opt.shellxquote = ""
end

-- Line numbers
opt.number = true
opt.relativenumber = true

-- Tabs & indentation
opt.tabstop = 2
opt.shiftwidth = 2
opt.expandtab = true
opt.autoindent = true

vim.api.nvim_create_autocmd("FileType", {
  pattern = { "go", "gomod", "gowork" },
  callback = function()
    vim.opt_local.expandtab = false
    vim.opt_local.tabstop = 4
    vim.opt_local.shiftwidth = 4
  end,
})

-- Search
opt.ignorecase = true
opt.smartcase = true
opt.hlsearch = false
opt.incsearch = true

-- Appearance
opt.termguicolors = true
opt.signcolumn = "yes"
opt.cursorline = true
opt.scrolloff = 8

-- Splits
opt.splitright = true
opt.splitbelow = true

-- Clipboard
opt.clipboard = "unnamedplus"

-- Backup & swap (we use git, we don't need these)
opt.swapfile = false
opt.backup = false
opt.undofile = true

-- Performance
opt.updatetime = 250
opt.timeoutlen = 300
