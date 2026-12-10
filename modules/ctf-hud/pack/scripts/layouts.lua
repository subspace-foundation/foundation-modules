-- The CTF HUD's layouts: which one to draw, and where each puts things.
--
-- Pure: no `oss`, no drawing. main.lua asks it for a plan and draws by it,
-- and the unit tests (tests/unit.lua) check it in the same sandbox.
--
-- The ids and their order are the manifest's [[layout]] (pack-format 0.4.0):
-- the first is the default, drawn when nothing picked another and whenever
-- what was picked is not one of these.

local L = {}

L.IDS = { 'classic', 'minimal', 'big-score' }
L.DEFAULT = L.IDS[1]

-- The key the zone writes the chosen layout under (pack-settings 0.2.0).
L.KEY = 'feature.layout'

local KNOWN = {}
for _, id in ipairs(L.IDS) do KNOWN[id] = true end

-- The layout to draw, from oss.settings() (a table of string to string, or
-- nil): the zone's choice when it is one of ours, else the default.
function L.pick(settings)
  if type(settings) ~= 'table' then return L.DEFAULT end
  local v = settings[L.KEY]
  if type(v) == 'string' and KNOWN[v] then return v end
  return L.DEFAULT
end

-- Where a layout puts things on a screen w by h (pixels). Every box is
-- { x, y, w, h }:
--   top      the score block (the panel, when the layout has one), or nil
--   panel    true when `top` has the panel image behind it
--   phase    { x, y } the phase and round text, or nil
--   clock    { x, y, scale, align }
--   score    { x, y, scale, align }: the score's anchor
--   objective { x, y } or nil
--   flags    { y, w, h, gap, compact }: the flag chips, in a centred row
--            (compact: the state only, no name)
--   banner   { y, h }
--   arrows   true: an arrow at the screen's edge toward a flag away from home
function L.plan(id, w, h)
  if id == 'minimal' then
    -- a small block in the top right corner; the flags under it, compact;
    -- no panel, no objective: as little over the game as it can
    local bw, bh = 168, 44
    local x, y = w - bw - 8, 8
    return {
      id = id,
      top = { x = x, y = y, w = bw, h = bh },
      panel = false,
      clock = { x = x + bw - 8, y = y + 6, scale = 1, align = 'right' },
      score = { x = x + 8, y = y + 6, scale = 1, align = 'left' },
      flags = { y = y + bh + 4, w = 120, h = 22, gap = 6, compact = true, right = w - 8 },
      banner = { y = math.floor(h * 0.25), h = 34 },
      arrows = true,
    }
  elseif id == 'big-score' then
    -- the score large in the middle at the top, for watching from far away;
    -- the clock under it, the flags under that
    local bw, bh = math.min(520, w - 16), 132
    local x, y = math.floor((w - bw) / 2), 8
    return {
      id = id,
      top = { x = x, y = y, w = bw, h = bh },
      panel = true,
      phase = { x = x + 14, y = y + 10 },
      score = { x = math.floor(w / 2), y = y + 24, scale = 4, align = 'center' },
      clock = { x = math.floor(w / 2), y = y + 84, scale = 2, align = 'center' },
      flags = { y = y + bh + 6, w = 196, h = 26, gap = 8, compact = false },
      banner = { y = y + bh + 6 + 26 + 16, h = 40 },
      arrows = true,
    }
  end
  -- classic: the panel at the top centre (phase, clock, score, objective),
  -- a chip for each flag under it
  local bw, bh = math.min(400, w - 16), 74
  local x, y = math.floor((w - bw) / 2), 8
  return {
    id = 'classic',
    top = { x = x, y = y, w = bw, h = bh },
    panel = true,
    phase = { x = x + 14, y = y + 10 },
    clock = { x = x + math.floor(bw / 2), y = y + 8, scale = 2, align = 'center' },
    score = { x = x + bw - 14, y = y + 10, scale = 1, align = 'right' },
    objective = { x = x + math.floor(bw / 2), y = y + 46 },
    flags = { y = y + bh + 6, w = 196, h = 26, gap = 8, compact = false },
    banner = { y = 150, h = 40 },
    arrows = true,
  }
end

-- The boxes of n flag chips by a plan, on a screen w wide: a row centred
-- on the screen, or, for a plan whose flags have `right`, ending there.
-- Chips shrink to fit when the row would not.
function L.flag_slots(plan, n, w)
  local f = plan.flags
  local cw, gap = f.w, f.gap
  local room = (f.right or w - 8) - 8
  if n > 0 and n * cw + (n - 1) * gap > room then
    cw = math.max(40, math.floor((room - (n - 1) * gap) / n))
  end
  local total = n * cw + math.max(0, n - 1) * gap
  local x0
  if f.right then x0 = f.right - total else x0 = math.floor((w - total) / 2) end
  local out = {}
  for i = 1, n do
    out[i] = { x = x0 + (i - 1) * (cw + gap), y = f.y, w = cw, h = f.h }
  end
  return out
end

return L
