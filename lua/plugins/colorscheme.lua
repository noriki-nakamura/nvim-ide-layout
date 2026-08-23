return {
  "Mofiqul/vscode.nvim",
  priority = 1000, -- 他プラグインより先に読み込む
  config = function()
    require("vscode").setup({
      transparent = false,
      italic_comments = true,
      style = "dark", -- VS Code の Dark+ 相当。"light" にすると Light+ 相当になる
    })
    vim.cmd.colorscheme("vscode")
  end,
}
