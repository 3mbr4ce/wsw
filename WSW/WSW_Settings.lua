-- WSW: Whisper Some Wishes - the Settings tab: a list of pages on the left with a search box, one page at a time on
-- the right. Every row has a title, one line that says what it does and the control. Changes are saved right away.
local ADDON, WSW = ...
local Core, T, Suite = WSW.Core, WSW.Theme, WSW.Suite
local L = function(...) return WSW.L(...) end

local Settings = {}
WSW.Settings = Settings
local TREE_W = 186

local PAGES = {
  { key = "howto", name = "How to use WSW", desc = "WSW asks players near you for buffs and portals, so you do not have to type." },
  { key = "general", name = "General", desc = "Language, look, and what you use WSW for." },
  { key = "asking", name = "Asking", desc = "How WSW talks to other players." },
  { key = "busy", name = "Busy players", desc = "WSW can leave out players who are doing something else right now." },
  { key = "arrow", name = "Arrow", desc = "The arrow that shows you where a player is. Only you see it." },
  { key = "small", name = "Small window", desc = "When the small window opens and how big it is." },
  { key = "ignored", name = "Hidden players", desc = "Players that WSW leaves out of its lists." },
  { key = "data", name = "Data and help", desc = "Sample data, version and links." },
  { key = "about", name = "About WSW", desc = "Why I made WSW, and my other addons." },
}
local BY = {}
for _, p in ipairs(PAGES) do p.title = p.name BY[p.key] = p end

-- which settings each page resets ("Reset this page")
local RESET = {
  general = { "buffsOn", "portalsOn", "look", "uiScale", "minimap", "minimapAngle" },
  asking = { "minLevel", "thanks" },
  busy = { "skipBank", "skipAuction", "skipInn", "skipFlight" },
  arrow = { "arrow", "arrowSize", "arrowFlash", "arrowColor" },
  small = { "open", "miniScale", "miniEscape" },
}

local function S() return Core.S() end
local function changed() WSW.UI.applySettings() end

----------------------------------------------------------------------------------------------------
-- Building blocks of a page
----------------------------------------------------------------------------------------------------

-- a page's content: rows stacked from the top, each stretched to the page width
local function newContent(parent)
  local c = CreateFrame("Frame", nil, parent)
  c.rows, c.y, c.refresh = {}, 0, {}
  function c:Add(frame, h)
    self.top = self.top or self.y
    frame.h = h
    frame:ClearAllPoints()
    frame:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -self.y)
    frame:SetPoint("RIGHT", self, "RIGHT", 0, 0)
    frame:SetHeight(h)
    self.y = self.y + h
    self.rows[#self.rows + 1] = frame
    self:SetHeight(math.max(1, self.y))
    return frame
  end
  function c:OnRefresh(fn) self.refresh[#self.refresh + 1] = fn end
  function c:Refresh()
    for _, fn in ipairs(self.refresh) do fn() end
    if not self.moves then return end
    -- rows about something that is switched off (row.kind) make room
    local y = self.top
    for _, r in ipairs(self.rows) do
      local on = not r.kind or Core.on(r.kind)
      r:SetShown(on)
      if on then r:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -y) y = y + r.h end
    end
    self:SetHeight(math.max(1, y))
  end
  -- this row is only there while "buffs" or "portals" is switched on
  function c:Only(kind, r) r.kind, self.moves = kind, true end
  return c
end

-- a settings row: title + description (texts in English, shown translated), the control on the right
local function row(c, title, desc, control, h)
  local r = T.settingRow(c, 600, title, type(desc) == "string" and desc or "", control, h or 46)
  c:Add(r, h or 46)
  c:OnRefresh(function()
    r.title:SetText(L(title))
    r.desc:SetText(type(desc) == "function" and desc() or L(desc or ""))
  end)
  return r
end

local function toggleRow(c, title, desc, key, after)
  local tg = T.toggle(c, function(on) S()[key] = on if after then after(on) end changed() end)
  row(c, title, desc, tg)
  c:OnRefresh(function() tg:Set(S()[key] and true or false) end)
  return tg
end

----------------------------------------------------------------------------------------------------
-- The pages
----------------------------------------------------------------------------------------------------

local build = {}

local function percent(v) return v .. "%" end

-- the welcome page as a settings page: how it works, the tour and the quick choices
function build.howto(c)
  local cards = WSW.UI.howCards(c, 672, 94)
  for _, k in ipairs(cards) do k:SetPoint("TOPLEFT", c, "TOPLEFT", 12 + k.x, 0) end
  c.y = 104
  local tour = T.button(c, "", nil, 28, "go")
  tour.onClick = function() WSW.Tour.start() end
  c.tour = tour
  row(c, "Guided tour", "One minute with made-up players. Nothing is whispered.", tour, 50)
  local head = CreateFrame("Frame", nil, c)
  head.t = T.text(head, 15, "gold")
  head.t:SetPoint("BOTTOMLEFT", 12, 4)
  c:Add(head, 38)
  local quick = WSW.UI.quickChoices(c, 46)
  c.quick = quick
  for _, r in ipairs(quick.rows) do r.noSearch = true c:Add(r, 46) end
  c:Only("buffs", quick.rows[3])      -- the search finds them on their own pages
  c:OnRefresh(function()
    cards.Refresh() quick.Refresh()
    head.t:SetText(L("Four quick choices"))
    tour:SetLabel(L("Start the tour"), true)
  end)
end

function build.general(c)
  local lang = T.seg(c, { "English", "Deutsch" }, function(i) S().lang = i == 2 and "de" or "en" changed() end)
  row(c, "Addon language", "The language of all WSW windows. It does not change your whispers.", lang)
  local look = T.seg(c, { "Modern", "Blizzard" }, function(i) S().look = i == 2 and "blizzard" or "modern" changed() end)
  row(c, "Look", "The colours of the windows.", look)
  for _, k in ipairs({ "buffs", "portals" }) do
    local tg
    tg = T.toggle(c, function(on)
      if not Core.setOn(k, on) then tg:Set(true) WSW.say(L("Buffs or portals: one of them always stays on.")) end
      changed()
    end)
    if k == "buffs" then row(c, "Use WSW for buffs", "Off: everything about buffs is gone, and the small window no longer opens by itself.", tg)
    else row(c, "Use WSW for portals", "Off: everything about portals is gone.", tg) end
    c:OnRefresh(function() tg:Set(Core.on(k)) end)
  end
  local size = T.slider(c, 160, 60, 150, 5, percent, function(v) S().uiScale = v changed() end)
  row(c, "Window size", "How big this window is.", size)
  toggleRow(c, "Minimap button", "Click: small window. Right-click: big window.", "minimap")
  c:OnRefresh(function()
    lang:Set(S().lang == "de" and 2 or 1)
    look:Set(S().look == "blizzard" and 2 or 1)
    size:Set(S().uiScale)
  end)
end

function build.asking(c)
  local function askToggle(l, title, desc)
    local tg
    tg = T.toggle(c, function(on)
      if not Core.setAsk(l, on) then tg:Set(true) WSW.say(L("One language always stays on.")) end
      changed()
    end)
    row(c, title, desc, tg)
    c:OnRefresh(function() tg:Set(S()[l == "de" and "askDE" or "askEN"]) end)
  end
  askToggle("en", "Ask in English", "Shows Ask EN, the English sentences and English thanks.")
  askToggle("de", "Ask in German", "Shows Ask DE, the German sentences and German thanks.")
  local level = T.slider(c, 200, 1, 60, 1, WSW.UI.levelLabel, function(v) S().minLevel = v changed() end)
  c:Only("buffs", row(c, "Lowest level for buffs", "WSW asks nobody below this level for buffs. Not for portals.", level))
  c:OnRefresh(function() level:Set(tonumber(S().minLevel) or 1) end)
  toggleRow(c, "Say thanks", "Thanks a player you asked, a few seconds after the buff or portal.", "thanks")
  local note = CreateFrame("Frame", nil, c)
  note.t = T.wrap(T.text(note, 11.5, "dim"), 640)
  note.t:SetPoint("TOPLEFT", 12, -8)
  note.t:SetJustifyV("TOP")
  c.note = note
  c:Add(note, 46)
  c:OnRefresh(function()
    note.t:SetText(T.color(L("Please note:"), "gold") .. " " .. L("A wrong \"thanks\" can happen, because the game does not always tell addons who helped you.")
      .. "\n" .. T.color(L("My trick:"), "gold") .. " " .. L("Just whisper \"wrong chat\" or \"mistell\" afterwards, in German \"fc\" (falscher Chat)."))
  end)
  local key = T.text(c, 12, "gold", "RIGHT")
  c:Only("buffs", row(c, "Key for Ask next", "Set it in the game menu: Options, Keybindings, WSW.", key))
  c:OnRefresh(function()
    local k
    for _, l in ipairs(Core.langs()) do
      local b = GetBindingKey and GetBindingKey("CLICK WSWAskNext" .. l:upper() .. ":LeftButton")
      if b then k = (k and k .. ", " or "") .. l:upper() .. ": " .. b end
    end
    key:SetText(k or L("Not set"))
  end)
end

function build.busy(c)
  toggleRow(c, "Skip players at the bank", "They have a banker as their target.", "skipBank")
  toggleRow(c, "Skip players at the auction house", "They have an auctioneer as their target.", "skipAuction")
  toggleRow(c, "Skip players at an innkeeper", "They have an innkeeper as their target.", "skipInn")
  toggleRow(c, "Skip players at a flight master", "They have a flight master as their target.", "skipFlight")
  local note = CreateFrame("Frame", nil, c)
  note.t = T.wrap(T.text(note, 12, "dim"), 650)
  note.t:SetPoint("TOPLEFT", 12, -12)
  note.t:SetJustifyV("TOP")
  c.note = note
  c:Add(note, 120)
  c:OnRefresh(function()
    local n = Core.learned()
    note.t:SetText(L("WSW leaves these players out for buffs and portals. They come back a few seconds after they are done.")
      .. "\n\n" .. L("WSW learns: use a banker, auctioneer or flight master it does not know yet, or make an inn your home, and it remembers them.")
      .. "\n\n" .. (n == 0 and L("Nothing new learned so far.") or n == 1 and L("1 new NPC learned so far.") or L("%d new NPCs learned so far.", n)))
  end)
end

function build.arrow(c)
  local WM = WSW.Mini
  local shown
  local function replay() if shown then shown.from = GetTime() end changed() end
  toggleRow(c, "Arrow when you ask", "Off: the arrow only comes when you click a player's class icon.", "arrow")
  local size = T.slider(c, 160, 50, 200, 10, percent, function(v) S().arrowSize = v changed() end)
  row(c, "Arrow size", "How big the arrow is.", size)
  local flash = T.dropdown(c, 170, {}, function(_, k) S().arrowFlash = k replay() end)
  row(c, "Light and flashing", "The light behind the arrow, or an arrow that blinks.", flash)
  local color = T.dropdown(c, 170, {}, function(_, k) S().arrowColor = k replay() end)
  row(c, "Arrow colour", "The colour of the arrow and its light.", color)
  local test = T.button(c, "", nil, 24, "go")
  test.onClick = function() WM.testArrow() end
  row(c, "Try it in the game", "Shows the arrow over your target for 5 seconds.", test)
  -- the preview: the real arrow at half size, in its own box so that it never covers a row
  local box = CreateFrame("Frame", nil, c)
  box:SetSize(170, 150)
  if box.SetClipsChildren then box:SetClipsChildren(true) end
  box.bg = box:CreateTexture(nil, "BACKGROUND")
  box.bg:SetAllPoints()
  T.paint(function() T.solid(box.bg, "well") end)
  shown = WM.newArrow(box)
  c.preview = shown
  shown:SetScale(0.5)
  shown.from = 0
  shown:SetPoint("BOTTOM", box, "BOTTOM", 0, 70)
  local _, class = UnitClass("player")
  shown:SetScript("OnUpdate", function(self) WM.drawArrow(self, class) end)
  row(c, "Preview", "Your arrow at half size. For the class colour you see your own class here.", box, 162)
  c:OnRefresh(function()
    local f, k = {}, {}
    for i, o in ipairs(WM.FLASHES) do f[i] = { o[1], L(o[2]) } end
    for i, o in ipairs(WM.COLORS) do k[i] = { o[1], T.color(L(o[2]), o[3] or T.classColor(class)) } end
    flash:SetOptions(f) flash:SetKey(S().arrowFlash)
    color:SetOptions(k) color:SetKey(S().arrowColor)
    size:Set(S().arrowSize)
    test:SetLabel(L("Test Arrow On Current Target"), true)
    WM.drawArrow(shown, class)
  end)
end

function build.small(c)
  local open = T.dropdown(c, 170, {}, function(_, k) S().open = k changed() end)
  c:Only("buffs", row(c, "Opens by itself", "When somebody near you can give you a missing buff. Never during a fight.", open))
  local size = T.slider(c, 160, 60, 150, 5, percent, function(v) S().miniScale = v changed() end)
  row(c, "Size", "How big the small window is.", size)
  toggleRow(c, "Close with Escape", "The Escape key closes the small window. Off: it stays open.", "miniEscape")
  local names = T.toggle(c, function(on) Core.setNames(on) Settings.refresh() end)
  row(c, "Show player names", "The game's own setting. WSW finds players by the names over their heads.", names)
  local pos = T.button(c, "", nil, 24, "btn")
  pos.onClick = function() WSW.Mini.resetPos() end
  row(c, "Position", "Drag the window by its top bar. This puts it back to the right side.", pos)
  c:OnRefresh(function()
    open:SetOptions({ { "always", L("Everywhere") }, { "city", L("Only in cities and inns") }, { "never", L("Never") } })
    open:SetKey(S().open)
    size:Set(S().miniScale)
    names:Set(Core.namesOn())
    pos:SetLabel(L("Reset"), true)
  end)
end

function build.ignored(c)
  -- the red box: this is not the game's ignore list
  local TOP = 122
  local w = CreateFrame("Frame", nil, c)
  c.warn = w
  w:SetHeight(TOP - 14)
  w:SetPoint("TOPLEFT", c, "TOPLEFT", 12, 0)
  w:SetPoint("RIGHT", c, "RIGHT", -12, 0)
  local function side(col, ...) local t = w:CreateTexture(nil, ...) t:SetColorTexture(col[1], col[2], col[3], 1) return t end
  local edge = side({ 0.95, 0.2, 0.15 }, "BACKGROUND", nil, 0)
  edge:SetAllPoints()
  local fill = side({ 0.3, 0.045, 0.04 }, "BORDER")
  fill:SetPoint("TOPLEFT", 2, -2) fill:SetPoint("BOTTOMRIGHT", -2, 2)
  w.title = T.text(w, 17, { 1, 1, 1, 1 })
  w.title:SetPoint("TOPLEFT", 16, -13)
  w.lines = {}
  for i = 1, 3 do
    w.lines[i] = T.text(w, 13, { 1, 0.86, 0.83, 1 })
    w.lines[i]:SetPoint("TOPLEFT", 16, -20 - i * 20)
  end
  c.list, c.empty = {}, T.text(c, 12, "dim")
  c.empty:SetPoint("TOPLEFT", 12, -TOP - 8)
  c:OnRefresh(function()
    local all, t = Core.hiddenPlayers(), Core.now()
    w.title:SetText(L("This is NOT the game's ignore list!"))
    w.lines[1]:SetText(L("WSW never puts anybody on ignore. These players are only hidden inside WSW."))
    w.lines[2]:SetText(L("You still see their chat, and they can whisper, invite and trade with you as always."))
    w.lines[3]:SetText(L("WSW just does not list or ask them until their time is up or you bring them back."))
    c.empty:SetText(L("Nobody is hidden. Click the small x next to a player to hide them."))
    c.empty:SetShown(#all == 0)
    for i, p in ipairs(all) do
      local r = c.list[i]
      if not r then
        r = CreateFrame("Frame", nil, c)
        r:SetHeight(34)
        r:SetPoint("TOPLEFT", c, "TOPLEFT", 0, -TOP - (i - 1) * 34)
        r:SetPoint("RIGHT", c, "RIGHT", 0, 0)
        r.hl = T.hover(r)
        r:EnableMouse(true)
        r.line = r:CreateTexture(nil, "BORDER")
        r.line:SetHeight(1) r.line:SetPoint("BOTTOMLEFT") r.line:SetPoint("BOTTOMRIGHT")
        r.line:SetColorTexture(1, 1, 1, 0.05)
        r.who = T.who(r, 18) r.who:SetPoint("LEFT", 12, 0)
        r.why = T.text(r, 12, "ink") r.why:SetPoint("LEFT", 262, 0)
        r.lvl = T.text(r, 12, "dim") r.lvl:SetPoint("LEFT", 206, 0)
        r.back = T.button(r, "", nil, 24, "btn") r.back:SetPoint("RIGHT", -12, 0)
        r.left = T.text(r, 12, "dim", "RIGHT") r.left:SetPoint("RIGHT", r.back, "LEFT", -14, 0)
        r.back.onClick = function() Core.bringBack(r.name) end
        c.list[i] = r
      end
      r.name = p.name
      r.who:Set(p.name, p.class)
      r.lvl:SetText((p.level or 0) > 0 and Core.levelText(p.level) or "")
      r.why:SetText(L(p.why))
      local m = math.max(1, math.ceil((p.till - t) / 60))
      r.left:SetText(p.till == 0 and L("Always") or m > 60 and L("%d h left", math.ceil(m / 60)) or L("%d min left", m))
      r.back:SetLabel(L("Bring back"), true)
      r:Show()
    end
    for i = #all + 1, #c.list do c.list[i]:Hide() end
    c:SetHeight(TOP + math.max(30, #all * 34))
  end)
end

function build.data(c)
  local demo = T.toggle(c, function(on)
    Core.setDemo(on)
    if on then WSW.Mini.show(true) end
    WSW.say(on and L("Sample data on: made-up players. Nothing is whispered.") or L("Sample data off."))
  end)
  row(c, "Try with sample data", "Shows made-up players in the small window. Nothing is whispered or saved.", demo)
  local del = T.button(c, "", nil, 24, "danger")
  del.onClick = function() if del.sure then Settings.deleteAll() else del.sure = true Settings.refresh() end end
  row(c, "Delete everything", "Removes your own sentences, buff choices and hidden players. Asks you first.", del)
  local about = T.button(c, "", nil, 24, "btn")
  about.onClick = function() Settings.open("about") end
  row(c, "About WSW", function() return L("Version %s, links.", WSW.VERSION) end, about)
  c:OnRefresh(function()
    demo:Set(Core.demo ~= nil)
    del:SetLabel(del.sure and L("Yes, delete all") or L("Delete"), true)
    about:SetLabel(L("Open"), true)
  end)
  c:SetScript("OnHide", function() del.sure = nil end)
end

-- About WSW: the same page, in the same order, as in the other addons of the WASD AddOn Suite (texts in Suite.lua)
function build.about(c)
  local W, X = 660, 12
  local function pic(name, size)
    local t = c:CreateTexture(nil, "ARTWORK")
    t:SetSize(size, size)
    t:SetTexture(T.MEDIA .. name)
    return t
  end
  local function at(part, x, y) part:ClearAllPoints() part:SetPoint("TOPLEFT", c, "TOPLEFT", x, -y) end
  local a = { logo = pic("Logo", 56), wasd = pic("Suite\\WASD", 20), list = {}, links = {}, paras = {} }
  c.about = a
  a.name = T.text(c, 17, "gold")
  a.version = T.text(c, 12, "dim")
  a.partOf = T.text(c, 13, "gold")
  for i = 1, 3 do a.paras[i] = T.wrap(T.text(c, 12.5, "ink"), W) end
  a.listTitle = T.text(c, 15, "gold")
  for i, addon in ipairs(Suite.ADDONS) do
    local r = { icon = pic("Suite\\" .. addon.key, 34), name = T.text(c, 13, "ink"), cmd = T.text(c, 13, "gold"), desc = T.text(c, 11.5, "dim") }
    r.name:SetText(addon.key .. " - " .. addon.name)
    r.cmd:SetText(addon.cmd)
    r.cmd:SetPoint("LEFT", r.name, "RIGHT", 10, 0)
    a.list[i] = r
  end
  for i, link in ipairs(Suite.LINKS) do
    local r = { label = T.text(c, 12.5, "ink"), box = T.input(c, 420, "", 24, 200) }
    r.box:SetText(link.url)
    r.box:SetCursorPosition(0)
    -- read-only: whatever is typed, the link comes back
    r.box.onChange = function(text) if text ~= link.url then r.box:SetText(link.url) r.box:HighlightText() end end
    r.box:HookScript("OnEditFocusGained", function(self) self:HighlightText() end)
    a.links[i] = r
  end
  a.hint = T.text(c, 11.5, "dim")
  a.ai = T.text(c, 11.5, "dim")
  c:OnRefresh(function()
    local lang = WSW.lang()
    a.name:SetText("WSW - " .. WSW.TAGLINE)
    a.version:SetText(L("Version %s", WSW.VERSION) .. " · /wsw")
    a.partOf:SetText(Suite.text("partOf", lang))
    for i, text in ipairs({ Suite.text("hello", lang), Suite.story("WSW", lang), Suite.text("why", lang) }) do a.paras[i]:SetText(text) end
    a.listTitle:SetText(Suite.text("listTitle", lang))
    a.hint:SetText(L("Click a link and press Ctrl+C to copy it."))
    a.ai:SetText(Suite.text("ai", lang))
    at(a.logo, X, 2) at(a.name, X + 68, 2) at(a.version, X + 68, 23) at(a.wasd, X + 68, 39) at(a.partOf, X + 94, 42)
    local y = 74
    for _, p in ipairs(a.paras) do at(p, X, y) y = y + math.ceil(p:GetStringHeight() or 32) + 10 end
    y = y + 6
    at(a.listTitle, X, y)
    y = y + 26
    for i, r in ipairs(a.list) do
      at(r.icon, X, y) at(r.name, X + 46, y + 2) at(r.desc, X + 46, y + 19)
      r.desc:SetText(Suite.label(Suite.ADDONS[i], lang))
      y = y + 42
    end
    y = y + 8
    for i, r in ipairs(a.links) do
      at(r.label, X, y + 6) at(r.box, X + 232, y)
      r.label:SetText(Suite.label(Suite.LINKS[i], lang))
      y = y + 30
    end
    at(a.hint, X, y + 2)
    at(a.ai, X, y + 30)
    c:SetHeight(y + 50)
  end)
end

-- the About page, from /wsw about, the suite line and the game's options
function Settings.about()
  WSW.UI.show(true)
  Settings.open("about")
end

function Settings.deleteAll()
  WSW.Tour.stop(true)
  Core.setDemo(false)
  WSWDB = nil
  Core.initDB()
  WSW.say(L("Everything deleted. WSW starts fresh."))
  WSW.UI.startFirst()
  changed()
end

----------------------------------------------------------------------------------------------------
-- The tab
----------------------------------------------------------------------------------------------------

function Settings.build(page, UI)
  local ui = { page = page, contents = {} }
  Settings.ui = ui
  page.current = "general"
  -- the tree
  local tree = CreateFrame("Frame", nil, page)
  ui.tree = tree
  tree:SetPoint("TOPLEFT") tree:SetPoint("BOTTOMLEFT")
  tree:SetWidth(TREE_W)
  tree.bg = tree:CreateTexture(nil, "BACKGROUND") tree.bg:SetAllPoints()
  tree.edge = tree:CreateTexture(nil, "BORDER")
  tree.edge:SetWidth(1) tree.edge:SetPoint("TOPRIGHT") tree.edge:SetPoint("BOTTOMRIGHT")
  T.paint(function() T.solid(tree.bg, "well") T.solid(tree.edge, "line") end)
  ui.search = T.input(tree, TREE_W - 20, "")
  ui.search:SetPoint("TOPLEFT", 10, -10)
  ui.search.onChange = function(text) ui.query = text Settings.refresh() end
  ui.items = {}
  for _, p in ipairs(PAGES) do
    local b = CreateFrame("Button", nil, tree)
    b:SetHeight(28)
    b.bg = b:CreateTexture(nil, "BACKGROUND") b.bg:SetAllPoints()
    b.bar = b:CreateTexture(nil, "ARTWORK") b.bar:SetWidth(3) b.bar:SetPoint("TOPLEFT") b.bar:SetPoint("BOTTOMLEFT")
    b.hl = T.hover(b) b.hl:SetAllPoints()
    T.paint(function() T.solid(b.bar, "gold") end)
    b.label = T.text(b, 13, "ink")
    b.label:SetPoint("LEFT", 14, 0)
    b.key = p.key
    b:SetScript("OnClick", function() Settings.open(p.key) end)
    ui.items[#ui.items + 1] = b
  end
  -- the suite line at the bottom of the list; a click opens the About page
  local suite = CreateFrame("Button", nil, tree)
  ui.suite = suite
  suite:SetPoint("BOTTOMLEFT", 0, 6) suite:SetPoint("BOTTOMRIGHT", -1, 6)
  suite:SetHeight(40)
  suite.hl = T.hover(suite) suite.hl:SetAllPoints()
  suite.label = T.wrap(T.text(suite, 11.5, "dim"), TREE_W - 28)
  suite.label:SetPoint("LEFT", 14, 0)
  suite:SetScript("OnClick", function() Settings.open("about") end)
  -- the page
  local right = CreateFrame("Frame", nil, page)
  ui.right = right
  right:SetPoint("TOPLEFT", tree, "TOPRIGHT", 0, 0)
  right:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", 0, 0)
  ui.title, ui.desc = T.heading(right)
  ui.title:SetPoint("TOPLEFT", 16, -12)
  ui.scroll = T.scroll(right)
  ui.scroll:SetPoint("TOPLEFT", 4, -54)
  ui.scroll:SetPoint("BOTTOMRIGHT", right, "BOTTOMRIGHT", -8, 44)
  ui.foot = T.text(right, 12, "dim")
  ui.foot:SetPoint("BOTTOMLEFT", 16, 18)
  ui.reset = T.button(right, "", nil, 24, "btn")
  ui.reset:SetPoint("BOTTOMRIGHT", -14, 12)
  ui.reset.onClick = function() Settings.resetPage(page.current) end
  -- search results
  ui.results = CreateFrame("Frame", nil, ui.scroll.child)
  ui.results:SetPoint("TOPLEFT") ui.results:SetPoint("RIGHT")
  ui.resultRows = {}
  ui.noResult = T.text(ui.results, 12, "dim")
  ui.noResult:SetPoint("TOPLEFT", 12, -8)

  page.Refresh = function() Settings.refresh() end
end

local function content(key)
  local ui = Settings.ui
  local c = ui.contents[key]
  if not c then
    c = newContent(ui.scroll.child)
    c:SetPoint("TOPLEFT", ui.scroll.child, "TOPLEFT", 0, 0)
    c:SetPoint("RIGHT", ui.scroll.child, "RIGHT", -6, 0)
    build[key](c)
    c:Hide()
    ui.contents[key] = c
  end
  return c
end
Settings.content = content

function Settings.open(key)
  local ui = Settings.ui
  if not ui then return end
  ui.page.current = BY[key] and key or "general"
  ui.query = nil
  ui.search:SetText("")
  ui.search:ClearFocus()
  ui.scroll:SetVerticalScroll(0)
  if WSW.UI.activeTab ~= "settings" then WSW.UI.selectTab("settings") else Settings.refresh() end
end

function Settings.resetPage(key)
  for _, k in ipairs(RESET[key] or {}) do S()[k] = Core.DEFAULTS[k] end
  if key == "small" then WSW.Mini.resetPos() end
  changed()
end

-- search: every row whose title matches, with the page it is on; a click opens that page
local function search(q)
  local ui = Settings.ui
  q = q:lower()
  local hits = {}
  for _, p in ipairs(PAGES) do
    local c = content(p.key)
    c:Refresh()
    for _, r in ipairs(c.rows) do
      local text = not r.noSearch and (not r.kind or Core.on(r.kind)) and r.title and r.title:GetText()
      if text and text:lower():find(q, 1, true) then
        hits[#hits + 1] = { page = p, title = r.title:GetText(),
          desc = r.desc:GetText() }
      end
    end
  end
  local y = 0
  for i, h in ipairs(hits) do
    local b = ui.resultRows[i]
    if not b then
      b = CreateFrame("Button", nil, ui.results)
      b:SetHeight(40)
      b.hl = T.hover(b) b.hl:SetAllPoints()
      b.t = T.text(b, 13, "ink") b.t:SetPoint("TOPLEFT", 12, -5)
      b.d = T.text(b, 11.5, "dim") b.d:SetPoint("TOPLEFT", b.t, "BOTTOMLEFT", 0, -3)
      b.p = T.text(b, 12, "gold", "RIGHT") b.p:SetPoint("RIGHT", -12, 0)
      b.line = b:CreateTexture(nil, "BORDER")
      b.line:SetHeight(1) b.line:SetPoint("BOTTOMLEFT") b.line:SetPoint("BOTTOMRIGHT")
      b.line:SetColorTexture(1, 1, 1, 0.05)
      ui.resultRows[i] = b
    end
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT", ui.results, "TOPLEFT", 0, -y)
    b:SetPoint("RIGHT", ui.results, "RIGHT", 0, 0)
    b.t:SetText(h.title)
    b.d:SetText(h.desc or "")
    b.p:SetText(L(h.page.name) .. "  >")
    b:SetScript("OnClick", function() Settings.open(h.page.key) end)
    b:Show()
    y = y + 40
  end
  for i = #hits + 1, #ui.resultRows do ui.resultRows[i]:Hide() end
  ui.noResult:SetShown(#hits == 0)
  ui.noResult:SetText(L("Nothing found. Try a shorter word."))
  ui.results:SetHeight(math.max(30, y))
  return ui.results:GetHeight()
end

function Settings.refresh()
  local ui = Settings.ui
  if not ui or not ui.page:IsShown() then return end
  local page = ui.page
  -- the tree
  ui.search:SetHint(L("Search settings"))
  ui.suite.label:SetText(Suite.text("partOf", WSW.lang()))
  local q = ui.query and ui.query ~= "" and ui.query or nil
  local y = -44
  for _, b in ipairs(ui.items) do
    local p = BY[b.key]
    do
      b:ClearAllPoints()
      b:SetPoint("TOPLEFT", ui.tree, "TOPLEFT", 0, y)
      b:SetPoint("RIGHT", ui.tree, "RIGHT", -1, 0)
      y = y - 28
      local on = not q and page.current == b.key
      b.label:SetText(L(p.name))
      T.setColor(b.label, on and "gold" or "ink")
      if on then T.solid(b.bg, "sel") b.bar:Show() else b.bg:SetColorTexture(0, 0, 0, 0) b.bar:Hide() end
    end
  end
  -- the page
  for key, c in pairs(ui.contents) do c:SetShown(not q and key == page.current) end
  ui.results:SetShown(q ~= nil)
  ui.foot:SetShown(not q and page.current ~= "about")
  ui.reset:SetShown(not q and (RESET[page.current] ~= nil))
  local h
  if q then
    ui.title:SetText(L("Search"))
    ui.desc:SetText(L("Settings that match your word."))
    h = search(q)
    for _, c in pairs(ui.contents) do c:Hide() end
  else
    local p = BY[page.current]
    ui.title:SetText(L(p.title))
    ui.desc:SetText(L(p.desc))
    local c = content(page.current)
    c:Show()
    c:Refresh()
    h = c:GetHeight()
  end
  ui.foot:SetText(L("Changes are saved right away."))
  ui.reset:SetLabel(L("Reset this page"))
  ui.scroll.child:SetHeight(math.max(1, h or 1))
  ui.scroll:Update()
end
