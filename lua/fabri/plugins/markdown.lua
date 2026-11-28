return {
    {
        "MeanderingProgrammer/render-markdown.nvim",
        ft = { "markdown", "Avante" },
        cmd = { "RenderMarkdown" },
        dependencies = {
            "nvim-treesitter/nvim-treesitter",
            "nvim-tree/nvim-web-devicons",
        },
        opts = {
            file_types = { "markdown", "markdown.Avante" },
        },
        keys = {
            { "<leader>mv", function()
                local preview = require("render-markdown.core.preview")
                local buf = vim.api.nvim_get_current_buf()
                if preview.get(buf) then
                    vim.api.nvim_buf_delete(buf, {})
                else
                    require("render-markdown").preview()
                end
            end, ft = "markdown", desc = "Markdown: open or close rendered preview" },
            { "<leader>mT", "<cmd>RenderMarkdown toggle<cr>", ft = "markdown", desc = "Markdown: toggle inline rendering" },
        },
    },
}
