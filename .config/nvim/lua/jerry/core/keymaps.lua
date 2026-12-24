-- Set the map leader key
vim.g.mapleader = " "

-- Create a local variable for keymap for conciseness
local keymap = vim.keymap

-- Disable arrow keys in all modes
local modes = { "n", "i", "v" }
for _, mode in ipairs(modes) do
  keymap.set(mode, "<Up>", "<Nop>", { desc = "Disable Up arrow in all modes" })
  keymap.set(mode, "<Left>", "<Nop>", { desc = "Disable Left arrow in all modes" })
  keymap.set(mode, "<Right>", "<Nop>", { desc = "Disable Right arrow in all modes" })
  keymap.set(mode, "<Down>", "<Nop>", { desc = "Disable Down arrow in all modes" })
end

-- Insert mode mappings
keymap.set("i", "<C-h>", "<Left>", { desc = "Move left in insert mode" })
keymap.set("i", "<C-j>", "<Down>", { desc = "Move down in insert mode" })
keymap.set("i", "<C-k>", "<Up>", { desc = "Move up in insert mode" })
keymap.set("i", "<C-l>", "<Right>", { desc = "Move right in insert mode" })
keymap.set("i", "jk", "<ESC>", { desc = "Exit insert mode with jk" })

-- Command mode mappings
keymap.set("c", "<C-h>", "<Left>", { desc = "Move left in command mode" })
keymap.set("c", "<C-j>", "<Down>", { desc = "Move down in command mode" })
keymap.set("c", "<C-k>", "<Up>", { desc = "Move up in command mode" })
keymap.set("c", "<C-l>", "<Right>", { desc = "Move right in command mode" })

-- Normal mode mappings
keymap.set("n", "<leader>nh", ":nohl<CR>", { desc = "Clear search highlights" })
keymap.set({ "n", "x" }, "<leader>od", function()
  local name = vim.api.nvim_buf_get_name(0)
  local first_line, last_line
  if vim.fn.mode():match("^[vV\22]") then
    local anchor = vim.fn.getpos("v")[2]
    local cursor = vim.fn.getpos(".")[2]
    first_line, last_line = math.min(anchor, cursor), math.max(anchor, cursor)
  end

  local severity = {
    [vim.diagnostic.severity.ERROR] = "ERROR",
    [vim.diagnostic.severity.WARN] = "WARN",
    [vim.diagnostic.severity.INFO] = "INFO",
    [vim.diagnostic.severity.HINT] = "HINT",
  }
  local lines = {}

  for _, diagnostic in ipairs(vim.diagnostic.get(0)) do
    local line = diagnostic.lnum + 1
    if not first_line or (line >= first_line and line <= last_line) then
      lines[#lines + 1] = string.format(
        "%s:%d:%d: %s: %s",
        name:gsub("[%c]", " "),
        line,
        diagnostic.col + 1,
        severity[diagnostic.severity] or "DIAGNOSTIC",
        diagnostic.message:gsub("[%c]", " ")
      )
    end
  end

  if #lines == 0 then
    vim.notify("No diagnostics to send", vim.log.levels.INFO)
    return
  end

  local ok, terminal_module = pcall(require, "snacks.terminal")
  if not ok then
    vim.notify("Snacks terminal is unavailable", vim.log.levels.ERROR)
    return
  end
  local terminal = terminal_module.get("opencode", { create = false })
  if not terminal then
    vim.notify("Open the OpenCode TUI first (<C-a>)", vim.log.levels.WARN)
    return
  end
  local job = vim.b[terminal.buf].terminal_job_id
  if not job or vim.fn.jobwait({ job }, 0)[1] ~= -1 then
    vim.notify("The OpenCode terminal is not running", vim.log.levels.WARN)
    return
  end

  terminal:show():focus()
  local prompt = "Please address these diagnostics:\n" .. table.concat(lines, "\n")
  vim.schedule(function()
    local sent = pcall(vim.api.nvim_chan_send, job, "\27[200~" .. prompt .. "\27[201~\r")
    if sent then
      vim.notify("Sent " .. #lines .. " diagnostics to OpenCode")
    else
      vim.notify("Could not send diagnostics to OpenCode", vim.log.levels.ERROR)
    end
  end)
end, { desc = "Send diagnostics to OpenCode" })

-- Increment/decrement numbers
keymap.set("n", "<leader>+", "<C-a>", { desc = "Increment number" })
keymap.set("n", "<leader>-", "<C-x>", { desc = "Decrement number" })

-- Theme
keymap.set("n", "<leader>uM", function()
  require("jerry.core.theme").toggle()
end, { desc = "Toggle Catppuccin flavour (mocha/latte)" })

-- Window management
keymap.set("n", "<leader>sv", "<C-w>v", { desc = "Split window vertically" })
keymap.set("n", "<leader>sh", "<C-w>s", { desc = "Split window horizontally" })
keymap.set("n", "<leader>se", function()
  -- Clear fixed-size flags (snacks/opencode terminal sets these, so <C-w>= skips them)
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    vim.wo[win].winfixwidth = false
    vim.wo[win].winfixheight = false
  end
  vim.cmd("wincmd =")
end, { desc = "Make splits equal size" })
keymap.set("n", "<leader>sx", "<cmd>close<CR>", { desc = "Close current split" })

-- Tab management
keymap.set("n", "<leader>to", "<cmd>tabnew<CR>", { desc = "Open new tab" })
keymap.set("n", "<leader>tx", "<cmd>tabclose<CR>", { desc = "Close current tab" })
keymap.set("n", "<leader>tn", "<cmd>tabn<CR>", { desc = "Go to next tab" })
keymap.set("n", "<leader>tp", "<cmd>tabp<CR>", { desc = "Go to previous tab" })
keymap.set("n", "<leader>tf", "<cmd>tabnew %<CR>", { desc = "Open current buffer in new tab" })
vim.keymap.set("n", "<leader>rc", function()
  for name, _ in pairs(package.loaded) do
    if name:match("^jerry%.core") then
      package.loaded[name] = nil
    end
  end
  require("jerry.core")
  vim.notify("Core config reloaded!")
end, { desc = "Reload core config" })
