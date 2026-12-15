-- Follow the desktop's light/dark switch with the Workbench light/dark palettes.
-- Clear the previous theme's callbacks when this module is reloaded in a live session.
pcall(vim.api.nvim_del_augroup_by_name, "tokyonight_background")
vim.opt.termguicolors = true
-- Keep modal cursor shapes and use the high-contrast theme highlight in the TUI.
vim.opt.guicursor = "n-v-c-sm:block,i-ci-ve:ver25,r-cr-o:hor20,t:block,a:blinkon0-Cursor"

-- The desktop switch (waybar/scripts/appearance.py) points this link at
-- themes/light.css or themes/dark.css. Nvim asks the terminal for its colour
-- (OSC 11) only at startup, so a running editor would never see the switch.
local config = vim.env.XDG_CONFIG_HOME or (vim.env.HOME .. "/.config")
local folder = config .. "/waybar"
local link = folder .. "/colors.css"

local function desktop_mode()
  local target = vim.uv.fs_readlink(link)
  local mode = target and target:match("(%a+)%.css$")
  if mode == "light" or mode == "dark" then
    return mode
  end
end

local function follow()
  local mode = desktop_mode()
  if mode and vim.o.background ~= mode then
    -- Setting 'background' loads the current colour scheme again.
    vim.o.background = mode
  end
end

-- Stop the watcher a previous load of this module started.
local previous = rawget(_G, "_workbench_mode_watcher")
if previous and not previous:is_closing() then
  previous:close()
end
_G._workbench_mode_watcher = nil

if desktop_mode() then
  -- Keep Nvim's own terminal-colour guess from overriding the desktop mode.
  for _, autocmd in ipairs(vim.api.nvim_get_autocmds({ event = "TermResponse" })) do
    if autocmd.desc and autocmd.desc:find("value of 'background'", 1, true) then
      vim.api.nvim_del_autocmd(autocmd.id)
    end
  end
  follow()

  local watcher = vim.uv.new_fs_event()
  if watcher then
    local pending = false
    watcher:start(folder, {}, function(err, name)
      if err or name ~= "colors.css" or pending then
        return
      end
      -- The switch replaces the link by renaming over it; settle on the last event.
      pending = true
      vim.defer_fn(function()
        pending = false
        follow()
      end, 50)
    end)
    _G._workbench_mode_watcher = watcher
  end
end

vim.cmd.colorscheme("workbench")
