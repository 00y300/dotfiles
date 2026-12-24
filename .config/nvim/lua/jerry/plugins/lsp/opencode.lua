return {
  "nickjvandyke/opencode.nvim",
  dependencies = {
    {
      ---@module "snacks"
      "folke/snacks.nvim",
      optional = true,
    },
  },
  config = function()
    -- OpenCode runs in its TUI; opencode.nvim sends code mentions to it.
    local opencode_cmd = "opencode"
    ---@type snacks.terminal.Opts
    local snacks_terminal_opts = {
      win = {
        position = "right",
        enter = false,
        title = "",
        wo = {
          winbar = "", -- kill the winbar line if that's where it shows
        },
      },
    }

    ---@type opencode.Opts
    vim.g.opencode_opts = {
      quickfix = {
        open = "never",
      },
    }

    vim.o.autoread = true

    local function toggle_opencode()
      require("snacks.terminal").toggle(opencode_cmd, snacks_terminal_opts)
    end

    -- Ask in the TUI; use go/goo below to add code context.
    vim.keymap.set({ "n", "x", "t" }, "<C-a>", toggle_opencode, {
      desc = "Ask OpenCode",
    })
    vim.keymap.set({ "n", "t" }, "<leader>oo", toggle_opencode, { desc = "Toggle OpenCode" })
    vim.keymap.set({ "n", "t" }, "<C-.>", toggle_opencode, { desc = "Toggle OpenCode (Ctrl+.)" })

    vim.keymap.set({ "n", "x" }, "go", function()
      return require("opencode").operator()
    end, { desc = "Mention motion to OpenCode", expr = true })
    vim.keymap.set("n", "goo", function()
      return require("opencode").operator() .. "_"
    end, { desc = "Mention line to OpenCode", expr = true })

    vim.keymap.set("n", "+", "<C-a>", { desc = "Increment under cursor", noremap = true })
    vim.keymap.set("n", "-", "<C-x>", { desc = "Decrement under cursor", noremap = true })
  end,
}
