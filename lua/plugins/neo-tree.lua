return {
  "nvim-neo-tree/neo-tree.nvim",
  branch = "v3.x",
  dependencies = {
    "nvim-lua/plenary.nvim",
    "nvim-tree/nvim-web-devicons", -- アイコン表示に Nerd Font が必要
    "MunifTanjim/nui.nvim",
  },
  cmd = "Neotree",
  opts = {
    close_if_last_window = false, -- 最後の1ウィンドウになっても閉じない
    window = {
      position = "left",
      width = 30, -- 左ペインの幅(カラム数)。好みで調整可
    },
    filesystem = {
      follow_current_file = { enabled = true }, -- 編集中ファイルをツリー内で自動追尾
      use_libuv_file_watcher = true,             -- 外部でのファイル変更を自動検知
      filtered_items = {
        visible = false,
        hide_dotfiles = false,
        hide_gitignored = false,
      },
    },
  },
}
