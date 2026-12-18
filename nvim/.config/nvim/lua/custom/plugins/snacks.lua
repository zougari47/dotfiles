-- snacks.nvim: one plugin covering picker, explorer, dashboard,
-- buffer delete, indent guides and the floating input box.
--
-- revert: each feature below lists the plugin it replaced. To go back, add that
-- plugin in its own file and point the keymaps in init.lua back at it.

vim.pack.add { "https://github.com/folke/snacks.nvim" }

require("snacks").setup {
  -- was: Telescope (NvChad) | now: Snacks picker
  -- revert: add telescope.nvim and point the <leader>f* keys back to `:Telescope ...`
  picker = {
    enabled = true,
    -- Snacks' <Tab> marks the item and <CR> then opens the marked ones; Telescope's <CR>
    -- ignored the marks, so <Tab> felt like "move down". Make it just move, like before.
    win = {
      input = {
        keys = {
          ["<Tab>"] = { "list_down", mode = { "i", "n" } },
          ["<S-Tab>"] = { "list_up", mode = { "i", "n" } },
        },
      },
    },
    sources = {
      -- was: nvim-tree (side = "right", adaptive_size, dotfiles shown, quit_on_open)
      -- now: Snacks explorer, fixed width (no adaptive size)
      -- revert: we might go back to nvim-tree if the explorer doesn't feel right;
      --         add nvim-tree.lua with the old opts and point <C-n>, <leader>e, <leader>zc, <leader>ec back to it
      explorer = {
        hidden = true,
        jump = { close = true },
        layout = { layout = { position = "right" } },
        actions = {
          -- was: stock paste, which refuses with "already exists" when pasting into the
          -- same folder | now: on a clash, ask for a new name (prefilled with the old one)
          explorer_paste_rename = function(picker)
            local Tree = require "snacks.explorer.tree"
            local update = require("snacks.explorer.actions").update
            local reg = vim.v.register or "+"
            local files = vim.tbl_filter(function(file)
              return file ~= "" and vim.uv.fs_stat(file) ~= nil
            end, vim.split(vim.fn.getreg(reg) or "", "\n", { plain = true }))
            if #files == 0 then
              return Snacks.notify.warn(("The `%s` register does not contain any files"):format(reg))
            end
            local dir = picker:dir()
            local last = dir
            local function done()
              Tree:refresh(dir)
              Tree:open(dir)
              update(picker, { target = last })
            end
            local function paste(i)
              local from = files[i]
              if not from then
                return done()
              end
              local function copy(to)
                Snacks.picker.util.copy_path(from, to)
                last = to
                paste(i + 1)
              end
              local function ask(name)
                Snacks.input({ prompt = "Already exists, paste as", default = name }, function(value)
                  if not value or value:find "^%s*$" then
                    return paste(i + 1) -- cancelled: skip this one
                  end
                  local to = dir .. "/" .. value
                  if vim.uv.fs_stat(to) then
                    return ask(value)
                  end
                  copy(to)
                end)
              end
              local name = vim.fn.fnamemodify(from, ":t")
              if vim.uv.fs_stat(dir .. "/" .. name) then
                ask(name)
              else
                copy(dir .. "/" .. name)
              end
            end
            paste(1)
          end,
          -- find files inside the folder under the cursor (or the file's folder)
          explorer_find_here = function(_, item)
            if not item then
              return
            end
            local dir = item.dir and item.file or vim.fs.dirname(item.file)
            Snacks.picker.files { cwd = dir }
          end,
        },
        -- inside the explorer <C-n> is "next item" by default, which hid the global <C-n> toggle
        win = {
          list = {
            keys = {
              ["<C-n>"] = "close",
              ["p"] = "explorer_paste_rename",
              ["F"] = "explorer_find_here",
            },
          },
          input = { keys = { ["<C-n>"] = { "close", mode = { "n", "i" } } } },
        },
      },
    },
  },
  explorer = { enabled = true },

  -- was: Nvdash (load_on_startup) | now: Snacks dashboard
  -- The default "startup" section reads lazy.nvim's stats, so it's left out (we use vim.pack)
  dashboard = {
    enabled = true,
    sections = {
      { section = "header" },
      { section = "keys", gap = 1, padding = 1 },
    },
  },

  -- was: indent-blankline.nvim | now: Snacks indent
  indent = { enabled = true },

  -- was: Snacks input (already used for the rename popup) | now: same
  input = { enabled = true },
}
