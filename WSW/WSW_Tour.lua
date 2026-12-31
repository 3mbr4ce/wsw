-- WSW: Whisper Some Wishes - the guided tour: a few steps next to the real small window, filled with made-up players.
-- It runs on the sample data (Core.setDemo), so nobody is targeted, nothing is whispered and nothing is saved.
local ADDON, WSW = ...
local Core, T, Mini = WSW.Core, WSW.Theme, WSW.Mini
local L = function(...) return WSW.L(...) end

local Tour = {}
WSW.Tour = Tour
local W, STAGE = 340, 128
local ui = {}
Tour.ui = ui
-- Tour.step: the number of the step, nil = no tour. Tour.paused: a fight hides it

-- the first row of a player: one you can ask, or any
local function rowOf(askable)
  for _, r in ipairs(Mini.ui.rows) do
    if r:IsShown() and r.who and (not askable or r.ask[1]:IsShown()) then return r end
  end
end
local function asked() return ui.who and Core.askRec(ui.who, "buffs") end
local function rowNamed(name) for _, r in ipairs(Mini.ui.rows) do if r:IsShown() and r.who and r.who == name then return r end end end
local function shownPair(a, b) if a and a:IsShown() then return a, b and b:IsShown() and b or a end end

-- title, text, tab of the small window, stage = the made-up player under the text, at() = what gets the gold frame
local ALL = {
  { key = "window", title = "This is the small window", tab = "buffs",
    text = "It lists players near you who can give you a buff you are missing. It opens by itself when there is somebody to ask." },
  { key = "ask", title = "Ask for a buff", tab = "buffs", stage = true, needRow = true,
    text = "Click an Ask button. WSW targets the player, shows an arrow over them and whispers for you. Try it!",
    at = function() local r = rowOf(true) if r then return shownPair(r.ask[1], r.ask[2]) end end },
  { key = "answer", title = "You get your buff", tab = "buffs", stage = true,
    text = "The row turns grey while you wait and green when the buff lands on you. Then WSW says thanks. Watch!",
    at = function() return rowNamed(ui.who) end },
  { key = "next", title = "Even faster: Ask next", tab = "buffs", stage = true, needRow = true,
    text = "Ask next always takes the next player in the list. You can put it on a key in the game's key bindings.",
    at = function()
      local l = Core.langs()
      return shownPair(Mini.ui.next[l[1]], l[2] and Mini.ui.next[l[2]])
    end },
  { key = "icon", title = "Where is this player?", tab = "buffs", stage = true, needRow = true,
    text = "Click a class icon to only find a player: target and arrow, but no whisper.",
    at = function() local r = rowOf() return r and r.icon end },
  { key = "hide", title = "Hide a player", tab = "buffs", needRow = true,
    text = "The small x hides a player for 1 hour. Right-click it for longer. This is only inside WSW, not the game's ignore list.",
    at = function() local r = rowOf() return r and r.x end },
  { key = "portals", title = "Portals", tab = "portals",
    text = "Here you ask mages for a portal. Search the whole city also finds mages who are far away.",
    at = function() return Core.on("buffs") and Mini.ui.tabs.portals or Mini.ui.search end },
  { key = "gear", title = "Make it yours", tab = "buffs",
    text = "The gear opens the big window: your buffs, your own sentences and all settings. Type /wsw to open the small window any time. Have fun!",
    at = function() return Mini.ui.gear end },
}
-- the steps of this tour: none about buffs or portals when they are switched off
local STEPS = ALL
Tour.STEPS = STEPS
local function pickSteps()
  STEPS = {}
  for _, st in ipairs(ALL) do
    local on = st.key == "gear" or Core.on(st.tab)
    if on then STEPS[#STEPS + 1] = st end
  end
  Tour.STEPS = STEPS
end

----------------------------------------------------------------------------------------------------
-- The box and the gold frame
----------------------------------------------------------------------------------------------------

local function build()
  local b = T.box(UIParent, "win", "gold")
  ui.box = b
  b:SetFrameStrata("DIALOG")
  b:SetClampedToScreen(true)
  b:EnableMouse(true)
  b:Hide()
  ui.count = T.text(b, 11.5, "dim")
  ui.count:SetPoint("TOPLEFT", 16, -14)
  ui.title = T.text(b, 17, "gold")
  ui.title:SetPoint("TOPLEFT", 16, -30)
  ui.text = T.wrap(T.text(b, 13, "ink"), W - 32)
  ui.text:SetJustifyV("TOP")
  ui.text:SetPoint("TOPLEFT", 16, -58)
  ui.close = T.closeButton(b, 20)
  ui.close:SetPoint("TOPRIGHT", -9, -9)
  ui.close.onClick = function() Tour.stop() end
  T.tip(ui.close, function() return L("End the tour"), L("See it again in Settings, How to use WSW.") end)
  -- the stage: a made-up nameplate with the real arrow, and the whisper that would go out
  local s = T.box(b, "well", "line")
  ui.stage = s
  s:SetPoint("TOPLEFT", 16, -132)
  s:SetSize(W - 32, STAGE)
  if s.SetClipsChildren then s:SetClipsChildren(true) end
  s.name = T.text(s, 12.5, "ink", "CENTER")
  s.name:SetPoint("TOP", 0, -72)
  s.bar = s:CreateTexture(nil, "ARTWORK")
  s.bar:SetSize(96, 6)
  s.bar:SetPoint("TOP", 0, -90)
  s.bar:SetColorTexture(0.2, 0.75, 0.2, 1)
  s.say = T.text(s, 12, { 1, 0.5, 1, 1 }, "CENTER")     -- the colour of whispers in the game
  s.say:SetPoint("BOTTOM", 0, 9)
  s.say:SetWidth(W - 48)
  s.arrow = Mini.newArrow(s)
  s.arrow:SetScale(0.5)
  s.arrow:SetPoint("BOTTOM", s, "TOP", 0, -138)
  s.arrow:SetScript("OnUpdate", function(self) Mini.drawArrow(self, ui.class) end)
  s.arrow:Hide()
  ui.safe = T.text(b, 11.5, "up")
  ui.safe:SetPoint("BOTTOMLEFT", 16, 50)
  ui.next = T.button(b, "", 110, 26, "go")
  ui.next:SetPoint("BOTTOMRIGHT", -14, 14)
  ui.next.onClick = function() Tour.next() end
  ui.back = T.button(b, "", 80, 26, "btn")
  ui.back:SetPoint("BOTTOMLEFT", 14, 14)
  ui.back.onClick = function() Tour.go(Tour.step - 1) end
  T.onEscape(b, 2, function() Tour.stop() end)
  -- the pulsing gold frame around what the step is about; clicks go through it
  local g = CreateFrame("Frame", nil, UIParent)
  ui.glow = g
  g:SetFrameStrata("DIALOG")
  g:Hide()
  local e = {}
  for i = 1, 4 do e[i] = g:CreateTexture(nil, "OVERLAY") e[i]:SetColorTexture(1, 0.82, 0, 1) end
  e[1]:SetPoint("TOPLEFT") e[1]:SetPoint("TOPRIGHT") e[1]:SetHeight(2)
  e[2]:SetPoint("BOTTOMLEFT") e[2]:SetPoint("BOTTOMRIGHT") e[2]:SetHeight(2)
  e[3]:SetPoint("TOPLEFT") e[3]:SetPoint("BOTTOMLEFT") e[3]:SetWidth(2)
  e[4]:SetPoint("TOPRIGHT") e[4]:SetPoint("BOTTOMRIGHT") e[4]:SetWidth(2)
  g:SetScript("OnUpdate", function(self) self:SetAlpha(0.65 + 0.35 * math.sin(GetTime() * 5)) end)
  -- closing the small window ends the tour
  Mini.ui.frame:HookScript("OnHide", function() if Tour.step and not Tour.paused then Tour.stop() end end)
  Core.onChange(function() Tour.refresh() end)
end

-- beside the small window, on the side with more room
local function place()
  local m, b = Mini.ui.frame, ui.box
  b:ClearAllPoints()
  if (m:GetLeft() or 0) * (m:GetScale() or 1) > W + 24 then b:SetPoint("TOPRIGHT", m, "TOPLEFT", -14, 0)
  else b:SetPoint("TOPLEFT", m, "TOPRIGHT", 14, 0) end
end

----------------------------------------------------------------------------------------------------
-- Running
----------------------------------------------------------------------------------------------------

local function actor(name, class, text, arrow)
  ui.who, ui.class = name, class
  ui.stage.name:SetText(name and T.classText(name, class) or "")
  ui.stage.bar:SetShown(name ~= nil)
  ui.stage.say:SetText(text or "")
  ui.stage.arrow:SetShown(arrow and true or false)
  if arrow then ui.stage.arrow.from = GetTime() end
end

function Tour.start()
  if not Mini.ui.frame then return end
  if Core.inCombat() then WSW.say(L("Not in combat. Try again after the fight.")) return end
  Tour.stop(true)
  if not ui.box then build() end
  Core.S().setupDone = true
  WSW.UI.leaveFirst()
  Tour.tab = Core.S().miniTab
  pickSteps()
  Core.setDemo(false)
  Core.setDemo(true, true)
  Mini.show(true)
  Tour.go(1)
end

function Tour.go(i)
  local st = STEPS[i]
  if not st then return end
  local before = Tour.step
  Tour.step = i
  Core.S().miniTab = st.tab
  -- somebody has to be left to ask
  if st.needRow and #Core.buffCandidates() == 0 then Core.refillDemo() end
  if st.key == "answer" and not asked() then      -- "Next" instead of a click: the tour asks for you
    local c = Core.buffCandidates()[1]
    if c then Core.ask(c.name, c.key, Core.langs()[1]) Tour.found(c.name, c.class) end
  elseif not (st.key == "answer" and before and STEPS[before].key == "ask") then
    local c = st.key == "ask" and Core.buffCandidates()[1]
    actor(c and c.name, c and c.class)
  end
  Mini.refresh()
  Tour.refresh()
end

function Tour.next()
  if Tour.step == #STEPS then Tour.stop() else Tour.go(Tour.step + 1) end
end

function Tour.refresh()
  if not Tour.step or Tour.paused or Tour.busy then return end
  if not Core.demo then return Tour.stop() end      -- the sample data was switched off in Settings
  local st = STEPS[Tour.step]
  if st.key == "ask" and ui.sent then ui.sent = nil return Tour.go(Tour.step + 1) end
  ui.sent = nil
  ui.count:SetText(L("Tour, step %d of %d", Tour.step, #STEPS))
  ui.title:SetText(L(st.title))
  ui.text:SetText(L(st.text))
  ui.safe:SetText(L("Demo with made-up players. Nothing is whispered."))
  ui.next:SetLabel(Tour.step == #STEPS and L("Done") or L("Next"))
  ui.back:SetLabel(L("Back"))
  ui.back:SetShown(Tour.step > 1)
  ui.stage:SetShown(st.stage and true or false)
  ui.box:SetSize(W, st.stage and 132 + STAGE + 76 or 214)
  place()
  ui.box:Show()
  local a, b
  if st.at then a, b = st.at() end
  a = a or Mini.ui.frame
  ui.glow:ClearAllPoints()
  ui.glow:SetPoint("TOPLEFT", a, "TOPLEFT", -4, 4)
  ui.glow:SetPoint("BOTTOMRIGHT", b or a, "BOTTOMRIGHT", 4, -4)
  ui.glow:Show()
end

-- what the sample data would have whispered: shown on the stage, never sent
function Tour.whisper(name, text)
  if not Tour.step then return false end
  local p = Core.near(name)
  if name ~= ui.who then actor(name, p and p.class, nil, false) end
  ui.stage.say:SetText(L("To %s: %s", Core.firstName(name), text))
  ui.sent = not Core.askRec(name, "buffs")      -- a request, not a thank-you
  return true
end
-- the arrow of the sample data: made-up players have no nameplate, so it stands on the stage
function Tour.found(name, class)
  if not Tour.step then return false end
  local text = ui.who == name and ui.stage.say:GetText() or ""
  local st = STEPS[Tour.step]
  if st.key == "icon" then text = L("Found, and nothing whispered.") end
  actor(name, class, text, true)
  return true
end

function Tour.stop(quiet)
  if not Tour.step then return end
  Tour.step, Tour.paused, ui.sent = nil, nil, nil
  ui.box:Hide()
  ui.glow:Hide()
  T.closeMenu()
  Core.S().miniTab = Tour.tab or "buffs"
  Core.setDemo(false)
  if not quiet then
    WSW.say(L("WSW is ready. Type /wsw to open it."))
    Mini.refresh()
  end
end

-- a fight hides the tour, afterwards it goes on
function Tour.combat(on)
  if not Tour.step then return end
  Tour.paused = on or nil
  if on then ui.box:Hide() ui.glow:Hide()
  elseif Mini.ui.frame:IsShown() then Tour.refresh() else Tour.stop() end
end
