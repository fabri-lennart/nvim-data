-- Live-reload: trae a Neovim los cambios que otro proceso hace en disco
-- (Claude Code editando archivos, git checkout, un formatter externo, dbt...).
--
-- Por que hace falta: 'autoread' viene activado por defecto, pero Neovim solo
-- MIRA el disco en momentos concretos (al ejecutar :!cmd, al entrar a un
-- buffer...). Sentado en un archivo abierto no comprueba nada, asi que los
-- edits externos no aparecen hasta que haces :e!. Esto fuerza la comprobacion.
--
-- Limite real, comprobado en NVIM 0.12: ":checktime" lanzado desde un autocmd
-- se POSPONE "hasta un momento en que recargar sea inofensivo" (:h :checktime).
-- Insert mode NO es uno de esos momentos: Neovim jamas cambia el buffer
-- mientras escribes. Por eso enganchamos tambien InsertLeave: en cuanto pulsas
-- <Esc> (o jk) la recarga entra de golpe, sin esperas.

local opt = vim.opt

-- Releer el archivo si cambio fuera y el buffer NO tiene cambios sin guardar.
-- Si ambos cambiaron, Neovim pregunta en vez de pisar tu trabajo: eso lo
-- queremos tal cual.
opt.autoread = true

local group = vim.api.nvim_create_augroup("fabri_autoreload", { clear = true })

-- CursorHold/CursorHoldI disparan tras 'updatetime' quieto (250ms en
-- options.lua), asi que en normal mode el refresco es practicamente inmediato.
vim.api.nvim_create_autocmd({
  "FocusGained",  -- vuelves a la ventana de la terminal
  "BufEnter",     -- saltas a ese buffer
  "CursorHold",   -- quieto en normal mode
  "CursorHoldI",  -- quieto en insert mode (marca el buffer como sucio; recarga al salir)
  "InsertLeave",  -- <Esc>: aqui es donde se materializa el cambio si estabas escribiendo
  "TermClose",
  "TermLeave",    -- vuelves de una terminal embebida
}, {
  group = group,
  desc = "Comprobar si el archivo cambio en disco",
  callback = function()
    -- :checktime rompe la linea de comandos y la ventana de cmdline (q:)
    if vim.fn.mode():find("^c") or vim.fn.getcmdwintype() ~= "" then
      return
    end
    -- Solo buffers de archivo real: no terminales, quickfix, help ni sidebars
    if vim.bo.buftype ~= "" then
      return
    end
    vim.cmd("checktime")
  end,
})

-- Aviso visible, para no perderte el cambio si estabas mirando otro sitio.
-- FileChangedShellPost salta SIEMPRE que el archivo cambio fuera, se haya
-- recargado o no. Si el buffer sigue "modified" es que tenias cambios sin
-- guardar y Neovim NO piso tu trabajo (aviso W12): ahi el mensaje debe decir
-- la verdad, que hay un conflicto, no un falso "recargado".
vim.api.nvim_create_autocmd("FileChangedShellPost", {
  group = group,
  desc = "Avisar cuando el buffer se recarga solo o choca con tus cambios",
  callback = function(ev)
    local buf = ev.buf or 0
    local name = vim.fn.fnamemodify(ev.file or vim.api.nvim_buf_get_name(buf), ":t")
    if vim.bo[buf].modified then
      vim.notify(
        name .. ": cambio en disco y tienes cambios sin guardar. No se recargo."
          .. " Usa :e! para quedarte con el disco, o :w para imponer lo tuyo.",
        vim.log.levels.WARN
      )
    else
      vim.notify("Recargado desde disco: " .. name, vim.log.levels.INFO)
    end
  end,
})

-- Red de seguridad: forzar la comprobacion a mano cuando el terminal no manda
-- eventos de foco o quieres confirmar que ves la ultima version.
vim.keymap.set("n", "<leader>ar", function()
  vim.cmd("checktime")
  vim.notify("Comprobado disco", vim.log.levels.INFO)
end, { noremap = true, silent = true, desc = "Reload file from disk (Claude edits)" })
