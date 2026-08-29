return {
  "akinsho/bufferline.nvim",
  version = "*",
  lazy = false,
  dependencies = { "nvim-tree/nvim-web-devicons" },
  opts = {
    options = {
      mode = "buffers",
      separator_style = "thin",
      show_buffer_close_icons = true,
      show_close_icon = false,
      offsets = {
        {
          filetype = "NvimTree",
          text = "エクスプローラー",
          highlight = "Directory",
          text_align = "left",
        },
      },
    },
  },
}
