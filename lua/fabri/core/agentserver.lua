-- Agentserver: deja que un proceso de fuera (Claude Code) ABRA el archivo en
-- ESTE Neovim antes de tocarlo, y lo obligue a releer disco justo despues.
--
-- Por que hace falta, si ya existen autoreload.lua y editflash.lua:
--   Esos dos solo pueden actuar sobre un buffer que YA esta abierto y, para la
--   animacion, visible en una ventana. Si el agente escribe un archivo que no
--   tienes abierto, no pasa absolutamente nada: te enteras cuando lo abres a
--   mano, que es justo lo que no queremos. Falta un canal de entrada.
--
--   Y hay un segundo agujero, mas sutil: CursorHold solo salta tras pulsar una
--   tecla y quedarte quieto. Si estas mirando OTRA ventana mientras el agente
--   trabaja, Neovim no recibe teclas, CursorHold no vuelve a saltar y el
--   checktime de autoreload.lua no llega hasta que vuelves. El empujon tiene
--   que venir de fuera.
--
-- Como: Neovim ya levanta un servidor RPC propio (v:servername, un named pipe
-- en Windows). Publicamos esa direccion en un archivo conocido y el hook de
-- Claude Code la lee y llama a estas dos funciones globales:
--
--   nvim --server <addr> --remote-expr "v:lua.ClaudeAgentOpen('D:/x/y.sql')"
--   nvim --server <addr> --remote-expr "v:lua.ClaudeAgentSync('D:/x/y.sql')"
--
-- --remote-expr y no --remote-send a proposito: evalua una expresion sin
-- inyectar teclas, asi que no te rompe el modo insercion si estabas escribiendo.
--
-- Con varias instancias de Neovim abiertas gana la ULTIMA que tuvo el foco:
-- cada una reescribe el archivo de registro al recibir FocusGained.

local M = {}

local registry = vim.fn.stdpath("data") .. "/claude-nvim-server.txt"
local enabled = true

-- ------------------------------------------------------------------ rutas --

local win = vim.fn.has("win32") == 1

-- Claude manda rutas con barras invertidas ("D:\a\b.sql"), Neovim guarda los
-- nombres de buffer a su manera. Normalizamos los dos lados antes de comparar,
-- y en Windows tambien ignoramos mayusculas: ahi "D:/X" y "d:/x" son el mismo
-- archivo y comparar literal haria fallar la busqueda sin ruido.
local function key(path)
  if path == nil or path == "" then
    return nil
  end
  local p = vim.fs.normalize(vim.fn.fnamemodify(path, ":p"))
  p = p:gsub("/+$", "")
  if win then
    p = p:lower()
  end
  return p
end

local function find_buf(path)
  local want = key(path)
  if not want then
    return nil
  end
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_valid(buf) and vim.bo[buf].buftype == "" then
      local name = vim.api.nvim_buf_get_name(buf)
      if name ~= "" and key(name) == want then
        return buf
      end
    end
  end
  return nil
end

-- nvim_list_wins recorre TODAS las tabs, no solo la actual, asi que esto
-- encuentra el archivo aunque lo tengas en otra pestana.
local function find_win(buf)
  for _, w in ipairs(vim.api.nvim_list_wins()) do
    if vim.api.nvim_win_is_valid(w) and vim.api.nvim_win_get_buf(w) == buf then
      return w
    end
  end
  return nil
end

-- No robamos el foco mientras escribes ni con la linea de comandos abierta:
-- cambiar de tab ahi seria pelear contra el usuario. El sync si se permite
-- siempre; editflash ya sabe posponerse hasta que sales de insert.
local function busy()
  return vim.fn.mode():find("^[ic]") ~= nil or vim.fn.getcmdwintype() ~= ""
end

-- ------------------------------------------------------------- registro ----

local function publish()
  local addr = vim.v.servername
  if addr == nil or addr == "" then
    return
  end
  pcall(vim.fn.writefile, { addr }, registry)
end

-- ----------------------------------------------------------------- API -----

-- NUNCA abrimos un buffer de un archivo que todavia no existe en disco.
--
-- Esto no es una preferencia, es la unica salida. Si Neovim tiene abierto un
-- buffer de un archivo inexistente y el archivo aparece, suelta W13 ("File has
-- been created after editing started") como prompt MODAL que bloquea el editor
-- entero hasta que contestas. Y no se puede contestar por ti: la rama de W13
-- en el codigo de Neovim NO dispara FileChangedShell, asi que v:fcs_choice
-- nunca llega a consultarse. Comprobado, no deducido.
--
-- Asi que para un archivo nuevo aplazamos la apertura hasta que el agente lo
-- haya escrito. Lo apuntamos aqui y Sync lo abre ya con contenido. Se pierde
-- ver la tab unos cientos de milisegundos antes; se gana no congelar el editor
-- en mitad de una tanda de edits.
local deferred = {}

local function forget_stale()
  local now = vim.uv.now()
  for k, t in pairs(deferred) do
    if now - t > 60000 then
      deferred[k] = nil
    end
  end
end

-- ------------------------------------------------------ guardar y esperar --

-- Trabajos en vuelo. El hook pregunta por esto (ClaudeAgentBusy) en vez de
-- dormir una cantidad fija: asi el agente pasa al archivo siguiente cuando el
-- anterior ha terminado de verse y de guardarse, no cuando ha pasado un rato.
local pending = 0
local pending_since = 0

-- Guardar lo que acaba de escribir el agente, para no dejarte el buffer en [+].
--
-- Dos reglas, y la segunda importa mas que la primera:
--   * sin modificar no hay nada que guardar; es el caso normal, la recarga de
--     disco deja el buffer limpio;
--   * modificado y DISTINTO del disco significa que los cambios son tuyos. Ahi
--     no se toca nada: guardar pisaria lo que acaba de escribir el agente.
--
-- El :write va con noautocmd a proposito: un format-on-save reescribiria el
-- codigo del agente justo despues de que lo hayas visto aparecer.
local function settle_write(buf, path)
  if not buf or not vim.api.nvim_buf_is_valid(buf) then
    return
  end
  if not vim.bo[buf].modified then
    return
  end
  local ok, disk = pcall(vim.fn.readfile, path)
  if not ok or type(disk) ~= "table" then
    return
  end
  local cur = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
  if table.concat(cur, "\n") ~= table.concat(disk, "\n") then
    vim.notify(
      vim.fn.fnamemodify(path, ":t") .. ": tienes cambios sin guardar, no lo toco.",
      vim.log.levels.WARN
    )
    return
  end
  pcall(vim.api.nvim_buf_call, buf, function()
    vim.cmd("silent noautocmd write")
  end)
end

-- Esperar a que editflash acabe de animar. Tope de ~6s por si algo se cuelga:
-- el hook no puede quedarse esperando para siempre a un editor que no contesta.
local function when_idle(fn)
  local tries = 0
  local function check()
    tries = tries + 1
    local flash = package.loaded["fabri.core.editflash"]
    if tries < 75 and flash and flash.busy and flash.busy() then
      return vim.defer_fn(check, 80)
    end
    fn()
  end
  vim.defer_fn(check, 80)
end

-- Llamada ANTES de que el agente escriba: deja el archivo abierto y a la vista,
-- que es la condicion que editflash necesita para poder animar el cambio.
-- Devuelve 1/0 para que el hook pueda distinguir, aunque no lo use.
function _G.ClaudeAgentOpen(path)
  if not enabled or path == nil or path == "" then
    return 0
  end
  -- Si el archivo existe o no se decide AQUI, sincronamente, no dentro del
  -- vim.schedule de abajo.
  --
  -- El motivo es una carrera real, no teorica: esta llamada vuelve enseguida,
  -- el hook termina y el agente escribe el archivo en milisegundos. Si Neovim
  -- tarda un suspiro en ejecutar el callback, cuando mira el disco el archivo
  -- NUEVO ya esta ahi. Entonces lo trata como preexistente, lo abre de golpe
  -- con todo el contenido dentro, y Sync no encuentra ningun cambio que animar:
  -- te aparece el archivo hecho, sin verlo escribirse. Pasó el 19/12/2026 con
  -- .github/workflows/lint.yml. En el momento del hook PreToolUse el archivo
  -- todavia no existe, asi que esta respuesta sí es fiable.
  local exists = vim.uv.fs_stat(path) ~= nil
  local k = key(path)

  -- El resto va diferido: no bloquea al agente y evita tocar el buffer en un
  -- momento en que Neovim no lo permitiria (textlock).
  vim.schedule(function()
    publish()
    forget_stale()

    if not exists then
      -- Todavia no existe: solo tomamos nota. Si ademas resulta que YA tienes
      -- tu un buffer abierto de ese archivo inexistente, la nota sirve para que
      -- Sync lo recargue cuanto antes y el W13 que lanzara Neovim por su cuenta
      -- dure lo menos posible. Ese caso no lo controlamos nosotros.
      deferred[k] = vim.uv.now()
      return
    end

    if busy() then
      return
    end

    local buf = find_buf(path)
    if buf then
      local w = find_win(buf)
      if w then
        -- nvim_set_current_win tambien salta de tab si hace falta
        pcall(vim.api.nvim_set_current_win, w)
        return
      end
    end
    pcall(vim.cmd, "tabedit " .. vim.fn.fnameescape(path))
  end)
  return 1
end

-- Llamada DESPUES de escribir: fuerza la relectura ya, sin esperar a que
-- vuelvas el foco a Neovim. Aqui es donde se dispara la animacion de editflash.
function _G.ClaudeAgentSync(path)
  if not enabled or path == nil or path == "" then
    return 0
  end

  -- El contador sube AQUI, no dentro del vim.schedule. El hook pregunta por
  -- ClaudeAgentBusy justo despues de esta llamada; si subiera mas tarde veria
  -- "libre" y pasaria al archivo siguiente sin esperar a nada.
  pending = pending + 1
  pending_since = vim.uv.now()
  local settled = false
  local function finish(buf)
    if settled then
      return
    end
    settled = true
    settle_write(buf, path)
    pending = pending - 1
  end

  vim.schedule(function()
    publish()
    local flash = package.loaded["fabri.core.editflash"]
    local k = key(path)
    local was_new = k and deferred[k] ~= nil
    if k then
      deferred[k] = nil
    end

    local buf = find_buf(path)

    if was_new then
      if vim.uv.fs_stat(path) == nil then
        return finish(nil) -- el agente no llego a escribirlo
      end
      if buf then
        -- Lo tenias tu abierto de antes. :edit! lo saca del estado "archivo
        -- nuevo" y carga el contenido; sin esto el buffer se queda vacio para
        -- siempre, porque Neovim solo avisa de la creacion UNA vez y despues
        -- ningun checktime vuelve a mirar.
        if vim.bo[buf].modified then
          return finish(nil)
        end
        pcall(vim.api.nvim_buf_call, buf, function()
          vim.cmd("edit!")
        end)
      elseif not busy() then
        pcall(vim.cmd, "tabedit " .. vim.fn.fnameescape(path))
        buf = find_buf(path)
      else
        return finish(nil)
      end

      -- El buffer ya nace con todo el contenido dentro, asi que no hay manera
      -- de fotografiarlo vacio: hay que imponer el "antes".
      if buf and flash and flash.seed then
        flash.seed(buf, "\n")
        if flash.external then
          -- external avisa cuando ha terminado de teclear y de apagarse; ahi
          -- es cuando toca guardar y soltar al agente.
          return flash.external(buf, function()
            finish(buf)
          end)
        end
      end
      return finish(buf)
    end

    if not buf or not vim.api.nvim_buf_is_loaded(buf) then
      return finish(nil)
    end
    -- Archivo que ya existia: el camino normal. checktime dispara
    -- FileChangedShellPost, que es donde engancha editflash. Con cambios sin
    -- guardar no se pisa nada: Neovim pregunta (W12) y autoreload.lua traduce
    -- ese aviso a un mensaje claro.
    pcall(vim.cmd, "checktime " .. buf)
    -- Aqui la animacion la arranca el autocmd FileChangedShellPost de
    -- editflash, no nosotros, asi que no hay callback que pedir: se espera a
    -- que quede libre.
    when_idle(function()
      finish(buf)
    end)
  end)
  return 1
end

-- ¿Queda algo por verse o por guardarse? El hook lo consulta en bucle y no
-- escribe el archivo siguiente hasta que esto devuelve 0.
function _G.ClaudeAgentBusy()
  -- Perro guardian. Si un trabajo se quedara colgado sin llegar a su finish
  -- (un error inesperado dentro del vim.schedule), el contador no bajaria
  -- nunca y a partir de ahi CADA edit esperaria el tope entero del hook. Un
  -- fallo invisible que ralentiza todo es peor que un fallo ruidoso.
  if pending > 0 and vim.uv.now() - pending_since > 10000 then
    pending = 0
  end
  if pending > 0 then
    return 1
  end
  local flash = package.loaded["fabri.core.editflash"]
  if flash and flash.busy and flash.busy() then
    return 1
  end
  return 0
end

-- ------------------------------------------------------------- autocmds ----

local group = vim.api.nvim_create_augroup("fabri_agentserver", { clear = true })

-- VimEnter y FocusGained solos no bastan. Si arrancas Neovim y te quedas
-- trabajando sin que la ventana pierda y recupere el foco, el registro puede
-- quedarse con la direccion de una instancia que ya cerraste (VimLeavePre lo
-- borra, pero nadie lo vuelve a escribir). Entonces el hook no encuentra a
-- nadie, no abre nada y el agente escribe a ciegas. Paso una vez; de ahi que
-- se publique tambien al entrar en un buffer o en una tab, que es gratis.
vim.api.nvim_create_autocmd({ "VimEnter", "FocusGained", "BufEnter", "TabEnter" }, {
  group = group,
  desc = "Publish the RPC address so Claude Code knows which Neovim to talk to",
  callback = publish,
})

-- Aqui hubo un autocmd FileChangedShell que pretendia contestar el prompt W13
-- poniendo v:fcs_choice. No funciona y no hay que reintentarlo: la rama de W13
-- de Neovim se salta apply_autocmds(EVENT_FILECHANGEDSHELL) por completo, asi
-- que el autocmd ni se ejecuta. Ademas W13 avisa UNA sola vez por buffer
-- (BF_NEW_W), y despues ningun checktime vuelve a mirar ese archivo. La unica
-- defensa real es la de arriba: no abrir el buffer hasta que el archivo exista.

vim.api.nvim_create_autocmd("VimLeavePre", {
  group = group,
  desc = "Clear the registry if this instance was the published one",
  callback = function()
    local ok, lines = pcall(vim.fn.readfile, registry)
    if ok and lines and lines[1] == vim.v.servername then
      pcall(vim.fn.delete, registry)
    end
  end,
})

publish()

-- ------------------------------------------------------------- comandos ----

vim.api.nvim_create_user_command("ClaudeAgentStatus", function()
  local ok, lines = pcall(vim.fn.readfile, registry)
  local published = (ok and lines and lines[1]) or "(nada)"
  vim.notify(
    ("Agentserver: %s\n  este Neovim: %s\n  publicado:   %s\n  registro:    %s")
      :format(enabled and "ON" or "OFF", vim.v.servername, published, registry),
    vim.log.levels.INFO
  )
end, { desc = "Claude: show the agent channel status" })

vim.api.nvim_create_user_command("ClaudeAgentClaim", function()
  publish()
  vim.notify("Claude will write to THIS Neovim: " .. vim.v.servername, vim.log.levels.INFO)
end, { desc = "Claude: make the agent use this Neovim instance" })

-- ------------------------------------------------------------- keymaps -----

-- <leader>ao / <leader>au: they used to be <leader>aa / <leader>ac, which
-- collided with the Claude Code sidebar key in plugins/ai.lua.
vim.keymap.set("n", "<leader>ao", function()
  enabled = not enabled
  vim.notify("Agent auto-open files: " .. (enabled and "ON" or "OFF"), vim.log.levels.INFO)
end, { noremap = true, silent = true, desc = "Agent: toggle auto-open of edited files" })

vim.keymap.set("n", "<leader>as", "<cmd>ClaudeAgentStatus<cr>",
  { noremap = true, silent = true, desc = "Agent: channel status" })

vim.keymap.set("n", "<leader>au", "<cmd>ClaudeAgentClaim<cr>",
  { noremap = true, silent = true, desc = "Agent: use this Neovim" })

M.registry = registry
return M
