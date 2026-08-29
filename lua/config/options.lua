vim.g.mapleader = " "
vim.g.maplocalleader = " "

local opt = vim.opt

opt.number = true
opt.mouse = "a"
opt.termguicolors = true
opt.signcolumn = "yes"
opt.splitright = true
opt.splitbelow = true
opt.clipboard = "unnamedplus"
opt.scrolloff = 8
opt.ignorecase = true
opt.smartcase = true
opt.expandtab = true
opt.shiftwidth = 2
opt.tabstop = 2
opt.wrap = false
opt.cursorline = true
opt.updatetime = 250
opt.timeoutlen = 400

-- 新しいウィンドウ分割時に既存ウィンドウのサイズを自動で均等化しない
-- (VS Code風レイアウトの比率 2:5:3 を維持するために必須)
opt.equalalways = false

-- ステータスラインを画面下部に1本だけ表示する(VS Code風)
opt.laststatus = 3
