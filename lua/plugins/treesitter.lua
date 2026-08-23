return {
  "nvim-treesitter/nvim-treesitter",
  branch = "main",
  lazy = false,
  build = ":TSUpdate",
  config = function()
    -- 必要な言語だけ最小構成で。使う言語に合わせて追加してください
    local ensure_installed = { "lua", "vim", "vimdoc", "bash", "python", "javascript", "typescript", "json", "markdown" }

    require("nvim-treesitter").install(ensure_installed)

    vim.api.nvim_create_autocmd("FileType", {
      callback = function(args)
        local lang = vim.treesitter.language.get_lang(args.match) or args.match
        if vim.treesitter.language.add(lang) then
          vim.treesitter.start()
          vim.bo[args.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
        end
      end,
    })
  end,
}
