-- Rex config. Managed by chezmoi: edit dot/private_dot_config/rex/init.lua.
-- Migrated from tmux, zellij, Herdr, Ghostty and iTerm2.

-- tmux (~/.tmux.conf), prefix ctrl+a
rex.bind("ctrl+a>ctrl+a", "pane.send_key", { key = "ctrl+a" })
rex.bind("ctrl+a>shift+\\", "pane.split", { direction = "right" })
rex.bind("ctrl+a>-", "pane.split", { direction = "down" })
rex.bind("ctrl+a>h", "pane.focus", { direction = "left" })
rex.bind("ctrl+a>j", "pane.focus", { direction = "down" })
rex.bind("ctrl+a>k", "pane.focus", { direction = "up" })
rex.bind("ctrl+a>l", "pane.focus", { direction = "right" })
rex.bind("ctrl+a>r", "client.config.reload")

-- iTerm2 (GlobalKeyMap): shift+enter sends a newline
rex.bind("shift+enter", "pane.send_key", { key = "ctrl+j" })

-- rexboard: agent board popup on ctrl+a>b (rexboard.lua beside this file).
require("rexboard")

-- rex-teams skill (make/claude.mk): let Rex resume its postman after a restart.
rex.set("resume.trust.rex-teams", {
  command = { "rex", "do", rex.match.under(os.getenv("HOME") .. "/.claude/skills/rex-teams/scripts") },
  flags = { ["--args"] = { "keep", values = 1 } },
})

-- Plugins, via Amber (github.com/rawnly/amber). After adding one, run `amber install`.
local home = os.getenv("HOME")

local function exists(path)
  local f = io.open(path)
  if f then
    f:close()
  end
  return f ~= nil
end

-- rex-obsidian: use the dev clone when it exists, else the latest 0.x release.
local obsidian = { "sudovinh/rex-obsidian", version = "^0.1.0", opts = {} }
local obsidian_dev = home .. "/code/sudovinh/rex-obsidian"
if exists(obsidian_dev .. "/init.lua") then
  obsidian = { "sudovinh/rex-obsidian", path = obsidian_dev, opts = {} }
end

-- rex-roar: palette actions for the menu bar app (the app comes from nix-darwin).
local roar = { "sudovinh/rex-roar", version = "^0.3.0", opts = {} }
local roar_dev = home .. "/code/sudovinh/rex-roar"
if exists(roar_dev .. "/init.lua") then
  roar = { "sudovinh/rex-roar", path = roar_dev, opts = {} }
end

local ok, amber = pcall(dofile, home .. "/.local/share/rex/amber/amber.lua")
if ok then
  amber.setup({ plugins = { obsidian, roar } })
else
  rex.log("error", "amber: " .. tostring(amber))
end
