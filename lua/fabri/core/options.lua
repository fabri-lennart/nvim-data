# vim.opt  is what we use to setup options
local opt = vim.opt
-- Shell para :!, :grep y las terminales embebidas: nushell.
-- Sin esto, Neovim nativo de Windows usa cmd.exe con sus flags /s /c.
-- --login hace falta para que nu cargue config.nu (alias, modo vi, prompt);
-- sin ese flag arranca con la configuracion por defecto.
-- shellredir y shellpipe van en sintaxis de nu: se redirige con "out+err>",
-- no con el "2>&1" de los shells POSIX.
local nu = "C:/Users/fabri/AppData/Local/Programs/nu/bin/nu.exe"
if vim.fn.has("win32") == 1 and vim.fn.executable(nu) == 1 then
  opt.shell = nu
  opt.shellcmdflag = "--login --commands"
  opt.shellredir = "out+err> %s"
  opt.shellpipe = "| complete | update stderr { ansi strip } | tee { get stderr | save --force --raw %s } | into record"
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
