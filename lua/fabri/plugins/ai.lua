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
            provider = "codex",
            acp_providers = {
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
                sidebar = {
                    close_from_input = { normal = "q", insert = "<C-d>" },
                },
            },
        },
    },
}
