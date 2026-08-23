return {
  "nvim-lualine/lualine.nvim",
  dependencies = { "nvim-tree/nvim-web-devicons" },
  event = "VeryLazy",
  opts = {
    options = {
      theme = "vscode",
      globalstatus = true, -- 分割ウィンドウ間で1本のステータスラインに統一
    },
  },
}
