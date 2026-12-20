local is_mac = vim.fn.has("mac") == 1

return {
  "lervag/vimtex",
  lazy = false, -- vimtex ships its own ftdetect; lazy-loading by ft breaks detection
  init = function()
    -- Viewer -----------------------------------------------------------------
    -- Skim on macOS, zathura on Linux. Zathura's forward search needs D-Bus,
    -- which macOS doesn't have -- every sync would spawn a new window.
    if is_mac then
      vim.g.vimtex_view_method = "skim"
      vim.g.vimtex_view_skim_sync = 1
      vim.g.vimtex_view_skim_activate = 0 -- don't steal focus on every sync
      vim.g.vimtex_view_skim_reading_bar = 1 -- highlight the synced line
    else
      vim.g.vimtex_view_method = "zathura"
    end

    vim.g.vimtex_view_automatic = 1 -- open the viewer after the first compile
    vim.g.vimtex_view_forward_search_on_start = 1 -- forward search on the first compile

    -- Compiler ---------------------------------------------------------------
    vim.g.vimtex_compiler_method = "latexmk"
    vim.g.vimtex_compiler_latexmk = {
      continuous = 1, -- rebuild automatically on every write
      -- If a .latexmkrc sets $out_dir/$aux_dir, mirror it here as `out_dir` /
      -- `aux_dir`, or vimtex looks for the PDF in the wrong place.
      options = {
        "-verbose",
        "-file-line-error",
        "-synctex=1", -- required for forward/backward search
        "-interaction=nonstopmode",
      },
    }
    -- Default engine is pdflatex. Override per file with:
    --   % !TeX program = xelatex
    vim.g.vimtex_compiler_latexmk_engines = {
      _ = "-pdf",
      pdflatex = "-pdf",
      lualatex = "-lualatex",
      xelatex = "-xelatex",
    }

    -- Misc -------------------------------------------------------------------
    vim.g.vimtex_mappings_enabled = 0 -- no default mappings; use the keys below
    vim.g.vimtex_complete_enabled = 1
    vim.g.vimtex_quickfix_mode = 0 -- don't steal focus with the quickfix window
  end,

  config = function()
    local function format_sentences(first_line, last_line)
      local lines = vim.api.nvim_buf_get_lines(0, first_line - 1, last_line, false)
      local formatted = {}

      for _, line in ipairs(lines) do
        local rest = line
        while true do
          local before, punctuation, after = rest:match("^(.-)([.!?])%s+([%u\\].*)")
          if not before then
            table.insert(formatted, rest)
            break
          end
          table.insert(formatted, before .. punctuation)
          rest = after
        end
      end

      vim.api.nvim_buf_set_lines(0, first_line - 1, last_line, false, formatted)
    end

    vim.api.nvim_create_user_command("TexSentenceFormat", function(args)
      format_sentences(args.line1, args.line2)
    end, {
      range = true,
      desc = "Put each LaTeX sentence on its own line",
    })

    local group = vim.api.nvim_create_augroup("Vimtex", { clear = true })

    vim.api.nvim_create_autocmd("BufWritePre", {
      group = group,
      pattern = "*.tex",
      callback = function(event)
        format_sentences(1, vim.api.nvim_buf_line_count(event.buf))
      end,
      desc = "Put each LaTeX sentence on its own line before saving",
    })

    ---------------------------------------------------------------------------
    -- Let vimtex own LaTeX highlighting/indentation instead of treesitter.
    -- (Also requires the `tex` early-return in your treesitter FileType autocmd.)
    ---------------------------------------------------------------------------
    vim.api.nvim_create_autocmd("FileType", {
      group = group,
      pattern = "tex",
      callback = function(event)
        pcall(vim.treesitter.stop, event.buf)
      end,
    })
  end,

  keys = {
    { "<leader>ll", "<cmd>VimtexCompile<CR>", ft = "tex", desc = "LaTeX compile (toggle continuous)" },
    { "<leader>lo", "<cmd>VimtexCompileSS<CR>", ft = "tex", desc = "LaTeX compile once" },
    { "<leader>lv", "<cmd>VimtexView<CR>", ft = "tex", desc = "LaTeX view (forward search)" },
    { "<leader>lk", "<cmd>VimtexStop<CR>", ft = "tex", desc = "LaTeX stop compilation" },
    { "<leader>lR", "<cmd>VimtexClean<CR>", ft = "tex", desc = "LaTeX clean aux files" },
    { "<leader>le", "<cmd>VimtexErrors<CR>", ft = "tex", desc = "LaTeX errors (quickfix)" },
    { "<leader>lf", "<cmd>VimtexCompileOutput<CR>", ft = "tex", desc = "LaTeX compiler output" },
    { "<leader>lt", "<cmd>VimtexTocToggle<CR>", ft = "tex", desc = "LaTeX table of contents" },
    { "<leader>li", "<cmd>VimtexInfo<CR>", ft = "tex", desc = "LaTeX info" },
    { "<leader>ls", "<cmd>%TexSentenceFormat<CR>", ft = "tex", desc = "LaTeX format sentences" },
    { "<leader>ls", ":TexSentenceFormat<CR>", ft = "tex", mode = "x", desc = "LaTeX format sentences" },
  },
}
