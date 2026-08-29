return {
  "iamcco/markdown-preview.nvim",
  cmd = { "MarkdownPreview", "MarkdownPreviewStop", "MarkdownPreviewToggle" },
  ft = { "markdown" },
  build = function()
    vim.fn["mkdp#util#install"]()
  end,
  init = function()
    -- g:mkdp_browser は WSL 側のパス表記(/mnt/c/...)を渡すと cmd.exe が
    -- それをスイッチ列と誤認して失敗するため、意図的に設定しない。
    -- プラグイン同梱の opener は WSL を自動検出し、`cmd.exe /c start "" <url>`
    -- を直接叩いて Windows既定のブラウザを開く。サーバは 127.0.0.1 に bind
    -- されるが、WSL2 は localhost を自動フォワードするので Windows 側から
    -- そのまま http://localhost:<port> にアクセスできる。
    vim.g.mkdp_auto_close = 1
  end,
}
