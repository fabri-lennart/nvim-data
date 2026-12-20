# vim.opt  is what we use to setup options
local opt = vim.opt
-- Shell para :!, :grep y las terminales embebidas: Git Bash.
-- Sin esto, Neovim nativo de Windows usa cmd.exe con sus flags /s /c.
-- -l (login) hace que bash lea ~/.bash_profile -> ~/.bashrc, asi que el prompt
-- de starship y los alias estan igual que en Windows Terminal.
-- shellredir / shellpipe vuelven a la sintaxis POSIX de 2>&1.
-- shellquote y shellxquote en "" porque bash.exe no quiere el entrecomillado
-- que Neovim aplica por defecto en Windows (pensado para cmd.exe).
--
-- OJO con la ruta: tiene que ir SIN espacios. termopen() (lo que usa
-- toggleterm) pasa &shell como cadena a traves del propio shell, asi que
-- acaba ejecutando  bash -lc C:/Program Files/Git/bin/bash.exe  y, con
-- shellxquote en "", bash parte eso en dos palabras y falla con
--   /usr/bin/bash: line 1: C:/Program: No such file or directory
-- Con nushell no se notaba porque su ruta no tenia espacios.
-- PROGRA~1 es el nombre corto 8.3 de "Program Files" y lo evita.
local bash = "C:/PROGRA~1/Git/bin/bash.exe"
if vim.fn.executable(bash) == 0 then
  bash = "C:/Program Files/Git/bin/bash.exe"
end
if vim.fn.has("win32") == 1 and vim.fn.executable(bash) == 1 then
  opt.shell = bash
  opt.shellcmdflag = "-lc"
  opt.shellredir = ">%s 2>&1"
  opt.shellpipe = "2>&1| tee"
  opt.shellquote = ""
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
