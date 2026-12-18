-- Locally patched happyeric77/joplin.nvim. Token remains in Joplin settings.
return {
  {
    name = "joplin-nvim-patched",
    dir = vim.fn.stdpath("data") .. "/local-plugins/joplin-nvim-patched",
    dependencies = { "nvim-telescope/telescope.nvim", "nvim-lua/plenary.nvim" },
    config = function()
      local settings_path = vim.fn.expand("~/.config/joplin-desktop/settings.json")
      local ok, lines = pcall(vim.fn.readfile, settings_path)
      if not ok then return end
      local parsed, settings = pcall(vim.json.decode, table.concat(lines, "\n"))
      if not parsed or type(settings) ~= "table" or not settings["api.token"] then return end
      require("joplin").setup({
        host = "127.0.0.1",
        port = 41184,
        token = settings["api.token"],
        startup = { validate_on_load = false },
        -- The user's <leader>j keys already belong to Jupyter.
        keymaps = { search = "", search_notebook = "", toggle_tree = "" },
      })
    end,
  },
}
