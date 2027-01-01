-- WSW: Whisper Some Wishes - the big window: Buffs, Portals, Sentences ... Settings, the first start and the minimap
-- button. It looks and works like the DSD window. The Settings tab is in WSW_Settings.lua.
local ADDON, WSW = ...
local Core, T = WSW.Core, WSW.Theme
local L = function(...) return WSW.L(...) end

local UI = {}
WSW.UI = UI
local ui = {}
UI.ui = ui
UI.W, UI.H, UI.TOP_H = 900, 560, 46
UI.pages, UI.activeTab = {}, "buffs"

function WSW.say(msg)
  if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("|cffffd100WSW:|r " .. tostring(msg)) end
end

local TABS = { { "buffs", "Buffs" }, { "portals", "Portals" }, { "sentences", "Sentences" } }

----------------------------------------------------------------------------------------------------
-- The window
----------------------------------------------------------------------------------------------------

local function tabButton(parent, key)
  local b = CreateFrame("Button", nil, parent)
  b:SetHeight(UI.TOP_H - 1)
  b.bg = b:CreateTexture(nil, "BACKGROUND") b.bg:SetAllPoints()
  b.line = b:CreateTexture(nil, "ARTWORK")
  b.line:SetHeight(2) b.line:SetPoint("BOTTOMLEFT") b.line:SetPoint("BOTTOMRIGHT")
  b.label = T.text(b, 13.5, "dim", "CENTER")
  b.label:SetPoint("CENTER")
  b.hl = T.hover(b)
  function b:SetOn(on)
    self.on = on
    if on then T.solid(self.bg, "hov") T.solid(self.line, "gold") else self.bg:SetColorTexture(0, 0, 0, 0) end
    self.line:SetShown(on and true or false)
    T.setColor(self.label, on and "gold" or "dim")
  end
  function b:SetLabel(t)
    self.label:SetText(t)
    self:SetWidth(math.floor((self.label:GetStringWidth() or 40) + 26))
  end
  b:SetScript("OnClick", function() UI.selectTab(key) end)
  T.paint(function() b:SetOn(b.on) end)
  return b
end

function UI.create()
  if ui.frame then return end
  local f = CreateFrame("Frame", "WSWMainFrame", UIParent)
  ui.frame = f
  f:SetSize(UI.W, UI.H)
  f:SetFrameStrata("HIGH")
  f:SetToplevel(true)
  f:SetClampedToScreen(true)
  f:SetMovable(true)
  f:EnableMouse(true)
  f:Hide()
  f.bg = f:CreateTexture(nil, "BACKGROUND")
  f.bg:SetAllPoints()
  T.paint(function() T.solid(f.bg, "win") end)
  T.border(f, "edge")
  f.shadow = f:CreateTexture(nil, "BACKGROUND", nil, -8)
  f.shadow:SetPoint("TOPLEFT", -6, 6) f.shadow:SetPoint("BOTTOMRIGHT", 6, -10)
  f.shadow:SetColorTexture(0, 0, 0, 0.45)
  local pos = Core.S().pos
  if type(pos) == "table" and pos.p then f:SetPoint(pos.p, UIParent, pos.rp or pos.p, pos.x or 0, pos.y or 0)
  else f:SetPoint("CENTER", UIParent, "CENTER", 0, 40) end
  f:SetScript("OnHide", function() T.closeMenu() end)
  T.onEscape(f, 2, function() f:Hide() end)

  local top = T.box(f, "head")
  ui.top = top
  top:SetPoint("TOPLEFT", 1, -1) top:SetPoint("TOPRIGHT", -1, -1)
  top:SetHeight(UI.TOP_H)
  top.line = T.tex(top, "line", "BORDER")
  top.line:SetHeight(1) top.line:SetPoint("BOTTOMLEFT") top.line:SetPoint("BOTTOMRIGHT")
  top:EnableMouse(true)
  top:RegisterForDrag("LeftButton")
  top:SetScript("OnDragStart", function() f:StartMoving() end)
  top:SetScript("OnDragStop", function()
    f:StopMovingOrSizing()
    local p, _, rp, x, y = f:GetPoint()
    Core.S().pos = { p = p, rp = rp, x = x, y = y }
  end)
  local logo = top:CreateTexture(nil, "ARTWORK")
  logo:SetTexture(T.MEDIA .. "Logo")
  logo:SetSize(32, 32)
  logo:SetPoint("LEFT", 8, 0)
  ui.tabs = {}
  local prev = logo
  for i, t in ipairs(TABS) do
    local b = tabButton(top, t[1])
    b:SetPoint("LEFT", prev, "RIGHT", i == 1 and 10 or 0, 0)
    ui.tabs[t[1]], prev = b, b
  end
  ui.close = T.closeButton(top, 22)
  ui.close:SetPoint("RIGHT", -10, 0)
  ui.close.onClick = function() f:Hide() end
  T.tip(ui.close, function() return L("Close"), L("Open again with the minimap button (right-click) or /wsw settings.") end)
  ui.tabs.settings = tabButton(top, "settings")
  ui.tabs.settings:SetPoint("RIGHT", ui.close, "LEFT", -8, 0)

  ui.body = CreateFrame("Frame", nil, f)
  ui.body:SetPoint("TOPLEFT", top, "BOTTOMLEFT", 0, 0)
  ui.body:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -1, 1)
  for _, t in ipairs({ "buffs", "portals", "sentences", "settings", "first" }) do
    local p = CreateFrame("Frame", nil, ui.body)
    p:SetAllPoints()
    p:Hide()
    UI.pages[t] = p
  end
  UI.buildBuffs(UI.pages.buffs)
  UI.buildPortals(UI.pages.portals)
  UI.buildSentences(UI.pages.sentences)
  WSW.Settings.build(UI.pages.settings)
  UI.buildFirst(UI.pages.first)
  Core.onChange(function() UI.refresh() WSW.Mini.refresh() end)
  UI.applySettings()
end

-- a tab of something that is switched off is not shown
local function tabOn(key) return key ~= "buffs" and key ~= "portals" or Core.on(key) end

function UI.selectTab(name)
  if not UI.pages[name] or ui.first then return end
  if not tabOn(name) then name = name == "buffs" and "portals" or "buffs" end
  T.closeMenu()
  UI.activeTab = name
  for key, p in pairs(UI.pages) do p:SetShown(key == name) end
  UI.refresh()
end

function UI.show(v)
  if not ui.frame then return end
  if v == nil then v = not ui.frame:IsShown() end
  ui.frame:SetShown(v)
  if v then if Core.S().setupDone then ui.first = nil UI.selectTab(UI.activeTab) else UI.startFirst() end end
end

local refreshing = false
function UI.refresh()
  if not ui.frame or not ui.frame:IsShown() or refreshing then return end
  refreshing = true
  local ok, err = pcall(function()
    if not ui.first and not tabOn(UI.activeTab) then
      UI.pages[UI.activeTab]:Hide()
      UI.activeTab = UI.activeTab == "buffs" and "portals" or "buffs"
      UI.pages[UI.activeTab]:Show()
    end
    local x = 50
    for _, t in ipairs(TABS) do
      local b = ui.tabs[t[1]]
      b:SetLabel(L(t[2]))
      b:ClearAllPoints()
      b:SetPoint("LEFT", ui.top, "LEFT", x, 0)
      if tabOn(t[1]) then x = x + b:GetWidth() end
    end
    ui.tabs.settings:SetLabel(L("Settings"))
    for key, b in pairs(ui.tabs) do b:SetShown(not ui.first and tabOn(key)) b:SetOn(key == UI.activeTab) end
    UI.pages[ui.first and "first" or UI.activeTab]:Refresh()
  end)
  refreshing = false
  if not ok and WSW.debug then error(err) end
end

function UI.applySettings()
  local s = Core.S()
  T.setLook(s.look)
  if ui.frame then ui.frame:SetScale(math.max(0.6, math.min(1.5, (s.uiScale or 100) / 100))) end
  UI.applyMinimap()
  UI.refresh()
  WSW.Mini.apply()
end

----------------------------------------------------------------------------------------------------
-- Buffs: what you need, extras, and what does nothing for you
----------------------------------------------------------------------------------------------------

local ROLES = { "auto", "melee", "caster" }

function UI.buildBuffs(page)
  page.title, page.desc = T.heading(page)
  page.title:SetPoint("TOPLEFT", 14, -12)
  page.heads, page.cards = {}, {}
  for i = 1, 3 do page.heads[i] = T.text(page, 13.5, "gold") end
  for _, b in ipairs(Core.BUFFS) do
    local c = T.card(page)
    c:SetSize(209, 46)
    c.hl = T.hover(c, 0.04)
    c.name = T.text(c, 13, "ink") c.name:SetPoint("TOPLEFT", 10, -8) c.name:SetWidth(145)
    c.sub = T.text(c, 11.5, "dim") c.sub:SetPoint("TOPLEFT", 10, -25) c.sub:SetWidth(145)
    c.toggle = T.toggle(c, function(on) Core.setWant(b.key, on) end)
    c.toggle:SetPoint("RIGHT", -10, 0)
    T.tip(c, function()
      local near = Core.giversText(b)
      return L(b.name), L("%s from level %d. Lasts %s.", T.className(b.class), b.min, b.dur >= 3600 and L("1 hour") or L("%d min", b.dur / 60))
        .. "\n" .. (near ~= "" and L("Near you: %s", near) or L("Nobody near you can give it right now."))
    end)
    page.cards[b.key] = c
  end
  page.open = T.button(page, "", nil, 26, "go")
  page.open:SetPoint("TOPRIGHT", -14, -14)
  page.open.onClick = function() WSW.Mini.show(true) end
  page.role = T.seg(page, { "Auto", "Melee", "Caster" }, function(i) Core.char().role = ROLES[i] Core.changed() end)
  T.tip(page.role, function() return L("Play style"), L("Auto looks at your talents. Melee needs Might, casters and healers need Wisdom and Spirit.") end)
  page.reset = T.button(page, "", nil, 24, "btn")
  page.reset.onClick = function() Core.resetWants() end
  page.more = T.button(page, "", nil, 24, "btn")
  page.more.onClick = function() page.all = not page.all page:Refresh() end

  function page:Refresh()
    local class = Core.class()
    self.title:SetText(L("Buffs for your class: %s", T.className(class)))
    self.desc:SetText(L("WSW asks for every buff that is switched on. Each character has its own choice."))
    self.open:SetLabel(L("Open small window"), true)
    local hybrid = Core.HYBRID[class] and true or false
    self.role:SetShown(hybrid)
    if hybrid then
      local auto = Core.autoRole() == "melee" and L("Melee") or L("Caster")
      self.role:SetLabels({ L("Auto (%s)", auto), L("Melee"), L("Caster") })
      local r = Core.char().role
      self.role:Set(r == "melee" and 2 or r == "caster" and 3 or 1)
      self.role:ClearAllPoints() self.role:SetPoint("RIGHT", self.open, "LEFT", -10, 0)
    end
    local groups, titles = { need = {}, extra = {}, hidden = {} }, { "You need these", "Extra, off by default", "Of little use to you" }
    for _, b in ipairs(Core.BUFFS) do
      local g = Core.fitMe(b.key)
      if g == "hidden" and Core.wants(b.key) and not self.all then g = "extra" end
      table.insert(groups[g], b)
    end
    local y = 54
    for i, g in ipairs({ "need", "extra", "hidden" }) do
      local show = #groups[g] > 0 and (g ~= "hidden" or self.all)
      self.heads[i]:SetShown(show)
      if show then
        self.heads[i]:SetText(L(titles[i]))
        self.heads[i]:ClearAllPoints() self.heads[i]:SetPoint("TOPLEFT", 14, -y - 6)
        y = y + 28
      end
      for n, b in ipairs(groups[g]) do
        local c = self.cards[b.key]
        c:SetShown(show)
        if show then
          c:ClearAllPoints()
          c:SetPoint("TOPLEFT", 14 + ((n - 1) % 4) * 218, -y - math.floor((n - 1) / 4) * 54)
          c.name:SetText(L(b.name))
          c.sub:SetText(T.className(b.class) .. ", Lv " .. b.min .. "+")
          c.toggle:Set(Core.wants(b.key))
        end
      end
      if show then y = y + math.ceil(#groups[g] / 4) * 54 + 8 end
    end
    self.reset:SetLabel(L("Reset to my class"), true)
    self.more:SetLabel(self.all and L("Hide them again") or L("Show hidden buffs"), true)
    self.reset:ClearAllPoints() self.reset:SetPoint("TOPLEFT", 14, -y - 6)
    self.more:ClearAllPoints() self.more:SetPoint("LEFT", self.reset, "RIGHT", 10, 0)
  end
end

----------------------------------------------------------------------------------------------------
-- Portals
----------------------------------------------------------------------------------------------------

function UI.buildPortals(page)
  page.title, page.desc = T.heading(page)
  page.title:SetPoint("TOPLEFT", 14, -12)
  page.open = T.button(page, "", nil, 26, "go")
  page.open:SetPoint("TOPRIGHT", -14, -14)
  page.open.onClick = function() Core.S().miniTab = "portals" WSW.Mini.show(true) end
  page.rows = {}
  for i = 1, 3 do
    local tg = T.toggle(page, function(on) Core.setCity(page.rows[i].key, on) end)
    page.rows[i] = T.settingRow(page, 600, "", "", tg, 46)
  end
  page.tip = T.dropdown(page, 130, {}, function(_, key) Core.S().tip = key Core.changed() end)
  page.tipRow = T.settingRow(page, 600, "", "", page.tip, 46)
  for i, r in ipairs({ page.rows[1], page.rows[2], page.rows[3], page.tipRow }) do
    r:SetPoint("TOPLEFT", page, "TOPLEFT", 2, -54 - (i - 1) * 46)
    r:SetPoint("RIGHT", page, "RIGHT", -2, 0)
  end
  page.note = T.wrap(T.text(page, 12, "dim"), 860)
  page.note:SetPoint("TOPLEFT", 14, -54 - 4 * 46 - 14)
  page.note:SetJustifyV("TOP")

  function page:Refresh()
    self.title:SetText(L("Portals"))
    self.desc:SetText(L("The cities you can ask mages for in the small window."))
    self.open:SetLabel(L("Open small window"), true)
    local cities = Core.cities()
    for i, r in ipairs(self.rows) do
      local p = cities[i]
      r:SetShown(p ~= nil)
      if p then
        r.key = p.key
        r.title:SetText(L(p.name))
        r.desc:SetText(L("Portal: mage from level %d. (Teleport, only for the mage: level %d.)", p.min, p.tp))
        r.control:Set(Core.wantsCity(p.key))
      end
    end
    local tips = {}
    for i, t in ipairs(Core.TIPS) do tips[i] = { t, i > 1 and t or L("Off") } end
    self.tip:SetOptions(tips)
    self.tip:SetKey(Core.S().tip)
    self.tipRow.title:SetText(L("Offer a tip"))
    self.tipRow.desc:SetText(L("Adds only the amount to the end of portal whispers, like \"sw portal plz :D 50s\". The rune costs the mage 20 silver."))
    self.note:SetText(L("\"Search the whole city\" in the small window finds mages who are too far away to see."))
  end
end

----------------------------------------------------------------------------------------------------
-- Sentences: 5 for every buff, every portal and for thanks, in each language you ask in
----------------------------------------------------------------------------------------------------

function UI.buildSentences(page)
  page.key, page.lang = nil, nil
  local side = T.box(page, "well")
  side:SetPoint("TOPLEFT") side:SetPoint("BOTTOMLEFT")
  side:SetWidth(186)
  side.edge = T.tex(side, "line", "BORDER")
  side.edge:SetWidth(1) side.edge:SetPoint("TOPRIGHT") side.edge:SetPoint("BOTTOMRIGHT")
  page.list = T.scroll(side)
  page.list:SetPoint("TOPLEFT", 0, -8) page.list:SetPoint("BOTTOMRIGHT", -1, 8)
  page.items = {}
  page.title, page.desc = T.heading(page)
  page.title:SetPoint("TOPLEFT", 202, -12)
  page.modeSeg = T.seg(page, { "Template", "My own" }, function(i)
    Core.setMode(page.lang, page.key, i == 2 and "own" or "template")
    page:Refresh()
  end)
  page.langSeg = T.seg(page, { "English", "German" }, function(i) page.lang = i == 2 and "de" or "en" page:Refresh() end)
  page.nums, page.inputs = {}, {}
  for i = 1, 5 do
    local n = T.text(page, 13, "dim")
    n:SetPoint("TOPLEFT", 202, -61 - (i - 1) * 36)
    n:SetText(i)
    local e = T.input(page, 660, "", 28, 220)
    e:SetPoint("TOPLEFT", 222, -54 - (i - 1) * 36)
    e.onChange = function(text, user)
      if user and Core.mode(page.lang, page.key) == "own" then Core.own(page.lang, page.key)[i] = text page:Example() end
    end
    page.nums[i], page.inputs[i] = n, e
  end
  page.copy = T.button(page, "", nil, 24, "btn")
  page.copy:SetPoint("TOPLEFT", 222, -240)
  page.copy.onClick = function()
    local empty = true
    for _, s in ipairs(Core.own(page.lang, page.key)) do if s ~= "" then empty = false end end
    if empty or page.sure then
      page.sure = nil
      Core.copyTemplate(page.lang, page.key)
      Core.setMode(page.lang, page.key, "own")
    else page.sure = true end
    page:Refresh(true)
  end
  page.hint = T.text(page, 12, "dim")
  page.hint:SetPoint("LEFT", page.copy, "RIGHT", 12, 0)
  page.exHead = T.text(page, 13.5, "gold")
  page.exHead:SetPoint("TOPLEFT", 222, -286)
  page.ex = T.wrap(T.text(page, 12.5, "ink"), 650)
  page.ex:SetPoint("TOPLEFT", 222, -308)
  page.ex:SetJustifyV("TOP")

  function page:Keys()
    local out = {}
    for _, b in ipairs(Core.on("buffs") and Core.BUFFS or {}) do if Core.wants(b.key) then out[#out + 1] = { b.key, L(b.name), b.class } end end
    for _, p in ipairs(Core.on("portals") and Core.cities() or {}) do out[#out + 1] = { p.key, L("Portal: %s", L(p.name)), "MAGE" } end
    out[#out + 1] = { "thanks", L("Thanks") }
    return out
  end

  function page:Example()
    self.ex:SetText("\"" .. Core.sentence(self.lang, self.key, "Kira Stonewell") .. "\"")
  end

  function page:Refresh(keepSure)
    if not keepSure then self.sure = nil end
    local keys, langs, cur = self:Keys(), Core.langs(), nil
    for _, k in ipairs(keys) do if k[1] == self.key then cur = k end end
    if not cur then cur = keys[1] self.key = cur[1] end
    local ok = false
    for _, l in ipairs(langs) do if l == self.lang then ok = true end end
    if not ok then self.lang = langs[1] end
    for i, k in ipairs(keys) do
      local b = self.items[i]
      if not b then
        b = CreateFrame("Button", nil, self.list.child)
        b:SetHeight(28)
        b.bg = b:CreateTexture(nil, "BACKGROUND") b.bg:SetAllPoints()
        b.bar = b:CreateTexture(nil, "ARTWORK") b.bar:SetWidth(3) b.bar:SetPoint("TOPLEFT") b.bar:SetPoint("BOTTOMLEFT")
        b.hl = T.hover(b)
        b.label = T.text(b, 13, "ink")
        b.label:SetPoint("LEFT", 14, 0) b.label:SetPoint("RIGHT", -6, 0)
        b:SetPoint("TOPLEFT", self.list.child, "TOPLEFT", 0, -(i - 1) * 28)
        b:SetPoint("RIGHT", self.list.child, "RIGHT", 0, 0)
        b:SetScript("OnClick", function(me) for _, e in ipairs(page.inputs) do e:ClearFocus() end page.key = me.key page:Refresh() end)
        self.items[i] = b
      end
      b.key = k[1]
      b.label:SetText(k[2])
      local on = k[1] == self.key
      T.setColor(b.label, on and "gold" or "ink")
      T.solid(b.bar, "gold") b.bar:SetShown(on)
      if on then T.solid(b.bg, "sel") else b.bg:SetColorTexture(0, 0, 0, 0) end
      b:Show()
    end
    for i = #keys + 1, #self.items do self.items[i]:Hide() end
    self.list.child:SetHeight(#keys * 28)
    self.list:Update()

    self.title:SetText(cur[2])
    self.desc:SetText(self.key == "thanks" and L("WSW picks one after somebody you asked helped you.") or L("WSW picks one of these at random when you ask."))
    self.modeSeg:SetLabels({ L("Template"), L("My own") })
    self.modeSeg:ClearAllPoints() self.modeSeg:SetPoint("TOPRIGHT", self, "TOPRIGHT", -16, -14)
    local own = Core.mode(self.lang, self.key) == "own"
    self.modeSeg:Set(own and 2 or 1)
    self.langSeg:SetShown(#langs == 2)
    self.langSeg:SetLabels({ L("English"), L("German") })
    self.langSeg:Set(self.lang == "de" and 2 or 1)
    self.langSeg:ClearAllPoints() self.langSeg:SetPoint("RIGHT", self.modeSeg, "LEFT", -10, 0)
    local lines = own and Core.own(self.lang, self.key) or WSW.TEMPLATES[self.lang][self.key]
    for i, e in ipairs(self.inputs) do
      e:SetHint(own and L("Empty. WSW skips this line.") or "")
      if e:GetText() ~= lines[i] and not e:HasFocus() then e:SetText(lines[i]) if e.SetCursorPosition then e:SetCursorPosition(0) end end
      if not own then e:ClearFocus() end
      e:EnableMouse(own)
      e:SetTextColor(T.rgb(own and "ink" or "dim"))
    end
    self.copy:SetLabel(self.sure and L("Overwrite my sentences?") or L("Copy from template"), true)
    T.setColor(self.copy.label, self.sure and "red" or "ink")
    self.hint:SetText(own and L("{name} becomes the first name of the player.") or L("The template cannot be changed. Copy it to make it your own."))
    self.exHead:SetText(L("Example"))
    self:Example()
  end
  page:SetScript("OnHide", function() for _, e in ipairs(page.inputs) do e:ClearFocus() end end)
end

----------------------------------------------------------------------------------------------------
-- First start: how WSW works in three steps, four quick choices, and the guided tour
----------------------------------------------------------------------------------------------------

local HOW = {
  { "1. Go to a city", "The small window opens when somebody near you can give you a buff." },
  { "2. Click Ask", "WSW targets the player, shows an arrow over them and whispers for you." },
  { "3. Get your buff", "You see who replied and who buffed you. WSW says thanks." },
}

-- the text behind the level slider, here and in Settings
function UI.levelLabel(v) return v <= 1 and L("All") or v >= 60 and "60" or v .. "+" end

-- The two parts below are used twice: on the welcome page and in Settings, How to use WSW

-- three cards side by side: how WSW works
function UI.howCards(parent, width, h)
  local cards, cw = {}, math.floor((width - 2 * 14) / 3)
  for i = 1, #HOW do
    local c = T.box(parent, "well", "line")
    c:SetSize(cw, h)
    c.x = (i - 1) * (cw + 14)
    c.t = T.text(c, 14, "ink")
    c.t:SetPoint("TOPLEFT", 14, -13)
    c.d = T.wrap(T.text(c, 12, "dim"), cw - 28)
    c.d:SetJustifyV("TOP")
    c.d:SetPoint("TOPLEFT", 14, -36)
    cards[i] = c
  end
  function cards.Refresh() for i, c in ipairs(cards) do c.t:SetText(L(HOW[i][1])) c.d:SetText(L(HOW[i][2])) end end
  return cards
end

-- the quick choices: rows with their controls, not placed yet
function UI.quickChoices(parent, h)
  local q = { rows = {} }
  q.lang = T.seg(parent, { "English", "Deutsch" }, function(i) Core.S().lang = i == 2 and "de" or "en" Core.changed() end)
  q.ask = T.seg(parent, { "English", "German", "Both" }, function(i)
    Core.S().askEN, Core.S().askDE = i ~= 2, i ~= 1
    Core.changed()
  end)
  q.level = T.slider(parent, 200, 1, 60, 1, UI.levelLabel, function(v) Core.S().minLevel = v Core.changed() end)
  q.names = T.toggle(parent, function(on) Core.setNames(on) UI.refresh() end)
  for i, ctl in ipairs({ q.lang, q.ask, q.level, q.names }) do q.rows[i] = T.settingRow(parent, 600, "", "", ctl, h) end
  function q.Refresh()
    local s = Core.S()
    q.lang:Set(s.lang == "de" and 2 or 1)
    q.ask:SetLabels({ L("English"), L("German"), L("Both") })
    q.ask:Set(s.askEN and s.askDE and 3 or s.askDE and 2 or 1)
    q.level:Set(tonumber(s.minLevel) or 1)
    q.names:Set(Core.namesOn())
    local texts = { { "Addon language", "The language of all WSW windows. It does not change your whispers." },
      { "Ask other players in", "The language of your whispers." },
      { "Lowest level for buffs", "WSW asks nobody below this level for buffs. Not for portals." },
      { "Show player names", "WSW finds players by the names over their heads." } }
    for i, r in ipairs(q.rows) do r.title:SetText(L(texts[i][1])) r.desc:SetText(L(texts[i][2])) end
  end
  return q
end

function UI.buildFirst(page)
  page.title, page.desc = T.heading(page, 24)
  page.title:SetPoint("TOPLEFT", 40, -14)
  page.suite = T.text(page, 12, "dim")
  page.suite:SetPoint("TOPLEFT", page.desc, "BOTTOMLEFT", 0, -4)
  page.how = T.text(page, 15, "gold")
  page.how:SetPoint("TOPLEFT", 40, -84)
  page.cards = UI.howCards(page, UI.W - 2 - 80, 78)
  for _, c in ipairs(page.cards) do c:SetPoint("TOPLEFT", 40 + c.x, -108) end
  page.choose = T.text(page, 15, "gold")
  page.choose:SetPoint("TOPLEFT", 40, -204)
  page.quick = UI.quickChoices(page, 46)
  for i, r in ipairs(page.quick.rows) do
    r:SetPoint("TOPLEFT", page, "TOPLEFT", 28, -228 - (i - 1) * 46)
    r:SetPoint("RIGHT", page, "RIGHT", -28, 0)
  end
  page.tour = T.button(page, "", 200, 34, "go")
  page.tour:SetPoint("TOPLEFT", 40, -424)
  page.tour.onClick = function() WSW.Tour.start() end
  page.start = T.button(page, "", 200, 34, "btn")
  page.start:SetPoint("LEFT", page.tour, "RIGHT", 12, 0)
  page.start.onClick = function()
    Core.S().setupDone = true
    UI.leaveFirst()
    WSW.say(L("WSW is ready. Type /wsw to open it."))
    WSW.Mini.show(true)
  end
  page.foot = T.text(page, 12, "dim")
  page.foot:SetPoint("TOPLEFT", 40, -470)
  function page:Refresh()
    self.title:SetText(L("Welcome to WSW"))
    self.desc:SetText(L("WSW asks players near you for buffs and portals, so you do not have to type."))
    self.suite:SetText(WSW.Suite.text("partOf", WSW.lang()))
    self.how:SetText(L("How to use WSW"))
    self.cards.Refresh()
    self.choose:SetText(L("Four quick choices"))
    self.quick.Refresh()
    self.tour:SetLabel(L("Start the tour"))
    self.start:SetLabel(L("Skip the tour"))
    self.foot:SetText(L("The tour takes a minute and uses made-up players. Nothing is whispered. You can change everything later in Settings."))
  end
end

function UI.leaveFirst()
  ui.first = nil
  ui.frame:Hide()
end

function UI.startFirst()
  WSW.Tour.stop(true)
  ui.first = true
  for key, p in pairs(UI.pages) do p:SetShown(key == "first") end
  ui.frame:Show()
  UI.refresh()
end

----------------------------------------------------------------------------------------------------
-- Minimap button
----------------------------------------------------------------------------------------------------

local function placeMinimap()
  if not ui.minimap then return end
  local a = math.rad(Core.S().minimapAngle or 220)
  local r = (Minimap:GetWidth() or 140) / 2 + 8
  ui.minimap:ClearAllPoints()
  ui.minimap:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * r, math.sin(a) * r)
end

function UI.applyMinimap()
  if not Minimap then return end
  local b = ui.minimap
  if not b then
    b = CreateFrame("Button", "WSWMinimapButton", Minimap)
    ui.minimap = b
    b:SetSize(31, 31)
    b:SetFrameStrata("MEDIUM")
    b:SetFrameLevel(8)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:RegisterForDrag("LeftButton")
    b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    local bg = b:CreateTexture(nil, "BACKGROUND")
    bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    bg:SetSize(20, 20)
    bg:SetPoint("TOPLEFT", 7, -5)
    local icon = b:CreateTexture(nil, "ARTWORK")
    icon:SetTexture(T.MEDIA .. "Icon")
    icon:SetSize(18, 18)
    icon:SetPoint("TOPLEFT", 7, -6)
    local border = b:CreateTexture(nil, "OVERLAY")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    border:SetSize(53, 53)
    border:SetPoint("TOPLEFT")
    b:SetScript("OnClick", function(_, button) if button == "RightButton" or not Core.S().setupDone then UI.show() else WSW.Mini.show() end end)
    b:SetScript("OnDragStart", function(self)
      self:SetScript("OnUpdate", function()
        local mx, my = Minimap:GetCenter()
        local px, py = GetCursorPosition()
        local scale = Minimap:GetEffectiveScale()
        Core.S().minimapAngle = math.deg(math.atan2(py / scale - my, px / scale - mx)) % 360
        placeMinimap()
      end)
    end)
    b:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
    b:SetScript("OnEnter", function(self)
      if not GameTooltip then return end
      GameTooltip:SetOwner(self, "ANCHOR_LEFT")
      GameTooltip:SetText("WSW - " .. WSW.TAGLINE, 1, 0.82, 0)
      local n = #Core.missing()
      if Core.on("buffs") then GameTooltip:AddLine(n == 0 and L("You have all your buffs.") or n == 1 and L("1 buff missing") or L("%d buffs missing", n), 1, 1, 1, true) end
      GameTooltip:AddLine(L("Click: small window. Right-click: big window. Drag: move the button."), 0.8, 0.8, 0.8, true)
      GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
  end
  b:SetShown(Core.S().minimap and true or false)
  placeMinimap()
end
