-- All keymaps.

-- ===== [mine] =====
local map = vim.keymap.set

-- General
map("i", "<C-b>", "<ESC>^i", { desc = "move beginning of line" })
map("i", "<C-e>", "<End>", { desc = "move end of line" })
map("i", "<C-h>", "<Left>", { desc = "move left" })
map("i", "<C-l>", "<Right>", { desc = "move right" })
map("i", "<C-j>", "<Down>", { desc = "move down" })
map("i", "<C-k>", "<Up>", { desc = "move up" })

map("n", "<C-h>", "<C-w>h", { desc = "switch window left" })
map("n", "<C-l>", "<C-w>l", { desc = "switch window right" })
map("n", "<C-j>", "<C-w>j", { desc = "switch window down" })
map("n", "<C-k>", "<C-w>k", { desc = "switch window up" })

map("n", "<Esc>", "<cmd>noh<CR>", { desc = "general clear highlights" })

map("n", "<C-s>", "<cmd>w<CR>", { desc = "general save file" })
map("n", "<C-c>", "<cmd>%y+<CR>", { desc = "general copy whole file" })

map("n", "<leader>n", "<cmd>set nu!<CR>", { desc = "toggle line number" })
map("n", "<leader>rn", "<cmd>set rnu!<CR>", { desc = "toggle relative number" })

map("n", "<leader>ch", function()
  Snacks.picker.keymaps()
end, { desc = "search keymaps" })

-- the picked colorscheme is remembered, see lua/custom/theme.lua
map("n", "<leader>th", function()
  Snacks.picker.colorschemes()
end, { desc = "pick theme" })

map({ "n", "x" }, "<leader>fm", function()
  require("conform").format { lsp_format = "fallback" }
end, { desc = "general format file" })

map("n", "<leader>ds", vim.diagnostic.setloclist, { desc = "LSP diagnostic loclist" })

-- Comment
map("n", "<leader>/", "gcc", { desc = "toggle comment", remap = true })
map("v", "<leader>/", "gc", { desc = "toggle comment", remap = true })

-- General
map("n", ";", ":", { desc = "CMD enter command mode" })
map("i", "jk", "<ESC>")

map("n", "<leader>w", "<cmd> w <CR>", { desc = "Save file" })
map("n", "<leader>q", "<cmd> q <CR>", { desc = "Quit file" })

map("n", "<leader>o", "o<ESC>", { desc = "Insert new line below" })
map("n", "<leader>O", "O<ESC>", { desc = "Insert new line above" })

map("n", "<leader>nh", "<cmd>nohlsearch<CR>", { desc = "Clear search highlights" })

map("n", "<Esc>j", ":m .+1<CR>==", { desc = "Move line down" })
map("n", "<Esc>k", ":m .-2<CR>==", { desc = "Move line up" })
map("v", "<Esc>j", ":m '>+1<CR>gv=gv", { desc = "Move selection down" })
map("v", "<Esc>k", ":m '<-2<CR>gv=gv", { desc = "Move selection up" })

-- Buffers
map("n", "<tab>", "<cmd>bnext<CR>", { desc = "buffer goto next" })
map("n", "<S-tab>", "<cmd>bprevious<CR>", { desc = "buffer goto prev" })

-- Snacks.bufdelete keeps the window open
map("n", "<leader>x", function()
  Snacks.bufdelete()
end, { desc = "buffer close" })
map("n", "<leader>bx", function()
  Snacks.bufdelete.all()
end, { desc = "Close all buffers including current" })
map("n", "<leader>bX", function()
  Snacks.bufdelete.other()
end, { desc = "Close all buffers except current" })
map("n", "<leader>bn", "<cmd>enew<CR>", { desc = "New buffer" })
map("n", "<leader>br", "<cmd>checktime<CR>", { desc = "Refresh buffer" })

-- LSP
map("n", "<leader>ca", vim.lsp.buf.code_action, { desc = "LSP code action" })
-- the standard organize-imports code action (works with vtsls)
map("n", "<leader>si", function()
  vim.lsp.buf.code_action {
    apply = true,
    context = { only = { "source.organizeImports" }, diagnostics = {} },
  }
end, { desc = "LSP Sort TypeScript imports" })

map("n", "gl", function()
  vim.diagnostic.open_float { border = "rounded", focusable = true }
end, { desc = "LSP Show floating diagnostic" })

-- workspace keys use <leader>W (<leader>w is save)
vim.api.nvim_create_autocmd("LspAttach", {
  group = vim.api.nvim_create_augroup("mine-lsp-keymaps", { clear = true }),
  callback = function(event)
    local function opts(desc)
      return { buffer = event.buf, desc = "LSP " .. desc }
    end

    map("n", "gD", vim.lsp.buf.declaration, opts "Go to declaration")
    map("n", "gd", vim.lsp.buf.definition, opts "Go to definition")
    map("n", "<leader>Wa", vim.lsp.buf.add_workspace_folder, opts "Add workspace folder")
    map("n", "<leader>Wr", vim.lsp.buf.remove_workspace_folder, opts "Remove workspace folder")
    map("n", "<leader>Wl", function()
      print(vim.inspect(vim.lsp.buf.list_workspace_folders()))
    end, opts "List workspace folders")
    map("n", "<leader>D", vim.lsp.buf.type_definition, opts "Go to type definition")
    -- prompt shown by Snacks input
    map("n", "<leader>ra", vim.lsp.buf.rename, opts "Rename")
  end,
})

-- Explorer
-- calling it again closes it
map("n", "<C-n>", function()
  Snacks.explorer()
end, { desc = "explorer toggle window" })

-- <C-c> in the explorer scopes the tab to a folder (:tcd), e.g. apps/web in a monorepo.
-- <leader>cr undoes that: back to the folder Neovim was started in.
local start_dir = vim.fn.getcwd()
map("n", "<leader>cr", function()
  vim.cmd.tcd(vim.fn.fnameescape(start_dir))
  vim.notify("cwd: " .. vim.fn.fnamemodify(start_dir, ":~"))
end, { desc = "cd back to the starting folder" })

local function explorer()
  return Snacks.picker.get({ source = "explorer" })[1]
end

-- focus the explorer, opening it if needed
map("n", "<leader>e", function()
  local picker = explorer()
  if picker then
    picker:focus()
  else
    Snacks.explorer()
  end
end, { desc = "explorer focus window" })
map("n", "<leader>zc", function()
  local picker = explorer()
  if picker then
    picker:action "explorer_close"
  end
end, { desc = "Collapse current folder in explorer" })
map("n", "<leader>ec", function()
  local picker = explorer()
  if picker then
    picker:action "explorer_close_all"
  end
end, { desc = "Collapse all folders in explorer" })

-- Find
map("n", "<leader>ff", function()
  Snacks.picker.files()
end, { desc = "find files" })
map("n", "<leader>fa", function()
  Snacks.picker.files { hidden = true, ignored = true, follow = true }
end, { desc = "find all files" })
map("n", "<leader>fw", function()
  Snacks.picker.lines()
end, { desc = "Find word in current buffer" })
map("n", "<leader>fz", function()
  Snacks.picker.lines()
end, { desc = "find in current buffer" })
map("n", "<leader>fW", function()
  Snacks.picker.grep()
end, { desc = "Find word in the entire project" })
map("n", "<leader>fb", function()
  Snacks.picker.buffers()
end, { desc = "find buffers" })
map("n", "<leader>fh", function()
  Snacks.picker.help()
end, { desc = "help page" })
map("n", "<leader>fo", function()
  Snacks.picker.recent()
end, { desc = "find oldfiles" })
map("n", "<leader>ma", function()
  Snacks.picker.marks()
end, { desc = "find marks" })
map("n", "<leader>cm", function()
  Snacks.picker.git_log()
end, { desc = "git commits" })
map("n", "<leader>gt", function()
  Snacks.picker.git_status()
end, { desc = "git status" })

-- WhichKey
-- <leader>W, since <leader>w is save
map("n", "<leader>WK", "<cmd>WhichKey <CR>", { desc = "whichkey all keymaps" })
map("n", "<leader>Wk", function()
  vim.cmd("WhichKey " .. vim.fn.input "WhichKey: ")
end, { desc = "whichkey query lookup" })

-- Render Markdown
map("n", "<leader>rm", "<cmd>RenderMarkdown toggle<CR>", { desc = "Toggle Render Markdown" })
-- ===== end [mine] =====

