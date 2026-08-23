return {
  "akinsho/bufferline.nvim",
  version = "*",
  dependencies = { "nvim-tree/nvim-web-devicons" },
  event = "VeryLazy",
  opts = {
    options = {
      diagnostics = "nvim_lsp",
      -- ターミナルバッファ(toggleterm / 組み込み :terminal)をタブラインから隠す
      custom_filter = function(buf_number)
        return vim.bo[buf_number].filetype ~= "toggleterm" and vim.bo[buf_number].buftype ~= "terminal"
      end,
      -- Neo-tree の幅ぶんタブラインをオフセットして見た目を揃える
      offsets = {
        {
          filetype = "neo-tree",
          text = "File Explorer",
          highlight = "Directory",
          text_align = "left",
        },
      },
    },
  },
}
