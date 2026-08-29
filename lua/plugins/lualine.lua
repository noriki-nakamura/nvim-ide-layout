return {
  "nvim-lualine/lualine.nvim",
  lazy = false,
  dependencies = { "nvim-tree/nvim-web-devicons" },
  opts = {
    options = {
      theme = "vscode",
      globalstatus = true,
      component_separators = "",
      section_separators = "",
    },
    sections = {
      lualine_c = {
        {
          "filename",
          path = 0,
          fmt = function(name)
            if vim.bo.buftype ~= "terminal" then
              return name
            end
            local ok, layout = pcall(require, "config.layout")
            local label = ok and layout.terminal_label(vim.api.nvim_get_current_buf())
            return label or "Terminal"
          end,
        },
      },
    },
  },
}
