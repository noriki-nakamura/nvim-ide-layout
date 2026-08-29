local map = vim.keymap.set

-- ウィンドウ間移動(ノーマルモード)
map("n", "<C-h>", "<C-w>h", { desc = "左のウィンドウへ移動" })
map("n", "<C-j>", "<C-w>j", { desc = "下のウィンドウへ移動" })
map("n", "<C-k>", "<C-w>k", { desc = "上のウィンドウへ移動" })
map("n", "<C-l>", "<C-w>l", { desc = "右のウィンドウへ移動" })

-- ウィンドウ間移動(ターミナルモードから、insertモードは抜けずにフォーカスのみ移動)
map("t", "<C-h>", "<C-\\><C-n><C-w>h", { desc = "左のウィンドウへ移動" })
map("t", "<C-j>", "<C-\\><C-n><C-w>j", { desc = "下のウィンドウへ移動" })
map("t", "<C-k>", "<C-\\><C-n><C-w>k", { desc = "上のウィンドウへ移動" })
map("t", "<C-l>", "<C-\\><C-n><C-w>l", { desc = "右のウィンドウへ移動" })

-- ターミナルモード -> ノーマルモード(デフォルトの <C-\><C-n> に加えて <C-q> でも抜けられるようにする)
map("t", "<C-q>", "<C-\\><C-n>", { desc = "ノーマルモードへ戻る" })

-- ファイルタブ(バッファ)の切り替え。gt/gT は本来Vimのタブページ移動用だが、
-- このレイアウトではタブページを使わず bufferline のバッファタブが
-- VS Code のタブに相当するため、gt/gT をバッファ切替に割り当てる。
map("n", "gt", "<cmd>BufferLineCycleNext<CR>", { desc = "次のファイルタブへ" })
map("n", "gT", "<cmd>BufferLineCyclePrev<CR>", { desc = "前のファイルタブへ" })

-- コマンドラインで `lhs` と入力した瞬間に `rhs` へ差し替える(末尾の引数・!はそのまま残る)
local function smart_cmd_abbrev(lhs, rhs)
  vim.cmd(string.format(
    [[cnoreabbrev <expr> %s (getcmdtype() ==# ':' && getcmdline() ==# '%s') ? '%s' : '%s']],
    lhs, lhs, rhs, lhs
  ))
end

-- `:tabnew` を実際のタブページではなく、新しいファイルタブ(バッファ)の作成に割り当てる。
-- 引数なし(:tabnew)は空バッファ、引数あり(:tabnew file)はそのファイルを開く。
vim.api.nvim_create_user_command("Tabnew", function(opts)
  if opts.args ~= "" then
    vim.cmd.edit(opts.args)
  else
    vim.cmd.enew()
  end
end, { nargs = "?", complete = "file", desc = "新しいファイルタブを開く(:tabnewの代替)" })
smart_cmd_abbrev("tabnew", "Tabnew")

-- VS Code の Vim キーバインド(VSCodeVim)と同様に、:q / :bd は
-- 「エディタのタブ(バッファ)を閉じる」動作とし、ウィンドウ自体は閉じない。
-- これにより、最後のファイルタブを閉じても中央下部のターミナルが
-- エディタ領域を占有してしまうことがなくなる(空バッファに置き換わるだけになる)。
-- ※ nvim-tree やターミナルなどの特殊ウィンドウでは通常通りウィンドウを閉じる。
-- ※ Neovim 自体の終了は引き続き :qa / :quitall を使う。
local function is_special_buffer(buf)
  return vim.bo[buf].buftype ~= "" or vim.bo[buf].filetype == "NvimTree"
end

local function close_tab(force)
  local buf = vim.api.nvim_get_current_buf()

  if is_special_buffer(buf) then
    vim.cmd("close")
    return
  end

  local other_listed = vim.tbl_filter(function(b)
    return b ~= buf and vim.fn.buflisted(b) == 1
  end, vim.api.nvim_list_bufs())

  if #other_listed > 0 then
    vim.cmd("bnext")
  else
    vim.cmd("enew")
  end
  pcall(vim.api.nvim_buf_delete, buf, { force = force })
end

vim.api.nvim_create_user_command("Q", function(opts)
  close_tab(opts.bang)
end, { bang = true, desc = "アクティブなタブを閉じる(ウィンドウは維持, :qの代替)" })
smart_cmd_abbrev("q", "Q")
smart_cmd_abbrev("quit", "Q")

vim.api.nvim_create_user_command("Bd", function(opts)
  close_tab(opts.bang)
end, { bang = true, desc = "アクティブなタブを閉じる(ウィンドウは維持, :bdの代替)" })
smart_cmd_abbrev("bd", "Bd")
smart_cmd_abbrev("bdelete", "Bd")

-- `:wq` も `:q` と同様に「保存してからタブを閉じる(ウィンドウは維持)」動作にする。
-- 標準の :wq のままだと保存後にウィンドウ/Neovim自体を閉じてしまい、:q と挙動が食い違うため。
vim.api.nvim_create_user_command("Wq", function(opts)
  vim.cmd("write")
  close_tab(opts.bang)
end, { bang = true, desc = "保存してアクティブなタブを閉じる(ウィンドウは維持, :wqの代替)" })
smart_cmd_abbrev("wq", "Wq")

-- ファイルエクスプローラー(左側)
map("n", "<leader>e", "<cmd>NvimTreeFocus<CR>", { desc = "エクスプローラーへフォーカス" })
map("n", "<leader>E", "<cmd>NvimTreeToggle<CR>", { desc = "エクスプローラーの表示切替" })

-- 操作用ターミナル(中央下部・水平)
map({ "n", "t" }, "<leader>tt", function()
  require("config.layout").toggle_op()
end, { desc = "操作用ターミナルの表示切替" })

-- AIエージェント用ターミナル(右側・垂直)
map({ "n", "t" }, "<leader>ta", function()
  require("config.layout").toggle_ai()
end, { desc = "AIエージェント用ターミナルの表示切替" })
