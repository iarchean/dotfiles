-- Open the focused pane's directory in a local editor.
--
-- Rex for Mac runs actions on the Mac even when the session is on a remote
-- host, so this starts the local editor and points it at the host over SSH.
--
--   rex do open_in_ide                                    focused pane, Winc
--   rex do open_in_ide editor=zed                         or editor=cursor
--   rex do open_in_ide host=devtoy-zhangxu path=/home/me/project

local TERMINAL = "com.superlogical.terminal"

-- Rex host label -> SSH host (as in ~/.ssh/config). false = no SSH access.
-- A label that isn't listed is used as is, minus a trailing "-rex".
local SSH_HOSTS = {
  ["devtoy-rex"]      = "devtoy-zhangxu",
  ["archeans-pc-rex"] = false,
}

local function encode(path)
  return (path:gsub("[^%w%-%._~/]", function(c)
    return ("%%%02X"):format(c:byte())
  end))
end

-- Each editor returns the command to run. host is nil for a local directory.
local EDITORS = {
  cursor = function(host, path)
    local bin = "/opt/homebrew/bin/cursor"
    if not host then return { bin, path } end
    return { bin, "--folder-uri", "vscode-remote://ssh-remote+" .. host .. encode(path) }
  end,
  zed = function(host, path)
    local bin = "/opt/homebrew/bin/zed"
    if not host then return { bin, path } end
    return { bin, "ssh://" .. host .. encode(path) }
  end,
  -- Without a terminal, winc's own binary stays in the foreground. This is how
  -- its launcher starts it: -n delivers the arguments, and the new process hands
  -- them to a winc that is already running.
  winc = function(host, path)
    local target = host and ("ssh://" .. host .. encode(path)) or path
    return { "/usr/bin/open", "-n", "-a", "/Applications/winc.app", "--args", target }
  end,
}

local function ssh_host(label)
  if not label then return nil end
  local host = SSH_HOSTS[label]
  if host == false then
    error("no SSH access configured for " .. label .. " (see SSH_HOSTS in open_in_ide.lua)", 0)
  end
  return host or (label:gsub("%-rex$", ""))
end

local function pane_dir(ctx)
  if not ctx.block_id then error("no focused pane", 0) end
  local proc = rex.block.call(TERMINAL, "process", { block_id = ctx.block_id })
  if proc and proc.foreground and (proc.foreground.cwd or "") ~= "" then
    return proc.foreground.cwd
  end
  local r, err = rex.block.call(TERMINAL, "pwd", { block_id = ctx.block_id })
  if r and (r.pwd or "") ~= "" then
    local path = r.pwd:gsub("^file://[^/]*", "")
    return (path:gsub("%%(%x%x)", function(h) return string.char(tonumber(h, 16)) end))
  end
  error("can't tell this pane's directory" .. (err and (": " .. err) or ""), 0)
end

local function open(ctx, args)
  local name = args.editor or "winc"
  local editor = EDITORS[name]
  if not editor then error("unknown editor: " .. name, 0) end

  local host = args.host or ssh_host(ctx.server)
  local path = args.path or pane_dir(ctx)
  if path:sub(1, 1) ~= "/" then error("not an absolute path: " .. path, 0) end

  local argv = editor(host, path)
  if not args.dry_run then
    local r, err = rex.exec(argv, { timeout = 20 })
    if r == nil then error(err, 0) end
    if not r.ok then error(name .. " failed: " .. r.stderr, 0) end
  end
  return { host = host, path = path, command = argv }
end

local ARGS = { editor = "string?", host = "string?", path = "string?", dry_run = "boolean?" }

rex.action{
  name     = "open_in_ide",
  title    = "Open Directory in Winc",
  keywords = "ide editor winc remote ssh folder",
  args     = ARGS,
  run      = open,
}

rex.action{
  name     = "open_in_zed",
  title    = "Open Directory in Zed",
  keywords = "ide editor zed remote ssh folder",
  run      = function(ctx) return open(ctx, { editor = "zed" }) end,
}

rex.bind("ctrl+cmd+e", "open_in_ide")
