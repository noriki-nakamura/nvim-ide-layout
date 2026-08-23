-- ============================================================
-- init.lua : エントリポイント
-- VS Code ライクな Neovim IDE レイアウトのメイン設定ファイル
-- ============================================================

-- <Space> をリーダーキーに設定(plugin指定より前に書く必要がある)
vim.g.mapleader = " "
vim.g.maplocalleader = " "

-- ---- 1. lazy.nvim のブートストラップ ----
local uv = vim.uv or vim.loop -- Neovim 0.10+ では vim.loop は非推奨のため vim.uv を優先
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not uv.fs_stat(lazypath) then
  local out = vim.fn.system({
    "git",
    "clone",
    "--filter=blob:none",
    "https://github.com/folke/lazy.nvim.git",
    "--branch=stable",
    lazypath,
  })
  if vim.v.shell_error ~= 0 then
    vim.api.nvim_echo({
      { "lazy.nvim のクローンに失敗しました:\n", "ErrorMsg" },
      { out, "WarningMsg" },
    }, true, {})
    vim.fn.getchar()
    os.exit(1)
  end
end
vim.opt.rtp:prepend(lazypath)

-- ---- 2. 基本オプション & キーマップ ----
require("config.options")
require("config.keymaps")

-- ---- 3. プラグイン読み込み(lua/plugins/*.lua を自動 import) ----
require("lazy").setup("plugins", {
  install = { colorscheme = { "vscode" } },
  change_detection = { notify = false },
})

-- ---- 4. IDE レイアウト機能を読み込み ----
require("config.layout")
