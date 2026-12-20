return {
  {
    "quarto-dev/quarto-nvim",
    ft = { "quarto", "markdown" },
    dev = false,
    opts = {
      debug = false,
      closePreviewOnExit = true,
      lspFeatures = {
        enabled = true,
        chunks = "curly",
        languages = { "r", "python", "julia", "bash", "html" },
        diagnostics = {
          enabled = true,
          triggers = { "BufWritePost" },
        },
        completion = {
          enabled = true,
        },
      },
      codeRunner = {
        enabled = true,
        default_method = "molten",
        ft_runners = { python = "molten" },
        never_run = { "yaml" },
      },
    },
    dependencies = {
      "jmbuhr/otter.nvim",
      dependencies = {
        "nvim-treesitter/nvim-treesitter",
      },
    },
    keys = {
      {
        "<leader>oa",
        function()
          require("otter").activate()
        end,
        desc = "Activate Otter",
      },
      {
        "<leader>gR",
        function()
          local params = vim.lsp.util.make_position_params(0)
          vim.lsp.buf_request(0, "textDocument/references", params, function(err, result, ctx)
            if err or not result then
              return
            end

            local client = vim.lsp.get_client_by_id(ctx.client_id)
            if not client then
              return
            end

            local locations = vim.lsp.util.locations_to_items(result, client.offset_encoding)
            local current_file = vim.fs.normalize(vim.api.nvim_buf_get_name(0))
            local items = {}
            for _, location in ipairs(locations) do
              if vim.fs.normalize(location.filename) == current_file then
                items[#items + 1] = {
                  text = location.filename .. " " .. location.text,
                  file = location.filename,
                  pos = { location.lnum, location.col - 1 },
                  end_pos = location.end_lnum and location.end_col and {
                    location.end_lnum,
                    location.end_col - 1,
                  } or nil,
                  line = location.text,
                }
              end
            end

            Snacks.picker({
              title = "Python References",
              items = items,
            })
          end)
        end,
        ft = "quarto",
        desc = "Python references",
      },
      { "<leader>qc", "<cmd>QuartoSend<CR>", desc = "Quarto send cell" },
      { "<leader>qA", "<cmd>QuartoSendAbove<CR>", desc = "Quarto send cell and above" },
      { "<leader>qB", "<cmd>QuartoSendBelow<CR>", desc = "Quarto send below" },
      { "<leader>qa", "<cmd>QuartoSendAll<CR>", desc = "Quarto send all cells" },
      { "<leader>qp", "<cmd>QuartoPreview<CR>", desc = "Quarto Preview" },
    },
  },
  {
    "GCBallesteros/jupytext.nvim",
    opts = {
      custom_language_formatting = {
        python = {
          extension = "qmd",
          style = "quarto",
          force_ft = "quarto",
        },
        r = {
          extension = "qmd",
          style = "quarto",
          force_ft = "quarto",
        },
      },
    },
  },
}
