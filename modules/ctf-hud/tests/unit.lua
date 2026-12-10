-- Unit tests for the CTF HUD, run in the client's own sandbox by
-- tests/run.sh (`oss-pack run` on a test pack whose entry is this file,
-- with the pack's scripts beside it: main.lua as hud.lua, and layouts.lua).
-- A failure is a runtime error, so `oss-pack run` exits 1.

local L = require('layouts')

local passed = 0
local function check(cond, what)
  if not cond then error('FAIL: ' .. what, 2) end
  passed = passed + 1
end
local function eq(a, b, what)
  check(a == b, what .. ': expected ' .. tostring(b) .. ', got ' .. tostring(a))
end

-- ---- layouts.pick: the zone's choice, or the first layout --------------------------

eq(L.DEFAULT, 'classic', 'the default is the first layout')
eq(#L.IDS, 3, 'three layouts')
eq(L.pick(nil), 'classic', 'no settings (old client or zone)')
eq(L.pick({}), 'classic', 'settings without a layout')
eq(L.pick('minimal'), 'classic', 'settings that are not a table')
eq(L.pick({ ['feature.layout'] = 'wide' }), 'classic', 'an id this pack does not know')
eq(L.pick({ ['feature.layout'] = '' }), 'classic', 'an empty id')
eq(L.pick({ ['feature.layout'] = 'Minimal' }), 'classic', 'ids are exact')
eq(L.pick({ layout = 'minimal' }), 'classic', 'only the feature. key counts')
for _, id in ipairs(L.IDS) do
  eq(L.pick({ ['feature.layout'] = id, other = 'x' }), id, 'the zone picks ' .. id)
end

-- ---- layouts.plan: every box on the screen ------------------------------------------

local SCREENS = { { 640, 480 }, { 1024, 768 }, { 1920, 1080 } }

local function inside(b, w, h, what)
  check(b.x >= 0 and b.y >= 0 and b.x + (b.w or 0) <= w and b.y + (b.h or 0) <= h,
    what .. ' on a ' .. w .. 'x' .. h .. ' screen')
end

for _, s in ipairs(SCREENS) do
  local w, h = s[1], s[2]
  for _, id in ipairs(L.IDS) do
    local P = L.plan(id, w, h)
    local name = id .. ' '
    eq(P.id, id, name .. 'plan id')
    inside(P.top, w, h, name .. 'top')
    inside(P.clock, w, h, name .. 'clock')
    inside(P.score, w, h, name .. 'score')
    check(P.flags.y >= P.top.y + P.top.h, name .. 'flags under the top')
    check(P.banner.y + P.banner.h <= h, name .. 'banner on screen')
    for n = 1, 6 do
      local slots = L.flag_slots(P, n, w)
      eq(#slots, n, name .. n .. ' flag slots')
      for i, b in ipairs(slots) do
        inside(b, w, h, name .. 'flag ' .. i .. ' of ' .. n)
        if i > 1 then check(b.x >= slots[i - 1].x + slots[i - 1].w, name .. 'flags do not overlap') end
      end
    end
  end
  eq(L.plan('wide', w, h).id, 'classic', 'an unknown plan is classic')
end

-- Each layout puts things in its own place.
local c, m, b = L.plan('classic', 1024, 768), L.plan('minimal', 1024, 768), L.plan('big-score', 1024, 768)
check(c.panel and b.panel and not m.panel, 'minimal has no panel')
check(m.top.x > 1024 / 2, 'minimal sits on the right')
check(c.objective and not m.objective and not b.objective, 'only classic shows the objective')
check(b.score.scale > c.score.scale and c.score.scale >= m.score.scale, 'big-score has the biggest score')
check(m.flags.compact and not c.flags.compact, 'minimal flags are compact')

-- ---- the HUD itself: which layout it draws, and drawing each ------------------------

local SETTINGS                      -- what the stubbed oss.settings() returns
local real_settings = oss.settings
oss.settings = nil                  -- first, a client without pack settings
local printed = {}
local real_print = print
print = function(s) printed[#printed + 1] = s end
require('hud')
on_load()
print = real_print
check(printed[1] and printed[1]:find('layout classic', 1, true), 'without oss.settings it draws classic')

-- A fake ui that records what is drawn.
local function fake_ui(w, h)
  local ui = { width = w, height = h, calls = {} }
  local function rec(kind) return function(...) ui.calls[#ui.calls + 1] = { kind, ... } end end
  ui.image, ui.text = rec('image'), rec('text')
  ui.text_width = function(t, o) return #t * 11 * ((o and o.scale) or 1) end
  ui.from_world = function(x, y) return x - 8192 + w / 2, y - 8192 + h / 2 end
  return ui
end

local function enc16(v) return string.char(v % 256, math.floor(v / 256) % 256) end
local function enc32(v) return enc16(v % 65536) .. enc16(math.floor(v / 65536)) end
-- playing, round 1, 1:30 running down, two teams 3 - 1
on_ext(string.char(1, 2) .. enc16(1) .. enc32(90000) .. string.char(3, 4) .. 'Flag' .. string.char(2)
  .. enc16(0) .. enc32(3) .. enc16(1) .. enc32(1))
-- two flags, one carried far off screen
on_ext(string.char(4, 0, 1) .. enc16(0) .. enc16(8000) .. enc16(8192) .. string.char(0) .. enc16(0))
on_ext(string.char(4, 1, 1) .. enc16(1) .. enc16(12000) .. enc16(8192) .. string.char(1) .. enc16(0))
on_ext(string.char(2, 0) .. enc16(0xFFFF) .. enc16(3000) .. string.char(5) .. 'Hello')

local function draw(w, h)
  local ui = fake_ui(w, h)
  on_draw_hud(ui)
  local seen = { images = {}, texts = {} }
  for _, c in ipairs(ui.calls) do
    if c[1] == 'image' then
      local asset, x, y, iw, ih = c[2], c[3], c[4], c[5], c[6]
      seen.images[asset] = (seen.images[asset] or 0) + 1
      if asset ~= 'assets/img/arrow.png' then
        check(x >= 0 and y >= 0 and x + iw <= w and y + ih <= h, asset .. ' on screen')
      end
    else
      local x, y, t = c[2], c[3], c[4]
      seen.texts[#seen.texts + 1] = t
      check(x >= 0 and x <= w and y >= 0 and y < h, 'text "' .. t .. '" on screen')
    end
  end
  return seen
end

local function has_text(seen, t)
  for _, s in ipairs(seen.texts) do if s == t then return true end end
  return false
end

local function use(v)
  SETTINGS = v
  on_settings()
end
oss.settings = function() return SETTINGS end

local expect = {
  { nil, 'classic' },
  { { ['feature.layout'] = 'minimal' }, 'minimal' },
  { { ['feature.layout'] = 'big-score' }, 'big-score' },
  { { ['feature.layout'] = 'not-a-layout' }, 'classic' },
  { { ['feature.layout'] = 'classic' }, 'classic' },
}
for _, e in ipairs(expect) do
  use(e[1])
  for _, s in ipairs(SCREENS) do
    local seen = draw(s[1], s[2])
    local label = e[2] .. ' at ' .. s[1] .. 'x' .. s[2]
    eq(seen.images['assets/img/panel.png'] or 0, e[2] == 'minimal' and 0 or 1, label .. ': panel')
    eq(seen.images['assets/img/chip.png'], 2, label .. ': a chip per flag')
    eq(seen.images['assets/img/arrow.png'], 1, label .. ': an arrow to the carried flag')
    eq(seen.images['assets/img/banner.png'], 1, label .. ': the banner')
    check(has_text(seen, '3') and has_text(seen, '1') and has_text(seen, ' - '), label .. ': the score')
    check(has_text(seen, 'Hello'), label .. ': the banner text')
    eq(has_text(seen, 'Flag'), e[2] == 'classic', label .. ': the objective only in classic')
    eq(has_text(seen, 'THEIR FLAG') or has_text(seen, 'FREQ 1'), e[2] ~= 'minimal', label .. ': flag names')
  end
end

-- settings() returning nil, as a zone that sends none does
use(nil)
eq(#draw(1024, 768).texts > 0, true, 'nil settings still draw')

oss.settings = real_settings
real_print('ctf-hud unit tests: ' .. passed .. ' passed')
