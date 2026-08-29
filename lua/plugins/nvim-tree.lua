return {
  "nvim-tree/nvim-tree.lua",
  version = "*",
  lazy = false,
  dependencies = { "nvim-tree/nvim-web-devicons" },
  init = function()
    vim.g.loaded_netrw = 1
    vim.g.loaded_netrwPlugin = 1
  end,
  opts = {
    view = {
      width = "20%",
      side = "left",
    },
    renderer = {
      group_empty = true,
      icons = {
        show = {
          git = true,
          file = true,
          folder = true,
          folder_arrow = true,
        },
      },
    },
    filters = {
      dotfiles = false,
    },
    actions = {
      open_file = {
        window_picker = { enable = false },
      },
    },
    git = { enable = true },
  },
}
