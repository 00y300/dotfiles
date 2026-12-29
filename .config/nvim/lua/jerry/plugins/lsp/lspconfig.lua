-- Updated LSP configuration for Neovim 0.11+
-- Uses the new vim.lsp.enable() approach with blink.cmp integration

return {
  "neovim/nvim-lspconfig",
  event = { "BufReadPre", "BufNewFile" },

  dependencies = {
    "saghen/blink.cmp",
    { "antosha417/nvim-lsp-file-operations", config = true },
    { "folke/neodev.nvim", opts = {} },
  },

  config = function()
    -- 1) Reserve a space in the gutter (signcolumn) and define custom diagnostic icons
    vim.opt.signcolumn = "yes"
    vim.diagnostic.config({
      -- Show clangd/other LSP errors inline as well as in the sign column.
      virtual_text = {
        spacing = 4,
        prefix = "●",
      },
      severity_sort = true,
      signs = {
        text = {
          [vim.diagnostic.severity.ERROR] = " ",
          [vim.diagnostic.severity.WARN] = " ",
          [vim.diagnostic.severity.INFO] = " ",
          [vim.diagnostic.severity.HINT] = "󰠠 ",
        },
      },
    })

    -- 2) Get capabilities from blink.cmp instead of cmp_nvim_lsp
    local capabilities = require("blink.cmp").get_lsp_capabilities()

    -- 3) Create an autocmd that runs whenever an LSP is actually attached to a buffer
    vim.api.nvim_create_autocmd("LspAttach", {
      desc = "LSP actions",
      callback = function(event)
        local opts = { buffer = event.buf, silent = true }

        -- Keybindings
        opts.desc = "See available code actions"
        vim.keymap.set({ "n", "v" }, "<leader>ca", vim.lsp.buf.code_action, opts)

        opts.desc = "Smart rename"
        local function rename()
          local clients = vim.lsp.get_clients({
            bufnr = event.buf,
            method = "textDocument/rename",
          })
          if #clients == 0 then
            return vim.lsp.buf.rename()
          end

          local function try_client(index)
            local client = clients[index]
            if not client then
              return
            end

            local filter = function(candidate)
              return candidate.id == client.id
            end

            -- Some servers (notably clangd) use an error response for symbols
            -- they cannot rename, such as namespaces and macros. Check first
            -- so Neovim does not display that expected response as an error.
            if not client:supports_method("textDocument/prepareRename") then
              return vim.lsp.buf.rename(nil, { filter = filter })
            end

            local params = vim.lsp.util.make_position_params(0, client.offset_encoding)
            client:request("textDocument/prepareRename", params, function(err)
              if err then
                return try_client(index + 1)
              end

              vim.lsp.buf.rename(nil, { filter = filter })
            end, event.buf)
          end

          try_client(1)
        end
        vim.keymap.set("n", "<leader>rn", rename, opts)

        opts.desc = "Show line diagnostics"
        vim.keymap.set("n", "<leader>d", vim.diagnostic.open_float, opts)

        opts.desc = "Go to previous diagnostic"
        local float_on_jump = function(_, bufnr)
          vim.diagnostic.open_float({ bufnr = bufnr, scope = "cursor", focus = false })
        end

        vim.keymap.set("n", "[d", function()
          vim.diagnostic.jump({ count = -1, on_jump = float_on_jump })
        end, opts)

        opts.desc = "Go to next diagnostic"
        vim.keymap.set("n", "]d", function()
          vim.diagnostic.jump({ count = 1, on_jump = float_on_jump })
        end, opts)

        opts.desc = "Show documentation for what is under cursor"
        vim.keymap.set("n", "K", vim.lsp.buf.hover, opts)

        opts.desc = "Restart LSP"
        vim.keymap.set("n", "<leader>rs", ":lsp restart<CR>", opts)
      end,
    })

    -- 4) Enable language servers using the new vim.lsp.enable() API with blink.cmp capabilities

    -- Nix language server
    vim.lsp.enable("nil_ls", {
      capabilities = capabilities,
    })

    -- Rust language server
    --[[ vim.lsp.enable("rust_analyzer")
    vim.lsp.config("rust_analyzer", {
      capabilities = capabilities,
      settings = {
        ["rust-analyzer"] = {
          cargo = {
            allTargets = false, -- Keep this for memory savings
            buildScripts = { enable = true },
            features = "all", -- RESTORE THIS - needed for imports to work
          },

          -- Reduce memory through cache limits instead
          lru = {
            capacity = 64, -- Reduced cache size
          },

          procMacro = { enable = true },

          completion = {
            autoimport = { enable = true },
            autoself = { enable = true },
            addSemicolonToUnit = true,
            autoAwait = { enable = true },
            autoIter = { enable = true },
            callable = { snippets = "fill_arguments" },
            postfix = { enable = true },
          },

          checkOnSave = {
            enable = true,
            command = "check",
            allTargets = false, -- Keep this for performance
          },

          inlayHints = {
            typeHints = { enable = true },
            parameterHints = { enable = true },
            chainingHints = { enable = true },
            closingBraceHints = { enable = true, minLines = 25 },
            maxLength = 25,
          },

          hover = {
            documentation = { enable = true },
            links = { enable = true },
            actions = { enable = true },
          },

          lens = {
            enable = true,
            implementations = { enable = true },
            run = { enable = true },
            updateTest = { enable = true },
          },

          diagnostics = {
            enable = true,
          },

          rustfmt = {
            extraArgs = { "--edition=2021" },
          },
        },
      },
    }) ]]
    -- Python language server
    vim.lsp.enable("pyright", {
      capabilities = capabilities,
    })

    -- Go language server
    vim.lsp.enable("gopls", {
      capabilities = capabilities,
    })
    -- C/C++ language server
    local is_darwin = vim.uv.os_uname().sysname == "Darwin"
    local fallback_flags = { "-std=c++23" }
    if is_darwin then
      table.insert(fallback_flags, "-stdlib=libc++")
    else
      table.insert(fallback_flags, "-stdlib=libstdc++")
    end

    vim.lsp.config("clangd", {
      capabilities = capabilities,
      -- Prefer the C++ project root over the enclosing git repo. Markers are
      -- prioritized in order (a nested list means "any of these").
      root_markers = {
        { ".clangd", "compile_commands.json" },
        "CMakeLists.txt",
        ".git",
      },
      cmd = {
        "clangd",
        "--background-index",
        "--clang-tidy",
        -- Allow the Nix-wrapped compilers used by the project so clangd can
        -- discover their standard-library and system include paths. Do not
        -- allow nvcc, whose stdin probe can fail.
        "--query-driver=/nix/store/*-gcc-wrapper-*/bin/gcc,/nix/store/*-gcc-wrapper-*/bin/g++,/nix/store/*-clang-wrapper-*/bin/clang,/nix/store/*-clang-wrapper-*/bin/clang++,/usr/bin/clang,/usr/bin/clang++,/opt/homebrew/bin/clang,/opt/homebrew/bin/clang++",
      },
      -- Use C++23 and the platform's default standard library for standalone
      -- files without a compilation database. Project compile_commands.json
      -- entries take precedence when available.
      init_options = {
        fallbackFlags = fallback_flags,
      },
    })
    vim.lsp.enable("clangd")

    -- TypeScript/JavaScript language server

    vim.lsp.enable("ts_ls")
    -- Harper language server for markdown (ONLY for .md files)
    -- Prefer a project-local `.harper-dictionary.txt` (workspace dictionary) when
    -- one exists: search from the file's directory upwards, then the editor's cwd.
    local function harper_workspace_dict()
      local function find(dir)
        while dir and #dir > 1 do
          local candidate = vim.fs.joinpath(dir, ".harper-dictionary.txt")
          if vim.uv.fs_stat(candidate) then
            return candidate
          end
          local parent = vim.fs.dirname(dir)
          if parent == dir then
            break
          end
          dir = parent
        end
        return nil
      end

      local cwd = vim.fn.getcwd()
      local buf_name = vim.api.nvim_buf_get_name(0)
      local buf_dir = buf_name ~= "" and vim.fs.dirname(buf_name) or nil
      return (buf_dir and find(buf_dir)) or find(cwd)
    end

    vim.lsp.enable("harper_ls")
    vim.lsp.config("harper_ls", {
      capabilities = capabilities,
      filetypes = { "markdown", "text", "tex", "typst" },
      root_markers = {}, -- Remove .git root marker
      before_init = function(_, cfg)
        -- Settings are sent to the server right after initialization, so this is
        -- the last chance to point Harper at the local dictionary.
        cfg.settings = cfg.settings or {}
        cfg.settings["harper-ls"] = cfg.settings["harper-ls"] or {}
        cfg.settings["harper-ls"].workspaceDictPath = harper_workspace_dict() or ""
      end,
      settings = {
        ["harper-ls"] = {
          userDictPath = "",
          workspaceDictPath = "", -- replaced in before_init with the local dict, if any
          fileDictPath = "",
          linters = {
            SpellCheck = true,
            SpelledNumbers = false,
            AnA = true,
            SentenceCapitalization = true,
            UnclosedQuotes = true,
            WrongQuotes = false,
            LongSentences = true,
            RepeatedWords = true,
            Spaces = true,
            Matcher = true,
            CorrectNumberSuffix = true,
          },
          codeActions = {
            ForceStable = false,
          },
          markdown = {
            IgnoreLinkTitle = false,
          },
          diagnosticSeverity = "hint",
          isolateEnglish = false,
          dialect = "American",
        },
      },
    })

    -- Lua language server

    vim.lsp.enable("sqls")
    vim.lsp.enable("lua_ls")
    vim.lsp.config("lua_ls", {
      capabilities = capabilities,
      settings = {
        Lua = {
          -- make the language server recognize the `vim` global
          diagnostics = {
            globals = { "vim" },
          },
          completion = {
            callSnippet = "Replace",
          },
        },
      },
    })

    -- TailwindCSS
    vim.lsp.enable("tailwindcss")

    -- latex
    vim.lsp.enable("texlab")
  end,
}
