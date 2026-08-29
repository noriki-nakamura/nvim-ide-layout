# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

`nvim-vscode-layout` — a personal Neovim configuration (managed via `lazy.nvim`) whose entire
purpose is to recreate a VS Code-style three-column layout (explorer / editor / terminals) on
startup, using `nvim-tree`, `bufferline.nvim`, `toggleterm.nvim`, and `lualine.nvim`. It is not a
plugin or library — it's the user's `~/.config/nvim`.

Documentation is in Japanese: `README.md` (overview, plugin list) and `USAGE.md` (full keymap
reference). Read those for user-facing behavior; this file focuses on the implementation.

## Commands

There is no build/lint/test tooling — this is a Neovim config, not a package. Ways to validate changes:

- Launch Neovim to apply changes and check for startup errors: `nvim`
- Check for Lua syntax errors without a full launch: `nvim --headless -c "lua require('config.layout')" -c "qa"` (adjust the required module to whatever you changed)
- Reload config inside a running instance instead of restarting: `:source $MYVIMRC` (note: `config.lazy.lua`'s bootstrap and `config.layout.setup()`'s `VimEnter` autocmd won't rerun on a resource, so layout changes generally need a real restart via `:qa` + `nvim`)
- Plugin versions are pinned in `lazy-lock.json`; run `:Lazy sync` inside Neovim after editing plugin specs in `lua/plugins/` to install/update them (this rewrites the lock file — check whether that diff should be committed)

## Architecture

### Load order (`init.lua`)

```
config.options  -> vim.opt settings (must set opt.equalalways = false; see below)
config.keymaps  -> global keymaps + user commands
config.lazy     -> bootstraps lazy.nvim, loads lua/plugins/*.lua as plugin specs
config.layout   -> registers the VimEnter autocmd that builds the 3-column layout
```

Each plugin gets its own spec file in `lua/plugins/`; `lazy.nvim` auto-discovers everything in
that directory (`require("lazy").setup("plugins", ...)`), so a new plugin just needs a new file
there — no registration elsewhere.

### The layout system (`lua/config/layout.lua`)

This is the core of the repo — everything else is fairly standard plugin config. Key concepts:

- **Ratio-based layout**: left:center:right = 2:5:3, enforced via `RATIO` and re-applied on
  every `VimResized` event (`resize()`). This requires `opt.equalalways = false` in
  `options.lua` — without it Neovim auto-rebalances splits and the ratio breaks.
- **Panes vs. terminals**: a "pane" (`M.panes.ai`, `M.panes.op`) is a *window* (right-side
  vertical / bottom-center horizontal). Each pane can hold multiple `toggleterm` `Terminal`
  instances ("tabs" in the VS Code sense) — only one is shown at a time via
  `nvim_win_set_buf`, so switching tabs never touches the window/split structure, only the
  buffer displayed in it. This mirrors VS Code's terminal panel tab behavior.
- **Why splits are managed manually**: `toggleterm.nvim`'s own `:ToggleTerm`/`term:open()` will
  split relative to an already-open terminal window if one exists in another direction, which
  conflicts with having independent horizontal (op) and vertical (ai) panes simultaneously. So
  this code drives plain Vim split commands (`PANE_SPLIT_CMD`) itself and uses toggleterm only
  to create/hold the terminal buffer/job (`Terminal:new():spawn()`).
- **Dead-terminal defense**: `prune_dead_terminals` guards against a terminal buffer being wiped
  out from under the pane state (e.g. manual `:bwipeout`), which would otherwise make
  `nvim_win_set_buf` error on a stale bufnr.
- Public API used elsewhere (keymaps, lualine): `M.toggle_ai()`, `M.toggle_op()`,
  `M.next_terminal()`, `M.prev_terminal()`, `M.new_terminal()`, `M.close_terminal_tab()`,
  `M.terminal_label(bufnr)` (used by `lualine.lua` to render pane/tab names like `"Agent #1"`
  instead of a raw buffer name for terminal buffers).

### `:q`/`:bd`/`:wq` override (`lua/config/keymaps.lua`)

Vim tab pages (`:tabnew`) are intentionally not used — `bufferline.nvim` buffer tabs stand in for
VS Code's file tabs instead. To make `:q`/`:bd` close only the *buffer* (VS Code/VSCodeVim-style)
rather than the window/split, `keymaps.lua` defines user commands `Q`, `Bd`, `Wq`, `Tabnew` and
remaps the raw commands to them via `cnoreabbrev` (`smart_cmd_abbrev`). Special buffers
(`buftype ~= ""` or `filetype == "NvimTree"`, i.e. terminals and the tree) fall back to normal
`:close` behavior so terminal/explorer windows still close as expected. Keep this distinction in
mind when adding new special/floating buffer types — they likely need the same `is_special_buffer`
carve-out.

`gt`/`gT` are dual-purpose: globally they cycle buffer tabs (`BufferLineCycleNext/Prev`), but
inside a terminal buffer they're overridden buffer-locally (`setup_term_buffer_keymaps`) to cycle
that pane's terminal tabs instead.
