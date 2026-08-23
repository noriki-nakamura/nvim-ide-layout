-- ============================================================
-- config/keymaps.lua : キーマップ
-- ============================================================
local map = vim.keymap.set

-- ---- ウィンドウ移動(Normalモード) ----
-- Ctrl+h/j/k/l でペイン間を移動(VS Codeの Ctrl+1/2/3 に近い感覚)
map("n", "<C-h>", "<C-w>h", { desc = "左のウィンドウへ" })
map("n", "<C-j>", "<C-w>j", { desc = "下のウィンドウへ" })
map("n", "<C-k>", "<C-w>k", { desc = "上のウィンドウへ" })
map("n", "<C-l>", "<C-w>l", { desc = "右のウィンドウへ" })

-- ---- ウィンドウ移動(Terminalモード) ----
-- ターミナル(インサート状態)のままでも Ctrl+hjkl でペイン移動できるようにする。
-- Esc はClaude CodeやCLIツール自体の操作に使うため、あえて奪わない。
map("t", "<C-h>", "<C-\\><C-n><C-w>h", { desc = "左のウィンドウへ(ターミナルから)" })
map("t", "<C-j>", "<C-\\><C-n><C-w>j", { desc = "下のウィンドウへ(ターミナルから)" })
map("t", "<C-k>", "<C-\\><C-n><C-w>k", { desc = "上のウィンドウへ(ターミナルから)" })
map("t", "<C-l>", "<C-\\><C-n><C-w>l", { desc = "右のウィンドウへ(ターミナルから)" })
-- ターミナルのノーマルモードに抜けるショートカット(既定は Ctrl+\ Ctrl+n だが長いので追加)
map("t", "<C-q>", "<C-\\><C-n>", { desc = "ターミナルのノーマルモードへ抜ける" })

-- ---- ウィンドウリサイズ(Normalモード) ----
-- Ctrl+Shift+h/j/k/l で Ctrl+w を都度押さずに連打でリサイズできるようにする。
-- (WSL環境では単体の Alt 修飾キーが届かないことがあるため Ctrl+Shift を採用)
map("n", "<C-S-h>", "<cmd>vertical resize -2<CR>", { desc = "ウィンドウの幅を縮める" })
map("n", "<C-S-l>", "<cmd>vertical resize +2<CR>", { desc = "ウィンドウの幅を広げる" })
map("n", "<C-S-j>", "<cmd>resize -2<CR>", { desc = "ウィンドウの高さを縮める" })
map("n", "<C-S-k>", "<cmd>resize +2<CR>", { desc = "ウィンドウの高さを広げる" })

-- ---- 矩形選択(Visual Block) ----
-- <C-v> はターミナル側で「クリップボードから貼り付け」に割り当てられていることが多く、
-- Neovim までキーが届かないため、奪われにくい <C-q> にも矩形選択を割り当てる。
map("n", "<C-q>", "<C-v>", { desc = "矩形選択(Visual Block)" })

-- ---- ファイルエクスプローラー(Neo-tree) ----
map("n", "<leader>e", "<cmd>Neotree toggle<CR>", { desc = "ファイルエクスプローラーの表示/非表示" })

-- ---- Git(codediff.nvim) ----
map("n", "<leader>g", "<cmd>CodeDiff<CR>", { desc = "Git 変更状況パネルの表示/フォーカス(codediff.nvim)" })

-- ---- IDEレイアウト ----
map("n", "<leader>ide", function()
  require("config.layout").setup_ide_layout()
end, { desc = "VS Code風レイアウトを再構築" })

-- ---- 右ペインで Claude Code / kiro CLI を起動 ----
map("n", "<leader>ac", function()
  require("config.layout").run_in_agent_pane("claude")
end, { desc = "右ペインで Claude Code を起動" })

map("n", "<leader>ak", function()
  require("config.layout").run_in_agent_pane("kiro")
end, { desc = "右ペインで kiro CLI を起動" })

-- ---- 右ペインのタブ(複数ターミナル)管理 ----
map("n", "<leader>an", function()
  require("config.layout").new_right_tab()
end, { desc = "右ペインに新しいタブを追加" })

map("n", "]a", function()
  require("config.layout").next_right_tab()
end, { desc = "右ペインの次のタブへ" })

map("n", "[a", function()
  require("config.layout").prev_right_tab()
end, { desc = "右ペインの前のタブへ" })

-- ---- 下部ターミナルのトグル(汎用ターミナル) ----
map("n", "<leader>tt", function()
  require("config.layout").toggle_bottom_terminal()
end, { desc = "下部ターミナルの表示/非表示" })

-- ---- 下部ペインのタブ(複数ターミナル)管理 ----
map("n", "<leader>bn", function()
  require("config.layout").new_bottom_tab()
end, { desc = "下部ペインに新しいタブを追加" })

map("n", "]b", function()
  require("config.layout").next_bottom_tab()
end, { desc = "下部ペインの次のタブへ" })

map("n", "[b", function()
  require("config.layout").prev_bottom_tab()
end, { desc = "下部ペインの前のタブへ" })

-- ---- バッファ(タブ)切り替え ----
map("n", "<S-l>", "<cmd>bnext<CR>", { desc = "次のバッファ" })
map("n", "<S-h>", "<cmd>bprevious<CR>", { desc = "前のバッファ" })

-- ---- 設定全体のリロード(Neovim再起動なしで反映) ----
-- lazy.nvim の change_detection はファイル変更を検知するだけで、
-- 読み込み済みプラグインへの opts 再適用まではしないため、
-- config.*/plugins.* のモジュールキャッシュを消してから init.lua を再実行する。
local function reload_config()
  for name, _ in pairs(package.loaded) do
    if name:match("^config") or name:match("^plugins") then
      package.loaded[name] = nil
    end
  end
  dofile(vim.env.MYVIMRC)
  vim.notify("設定を再読み込みしました", vim.log.levels.INFO)
end

vim.api.nvim_create_user_command("ReloadConfig", reload_config, { desc = "Neovim設定全体を再読み込み" })
map("n", "<leader>rc", reload_config, { desc = "設定全体をリロード" })
