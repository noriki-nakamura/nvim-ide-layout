return {
  "akinsho/toggleterm.nvim",
  version = "*",
  lazy = false,
  opts = {
    size = 15,
    start_in_insert = true,
    insert_mappings = true,
    direction = "horizontal",
    close_on_exit = false,
    shell = vim.o.shell,
  },
}
