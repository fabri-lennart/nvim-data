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
            { "<leader>mv", "<cmd>RenderMarkdown preview<cr>", ft = "markdown", desc = "Markdown: vista renderizada al lado" },
            { "<leader>mT", "<cmd>RenderMarkdown toggle<cr>", ft = "markdown", desc = "Markdown: alternar renderizado" },
        },
    },
}
