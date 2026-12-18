-- snacks.nvim: one plugin covering picker, explorer, dashboard,
-- buffer delete, indent guides and the floating input box.

vim.pack.add { "https://github.com/folke/snacks.nvim" }

require("snacks").setup {
  picker = {
    enabled = true,
    -- Snacks' <Tab> marks the item (and <CR> then opens the marked ones). Make it just move down.
    win = {
      input = {
        keys = {
          ["<Tab>"] = { "list_down", mode = { "i", "n" } },
          ["<S-Tab>"] = { "list_up", mode = { "i", "n" } },
        },
      },
    },
    sources = {
      explorer = {
        hidden = true,
        jump = { close = true },
        layout = { layout = { position = "right" } },
        actions = {
          -- the stock paste refuses with "already exists" when pasting into the same folder;
          -- this one asks for a new name instead (prefilled with the old one)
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

  -- The default "startup" section reads lazy.nvim's stats, so it's left out (we use vim.pack)
  dashboard = {
    enabled = true,
    sections = {
      { section = "header" },
      { section = "keys", gap = 1, padding = 1 },
    },
  },

  indent = { enabled = true },

  -- floating input, used by the rename and paste popups
  input = { enabled = true },
}
