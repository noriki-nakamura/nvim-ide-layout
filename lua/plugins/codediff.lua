return {
  "esmuellert/codediff.nvim",
  cmd = "CodeDiff",
  opts = {
    explorer = {
      position = "left",
      hidden = false,
      width = 30,
      auto_refresh = true,
    },
    keymaps = {
      view = {
        -- 既存の <leader>e (Neo-tree トグル) と被るため変更
        focus_explorer = "<leader>gf",
      },
    },
  },
}
