-- WSW: Whisper Some Wishes - the small window: two tabs (Buffs, Portals), one row per player, "Ask next",
-- and the arrow over the player you ask. The Ask buttons are the game's own secure buttons, because only
-- a real click may target a player. Such buttons cannot change during a fight, so the window is closed in combat.
local ADDON, WSW = ...
local Core, T = WSW.Core, WSW.Theme
local L = function(...) return WSW.L(...) end

local Mini = {}
WSW.Mini = Mini
Mini.W, Mini.ROWS = 380, 6
local HEAD, INFO, ROW = 38, 28, 48
local ui = {}
Mini.ui = ui

local LABEL = { en = "EN", de = "DE" }
local function askLabel(lang, n) return n > 1 and L("Ask") .. " " .. LABEL[lang] or L("Ask|one") end

----------------------------------------------------------------------------------------------------
-- The arrow: only you see it
----------------------------------------------------------------------------------------------------

local ARROW, GLOW, LANDING = 84, 170, 0.4   -- sizes, and the seconds it takes to drop onto the player
function Mini.placeArrow()
  local a = ui.arrow
  if not a or not a.name then return end
  local plate = GetTime() < a.till and (a.test and Core.targetPlate() or not a.test and Core.plateOf(a.name))
  a:ClearAllPoints()
  if not plate then a:Hide() return end
  a:SetPoint("BOTTOM", plate, "TOP", 0, 4)
  if not a:IsShown() then a.from = GetTime() end
  a:Show()
end

-- colours and lights to choose from in Settings, Arrow
Mini.COLORS = {
  { "gold", "Gold", { 1, 0.84, 0 } }, { "red", "Red", { 1, 0.16, 0.12 } }, { "orange", "Orange", { 1, 0.5, 0.05 } },
  { "green", "Green", { 0.2, 1, 0.25 } }, { "cyan", "Light blue", { 0.2, 0.9, 1 } }, { "blue", "Blue", { 0.25, 0.45, 1 } },
  { "purple", "Purple", { 0.7, 0.3, 1 } }, { "pink", "Pink", { 1, 0.35, 0.8 } }, { "white", "White", { 1, 1, 1 } },
  { "class", "Class of the player" },
}
Mini.FLASHES = { { "none", "No light" }, { "steady", "Steady light" }, { "pulse", "Slow pulse" }, { "flash", "Fast flash" }, { "blink", "Blinking arrow" } }
function Mini.arrowColor(class)
  local key = Core.S().arrowColor
  if key == "class" then return T.classColor(class) end
  for _, c in ipairs(Mini.COLORS) do if c[1] == key then return c[3] end end
  return Mini.COLORS[1][3]
end

function Mini.newArrow(parent)
  local a = CreateFrame("Frame", nil, parent)
  a:SetSize(ARROW, ARROW)
  a.glow = a:CreateTexture(nil, "BACKGROUND")
  a.glow:SetTexture(T.MEDIA .. "glow")
  a.glow:SetBlendMode("ADD")
  a.t = a:CreateTexture(nil, "ARTWORK")          -- the arrow in grey, takes the colour
  a.t:SetTexture(T.MEDIA .. "arrow")
  a.edge = a:CreateTexture(nil, "OVERLAY")       -- its white and black outline
  a.edge:SetTexture(T.MEDIA .. "arrow-edge")
  a.edge:SetAllPoints(a.t)
  return a
end

-- one moment of the arrow: it drops down big, then bounces, with a light behind it
function Mini.drawArrow(a, class)
  local s, t = Core.S(), GetTime()
  local scale, flash = math.max(0.5, math.min(2, (tonumber(s.arrowSize) or 100) / 100)), s.arrowFlash
  local land = math.min(1, math.max(0, (t - a.from) / LANDING))
  local size = ARROW * scale * (1 + 1.2 * (1 - land) ^ 2)
  local y = 70 * (1 - land) ^ 2 + 16 * scale * math.abs(math.sin(t * 4.5))
  local c = Mini.arrowColor(class)
  local light = 0.5 + 0.5 * math.sin(t * 7)                                            -- "pulse"
  if flash == "flash" then light = (t * 2.5) % 1 < 0.5 and 1 or 0
  elseif flash == "steady" or flash == "blink" then light = 0.6 end
  a.t:SetSize(size, size)
  a.t:SetPoint("BOTTOM", a, "BOTTOM", 0, y)
  a.t:SetVertexColor(c[1], c[2], c[3])
  a.glow:SetShown(flash ~= "none")
  a.glow:SetPoint("CENTER", a, "BOTTOM", 0, y + size / 2)
  a.glow:SetSize(GLOW * scale * (0.85 + 0.3 * light), GLOW * scale * (0.85 + 0.3 * light))
  a.glow:SetVertexColor(c[1], c[2], c[3])
  a.glow:SetAlpha(flash == "flash" and light or 0.45 + 0.5 * light)
  a:SetAlpha(flash == "blink" and land == 1 and (t * 2) % 1 >= 0.6 and 0.12 or 1)
end

local function moveArrow(a)
  if GetTime() > a.till then a.name = nil a:Hide() return end
  Mini.drawArrow(a, a.class)
end

-- always = also when the arrow is switched off in the settings (a click on the class icon asks for it)
function Mini.markPlayer(name, always)
  if not always and not Core.S().arrow then return end
  local seen = Core.seen[name] or Core.asked()[name]
  return Mini.showArrow(name, 20, seen and seen.class)
end

-- the button in Settings: the arrow on whatever you target (players and creatures), for 5 seconds
function Mini.testArrow()
  local name, class = Core.targetName()
  if not name then WSW.say(L("Target somebody first.")) return end
  if not Mini.showArrow(name, 5, class, true) then
    WSW.say(L("Your target has no nameplate right now, and the arrow needs one. Go closer or switch on nameplates."))
  end
end

function Mini.showArrow(name, seconds, class, test)
  if Core.demo and not test and WSW.Tour.found(name, class) then return true end
  local a = ui.arrow
  if not a then
    a = Mini.newArrow(UIParent)
    a:SetFrameStrata("LOW")   -- behind the windows, so it never covers a button
    a:Hide()
    a:SetScript("OnUpdate", moveArrow)
    ui.arrow = a
  end
  a.name, a.till, a.from, a.class, a.test = name, GetTime() + seconds, GetTime(), class, test
  moveArrow(a)
  Mini.placeArrow()
  return a:IsShown()
end

----------------------------------------------------------------------------------------------------
-- Secure Ask buttons: the click targets the player (macro), then WSW marks and whispers
----------------------------------------------------------------------------------------------------

local function secureAsk(parent, name, w, h, kind)
  local b = T.button(parent, "", w, h, kind, name or true)
  b:RegisterForClicks("LeftButtonUp")
  b:SetAttribute("useOnKeyDown", false)
  b:SetAttribute("type1", "macro")
  b:SetAttribute("macrotext1", "")
  b:HookScript("PostClick", function(self)
    local a = self.ask
    if not a or Core.inCombat() then return end
    if Core.ask(a.name, a.key, self.lang) and not a.far then Mini.markPlayer(a.name) end
  end)
  return b
end

-- who this button asks for what; nil switches it off
local function arm(b, ask, lang)
  b.ask, b.lang = ask, lang
  b:SetAttribute("macrotext1", ask and not ask.far and not Core.demo and ("/targetexact " .. ask.name) or "")
  b:SetEnabledLook(ask ~= nil)
end

----------------------------------------------------------------------------------------------------
-- The window
----------------------------------------------------------------------------------------------------

local function savePos()
  local f = ui.frame
  local l, t, s = f:GetLeft(), f:GetTop(), f:GetScale()
  if l and t then Core.S().miniPos = { x = l * s, y = t * s } end
end
local function place()
  local f, p = ui.frame, Core.S().miniPos
  local s = math.max(0.6, math.min(1.5, (Core.S().miniScale or 100) / 100))
  f:SetScale(s)
  f:ClearAllPoints()
  if type(p) == "table" and p.x and p.y then f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", p.x / s, p.y / s)
  else f:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -260, -220) end
end
function Mini.resetPos() Core.S().miniPos = nil if ui.frame and not Core.inCombat() then place() end end

local function headTab(parent, key)
  local b = CreateFrame("Button", nil, parent)
  b:SetHeight(HEAD - 1)
  b.bg = b:CreateTexture(nil, "BACKGROUND") b.bg:SetAllPoints()
  b.line = b:CreateTexture(nil, "ARTWORK")
  b.line:SetHeight(2) b.line:SetPoint("BOTTOMLEFT") b.line:SetPoint("BOTTOMRIGHT")
  b.hl = T.hover(b)
  b.label = T.text(b, 13, "dim", "CENTER")
  b.label:SetPoint("CENTER")
  function b:SetOn(on)
    if on then T.solid(self.bg, "hov") T.solid(self.line, "gold") else self.bg:SetColorTexture(0, 0, 0, 0) end
    self.line:SetShown(on)
    T.setColor(self.label, on and "gold" or "dim")
  end
  b:SetScript("OnClick", function() Core.S().miniTab = key Mini.manual = true Mini.refresh() end)
  return b
end

-- the tooltip of a city: which mages the row counts, with their levels; the first one is asked next
local function cityTip(r)
  local p = r.city and Core.PORTAL[r.city]
  if not p then return nil end
  local mages, near = Core.mages(p.key)
  local lines = {}
  if #mages == 0 then lines[1] = L("No level %d mage near you", p.min) end
  for i, m in ipairs(mages) do
    if i == 1 and near > 0 then lines[#lines + 1] = T.color(L("Near you, asked in this order:"), "gold") end
    if i == near + 1 then lines[#lines + 1] = T.color(L("Somewhere in the city:"), "gold") end
    if i > 12 then lines[#lines + 1] = L("and %d more", #mages - 12) break end
    lines[#lines + 1] = T.classText(m.name, "MAGE") .. "  " .. Core.levelText(m.level)
  end
  return L("Portal: %s", L(p.name)), table.concat(lines, "\n")
end

-- a click on the class icon only shows where the player is: target and arrow, no whisper
local function findButton(r)
  local b = T.button(r, "", 28, 28, "flat", true)
  b:SetPoint("CENTER", r.icon, "CENTER", 0, 0)
  b:RegisterForClicks("LeftButtonUp")
  b:SetAttribute("useOnKeyDown", false)
  b:SetAttribute("type1", "macro")
  b:SetAttribute("macrotext1", "")
  b:HookScript("PostClick", function()
    if not r.who or Core.inCombat() then return end
    if not Mini.markPlayer(r.who, true) and not Core.demo then
      WSW.say(L("%s is not on your screen. Turn around: the arrow appears when you see them.", r.who))
    end
  end)
  T.tip(b, function()
    if not r.who then return nil end
    return L("Where is %s?", r.who), L("Click: targets them and shows the arrow for 20 seconds. Nothing is whispered.")
  end)
  return b
end

local function newRow(parent)
  local r = CreateFrame("Frame", nil, parent)
  r:SetHeight(ROW)
  r.icon = T.classIcon(r, 22)
  r.icon:SetPoint("LEFT", 11, 0)
  r.find = findButton(r)
  r.name = T.text(r, 13, "ink")
  r.what = T.text(r, 11.5, "dim")
  r.line = r:CreateTexture(nil, "BORDER")
  r.line:SetHeight(1) r.line:SetPoint("BOTTOMLEFT") r.line:SetPoint("BOTTOMRIGHT")
  r.line:SetColorTexture(1, 1, 1, 0.06)
  r.x = T.button(r, "x", 20, 24, "quiet")
  r.x.under:Hide()
  r.x:SetPoint("RIGHT", -6, 0)
  r.x:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  r.x.onClick = function(self, button)
    local name, class = r.who, r.class
    if not name then return end
    if button == "RightButton" then
      T.popMenu(self, L("Hide %s", name), {
        { L("For 1 hour"), function() Core.ignore(name, "hour", class) end },
        { L("Today"), function() Core.ignore(name, "today", class) end },
        { L("Always"), function() Core.ignore(name, "always", class) end },
      })
    else Core.ignore(name, "hour", class) end
  end
  T.tip(r.x, function() return L("Hide this player"), L("Click: hide in WSW for 1 hour. Right-click: choose how long. Bring players back in Settings, Hidden players.") end)
  r.ask = { secureAsk(r, nil, 62, 24), secureAsk(r, nil, 62, 24) }
  T.tip(r, function() return cityTip(r) end)
  for _, b in ipairs(r.ask) do T.tip(b, function() return cityTip(r) end) end
  return r
end

function Mini.create()
  if ui.frame then return end
  local f = T.box(UIParent, "win", "edge")
  ui.frame = f
  f:SetSize(Mini.W, 160)
  f:SetFrameStrata("MEDIUM")
  f:SetToplevel(true)
  f:SetClampedToScreen(true)
  f:SetMovable(true)
  f:EnableMouse(true)
  f:Hide()
  place()
  f:SetScript("OnHide", function() T.closeMenu() end)
  -- Escape closes an open menu first, then the big window, then this one
  T.onEscape(f, 3, function() if not Core.inCombat() then Mini.show(false) end end, function() return Core.S().miniEscape end, true)

  local top = T.box(f, "head")
  ui.top = top
  top:SetPoint("TOPLEFT", 1, -1) top:SetPoint("TOPRIGHT", -1, -1)
  top:SetHeight(HEAD)
  top.line = T.tex(top, "line", "BORDER")
  top.line:SetHeight(1) top.line:SetPoint("BOTTOMLEFT") top.line:SetPoint("BOTTOMRIGHT")
  top:EnableMouse(true)
  top:RegisterForDrag("LeftButton")
  top:SetScript("OnDragStart", function() if not Core.inCombat() then f:StartMoving() ui.moving = true end end)
  top:SetScript("OnDragStop", function() if ui.moving then ui.moving = nil f:StopMovingOrSizing() savePos() place() end end)
  local logo = top:CreateTexture(nil, "ARTWORK")
  logo:SetTexture(T.MEDIA .. "Logo")
  logo:SetSize(28, 28)
  logo:SetPoint("LEFT", 10, 0)
  ui.tabs = { buffs = headTab(top, "buffs"), portals = headTab(top, "portals") }
  ui.tabs.buffs:SetPoint("LEFT", logo, "RIGHT", 8, 0)
  ui.tabs.portals:SetPoint("LEFT", ui.tabs.buffs, "RIGHT", 0, 0)
  ui.only = T.text(top, 14, "gold")          -- instead of the tabs, when buffs or portals are switched off
  ui.only:SetPoint("LEFT", logo, "RIGHT", 12, 0)
  ui.close = T.closeButton(top, 20)
  ui.close:SetPoint("RIGHT", -9, 0)
  ui.close.onClick = function() Mini.dismissed, Mini.manual = true, nil f:Hide() end
  T.tip(ui.close, function() return L("Close"), L("Open it again with /wsw or the minimap button.") end)
  ui.gear = CreateFrame("Button", nil, top)
  ui.gear:SetSize(20, 20)
  ui.gear:SetPoint("RIGHT", ui.close, "LEFT", -10, 0)
  ui.gear.t = ui.gear:CreateTexture(nil, "ARTWORK")
  ui.gear.t:SetTexture(T.MEDIA .. "gear")
  ui.gear.t:SetAllPoints()
  T.paint(function() ui.gear.t:SetVertexColor(T.rgb("dim")) end)
  T.hover(ui.gear)
  ui.gear:SetScript("OnClick", function() WSW.UI.show(true) end)
  T.tip(ui.gear, function() return L("Buffs, sentences and settings"), L("Opens the big WSW window.") end)

  ui.info = T.text(f, 12, "dim")
  ui.info:SetPoint("TOPLEFT", 12, -HEAD - 9)
  ui.info:SetPoint("RIGHT", f, "RIGHT", -12, 0)
  ui.rows = {}
  for i = 1, Mini.ROWS do ui.rows[i] = newRow(f) end
  ui.empty = T.wrap(T.text(f, 12, "ink"), Mini.W - 24)
  ui.empty:SetJustifyV("TOP")
  ui.names = T.button(f, "", nil, 24, "btn")
  ui.names.onClick = function() Core.setNames(true) end
  ui.more = T.text(f, 11.5, "dim")

  -- the footer. The two "Ask next" buttons have names, because the key bindings click them (also while hidden)
  ui.nextLabel = T.text(f, 13, "ink")
  ui.next = { en = secureAsk(f, "WSWAskNextEN", 58, 24, "go"), de = secureAsk(f, "WSWAskNextDE", 58, 24, "go") }
  for _, lang in ipairs({ "en", "de" }) do
    ui.next[lang].lang = lang
    T.tip(ui.next[lang], function() return L("Ask next"), L("Targets the next player, shows an arrow over them and whispers. You can set a key for this in the game's key bindings.") end)
  end
  ui.search = T.button(f, "", nil, 24, "go")
  ui.search.onClick = function() Core.searchCity() end
  T.tip(ui.search, function() return L("Search the whole city"), L("Looks for mages in your zone with one /who search. The game allows only one every few seconds.") end)
end

----------------------------------------------------------------------------------------------------
-- What the window shows
----------------------------------------------------------------------------------------------------

local function statusText(r)
  if r.state == "gave" then
    if Core.PORTAL[r.key] then return L("Portal taken"), "up" end
    return L("Gave you %s", L(Core.BUFF[r.rec.gaveKey or r.key].name)), "up"
  elseif r.state == "reply" then return L("Replied. Look at your chat"), "mid" end
  local m = math.floor((Core.now() - r.rec.t) / 60)
  return m < 1 and L("Asked just now") or L("Asked %d min ago", m), "dim"
end

local function setRow(r, d, langs, y)
  r.who, r.class, r.city = d.city == nil and d.name or nil, d.class, d.city
  r:ClearAllPoints()
  r:SetPoint("TOPLEFT", ui.frame, "TOPLEFT", 1, -y)
  r:SetPoint("RIGHT", ui.frame, "RIGHT", -1, 0)
  local x = d.city and 12 or 42
  r.icon:SetShown(not d.city)
  if not d.city then r.icon:Set(d.class) end
  r.find:SetShown(not d.city)
  r.find:SetAttribute("macrotext1", r.who and Core.seen[r.who] and not Core.demo and ("/targetexact " .. r.who) or "")
  r.x:SetShown(not d.city)
  local dim = d.state == "wait" or d.state == "reply"
  r.icon:SetAlpha(dim and 0.45 or 1)
  r.name:SetAlpha(dim and 0.55 or 1)
  r.name:SetText(d.city and L(d.name) .. T.color("  Lv " .. d.min .. "+", "dim") or T.classText(d.name, d.class))
  r.what:SetText(d.what)
  T.setColor(r.what, d.color or "dim")
  local right = d.city and -10 or -30
  for i = 1, 2 do
    local b, lang = r.ask[i], langs[i]
    local on = d.askable and lang ~= nil
    b:SetShown(on and true or false)
    arm(b, on and d.ask or nil, lang)
    if on then
      b:SetLabel(askLabel(lang, #langs))
      b:ClearAllPoints()
      b:SetPoint("RIGHT", r, "RIGHT", right - (#langs - i) * 67, 0)
    end
  end
  local room = d.askable and (#langs * 67 + 4) or 4
  for _, t in ipairs({ r.name, r.what }) do t:ClearAllPoints() t:SetWidth(Mini.W - 2 - x + right - room) end
  r.name:SetPoint("TOPLEFT", x, -9)
  r.what:SetPoint("TOPLEFT", x, -26)
  r:Show()
end

local function hideRows(from)
  for i = from, Mini.ROWS do ui.rows[i]:Hide() ui.rows[i].who = nil for _, b in ipairs(ui.rows[i].ask) do arm(b, nil) end end
end

local function sameOrder(list)
  for i = 1, Mini.ROWS do
    local d, r = list[i], ui.rows[i]
    local a = r.ask[1].ask
    local now, new = r:IsShown() and a and a.name or nil, d and d.ask and d.ask.name or nil
    if now ~= new then return false end
  end
  return true
end

-- Ask next follows the first player in the list, also while the window is closed (key binding)
local function armNext(cands)
  for lang, b in pairs(ui.next) do
    arm(b, Core.S()[lang == "de" and "askDE" or "askEN"] and cands[1] or nil, lang)
  end
end

function Mini.refresh(auto)
  T.syncEscape()   -- the setting "Close with Escape" may have changed
  local f = ui.frame
  if not f or Core.inCombat() then return end
  local cands = Core.buffCandidates()
  Mini.cands = cands
  if not f:IsShown() then armNext(cands) return end
  local langs = Core.langs()
  local tab = Core.S().miniTab == "portals" and "portals" or "buffs"
  local both = Core.on("buffs") and Core.on("portals")
  if not both then tab = Core.on("buffs") and "buffs" or "portals" end
  local list = {}
  if tab == "buffs" then
    for _, c in ipairs(cands) do
      list[#list + 1] = { name = c.name, class = c.class, what = Core.levelText(c.level) .. ", " .. L(Core.BUFF[c.key].name), askable = true, ask = c }
    end
  else
    for _, p in ipairs(Core.cities()) do
      if Core.wantsCity(p.key) then
        local m, near, busy = Core.mages(p.key)
        local what
        -- their levels, the one who is asked next first
        local lv = {}
        for i = 1, math.min(near, 3) do lv[i] = m[i].level end
        if near > 3 then lv[4] = "..." end
        lv = "Lv " .. table.concat(lv, ", ")
        if near == 1 then what = L("1 mage near you") .. ": " .. lv elseif near > 1 then what = L("%d mages near you", near) .. ": " .. lv
        elseif #m == 0 then what = busy > 0 and L("The mage near you is busy") or L("No level %d mage near you", p.min) end
        if #m > near then
          what = near > 0 and L("%d near you", near) .. ": " .. lv .. ", " .. L("%d in the city", #m - near) or L("%d mages in the city", #m - near)
        end
        list[#list + 1] = { name = p.name, min = p.min, city = p.key, what = what, askable = true, ask = m[1] }
      end
    end
  end
  local asked = Core.askedRows(tab)
  -- the list must not jump under the mouse: wait up to 3 seconds when a click may be on its way
  if auto and f:IsMouseOver() and ui.lastTab == tab and not sameOrder(list) and GetTime() - (ui.drawn or 0) < 3 then return end
  armNext(cands)
  ui.lastTab, ui.drawn = tab, GetTime()
  for _, a in ipairs(asked) do
    local what, color = statusText(a)
    if tab == "portals" then what = L(Core.PORTAL[a.key].name) .. ": " .. what end
    if (a.level or 0) > 0 then what = Core.levelText(a.level) .. ", " .. what end
    list[#list + 1] = { name = a.name, class = a.class, what = what, color = color, state = a.state }
  end

  for key, b in pairs(ui.tabs) do
    b.label:SetText(L(key == "buffs" and "Buffs" or "Portals"))
    b:SetWidth(math.floor((b.label:GetStringWidth() or 40) + 28))
    b:SetOn(key == tab)
    b:SetShown(both)
  end
  ui.only:SetShown(not both)
  ui.only:SetText(L(tab == "buffs" and "Buffs" or "Portals"))
  local blocked = Core.chatBlocked()
  local missing = Core.missing()
  local info
  if blocked then info = L("The game does not let addons whisper here.")
  elseif tab == "portals" then info = L("Where do you want to go?")
  elseif #missing == 0 then info = L("You have all your buffs.")
  elseif #missing == 1 then info = L("1 buff missing: %s", L(missing[1].name))
  else info = L("%d buffs missing", #missing) end
  ui.info:SetText(info)
  T.setColor(ui.info, blocked and "red" or #missing == 0 and tab == "buffs" and "up" or "dim")

  local y = HEAD + INFO
  local shown = math.min(#list, Mini.ROWS)
  for i = 1, shown do setRow(ui.rows[i], list[i], langs, y) y = y + ROW end
  hideRows(shown + 1)
  ui.more:SetShown(#list > shown)
  if #list > shown then
    ui.more:SetText(L("and %d more", #list - shown))
    ui.more:ClearAllPoints() ui.more:SetPoint("TOPLEFT", 12, -y - 6)
    y = y + 22
  end
  -- nobody to ask: say what helps
  local none = tab == "buffs" and #list == 0 and #missing > 0
  local names = Core.namesOn() or Core.demo ~= nil
  ui.empty:SetShown(none or not names)
  ui.names:SetShown(not names)
  if none or not names then
    ui.empty:SetText(names and Core.tooLowNear() and L("Only players below level %d can give you these right now. You set this level in Settings, Asking.", Core.S().minLevel)
      or names and Core.busyNear() and L("Players who can help are busy at the bank or a similar place. WSW waits until they are done.")
      or names and L("Nobody near you can give you these right now. WSW keeps looking.")
      or L("WSW finds players by the names over their heads. They are switched off."))
    ui.empty:ClearAllPoints() ui.empty:SetPoint("TOPLEFT", 12, -y - 4)
    y = y + 42
    if not names then
      ui.names:SetLabel(L("Show player names"), true)
      ui.names:ClearAllPoints() ui.names:SetPoint("TOPLEFT", 12, -y)
      y = y + 32
    end
  end
  -- the footer
  local foot = tab == "buffs" and #cands > 0
  local two = #langs == 2
  ui.nextLabel:SetShown(foot and two)
  for _, lang in ipairs({ "en", "de" }) do ui.next[lang]:SetShown(false) end
  if foot then
    y = y + 9
    for i, lang in ipairs(langs) do
      local n = ui.next[lang]
      n:ClearAllPoints()
      if two then
        n:SetSize(58, 24)
        n:SetLabel(LABEL[lang])
        n:SetPoint("TOPRIGHT", ui.frame, "TOPRIGHT", -11 - (2 - i) * 64, -y)
      else
        n:SetSize(Mini.W - 24, 26)
        n:SetLabel(L("Ask next"))
        n:SetPoint("TOPLEFT", 12, -y)
      end
      n:Show()
    end
    if two then
      ui.nextLabel:SetText(L("Ask next"))
      ui.nextLabel:ClearAllPoints() ui.nextLabel:SetPoint("TOPLEFT", 12, -y - 6)
    end
    y = y + (two and 33 or 35)
  end
  ui.search:SetShown(tab == "portals")
  if tab == "portals" then
    ui.search:SetLabel(Core.searching() and L("Searching...") or L("Search the whole city"), true)
    ui.search:SetEnabledLook(not Core.searching())
    ui.search:ClearAllPoints() ui.search:SetPoint("TOPLEFT", 12, -y - 9)
    y = y + 42
  end
  f:SetHeight(y + (foot and 0 or 4))
end

----------------------------------------------------------------------------------------------------
-- Opening and closing by itself
----------------------------------------------------------------------------------------------------

function Mini.show(v)
  if not ui.frame then return end
  if Core.inCombat() then WSW.say(L("Not in combat. Try again after the fight.")) return end
  if v == nil then v = not ui.frame:IsShown() end
  Mini.manual, Mini.dismissed = v or nil, (not v) or nil
  ui.frame:SetShown(v)
  Mini.refresh()
end

-- once a second
function Mini.tick()
  if not ui.frame or Core.inCombat() then return end
  local f, s = ui.frame, Core.S()
  local missing = #Core.missing()
  if missing == 0 then Mini.dismissed = nil end
  if s.setupDone and not Mini.manual then
    local cands = #Core.buffCandidates()
    local rows = #Core.askedRows("buffs")
    local city = Core.inCity()
    local ok = s.open == "always" or s.open == "city" and city
    local want = ok and not Mini.dismissed and not Core.chatBlocked()
      and (cands > 0 or rows > 0 or (f:IsShown() and city and missing > 0))
    if want and not f:IsShown() and cands > 0 then s.miniTab = "buffs" f:Show()
    elseif not want and f:IsShown() then f:Hide() end
  end
  Mini.refresh(true)
end

-- a fight starts: the secure buttons are emptied and the window goes away, and comes back afterwards
function Mini.combat(on)
  if not ui.frame then return end
  if on then
    T.closeMenu()
    ui.back = ui.frame:IsShown()
    WSW.Tour.combat(true)
    if ui.moving then ui.moving = nil ui.frame:StopMovingOrSizing() savePos() end
    for _, b in pairs(ui.next) do arm(b, nil) end
    ui.frame:Hide()
  else
    if ui.back and not Mini.dismissed then ui.frame:Show() end
    ui.back = nil
    Mini.refresh()
    WSW.Tour.combat(false)
  end
end

function Mini.apply()
  if not ui.frame or Core.inCombat() then return end
  place()
  Mini.refresh()
end
