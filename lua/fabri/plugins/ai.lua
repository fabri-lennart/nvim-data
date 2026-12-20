-- Abre el sidebar de Avante con un provider fijo.
-- Avante restaura el provider guardado en el historial del proyecto, asi que
-- hay que forzarlo y arrancar chat nuevo o se queda pegado al anterior.
local function avante_chat(provider)
    return function()
        require("avante.api").switch_provider(provider)
        vim.cmd("AvanteChatNew")
    end
end

return {
  -- =====================
  -- AI AUTOCOMPLETE (Supermaven — gratis, rápido)
  -- =====================
  {
    "supermaven-inc/supermaven-nvim",
    event = "InsertEnter",
    cmd = {
      "SupermavenUseFree",
      "SupermavenUsePro",
      "SupermavenStatus",
      "SupermavenRestart",
      "SupermavenLogout",
    },
    config = function()
      require("supermaven-nvim").setup({
        keymaps = {
          accept_suggestion = "<C-g>",
          clear_suggestion = "<C-]>",
          accept_word = "<C-l>",
        },
      })
    end,
  },

    {
        "yetone/avante.nvim",
        version = false,
        build = vim.fn.has("win32") ~= 0
            and "powershell -ExecutionPolicy Bypass -File Build.ps1 -BuildFromSource false"
            or "make",
        event = "VeryLazy",
        dependencies = {
            "MunifTanjim/nui.nvim",
            { "ColinKennedy/mega.cmdparse", dependencies = { "ColinKennedy/mega.logging" } },
            "nvim-telescope/telescope.nvim",
            "nvim-tree/nvim-web-devicons",
            "MeanderingProgrammer/render-markdown.nvim",
        },
        opts = {
            provider = "claude-code",
            acp_providers = {
                ["claude-code"] = {
                    command = vim.fn.exepath("node"),
                    args = {
                        vim.fs.joinpath(
                            vim.fn.getenv("APPDATA"),
                            "npm", "node_modules", "@agentclientprotocol", "claude-agent-acp", "dist", "index.js"
                        ),
                    },
                },
                codex = {
                    command = vim.fn.exepath("node"),
                    args = {
                        vim.fs.joinpath(
                            vim.fn.getenv("APPDATA"),
                            "npm", "node_modules", "@agentclientprotocol", "codex-acp", "dist", "index.js"
                        ),
                    },
                },
            },
            behaviour = { auto_suggestions = false },
            mappings = {
                -- Avante se pisaba nuestros atajos: por eso <leader>aa abria la
                -- terminal y no el sidebar. Movemos sus defaults que chocan.
                ask = "<leader>aq",                      -- libera <leader>aa (Claude sidebar)
                toggle = { default = "<leader>av" },     -- libera <leader>at (Claude terminal)
                files = { add_current = "<leader>ak" },  -- libera <leader>ac (alias Claude)
                select_model = "<leader>al",             -- libera <leader>a? (provider activo)
                sidebar = {
                    close_from_input = { normal = "q", insert = "<C-d>" },
                },
            },
        },
        keys = {
            -- Claude Code en panel lateral, igual que Codex.
            { "<leader>aa", avante_chat("claude-code"), desc = "Avante: Claude Code (sidebar)" },
            { "<leader>ac", avante_chat("claude-code"), desc = "Avante: Claude Code (sidebar)" },
            { "<leader>ax", avante_chat("codex"), desc = "Avante: Codex (sidebar)" },
            {
                "<leader>a?",
                function() vim.notify("Avante provider: " .. require("avante.config").provider) end,
                desc = "Avante: que provider esta activo",
            },
        },
    },
}
