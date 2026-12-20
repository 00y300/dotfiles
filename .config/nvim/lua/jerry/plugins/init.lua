return {
  "mrjones2014/smart-splits.nvim",
  lazy = false, -- Don't lazy load for tmux integration
  dependencies = {
    { "smart-splits-nvim/backend-tmux", main = "smart-splits-backend-tmux" },
  },
  config = function()
    require("smart-splits").setup({
      -- Ignored buffer types (only while resizing)
      ignored_buftypes = {
        "nofile",
        "quickfix",
        "prompt",
      },
      -- Ignored filetypes (only while resizing)
      ignored_filetypes = { "NvimTree" },
      resize = {
        -- the default number of lines/columns to resize by at a time
        amount = 3,
      },
      move = {
        -- Desired behavior when your cursor is at an edge and you
        -- are moving towards that same edge:
        -- 'wrap' => Wrap to opposite side
        -- 'split' => Create a new split in the desired direction
        -- 'stop' => Do nothing
        at_edge = "wrap",
        -- when moving cursor between splits left or right,
        -- place the cursor on the same row of the *screen*
        -- regardless of line numbers. False by default.
        same_row = false,
      },
      swap = {
        -- whether the cursor should follow the buffer when swapping
        move_cursor = false,
      },
      mux = {
        -- multiplexer backends moved to their own plugins in v3
        backend = "smart-splits-backend-tmux",
      },
    })

    -- Key mappings
    local keymap = vim.keymap.set

    -- Moving between splits
    keymap("n", "<C-h>", require("smart-splits").move_cursor_left, { desc = "Move to left split" })
    keymap("n", "<C-j>", require("smart-splits").move_cursor_down, { desc = "Move to below split" })
    keymap("n", "<C-k>", require("smart-splits").move_cursor_up, { desc = "Move to above split" })
    keymap("n", "<C-l>", require("smart-splits").move_cursor_right, { desc = "Move to right split" })

    -- Resizing splits
    keymap("n", "<M-h>", require("smart-splits").resize_left, { desc = "Resize split left" })
    keymap("n", "<M-j>", require("smart-splits").resize_down, { desc = "Resize split down" })
    keymap("n", "<M-k>", require("smart-splits").resize_up, { desc = "Resize split up" })
    keymap("n", "<M-l>", require("smart-splits").resize_right, { desc = "Resize split right" })

    -- Swapping buffers between windows
    keymap("n", "<leader><leader>h", require("smart-splits").swap_buf_left, { desc = "Swap buffer left" })
    keymap("n", "<leader><leader>j", require("smart-splits").swap_buf_down, { desc = "Swap buffer down" })
    keymap("n", "<leader><leader>k", require("smart-splits").swap_buf_up, { desc = "Swap buffer up" })
    keymap("n", "<leader><leader>l", require("smart-splits").swap_buf_right, { desc = "Swap buffer right" })
  end,
}
