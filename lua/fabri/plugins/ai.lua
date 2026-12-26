-- Opens the Avante sidebar with a fixed agent.
-- Avante restores the provider saved in the project history, so we force it
-- and start a fresh chat, otherwise it sticks to whatever ran last.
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
            behaviour = {
                auto_suggestions = false,
                -- Avante's default <leader>a* keys (ask, refresh, focus,
                -- toggle suggestion, add file...) silently overwrote ours:
                -- <leader>ar, <leader>af, <leader>as and <leader>ac all ended
                -- up doing an Avante thing instead of what the menu said. We
                -- turn them all off and bind only what we use, in `keys` below.
                auto_set_keymaps = false,
            },
            mappings = {
                sidebar = {
                    close_from_input = { normal = "q", insert = "<C-d>" },
                },
            },
        },
        keys = {
            -- One key per agent, so switching between Claude Code and Codex
            -- is a single keystroke. Lowercase = chat sidebar, uppercase =
            -- the raw CLI in a floating terminal (see terminal.lua).
            { "<leader>ac", avante_chat("claude-code"), desc = "Claude: chat sidebar" },
            { "<leader>ax", avante_chat("codex"), desc = "ChatGPT (Codex): chat sidebar" },
            { "<leader>av", function() require("avante").toggle() end, desc = "Show or hide chat sidebar" },
            {
                "<leader>am",
                function() require("avante.api").select_acp_model() end,
                desc = "Choose model for current agent",
            },
            {
                "<leader>a?",
                function() vim.notify("Active agent: " .. require("avante.config").provider) end,
                desc = "Show active agent",
            },
        },
    },
}
