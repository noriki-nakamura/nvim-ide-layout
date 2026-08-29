-- VS Code 風レイアウト(左:中央:右 = 2:5:3)を自動構築する
--   左側(全面)      : ファイルエクスプローラー (nvim-tree)
--   中央上部(2/3)    : テキストエディタ
--   中央下部(1/3)    : 操作用ターミナル (toggleterm, horizontal)
--   右側(全面)       : AIエージェント用ターミナル (toggleterm, vertical)
--
-- 各ターミナル領域("ペイン")は、内部に複数のターミナルインスタンス("タブ")を
-- 保持でき、ウィンドウはそのままにバッファだけを差し替えて切り替える
-- (VS Code のターミナルパネルでのタブ切り替えと同じ発想)。
--
-- 注意: toggleterm.nvim の `:ToggleTerm` / `term:open()` は「既に他の方向の
-- ターミナルウィンドウが開いている場合、そのウィンドウを起点に分割する」という
-- 仕様があり、horizontal と vertical を同時に独立配置する用途とは相性が悪い。
-- そのため分割そのものは通常の Vim コマンドで自前管理し、toggleterm には
-- ターミナルバッファ(ジョブ)の生成・保持のみを任せる。

local M = {}

local RATIO = { left = 0.2, right = 0.3, bottom = 1 / 3 }

local function cols(pct)
  return math.floor(vim.o.columns * pct)
end

local function lns(pct)
  return math.floor(vim.o.lines * pct)
end

M.wins = {}

-- pane: { direction, win, terms = {Terminal, ...}, idx }
M.panes = {
  op = { direction = "horizontal", win = nil, terms = {}, idx = 0 },
  ai = { direction = "vertical", win = nil, terms = {}, idx = 0 },
}

local PANE_SPLIT_CMD = {
  ai = "botright vsplit",
  op = "rightbelow split",
}

local PANE_LABEL = {
  ai = "Agent",
  op = "Operation",
}

-- 指定バッファがどのペインの何番目のターミナルタブかを表す表示名を返す
-- (管理外のバッファなら nil)
function M.terminal_label(bufnr)
  for key, pane in pairs(M.panes) do
    for i, term in ipairs(pane.terms) do
      if term.bufnr == bufnr then
        return string.format("%s #%d", PANE_LABEL[key], i)
      end
    end
  end
  return nil
end

local PANE_RESIZE_FN = {
  ai = function(win)
    vim.api.nvim_win_set_width(win, cols(RATIO.right))
  end,
  op = function(win)
    vim.api.nvim_win_set_height(win, lns(RATIO.bottom))
  end,
}

local function pane_is_open(pane)
  return pane.win ~= nil and vim.api.nvim_win_is_valid(pane.win)
end

local function is_term_alive(term)
  return term.bufnr ~= nil and vim.api.nvim_buf_is_valid(term.bufnr)
end

-- バッファが何らかの理由(手動 :bwipeout 等)で消えてしまったターミナルタブを
-- 管理リストから取り除く。show_terminal が無効なバッファ id を
-- nvim_win_set_buf に渡してエラーになるのを防ぐための防御的処理。
local function prune_dead_terminals(pane)
  local alive = {}
  for _, term in ipairs(pane.terms) do
    if is_term_alive(term) then
      table.insert(alive, term)
    end
  end
  pane.terms = alive
  if pane.idx > #pane.terms then
    pane.idx = #pane.terms
  end
end

-- 中央のエディタウィンドウへフォーカスを移す(見つからなければ何もしない)
local function focus_editor()
  if M.wins.editor and vim.api.nvim_win_is_valid(M.wins.editor) then
    vim.api.nvim_set_current_win(M.wins.editor)
    return true
  end
  return false
end

local function resize()
  if M.wins.tree and vim.api.nvim_win_is_valid(M.wins.tree) then
    vim.api.nvim_win_set_width(M.wins.tree, cols(RATIO.left))
  end
  if pane_is_open(M.panes.ai) then
    PANE_RESIZE_FN.ai(M.panes.ai.win)
  end
  if pane_is_open(M.panes.op) then
    PANE_RESIZE_FN.op(M.panes.op.win)
  end
end

-- ペインのウィンドウを新規に開く(中身のターミナルはまだ割り当てない)
local function open_pane_window(pane_key)
  local pane = M.panes[pane_key]
  if pane_key == "op" then
    focus_editor()
  end
  vim.cmd(PANE_SPLIT_CMD[pane_key])
  pane.win = vim.api.nvim_get_current_win()
  vim.api.nvim_set_option_value(
    pane.direction == "vertical" and "winfixwidth" or "winfixheight",
    true,
    { win = pane.win }
  )
  -- ターミナルウィンドウでは行番号・符号列を表示しない
  vim.api.nvim_set_option_value("number", false, { win = pane.win })
  vim.api.nvim_set_option_value("relativenumber", false, { win = pane.win })
  vim.api.nvim_set_option_value("signcolumn", "no", { win = pane.win })
  PANE_RESIZE_FN[pane_key](pane.win)
end

-- ペイン内のターミナルタブ一覧を winbar に表示する(現在のタブを強調表示)
local function render_tabline(pane)
  if not pane_is_open(pane) then
    return
  end
  local parts = {}
  for i in ipairs(pane.terms) do
    local label = string.format(" %d ", i)
    if i == pane.idx then
      label = "%#ToggleTermTabActive#" .. label .. "%#ToggleTermTabInactive#"
    end
    table.insert(parts, label)
  end
  vim.api.nvim_set_option_value("winbar", table.concat(parts), { win = pane.win })
end

-- ペインのウィンドウに、指定インデックスのターミナル(タブ)を表示する
local function show_terminal(pane, idx)
  prune_dead_terminals(pane)
  local n = #pane.terms
  if n == 0 then
    return
  end
  idx = ((idx - 1) % n) + 1
  pane.idx = idx
  local term = pane.terms[idx]
  term.window = pane.win
  vim.api.nvim_win_set_buf(pane.win, term.bufnr)
  vim.api.nvim_set_current_win(pane.win)
  -- シェル終了後のターミナルバッファは modifiable が off になっており、
  -- startinsert すると E21 になるため、書き込み可能な場合のみ挿入モードに入る
  if vim.bo[term.bufnr].modifiable then
    vim.cmd("startinsert")
  end
  render_tabline(pane)
end

-- ターミナルタブ(バッファ)ごとのキーマップ。gt/gT はエディタのファイルタブ切替と
-- 同じキーだが、ターミナルバッファ内ではバッファローカルに上書きし、
-- 「このペイン内のターミナルタブ」を切り替える動作にする。
local function setup_term_buffer_keymaps(term, pane_key)
  local opts = { buffer = term.bufnr, silent = true }
  vim.keymap.set({ "n", "t" }, "gt", function()
    M.next_terminal(pane_key)
  end, vim.tbl_extend("force", opts, { desc = "次のターミナルタブへ" }))
  vim.keymap.set({ "n", "t" }, "gT", function()
    M.prev_terminal(pane_key)
  end, vim.tbl_extend("force", opts, { desc = "前のターミナルタブへ" }))
  vim.keymap.set({ "n", "t" }, "<leader>tn", function()
    M.new_terminal(pane_key)
  end, vim.tbl_extend("force", opts, { desc = "新しいターミナルタブを開く" }))
  vim.keymap.set({ "n", "t" }, "<leader>tx", function()
    M.close_terminal_tab(pane_key)
  end, vim.tbl_extend("force", opts, { desc = "現在のターミナルタブを閉じる" }))
end

-- 指定ペインに新しいターミナルタブを作成して表示する(ペインが閉じていれば先に開く)
function M.new_terminal(pane_key)
  local pane = M.panes[pane_key]
  if not pane_is_open(pane) then
    open_pane_window(pane_key)
  end
  local Terminal = require("toggleterm.terminal").Terminal
  local term = Terminal:new({ direction = pane.direction, close_on_exit = false })
  term:spawn()
  table.insert(pane.terms, term)
  setup_term_buffer_keymaps(term, pane_key)
  show_terminal(pane, #pane.terms)
end

function M.next_terminal(pane_key)
  local pane = M.panes[pane_key]
  if #pane.terms <= 1 then
    return
  end
  show_terminal(pane, pane.idx + 1)
end

function M.prev_terminal(pane_key)
  local pane = M.panes[pane_key]
  if #pane.terms <= 1 then
    return
  end
  show_terminal(pane, pane.idx - 1)
end

-- 現在表示中のターミナルタブを閉じる。ペイン内最後の1枚ならペインごと閉じる。
function M.close_terminal_tab(pane_key)
  local pane = M.panes[pane_key]
  local closing = pane.terms[pane.idx]
  if not closing then
    return
  end
  table.remove(pane.terms, pane.idx)

  if #pane.terms == 0 then
    pcall(function()
      closing:shutdown()
    end)
    pane.win = nil
  else
    -- 先に別タブへ切り替えてから閉じる(表示中のまま shutdown するとウィンドウごと
    -- 閉じてしまうため)
    local next_idx = ((pane.idx - 1) % #pane.terms) + 1
    show_terminal(pane, next_idx)
    pcall(function()
      closing:shutdown()
    end)
  end
end

-- ペインの表示/非表示を切り替える。初めて開く場合はターミナルを1つ生成する。
function M.toggle_pane(pane_key)
  local pane = M.panes[pane_key]
  if pane_is_open(pane) then
    vim.api.nvim_win_close(pane.win, true)
    pane.win = nil
    return
  end
  prune_dead_terminals(pane)
  if #pane.terms == 0 then
    M.new_terminal(pane_key)
  else
    open_pane_window(pane_key)
    show_terminal(pane, pane.idx > 0 and pane.idx or 1)
  end
end

function M.toggle_ai()
  M.toggle_pane("ai")
end

function M.toggle_op()
  M.toggle_pane("op")
end

function M.build()
  -- 1. 左側: ファイルエクスプローラー
  vim.cmd("NvimTreeOpen")
  M.wins.tree = vim.api.nvim_get_current_win()
  vim.cmd("wincmd l")
  M.wins.editor = vim.api.nvim_get_current_win()

  -- 2. 右側: AIエージェント用ターミナル
  M.new_terminal("ai")

  -- 3. 中央下部: 操作用ターミナル
  M.new_terminal("op")

  -- 4. フォーカスをエディタ領域に戻す
  -- (ターミナル生成時の startinsert に加え、toggleterm 内部がモード復元のため
  --  vim.schedule で非同期に startinsert をやり直すことがあるので、
  --  それより後に実行されるよう自分たちも vim.schedule でノーマルモードへ戻す)
  focus_editor()
  vim.cmd("stopinsert")
  vim.schedule(function()
    focus_editor()
    vim.cmd("stopinsert")
  end)

  resize()
end

local function setup_highlights()
  vim.api.nvim_set_hl(0, "ToggleTermTabActive", { link = "TabLineSel" })
  vim.api.nvim_set_hl(0, "ToggleTermTabInactive", { link = "TabLine" })
end

function M.setup()
  local group = vim.api.nvim_create_augroup("VSCodeLayout", { clear = true })

  setup_highlights()
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = group,
    callback = setup_highlights,
  })

  vim.api.nvim_create_autocmd("VimEnter", {
    group = group,
    once = true,
    callback = function()
      vim.schedule(M.build)
    end,
  })

  vim.api.nvim_create_autocmd("VimResized", {
    group = group,
    callback = resize,
  })
end

return M
