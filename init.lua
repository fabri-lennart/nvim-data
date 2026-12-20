-- Bootstrap order matters:
-- 1. core options first (vim settings before anything else)
-- 2. keymaps (leader key must be set before lazy loads plugins)
-- 3. autoreload + editflash + agentserver (necesitan el leader ya definido)
-- 4. lazy (plugin manager, loads everything else)

require("fabri.core.options")
require("fabri.core.keymaps")
require("fabri.core.autoreload")
require("fabri.core.editflash")
require("fabri.core.agentserver")
require("fabri.core.cloud")
require("fabri.core.lazy") 
