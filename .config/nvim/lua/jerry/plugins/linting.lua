return {
  "mfussenegger/nvim-lint",
  event = { "BufReadPre", "BufNewFile" },
  config = function()
    local lint = require("lint")

    -- clang-tidy interprets .h files as C unless the language is forced.
    -- Keep the normal linter for .cpp files, but run headers as C++.
    local clangtidy = lint.linters.clangtidy
    lint.linters.clangtidy = function()
      local filename = vim.api.nvim_buf_get_name(0)
      if filename:match("%.h$") or filename:match("%.hh$") or filename:match("%.hpp$") then
        return vim.tbl_extend("force", clangtidy, {
          append_fname = false,
          args = { "--quiet", filename, "--", "-x", "c++", "-std=c++23", "-stdlib=libc++" },
        })
      end
      if vim.bo.filetype == "cpp" then
        return vim.tbl_extend("force", clangtidy, {
          append_fname = false,
          args = { "--quiet", filename, "--", "-std=c++23", "-stdlib=libc++" },
        })
      end
      return clangtidy
    end

    lint.linters_by_ft = {
      javascript = { "eslint_d" },
      typescript = { "eslint_d" },
      javascriptreact = { "eslint_d" },
      typescriptreact = { "eslint_d" },
      cpp = { "clangtidy" },
      c = { "clangtidy" },
      java = { "trivy" },
    }

    local lint_augroup = vim.api.nvim_create_augroup("lint", { clear = true })

    vim.api.nvim_create_autocmd({ "BufEnter", "BufWritePost", "InsertLeave" }, {
      group = lint_augroup,
      callback = function()
        lint.try_lint()
      end,
    })

    vim.keymap.set("n", "<leader>ll", function()
      lint.try_lint()
    end, { desc = "Trigger linting for current file" })
  end,
}
