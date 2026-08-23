return {
  "akinsho/toggleterm.nvim",
  version = "*",
  event = "VeryLazy",
  opts = {
    open_mapping = [[<C-\>]], -- Ctrl+\ でどこからでもサッと呼び出せる浮動ターミナル
    direction = "float",
    shade_terminals = true,
    float_opts = { border = "curved" },
  },
}
