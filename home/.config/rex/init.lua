local SHELL = "com.superlogical.terminal.shell"

local function focused_pwd(ctx)
  if not ctx.block_id then return nil end
  local proc = rex.block.call("com.superlogical.terminal", "process", {
    block_id = ctx.block_id,
  })
  if proc and proc.foreground and proc.foreground.cwd then
    return proc.foreground.cwd
  end
  local r = rex.block.call("com.superlogical.terminal", "pwd", {
    block_id = ctx.block_id,
  })
  if r and r.pwd then
    return (r.pwd:gsub("^file://[^/]*", ""))
  end
  return nil
end

-- Lazygit in a floating pane, in the focused pane's directory.
rex.action{
  name     = "lazygit_float",
  title    = "Open Lazygit in Floating Pane",
  keywords = "git",
  run      = function(ctx, args)
    local _, err = rex.session.new_layer{
      bounds    = { 0.05, 0.05, 0.9, 0.9 },
      focus     = true,
      layout    = rex.layout.block{
        flavor  = SHELL,
        options = { command = { "lazygit" }, cwd = focused_pwd(ctx) },
      },
    }
    if err ~= nil then error(err, 0) end
  end,
}
rex.bind("ctrl+cmd+g", "lazygit_float")

-- >>> leaf >>>
-- Managed by `leaf rex install`; `leaf rex uninstall` removes it.
-- plugin: f49552ee7f638a32
-- Only on machines where leaf is installed (the plugin isn't synced).
local leaf_plugin = os.getenv("HOME") .. "/.config/rex/plugins/leaf/init.lua"
local f = io.open(leaf_plugin)
if f then f:close(); dofile(leaf_plugin).setup({ bin = { "/opt/homebrew/bin/leaf" } }) end
-- open: idle classic
-- <<< leaf <<<

-- Open the focused pane's directory (local or remote) in Winc or Zed.
-- Skipped on machines that have this file but not the plugin.
local ide_plugin = os.getenv("HOME") .. "/.config/rex/open_in_ide.lua"
local ide_file = io.open(ide_plugin)
if ide_file then ide_file:close(); dofile(ide_plugin) end
