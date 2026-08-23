-- ============================================================
-- config/layout.lua
-- VS Code風の4ペインレイアウトを構築する
--
--   +--------+------------------------+----------+
--   |        |                        |          |
--   |        |   エディタ (約70%)     |          |
--   | Explor |                        | Claude   |
--   | -er    +------------------------+ Code /   |
--   |        |   ターミナル (約30%)   | kiro CLI |
--   |        |                        |          |
--   +--------+------------------------+----------+
-- ============================================================

local M = {}

-- 右ペイン(エージェント用ターミナル)の画面幅に対する割合
local RIGHT_WIDTH_RATIO = 0.28
-- 下部ターミナルの画面高さに対する割合
local BOTTOM_HEIGHT_RATIO = 0.30
-- 左ペイン下部(Git状況)の画面高さに対する割合
local LEFT_GIT_HEIGHT_RATIO = 0.25

M.right_win = nil
M.right_bufs = {} -- 右ペインのターミナルタブ一覧(バッファID の配列)
M.right_idx = 0 -- 現在表示中のタブの right_bufs 内インデックス
M.bottom_win = nil
M.bottom_bufs = {} -- 下部ペインのターミナルタブ一覧(バッファID の配列)
M.bottom_idx = 0 -- 現在表示中のタブの bottom_bufs 内インデックス

local function win_valid(win)
  return win ~= nil and vim.api.nvim_win_is_valid(win)
end

local function buf_valid(buf)
  return buf ~= nil and vim.api.nvim_buf_is_valid(buf)
end

--- ターミナルタブの winbar 表示用ハイライトを定義する(テーマ変更時にも再定義)
local function setup_winbar_highlights()
  vim.api.nvim_set_hl(0, "TermTabActive", { link = "TabLineSel", default = true })
  vim.api.nvim_set_hl(0, "TermTabInactive", { link = "TabLine", default = true })
end
setup_winbar_highlights()
vim.api.nvim_create_autocmd("ColorScheme", {
  group = vim.api.nvim_create_augroup("IdeLayoutWinbarHl", { clear = true }),
  callback = setup_winbar_highlights,
})

--- ターミナルバッファのタブ表示用ラベルを作る("1:zsh" "2:npm run dev" など)。
--- シェル側がOSCシーケンスでタイトルを送ってくる場合は b:term_title が
--- 実行中のコマンド名に動的に更新されるので、それを優先的に使う。
local function tab_label(buf, idx)
  local ok, title = pcall(function()
    return vim.b[buf].term_title
  end)
  local raw = (ok and title and title ~= "") and title or vim.api.nvim_buf_get_name(buf)
  -- シェルがまだOSCタイトルを送っていない間は "term://cwd//pid:cmd" のままなので、
  -- コマンド部分だけを取り出す。OSCで更新済みなら raw がそのまま人間が読める
  -- タイトル(例 "npm run dev")になっているのでそのまま使う。
  local cmd = raw:match("^term://.-//%d+:(.*)$")
  local label = cmd and (cmd:match("([^/]+)$") or cmd) or raw
  if label == "" then
    label = "terminal"
  end
  return idx .. ":" .. label
end

--- タブ一覧+現在位置から winbar 文字列を組み立てる(現在のタブだけ強調表示)
local function build_winbar(bufs, idx)
  if #bufs == 0 then
    return ""
  end
  local parts = {}
  for i, buf in ipairs(bufs) do
    local label = " " .. tab_label(buf, i) .. " "
    if i == idx then
      table.insert(parts, "%#TermTabActive#" .. label .. "%#TermTabInactive#")
    else
      table.insert(parts, label)
    end
  end
  return "%#TermTabInactive#" .. table.concat(parts, "│")
end

--- ターミナルウィンドウの行番号・sign列を消す(TermOpenが発火しない
--- バッファ再利用パスでも同じ見た目になるようにするため)。
--- 呼び出し時のカレントウィンドウに依存せず、指定したウィンドウへ確実に適用する。
--- 'winbar' はウィンドウにセットしても表示中バッファが切り替わると
--- (:terminal による新規バッファ生成やタブ切替の nvim_win_set_buf で)
--- リセットされてしまうため、バッファ設置後に毎回このタイミングで再設定する。
local function apply_pane_winbar(win)
  if win == M.right_win then
    vim.wo[win].winbar = "%{%v:lua.__nvim_term_layout.right_winbar()%}"
  elseif win == M.bottom_win then
    vim.wo[win].winbar = "%{%v:lua.__nvim_term_layout.bottom_winbar()%}"
  end
end

local function clear_terminal_win_opts(win)
  vim.api.nvim_win_call(win, function()
    vim.wo.number = false
    vim.wo.relativenumber = false
    vim.wo.signcolumn = "no"
  end)
  apply_pane_winbar(win)
end

--- Neo-tree・エージェント用ターミナル・下部ターミナル以外の
--- 「実際にファイルを編集するメインウィンドウ」を探す
local function find_main_editor_win()
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    local buf = vim.api.nvim_win_get_buf(win)
    if
      vim.bo[buf].filetype ~= "neo-tree"
      and win ~= M.right_win
      and win ~= M.bottom_win
      and vim.bo[buf].buftype ~= "terminal"
    then
      return win
    end
  end
  return vim.api.nvim_get_current_win()
end

--- 指定した Neo-tree ソース(filesystem / git_status など)の
--- ウィンドウが開いていればそのIDを返す
local function find_neo_tree_win(source_name)
  local ok, manager = pcall(require, "neo-tree.sources.manager")
  if not ok then
    return nil
  end
  local state = manager.get_state(source_name)
  if state and state.winid and win_valid(state.winid) then
    return state.winid
  end
  return nil
end

--- 左ペインのファイルツリーの下に Git 変更状況(git_status ソース)を分割表示する
local function ensure_left_git_pane()
  if find_neo_tree_win("git_status") then
    return
  end
  local fs_win = find_neo_tree_win("filesystem")
  if not fs_win then
    return
  end
  vim.api.nvim_set_current_win(fs_win)
  vim.cmd("belowright split")
  vim.cmd("resize " .. math.floor(vim.o.lines * LEFT_GIT_HEIGHT_RATIO))
  local git_win = vim.api.nvim_get_current_win()
  -- 他ウィンドウの開閉による 'equalalways' の高さ再分配の影響を受けないようにする
  vim.wo[git_win].winfixheight = true
  require("neo-tree.command").execute({ action = "show", source = "git_status", position = "current" })
end

--- 左ペイン(ファイルツリー + Git状況)をまとめて開く
function M.ensure_left_explorer()
  require("neo-tree.command").execute({ action = "show", source = "filesystem", position = "left" })
  ensure_left_git_pane()
end

--- 左ペイン(ファイルツリー + Git状況)をまとめて表示/非表示する
function M.toggle_explorer()
  local fs_win = find_neo_tree_win("filesystem")
  if fs_win then
    local git_win = find_neo_tree_win("git_status")
    if git_win then
      vim.api.nvim_win_close(git_win, false)
    end
    require("neo-tree.command").execute({ action = "close", source = "filesystem" })
  else
    M.ensure_left_explorer()
  end
end

--- right_bufs から無効になった(プロセス終了などで消えた)バッファを取り除く
local function prune_right_bufs()
  local kept = {}
  for _, buf in ipairs(M.right_bufs) do
    if buf_valid(buf) then
      table.insert(kept, buf)
    end
  end
  M.right_bufs = kept
  if M.right_idx > #M.right_bufs then
    M.right_idx = #M.right_bufs
  end
end

--- 右ペインのタブ一覧を winbar 文字列として返す('winbar' 式から毎描画時に呼ばれる)
function M.right_winbar()
  prune_right_bufs()
  return build_winbar(M.right_bufs, M.right_idx)
end

--- 右ペインのウィンドウだけを用意する(バッファは呼び出し側で決める)
local function ensure_right_win()
  if win_valid(M.right_win) then
    return
  end
  vim.cmd("botright vsplit") -- 画面全体の右端・全高に配置
  vim.cmd("vertical resize " .. math.floor(vim.o.columns * RIGHT_WIDTH_RATIO))
  M.right_win = vim.api.nvim_get_current_win()
  -- Neo-tree の表示/非表示など他ウィンドウの開閉時に 'equalalways' で幅を
  -- 再分配されて広がったり狭まったりしないよう、幅を固定する
  vim.wo[M.right_win].winfixwidth = true
end

--- 右ペイン(Claude Code / kiro CLI 用)を用意する。
--- 既にターミナルバッファが存在する場合はそれを再利用する(プロセスを維持したまま表示)
local function ensure_right_pane()
  prune_right_bufs()
  local win_already_open = win_valid(M.right_win)
  ensure_right_win()

  if #M.right_bufs == 0 then
    vim.api.nvim_set_current_win(M.right_win)
    vim.cmd("terminal")
    local buf = vim.api.nvim_get_current_buf()
    table.insert(M.right_bufs, buf)
    M.right_idx = 1
    vim.api.nvim_create_autocmd("TermClose", {
      buffer = buf,
      once = true,
      callback = function()
        vim.schedule(function()
          M.close_right_tab(buf)
        end)
      end,
    })
  elseif not win_already_open then
    vim.api.nvim_win_set_buf(M.right_win, M.right_bufs[M.right_idx])
  end

  vim.api.nvim_set_current_win(M.right_win)
  clear_terminal_win_opts(M.right_win)
end

--- 右ペインに新しいターミナルタブを追加して切り替える
function M.new_right_tab()
  ensure_right_pane()
  vim.api.nvim_set_current_win(M.right_win)
  vim.cmd("terminal")
  local buf = vim.api.nvim_get_current_buf()
  table.insert(M.right_bufs, buf)
  M.right_idx = #M.right_bufs
  vim.api.nvim_create_autocmd("TermClose", {
    buffer = buf,
    once = true,
    callback = function()
      vim.schedule(function()
        M.close_right_tab(buf)
      end)
    end,
  })
  clear_terminal_win_opts(M.right_win)
  vim.cmd("startinsert")
end

--- プロセス終了などで閉じたタブを一覧から取り除き、表示を隣のタブへ切り替える
function M.close_right_tab(buf)
  local was_current = M.right_bufs[M.right_idx] == buf
  prune_right_bufs()
  if not win_valid(M.right_win) then
    return
  end
  if #M.right_bufs == 0 then
    vim.api.nvim_win_close(M.right_win, false)
    M.right_win = nil
    return
  end
  if was_current then
    if M.right_idx < 1 then
      M.right_idx = 1
    end
    vim.api.nvim_win_set_buf(M.right_win, M.right_bufs[M.right_idx])
    clear_terminal_win_opts(M.right_win)
  end
end

--- 右ペインのタブを切り替える(delta: 1 で次、-1 で前)
local function cycle_right_tab(delta)
  prune_right_bufs()
  if not win_valid(M.right_win) or #M.right_bufs == 0 then
    return
  end
  M.right_idx = ((M.right_idx - 1 + delta) % #M.right_bufs) + 1
  vim.api.nvim_win_set_buf(M.right_win, M.right_bufs[M.right_idx])
  clear_terminal_win_opts(M.right_win)
  vim.api.nvim_set_current_win(M.right_win)
end

function M.next_right_tab()
  cycle_right_tab(1)
end

function M.prev_right_tab()
  cycle_right_tab(-1)
end

--- bottom_bufs から無効になった(プロセス終了などで消えた)バッファを取り除く
local function prune_bottom_bufs()
  local kept = {}
  for _, buf in ipairs(M.bottom_bufs) do
    if buf_valid(buf) then
      table.insert(kept, buf)
    end
  end
  M.bottom_bufs = kept
  if M.bottom_idx > #M.bottom_bufs then
    M.bottom_idx = #M.bottom_bufs
  end
end

--- 下部ペインのタブ一覧を winbar 文字列として返す('winbar' 式から毎描画時に呼ばれる)
function M.bottom_winbar()
  prune_bottom_bufs()
  return build_winbar(M.bottom_bufs, M.bottom_idx)
end

--- 下部ペインのウィンドウだけを用意する(バッファは呼び出し側で決める)
local function ensure_bottom_win(main_win)
  if win_valid(M.bottom_win) then
    return
  end
  vim.api.nvim_set_current_win(main_win)
  vim.cmd("belowright split") -- 中央カラムの中だけで上下分割
  vim.cmd("resize " .. math.floor(vim.o.lines * BOTTOM_HEIGHT_RATIO))
  M.bottom_win = vim.api.nvim_get_current_win()
  -- 他ウィンドウの開閉による 'equalalways' の高さ再分配の影響を受けないようにする
  vim.wo[M.bottom_win].winfixheight = true
end

--- 中央下部の汎用ターミナルを用意する。
--- 既にターミナルバッファが存在する場合はそれを再利用する(プロセスを維持したまま表示)
local function ensure_bottom_terminal(main_win)
  prune_bottom_bufs()
  local win_already_open = win_valid(M.bottom_win)
  ensure_bottom_win(main_win)

  if #M.bottom_bufs == 0 then
    vim.api.nvim_set_current_win(M.bottom_win)
    vim.cmd("terminal")
    local buf = vim.api.nvim_get_current_buf()
    table.insert(M.bottom_bufs, buf)
    M.bottom_idx = 1
    vim.api.nvim_create_autocmd("TermClose", {
      buffer = buf,
      once = true,
      callback = function()
        vim.schedule(function()
          M.close_bottom_tab(buf)
        end)
      end,
    })
  elseif not win_already_open then
    vim.api.nvim_win_set_buf(M.bottom_win, M.bottom_bufs[M.bottom_idx])
  end
  clear_terminal_win_opts(M.bottom_win)
end

--- 下部ペインに新しいターミナルタブを追加して切り替える
function M.new_bottom_tab()
  local main_win = find_main_editor_win()
  ensure_bottom_terminal(main_win)
  vim.api.nvim_set_current_win(M.bottom_win)
  vim.cmd("terminal")
  local buf = vim.api.nvim_get_current_buf()
  table.insert(M.bottom_bufs, buf)
  M.bottom_idx = #M.bottom_bufs
  vim.api.nvim_create_autocmd("TermClose", {
    buffer = buf,
    once = true,
    callback = function()
      vim.schedule(function()
        M.close_bottom_tab(buf)
      end)
    end,
  })
  clear_terminal_win_opts(M.bottom_win)
  vim.cmd("startinsert")
end

--- プロセス終了などで閉じたタブを一覧から取り除き、表示を隣のタブへ切り替える
function M.close_bottom_tab(buf)
  local was_current = M.bottom_bufs[M.bottom_idx] == buf
  prune_bottom_bufs()
  if not win_valid(M.bottom_win) then
    return
  end
  if #M.bottom_bufs == 0 then
    vim.api.nvim_win_close(M.bottom_win, false)
    M.bottom_win = nil
    return
  end
  if was_current then
    if M.bottom_idx < 1 then
      M.bottom_idx = 1
    end
    vim.api.nvim_win_set_buf(M.bottom_win, M.bottom_bufs[M.bottom_idx])
    clear_terminal_win_opts(M.bottom_win)
  end
end

--- 下部ペインのタブを切り替える(delta: 1 で次、-1 で前)
local function cycle_bottom_tab(delta)
  prune_bottom_bufs()
  if not win_valid(M.bottom_win) or #M.bottom_bufs == 0 then
    return
  end
  M.bottom_idx = ((M.bottom_idx - 1 + delta) % #M.bottom_bufs) + 1
  vim.api.nvim_win_set_buf(M.bottom_win, M.bottom_bufs[M.bottom_idx])
  clear_terminal_win_opts(M.bottom_win)
  vim.api.nvim_set_current_win(M.bottom_win)
end

function M.next_bottom_tab()
  cycle_bottom_tab(1)
end

function M.prev_bottom_tab()
  cycle_bottom_tab(-1)
end

--- VS Code風の4ペインレイアウトを構築する(既に存在するペインは再利用)
function M.setup_ide_layout()
  M.ensure_left_explorer()

  local main_win = find_main_editor_win()
  vim.api.nvim_set_current_win(main_win)

  ensure_right_pane()
  vim.api.nvim_set_current_win(main_win)

  ensure_bottom_terminal(main_win)

  vim.api.nvim_set_current_win(main_win)
end

--- 下部ターミナルの表示/非表示をトグルする(閉じてもプロセスは終了しない)
function M.toggle_bottom_terminal()
  if win_valid(M.bottom_win) then
    vim.api.nvim_win_close(M.bottom_win, false)
    M.bottom_win = nil
  else
    local main_win = find_main_editor_win()
    ensure_bottom_terminal(main_win)
    vim.api.nvim_set_current_win(main_win)
  end
end

--- 右ペインで任意のコマンド(claude / kiro など)を実行する(現在表示中のタブに送る)
function M.run_in_agent_pane(cmd)
  ensure_right_pane()
  vim.api.nvim_set_current_win(M.right_win)
  local buf = M.right_bufs[M.right_idx]
  local job_id = buf and vim.b[buf].terminal_job_id
  if job_id then
    vim.fn.chansend(job_id, cmd .. "\r")
  end
  vim.cmd("startinsert")
end

-- 引数なし、またはディレクトリを指定して nvim を起動した場合のみ自動でレイアウトを構築する。
-- (nvim path/to/single_file.txt のように1ファイルだけサッと開きたい時に
--  レイアウトが自動発動して邪魔にならないようにするための工夫)
vim.api.nvim_create_autocmd("VimEnter", {
  group = vim.api.nvim_create_augroup("IdeLayoutAutoStart", { clear = true }),
  callback = function()
    local args = vim.fn.argv()
    local should_auto_layout = (#args == 0) or (#args == 1 and vim.fn.isdirectory(args[1]) == 1)
    if should_auto_layout then
      M.setup_ide_layout()
    end
  end,
})

-- winbar の '%{%v:lua...%}' 式から呼べるように公開する
-- (v:lua は関数呼び出し後にさらにインデックス/呼び出しを連結できないため、
--  require() 経由ではなくグローバルテーブル経由で参照する)
_G.__nvim_term_layout = M

return M
