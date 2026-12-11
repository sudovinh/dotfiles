-- rexboard popup: ctrl+a then b opens the agent board over the current window.
-- Adapted from github.com/vanducng/rexboard/blob/main/examples/rex/rexboard.lua.
-- The popup closes on a jump, q or esc; errors wait for enter. Install: modules/homebrew/default.nix.

local KEY = "ctrl+a>b"
local BOUNDS = { 0.08, 0.08, 0.84, 0.84 } -- x, y, width, height as a share of the window

-- Rex's server may not have Homebrew on PATH, so prefer the full path when it exists.
local BIN = "rexboard"
for _, path in ipairs({ "/opt/homebrew/bin/rexboard", "/usr/local/bin/rexboard" }) do
  local f = io.open(path)
  if f then
    f:close()
    BIN = path
    break
  end
end

-- Runs the board, shows stderr until enter, and re-zooms $2 unless the board jumped.
local RUN = [==[
sid=$1 zoomed=$2
shift 2
err=$(mktemp)
"$@" 2>"$err"
code=$?
if [ -s "$err" ]; then
  cat "$err"
  printf '\npress enter to close '
  read -r _
fi
rm -f "$err"
if [ "$code" != 0 ] && [ -n "$zoomed" ]; then
  "${REX_BIN_DIR:+$REX_BIN_DIR/}rex" api call -s "$sid" session.zoom_block "{\"block_id\":\"$zoomed\",\"zoom\":true}" >/dev/null 2>&1
fi
]==]

local function window_of(view, block_id)
  for _, window in ipairs(view.windows or {}) do
    for _, layer in ipairs(window.layers or {}) do
      for _, block in ipairs(layer.blocks or {}) do
        if block.block_id == block_id then
          return window
        end
      end
    end
  end
end

rex.action({
  name = "rexboard",
  title = "rexboard popup",
  run = function(ctx)
    local view, err = rex.session.view({})
    if view == nil then
      error(err, 0)
    end
    local window = window_of(view, ctx.block_id)
    if window == nil then
      error("rexboard: the pane is in no window", 0)
    end
    local zoomed = window.zoomed_block_id
    if type(zoomed) ~= "string" then
      zoomed = ""
    end
    local _, failed = rex.session.new_layer({
      window_id = window.window_id,
      bounds = BOUNDS,
      focus = true,
      layout = rex.layout.block({
        flavor = "com.superlogical.terminal.shell",
        options = {
          command = { "sh", "-c", RUN, "rexboard", view.session_id, zoomed, BIN, "board", "--once" },
          shell = "none",
        },
      }),
    })
    if failed ~= nil then
      error(failed, 0)
    end
  end,
})

rex.bind(KEY, "rexboard")
