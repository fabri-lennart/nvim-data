-- Editflash: muestra DONDE y COMO edita el archivo un proceso externo
-- (Claude Code, un formatter, git checkout...).
--
-- Dos efectos, en este orden:
--   1. REPLAY  - el buffer vuelve al contenido de antes y reescribe los trozos
--                nuevos caracter a caracter, con cursor visible y la ventana
--                siguiendolo. Parece que estas mirando a alguien teclear.
--   2. FUNDIDO - al terminar, las lineas tocadas quedan encendidas y se apagan
--                solas en ~700ms, para que veas el resumen de lo que cambio.
--
-- Honestidad sobre el truco: el agente NO escribe tecla a tecla. Escribe el
-- archivo entero de golpe y Neovim solo ve el resultado en disco. El replay es
-- una reconstruccion: sabemos el "antes" (copia en memoria) y el "despues"
-- (disco), y animamos el camino entre los dos. Lo que ves es fiel en contenido
-- y posicion; el ritmo de tecleo es inventado.
--
-- Seguridad: el archivo en disco nunca se toca, solo el buffer. Si algo falla a
-- mitad, el finalizador deja el buffer identico al disco. Si tienes cambios sin
-- guardar no se recarga ni se anima (de eso avisa autoreload.lua).

local M = {}

local config = {
  -- Replay (el tecleo)
  replay = true,
  budget_ms = 1700,     -- duracion objetivo del replay, sea grande o pequeno el cambio
  step_ms = 16,         -- ~60 fps
  max_chars = 6000,     -- por encima de esto, revelado por lineas en vez de por letras
  max_hunk_lines = 600, -- cambios mas grandes que esto no se animan, solo se encienden
  caret = "▏",
  follow = true,        -- mover el cursor real = la ventana sigue la edicion

  -- Fundido
  frames = 16,
  interval = 45,
  badge = " editado",

  -- Copias en memoria
  max_lines = 50000,
  debounce = 300,
}

local ns = vim.api.nvim_create_namespace("fabri_editflash")
local ns_caret = vim.api.nvim_create_namespace("fabri_editflash_caret")
local snapshots = {}  -- bufnr -> contenido actual
local prev = {}       -- bufnr -> contenido ANTERIOR a la ultima lectura de disco
local gen = {}        -- bufnr -> generacion, cancela animaciones viejas
local last = {}       -- bufnr -> lineas donde empezo cada cambio
local replaying = {}  -- bufnr -> true mientras se teclea
local fading = {}     -- bufnr -> true mientras las lineas tocadas se apagan

-- ---------------------------------------------------------------- colores --

local groups = {
  add = "FabriEditFlashAdd",
  change = "FabriEditFlashChange",
  delete = "FabriEditFlashDelete",
  badge = "FabriEditFlashBadge",
  caret = "FabriEditFlashCaret",
}

local base = {}

local function hl_attr(name, attr, fallback)
  local ok, h = pcall(vim.api.nvim_get_hl, 0, { name = name, link = false })
  if ok and type(h) == "table" and type(h[attr]) == "number" then
    return h[attr]
  end
  return fallback
end

-- Los colores salen del colorscheme activo (gruvbox, kanagawa, nordic...) para
-- que el efecto no desentone con el tema.
local function load_colors()
  local dark = vim.o.background == "dark"
  base.normal = hl_attr("Normal", "bg", dark and 0x1d2021 or 0xf9f5d7)
  base.add = hl_attr("DiffAdd", "bg", dark and 0x32361a or 0xd5e8d4)
  base.change = hl_attr("DiffChange", "bg", dark and 0x3c3836 or 0xe8e0c0)
  base.delete = hl_attr("DiffDelete", "bg", dark and 0x472322 or 0xf2dede)
  base.caret = hl_attr("Cursor", "bg", nil)
    or hl_attr("Statement", "fg", dark and 0xfabd2f or 0xb57614)
  vim.api.nvim_set_hl(0, groups.caret, { fg = string.format("#%06x", base.caret), bold = true })
end

local function split(n)
  return math.floor(n / 65536) % 256, math.floor(n / 256) % 256, n % 256
end

-- alpha = 1 -> color puro del diff; alpha = 0 -> fondo normal (invisible)
local function blend(a, b, alpha)
  local ar, ag, ab = split(a)
  local br, bg, bb = split(b)
  return string.format(
    "#%02x%02x%02x",
    math.floor(ar * alpha + br * (1 - alpha) + 0.5),
    math.floor(ag * alpha + bg * (1 - alpha) + 0.5),
    math.floor(ab * alpha + bb * (1 - alpha) + 0.5)
  )
end

local function paint(alpha)
  for _, kind in ipairs({ "add", "change", "delete" }) do
    vim.api.nvim_set_hl(0, groups[kind], { bg = blend(base[kind], base.normal, alpha) })
  end
  vim.api.nvim_set_hl(0, groups.badge, {
    fg = blend(base.change, base.normal, 0.25 + alpha * 0.75),
    italic = true,
  })
end

-- --------------------------------------------------------------- copias ----

local function eligible(buf)
  return vim.api.nvim_buf_is_valid(buf)
    and vim.api.nvim_buf_is_loaded(buf)
    and vim.bo[buf].buftype == ""
    and vim.api.nvim_buf_get_name(buf) ~= ""
end

-- Guarda la foto actual y conserva la anterior. Esto ultimo es imprescindible:
-- cuando autoread recarga el archivo dispara BufReadPost, que llega ANTES que
-- FileChangedShellPost. Sin conservar la anterior, la copia vieja quedaria
-- pisada por el contenido nuevo y el diff saldria siempre vacio.
local function snapshot(buf)
  if not eligible(buf) then
    return
  end
  if vim.api.nvim_buf_line_count(buf) > config.max_lines then
    snapshots[buf], prev[buf] = nil, nil
    return
  end
  local now = table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), "\n") .. "\n"
  if now ~= snapshots[buf] then
    prev[buf] = snapshots[buf]
  end
  snapshots[buf] = now
end

local function to_lines(s)
  local t = vim.split(s, "\n", { plain = true })
  if t[#t] == "" then
    table.remove(t)
  end
  return t
end

-- --------------------------------------------------------------- fundido ---

-- on_done se llama cuando el efecto ha terminado del todo, pase lo que pase.
-- agentserver.lua lo usa para saber cuando puede guardar el buffer y decirle al
-- hook que ya puede pasar al archivo siguiente. Sin esto solo quedaba dormir un
-- rato y cruzar los dedos.
local function flash(buf, hunks, on_done)
  on_done = on_done or function() end
  if not eligible(buf) or #hunks == 0 then
    return on_done()
  end

  gen[buf] = (gen[buf] or 0) + 1
  local mine = gen[buf]
  vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)

  local total = vim.api.nvim_buf_line_count(buf)
  local firsts = {}

  for _, h in ipairs(hunks) do
    local count_a, start_b, count_b = h[2], h[3], h[4]
    local kind = (count_a == 0 and "add") or (count_b == 0 and "delete") or "change"
    -- vim.diff devuelve lineas 1-indexadas; los extmarks van 0-indexados.
    -- En un borrado count_b es 0 y start_b apunta a la linea anterior al hueco.
    local first = math.max(0, math.min(start_b - (count_b == 0 and 0 or 1), total - 1))
    local lastl = count_b == 0 and first or math.min(first + count_b - 1, total - 1)
    table.insert(firsts, first + 1)
    for l = first, lastl do
      pcall(vim.api.nvim_buf_set_extmark, buf, ns, l, 0, {
        line_hl_group = groups[kind],
        priority = 150,
      })
    end
  end

  table.sort(firsts)
  last[buf] = firsts

  pcall(vim.api.nvim_buf_set_extmark, buf, ns, firsts[1] - 1, 0, {
    virt_text = { { config.badge .. " (" .. #hunks .. ")", groups.badge } },
    virt_text_pos = "eol",
    priority = 151,
  })

  fading[buf] = true
  local step = 0
  local function tick()
    if gen[buf] ~= mine or not vim.api.nvim_buf_is_valid(buf) then
      fading[buf] = nil
      return on_done()
    end
    step = step + 1
    paint(1 - step / config.frames)
    if step < config.frames then
      vim.defer_fn(tick, config.interval)
    else
      vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
      fading[buf] = nil
      on_done()
    end
  end

  paint(1)
  vim.defer_fn(tick, config.interval)
end

-- ---------------------------------------------------------------- replay ---

-- Convierte los hunks de vim.diff en trabajos aplicables en orden sobre el
-- contenido viejo. delta arrastra el desplazamiento que provoca cada trabajo
-- sobre los numeros de linea de los siguientes.
local function build_jobs(hunks, new_lines)
  local jobs, delta = {}, 0
  for _, h in ipairs(hunks) do
    local sa, ca, sb, cb = h[1], h[2], h[3], h[4]
    -- Con count_a == 0 vim.diff da la linea DESPUES de la cual insertar.
    local row = (ca == 0) and (sa + delta) or (sa - 1 + delta)
    local lines = {}
    for i = sb, sb + cb - 1 do
      lines[#lines + 1] = new_lines[i] or ""
    end
    jobs[#jobs + 1] = { row = row, del = ca, lines = lines }
    delta = delta + (cb - ca)
  end
  return jobs
end

local function replay(buf, win, old_lines, new_lines, hunks, finish)
  local jobs = build_jobs(hunks, new_lines)

  local total_chars, total_lines = 0, 0
  for _, j in ipairs(jobs) do
    for _, l in ipairs(j.lines) do
      total_chars = total_chars + #l + 1
      total_lines = total_lines + 1
    end
  end
  if total_lines == 0 then
    return finish()
  end

  -- Presupuesto fijo: el replay dura lo mismo tanto si cambian 2 lineas como
  -- 200. Lo que varia es cuanto se escribe en cada frame.
  local frames = math.max(1, math.floor(config.budget_ms / config.step_ms))
  local by_line = total_chars > config.max_chars
  local chars_per_frame = math.max(1, math.ceil(total_chars / frames))
  local lines_per_frame = math.max(1, math.ceil(total_lines / frames))

  gen[buf] = (gen[buf] or 0) + 1
  local mine = gen[buf]
  replaying[buf] = true

  local was_modified = vim.bo[buf].modified
  local saved_ul = vim.bo[buf].undolevels
  vim.bo[buf].undolevels = -1 -- no ensuciar el historial de undo con el tecleo

  local aborted = false
  local abort_group = vim.api.nvim_create_augroup("fabri_editflash_replay", { clear = true })
  -- Si tocas el teclado y sales de normal mode, el replay se rinde al instante
  -- y te deja el contenido final. Nunca peleamos contra el usuario.
  vim.api.nvim_create_autocmd({ "ModeChanged", "BufLeave" }, {
    group = abort_group,
    buffer = buf,
    callback = function()
      aborted = true
    end,
  })

  local function finalize()
    pcall(vim.api.nvim_del_augroup_by_id, abort_group)
    if vim.api.nvim_buf_is_valid(buf) then
      pcall(vim.api.nvim_buf_set_lines, buf, 0, -1, false, new_lines)
      vim.api.nvim_buf_clear_namespace(buf, ns_caret, 0, -1)
      vim.bo[buf].undolevels = saved_ul
      vim.bo[buf].modified = was_modified
      snapshot(buf)
    end
    replaying[buf] = nil
    finish()
  end

  -- Arrancamos desde el contenido de ANTES del cambio
  pcall(vim.api.nvim_buf_set_lines, buf, 0, -1, false, old_lines)

  local ji, li, col, opened, deleted = 1, 1, 0, false, false

  local function tick()
    if aborted or gen[buf] ~= mine or not vim.api.nvim_buf_is_valid(buf) then
      return finalize()
    end

    local budget_c = by_line and math.huge or chars_per_frame
    local budget_l = by_line and lines_per_frame or math.huge
    local cur_row, cur_col = nil, 0

    while ji <= #jobs and budget_c > 0 and budget_l > 0 do
      local job = jobs[ji]

      if not deleted then
        -- Fuera lo viejo de un tiron; lo interesante es ver aparecer lo nuevo
        pcall(vim.api.nvim_buf_set_lines, buf, job.row, job.row + job.del, false, {})
        deleted = true
        if config.follow and win and vim.api.nvim_win_is_valid(win) then
          pcall(vim.api.nvim_win_set_cursor, win, { math.max(1, job.row), 0 })
          pcall(vim.api.nvim_win_call, win, function()
            vim.cmd("normal! zz")
          end)
        end
      end

      if li > #job.lines then
        ji, li, col, opened, deleted = ji + 1, 1, 0, false, false
      else
        local target = job.lines[li]
        local at = job.row + li - 1
        if not opened then
          pcall(vim.api.nvim_buf_set_lines, buf, at, at, false, { "" })
          opened = true
        end
        local take = math.min(budget_c, #target - col)
        col = col + take
        pcall(vim.api.nvim_buf_set_lines, buf, at, at + 1, false, { target:sub(1, col) })
        cur_row, cur_col = at, col
        budget_c = budget_c - take - 1
        if col >= #target then
          li, col, opened = li + 1, 0, false
          budget_l = budget_l - 1
        end
      end
    end

    -- Cursor de tecleo + la ventana siguiendolo
    vim.api.nvim_buf_clear_namespace(buf, ns_caret, 0, -1)
    if cur_row then
      pcall(vim.api.nvim_buf_set_extmark, buf, ns_caret, cur_row, 0, {
        virt_text = { { config.caret, groups.caret } },
        virt_text_pos = "eol",
        priority = 200,
      })
      if config.follow and win and vim.api.nvim_win_is_valid(win) then
        pcall(vim.api.nvim_win_set_cursor, win, { cur_row + 1, math.max(0, cur_col - 1) })
      end
    end

    if ji > #jobs then
      return finalize()
    end
    vim.defer_fn(tick, config.step_ms)
  end

  vim.defer_fn(tick, config.step_ms)
end

-- -------------------------------------------------------------- autocmds ---

local group = vim.api.nvim_create_augroup("fabri_editflash", { clear = true })

load_colors()
vim.api.nvim_create_autocmd("ColorScheme", {
  group = group,
  desc = "Recalcular colores al cambiar de tema",
  callback = load_colors,
})

vim.api.nvim_create_autocmd({ "BufReadPost", "BufWritePost" }, {
  group = group,
  desc = "Guardar copia del buffer (punto de comparacion)",
  callback = function(ev)
    if not replaying[ev.buf] then
      snapshot(ev.buf)
    end
  end,
})

local timers = {}
vim.api.nvim_create_autocmd({ "TextChanged", "TextChangedI" }, {
  group = group,
  desc = "Refrescar la copia cuando dejas de teclear, para no marcar tus edits",
  callback = function(ev)
    local buf = ev.buf
    if replaying[buf] then
      return
    end
    if timers[buf] then
      timers[buf]:stop()
    end
    timers[buf] = vim.defer_fn(function()
      timers[buf] = nil
      if not replaying[buf] then
        snapshot(buf)
      end
    end, config.debounce)
  end,
})

-- El nucleo: autoreload ya trajo el contenido nuevo, asi que comparamos con la
-- copia de antes y animamos la diferencia.
--
-- Vive en una funcion con nombre, y no solo dentro del autocmd, porque hay un
-- caso que NO dispara FileChangedShellPost: un archivo que el agente acaba de
-- CREAR. Ahi no hubo "cambio en disco", hubo nacimiento, y Neovim no avisa de
-- eso. agentserver.lua detecta ese caso concreto y llama a M.external a mano.
local function external(buf, on_done)
  on_done = on_done or function() end
  buf = buf or vim.api.nvim_get_current_buf()
  if not eligible(buf) or vim.bo[buf].modified or replaying[buf] then
    return on_done()
  end
  snapshot(buf)
  local old = prev[buf]
  if not old or not snapshots[buf] or old == snapshots[buf] then
    return on_done()
  end
  local ok, hunks = pcall(vim.diff, old, snapshots[buf], {
    result_type = "indices",
    algorithm = "histogram",
  })
  if not ok or type(hunks) ~= "table" or #hunks == 0 then
    return on_done()
  end

  local new_str = snapshots[buf]
  local win = vim.fn.bufwinid(buf)
  local touched = 0
  for _, h in ipairs(hunks) do
    touched = touched + h[2] + h[4]
  end

  local animable = config.replay
    and win ~= -1
    and vim.bo[buf].modifiable
    and touched <= config.max_hunk_lines

  if animable then
    replay(buf, win, to_lines(old), to_lines(new_str), hunks, function()
      flash(buf, hunks, on_done)
    end)
  else
    flash(buf, hunks, on_done)
  end
end

vim.api.nvim_create_autocmd("FileChangedShellPost", {
  group = group,
  desc = "Animar lo que cambio el proceso externo",
  callback = function(ev)
    external(ev.buf)
  end,
})

vim.api.nvim_create_autocmd("BufDelete", {
  group = group,
  desc = "Soltar la copia al cerrar el buffer",
  callback = function(ev)
    snapshots[ev.buf], prev[ev.buf] = nil, nil
    gen[ev.buf], last[ev.buf], timers[ev.buf] = nil, nil, nil
    replaying[ev.buf], fading[ev.buf] = nil, nil
  end,
})

-- -------------------------------------------------------------- comandos ---

-- Ver el efecto cuando quieras, sin esperar a que el agente escriba: inventa un
-- "antes" plausible sobre el buffer actual y lo reteclea. No toca el disco.
vim.api.nvim_create_user_command("EditflashDemo", function()
  local buf = vim.api.nvim_get_current_buf()
  local win = vim.api.nvim_get_current_win()
  if not eligible(buf) or not vim.bo[buf].modifiable then
    return vim.notify("Editflash: este buffer no sirve para la demo", vim.log.levels.WARN)
  end
  local new_lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
  if #new_lines < 12 then
    return vim.notify("Editflash: hace falta un archivo un poco mas largo", vim.log.levels.WARN)
  end
  local at = math.max(2, math.floor(#new_lines * 0.4))
  local old_lines = vim.deepcopy(new_lines)
  table.remove(old_lines, at)
  table.remove(old_lines, at)
  old_lines[math.max(1, at - 3)] = "(esta linea la reescribe el agente)"
  local function join(t)
    return table.concat(t, "\n") .. "\n"
  end
  local ok, hunks = pcall(vim.diff, join(old_lines), join(new_lines), {
    result_type = "indices",
    algorithm = "histogram",
  })
  if not ok or type(hunks) ~= "table" then
    return vim.notify("Editflash: no se pudo calcular la demo", vim.log.levels.WARN)
  end
  replay(buf, win, old_lines, new_lines, hunks, function()
    flash(buf, hunks)
  end)
end, { desc = "Editflash: demostrar el efecto de tecleo en el buffer actual" })

-- -------------------------------------------------------------- keymaps ----

local idx = 0
vim.keymap.set("n", "<leader>ag", function()
  local buf = vim.api.nvim_get_current_buf()
  local marks = last[buf]
  if not marks or #marks == 0 then
    vim.notify("Sin cambios externos registrados en este buffer", vim.log.levels.INFO)
    return
  end
  idx = idx % #marks + 1
  vim.api.nvim_win_set_cursor(0, { math.min(marks[idx], vim.api.nvim_buf_line_count(buf)), 0 })
  vim.cmd("normal! zz")
  vim.notify(("Cambio %d/%d (linea %d)"):format(idx, #marks, marks[idx]), vim.log.levels.INFO)
end, { noremap = true, silent = true, desc = "Ir al siguiente cambio del agente" })

vim.keymap.set("n", "<leader>af", function()
  config.follow = not config.follow
  vim.notify("Seguir el cursor del agente: " .. (config.follow and "ON" or "OFF"), vim.log.levels.INFO)
end, { noremap = true, silent = true, desc = "Seguir el cursor del agente (auto-scroll)" })

vim.keymap.set("n", "<leader>ap", function()
  config.replay = not config.replay
  vim.notify("Replay de tecleo: " .. (config.replay and "ON" or "OFF"), vim.log.levels.INFO)
end, { noremap = true, silent = true, desc = "Activar/desactivar el replay de tecleo" })

-- Puntos de entrada para agentserver.lua:
--   prime(buf)       guarda la foto del buffer como "antes" del cambio
--   seed(buf, texto) impone un "antes" cualquiera, sin mirar el buffer
--   external(buf)    compara contra ese "antes" y anima la diferencia
M.prime = snapshot
M.external = external

-- ¿Hay algun efecto en marcha ahora mismo? El hook de Claude Code pregunta esto
-- en bucle en vez de dormir una cantidad fija: asi el agente pasa al archivo
-- siguiente cuando el anterior HA terminado, no cuando ha pasado un rato.
function M.busy()
  for _ in pairs(replaying) do
    return true
  end
  for _ in pairs(fading) do
    return true
  end
  return false
end

-- seed existe por un caso que prime no puede cubrir: un archivo que el agente
-- acaba de CREAR. Ahi el buffer se abre ya con todo el contenido dentro, asi
-- que no hay ningun momento en el que podamos fotografiarlo vacio. El "antes"
-- correcto es un archivo vacio, y hay que afirmarlo, no observarlo.
function M.seed(buf, text)
  snapshots[buf] = text or "\n"
  prev[buf] = nil
end

M.config = config
M.state = { snapshots = snapshots, prev = prev, last = last }
return M
