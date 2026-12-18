-- Git: signs in the gutter (lazygit runs from the tmux popup, prefix g)

vim.pack.add { "https://github.com/lewis6991/gitsigns.nvim" }

require("gitsigns").setup {
  signs = {
    delete = { text = "󰍵" },
    changedelete = { text = "󱕖" },
  },

}
