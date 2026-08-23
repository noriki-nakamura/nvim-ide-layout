-- ============================================================
-- config/options.lua : 基本オプション
-- ============================================================
local opt = vim.opt

opt.number = true              -- 行番号
opt.relativenumber = false     -- 相対行番号(無効化: 常に絶対行番号を表示)
opt.cursorline = true          -- カーソル行をハイライト
opt.termguicolors = true       -- 24bitカラー(テーマを正しく表示するのに必須)
opt.signcolumn = "yes"         -- 左端の記号列を常に表示(gitsignsなどのガタつき防止)

opt.tabstop = 2
opt.shiftwidth = 2
opt.expandtab = true
opt.smartindent = true

opt.ignorecase = true
opt.smartcase = true

opt.splitright = true          -- 垂直分割は右側に開く
opt.splitbelow = true          -- 水平分割は下側に開く

opt.mouse = "a"                -- マウス操作を有効化(VS Code慣れしている人向け)
opt.clipboard = "unnamedplus"  -- OSクリップボードと連携(WSLの場合は win32yank 等が必要)

opt.scrolloff = 8
opt.updatetime = 200

-- ターミナルウィンドウでは行番号を消してスッキリさせる
vim.api.nvim_create_autocmd("TermOpen", {
  callback = function()
    vim.wo.number = false
    vim.wo.relativenumber = false
    vim.wo.signcolumn = "no"
    vim.cmd("startinsert")  -- ターミナルを開いたら自動でインサート(ターミナル)モードへ
  end,
})
