local M = {}

M.current = "mocha"

local names = {
  latte = "catppuccin-latte",
  mocha = "catppuccin-mocha",
}

local cursors = {
  latte = { bg = "#1e66f5", fg = "#eff1f5" },
  mocha = { bg = "#89b4fa", fg = "#1e1e2e" },
}

-- Kitty draws the terminal cursor and background, so Neovim's `Cursor`
-- highlight group alone is not enough. These OSC sequences push the matching
-- Catppuccin palette into the terminal itself.
local latte = {
  fg = "#4c4f69",
  bg = "#eff1f5",
  cursor = "#1e66f5",
  cursor_text = "#eff1f5",
  sel_bg = "#ccd0da",
  sel_fg = "#4c4f69",
  ansi = {
    "#5c5f77", "#d20f39", "#40a02b", "#df8e1d",
    "#1e66f5", "#ea76cb", "#179299", "#acb0be",
    "#7c7f93", "#d20f39", "#40a02b", "#df8e1d",
    "#1e66f5", "#ea76cb", "#179299", "#bcc0cc",
  },
}

local ST = "\27\\"

local function osc(code, value)
  return "\27]" .. code .. ";" .. value .. ST
end

-- Under tmux, escape sequences must be forwarded to the outer terminal (kitty)
-- via a DCS passthrough wrapper, otherwise tmux swallows them.
local function wrap_tmux(seq)
  if not (vim.env.TMUX and vim.env.TMUX ~= "") then
    return seq
  end
  return "\27Ptmux;" .. (seq:gsub("\27", "\27\27")) .. "\27\\"
end

local function write_term(seq)
  io.stdout:write(wrap_tmux(seq))
  io.stdout:flush()
end

-- Reset fg/bg/cursor/selection and the 256 color table back to whatever kitty
-- is configured with (Catppuccin-Mocha).
local function reset_terminal()
  write_term(table.concat({
    "\27]110" .. ST,
    "\27]111" .. ST,
    "\27]112" .. ST,
    "\27]21;cursor_text" .. ST,
    "\27]117" .. ST,
    "\27]119" .. ST,
    "\27]104" .. ST,
  }))
end

local function apply_latte_terminal()
  local parts = {
    osc(10, latte.fg),
    osc(11, latte.bg),
    osc(12, latte.cursor),
    osc(21, "cursor_text=" .. latte.cursor_text),
    osc(17, latte.sel_bg),
    osc(19, latte.sel_fg),
  }
  for i, c in ipairs(latte.ansi) do
    parts[#parts + 1] = osc("4;" .. (i - 1), c)
  end
  write_term(table.concat(parts))
end

local function apply_terminal(flavour)
  if flavour == "latte" then
    apply_latte_terminal()
  else
    reset_terminal()
  end
end

-- The catppuccin/tmux plugin sets its @thm_* colors with "only if unset", so to
-- switch flavour we unset them and re-source the matching palette file, then
-- force a redraw. This keeps the status line in sync with the editor theme.
local THM_KEYS = {
  "@thm_bg", "@thm_fg",
  "@thm_rosewater", "@thm_flamingo", "@thm_pink", "@thm_mauve",
  "@thm_red", "@thm_maroon", "@thm_peach", "@thm_yellow",
  "@thm_green", "@thm_teal", "@thm_sky", "@thm_sapphire",
  "@thm_blue", "@thm_lavender",
  "@thm_subtext_1", "@thm_subtext_0",
  "@thm_overlay_2", "@thm_overlay_1", "@thm_overlay_0",
  "@thm_surface_2", "@thm_surface_1", "@thm_surface_0",
  "@thm_mantle", "@thm_crust",
}

local last_tmux

local function apply_tmux(flavour)
  if not (vim.env.TMUX and vim.env.TMUX ~= "") or flavour == last_tmux then
    return
  end
  local theme = vim.fn.expand(
    "~/.tmux/plugins/tmux/themes/catppuccin_" .. flavour .. "_tmux.conf"
  )
  if vim.fn.filereadable(theme) == 0 then
    return
  end
  last_tmux = flavour
  local cmd = { "tmux" }
  for _, key in ipairs(THM_KEYS) do
    vim.list_extend(cmd, { "set-option", "-gu", key, ";" })
  end
  vim.list_extend(cmd, {
    "set-option", "-g", "@catppuccin_flavor", flavour, ";",
    "source-file", theme, ";",
    "refresh-client",
  })
  vim.system(cmd)
end

local function set_cursor(flavour)
  local c = cursors[flavour]
  if not c then
    return
  end
  for _, group in ipairs({ "Cursor", "lCursor", "TermCursor" }) do
    vim.api.nvim_set_hl(0, group, { bg = c.bg, fg = c.fg, bold = true })
  end
  if flavour == "latte" then
    write_term(osc(12, latte.cursor))
  else
    write_term("\27]112" .. ST)
  end
end

function M.refresh()
  set_cursor(M.current)
end

function M.refresh_all()
  apply_terminal(M.current)
  set_cursor(M.current)
end

-- nvim-web-devicons ships separate light/dark icon palettes. Reload the one for
-- the current `background` and force the DevIcon highlight groups to be rewritten
-- so lualine's (and any other) filetype web icons follow the flavour.
local function refresh_devicons()
  local ok, devicons = pcall(require, "nvim-web-devicons")
  if not ok then
    return
  end
  if devicons.refresh then
    devicons.refresh()
  end
  if devicons.set_up_highlights then
    devicons.set_up_highlights(true)
  end
end

local function apply(flavour)
  M.current = flavour
  vim.o.background = flavour == "latte" and "light" or "dark"
  vim.cmd.colorscheme(names[flavour])
  apply_terminal(flavour)
  set_cursor(flavour)
  apply_tmux(flavour)
  refresh_devicons()
  vim.notify("Theme: " .. names[flavour], vim.log.levels.INFO)
end

function M.init()
  apply(M.current)
  vim.api.nvim_create_autocmd("ColorScheme", {
    callback = function()
      local name = vim.g.colors_name or ""
      local flavour = name:match("^catppuccin%-(%w+)$")
      if flavour and names[flavour] then
        M.current = flavour
        apply_terminal(flavour)
        set_cursor(flavour)
        apply_tmux(flavour)
        refresh_devicons()
      end
    end,
  })
  vim.api.nvim_create_autocmd("VimLeavePre", {
    callback = reset_terminal,
  })
  vim.api.nvim_create_autocmd("FocusGained", {
    callback = M.refresh_all,
  })
  vim.api.nvim_create_autocmd({ "TermLeave", "BufEnter", "WinEnter" }, {
    callback = M.refresh,
  })
end

function M.toggle()
  apply(M.current == "mocha" and "latte" or "mocha")
end

function M.lualine_theme()
  return vim.o.background == "light" and "catppuccin-latte" or "catppuccin-mocha"
end

return M
