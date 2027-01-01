-- WSW tests outside the game: lua5.1 tests/run_tests.lua (from the repository folder)
local M = dofile("tests/wow_mock.lua")
local pass, fail = 0, 0
local function ok(v, name) if v then pass = pass + 1 else fail = fail + 1 print("FAIL  " .. name) end end
local function eq(a, b, name) ok(a == b, name .. "  (got " .. tostring(a) .. ", want " .. tostring(b) .. ")") end

local E, W, Core, Mini
local n = 0
local function unit(slot, first, last, class, level, more)
  n = n + 1
  local x = { name = first, surname = last, class = class, level = level or 60, guid = "Player-1-" .. first }
  for k, v in pairs(more or {}) do x[k] = v end
  E.units[slot] = x
end
local inst = 0
local function aura(id, who, left)
  inst = inst + 1
  E.auras[#E.auras + 1] = { spellId = id, name = "x", auraInstanceID = inst, expirationTime = E.GetTime() + (left or 3600), guid = who and "Player-1-" .. who }
  E.fire("UNIT_AURA", "player") M.advance(0.5)
end
local function start(opt)
  opt = opt or {}
  M.reset()
  E = M.newClient({ first = "Aric", surname = "Vale", locale = opt.locale })
  if opt.class then E.units.player.class = opt.class end
  E.faction = opt.faction
  E.WSWDB = opt.db
  W = M.load(E, "WSW") W.debug = true
  Core, Mini = W.Core, W.Mini
  E.fire("ADDON_LOADED", "WSW") E.fire("PLAYER_LOGIN")
  if not opt.first then Core.S().setupDone = true W.UI.ui.first = nil W.UI.ui.frame:Hide() end
  if opt.both then Core.S().askEN, Core.S().askDE = true, true end
  E.fire("PLAYER_ENTERING_WORLD", true, false) M.advance(2)
end
local function row(name) for i, r in ipairs(Mini.ui.rows) do if r:IsShown() and r.who == name then return r, i end end end
local function what(name) local r = row(name) return r and r.what:GetText() end
local function people()
  unit("nameplate1", "Kira", "Stonewell", "PRIEST") unit("nameplate2", "Borin", "Deepforge", "PALADIN")
  unit("nameplate3", "Maela", "Dawnford", "PALADIN") unit("nameplate4", "Thalen", "Brightoak", "DRUID")
end

-- first start
start({ first = true })
ok(W.UI.ui.frame:IsShown() and W.UI.pages.first:IsShown(), "first start opens the welcome page")
eq(Core.S().lang, "en", "English client: English window") eq(#Core.langs(), 1, "English client: asks in English only")
unit("nameplate1", "Kira", "Stonewell", "PRIEST") M.advance(3)
ok(not Mini.ui.frame:IsShown(), "the small window waits for the welcome page")
W.UI.pages.first.start:Click()
ok(Mini.ui.frame:IsShown() and not W.UI.ui.frame:IsShown(), "Start opens the small window")
start({ first = true, locale = "deDE" })
eq(Core.S().lang, "de", "German client: German window") eq(table.concat(Core.langs(), ","), "de,en", "German client: both languages, German first")

-- which buffs
local function needs(class, role) local o = {} start({ class = class }) Core.char().role = role or "auto" for _, b in ipairs(Core.missing()) do o[#o + 1] = b.key end return table.concat(o, " ") end
eq(needs("ROGUE"), "motw fort kings might", "rogue buffs") eq(needs("WARRIOR"), "motw fort kings might", "warrior buffs")
eq(needs("MAGE"), "motw fort kings wisdom spirit", "mage buffs") eq(needs("PRIEST"), "motw kings wisdom intellect", "priest buffs")
eq(needs("WARLOCK"), "motw fort kings wisdom intellect spirit", "warlock buffs") eq(needs("HUNTER"), "motw fort kings wisdom intellect", "hunter buffs")
eq(needs("DRUID", "melee"), "fort kings might intellect", "feral buffs") eq(needs("SHAMAN", "caster"), "motw fort kings wisdom intellect spirit", "caster shaman buffs")
eq(needs("PALADIN", "melee"), "motw fort kings might intellect", "paladins keep blessings")
start() eq(Core.fitMe("intellect"), "hidden", "Intellect is hidden for a rogue")
Core.setWant("thorns", true) ok(Core.wants("thorns"), "an extra can be switched on")
Core.setWant("might", false) ok(not Core.wants("might"), "a needed buff can be switched off")
Core.resetWants() ok(Core.wants("might") and not Core.wants("thorns"), "reset to my class")

-- opens by itself; who is asked for what
start() ok(not Mini.ui.frame:IsShown(), "nobody near: the window stays closed")
people() M.advance(2)
ok(Mini.ui.frame:IsShown(), "opens by itself")
eq(what("Kira Stonewell"), "Lv 60, Fortitude", "priest: Fortitude") eq(what("Borin Deepforge"), "Lv 60, Blessing of Kings", "first paladin: Kings")
eq(what("Maela Dawnford"), "Lv 60, Blessing of Might", "second paladin: Might") eq(what("Thalen Brightoak"), "Lv 60, Mark of the Wild", "druid: Mark")
eq(Mini.ui.info:GetText(), "4 buffs missing", "missing counter")
eq(row("Kira Stonewell").ask[1].label:GetText(), "Ask", "one language: the button says Ask") ok(not row("Kira Stonewell").ask[2]:IsShown(), "one language: one button")
-- asking one
row("Kira Stonewell").ask[1]:Click()
eq(#E.whispers, 1, "one whisper") eq(E.whispers[1].to, "Kira Stonewell", "to the priest")
eq(E.targets[1], "/targetexact Kira Stonewell", "the click targets the player")
ok(Mini.ui.arrow and Mini.ui.arrow:IsShown(), "arrow over the player")
do local a = Mini.ui.arrow local f = a:GetScript("OnUpdate") local first = a.t:GetWidth() ok(first > 150, "arrow drops in big") M.advance(1) f(a) eq(a.t:GetWidth(), 84, "then stays at its size") ok(a.glow:GetWidth() > 140, "with a light behind it") end
eq(what("Kira Stonewell"), "Lv 60, Asked just now", "the row says asked") ok(select(2, row("Kira Stonewell")) == 4, "asked rows move down")
ok(not row("Kira Stonewell").ask[1]:IsShown(), "no second Ask") ok(not Core.ask("Kira Stonewell", "fort", "en"), "never asked twice")
-- the buff arrives
aura(10938, "Kira")
eq(what("Kira Stonewell"), "Lv 60, Gave you Fortitude", "green row") eq(#Core.missing(), 3, "one buff less")
M.advance(7) eq(#E.whispers, 2, "one thank-you") eq(E.whispers[2].to, "Kira Stonewell", "thanks to the priest")
local thanks = false for _, s in ipairs(W.TEMPLATES.en.thanks) do if s:gsub("{name}", "Kira") == E.whispers[2].text then thanks = true end end
ok(thanks, "a thanks sentence from the template") M.advance(8) ok(not row("Kira Stonewell"), "the green row leaves")
-- Ask next goes on to the next player
E.targets = {} local nx = E.WSWAskNextEN
nx:Click() nx:Click()
eq(#E.whispers, 4, "two more whispers") eq(E.whispers[3].to, "Thalen Brightoak", "next: druid") eq(E.whispers[4].to, "Borin Deepforge", "next: paladin")
eq(E.targets[2], "/targetexact Borin Deepforge", "Ask next targets the next one")
-- a reply
E.fire("CHAT_MSG_WHISPER", "sure", "Thalen Brightoak", "", "", "", "", 0, 0, "", 0, 1, "Player-1-Thalen") M.advance(1)
eq(what("Thalen Brightoak"), "Lv 60, Replied. Look at your chat", "reply row")
-- Kings from Borin, then Borin is never asked for Might
aura(20217, "Borin") M.advance(12)
eq(what("Maela Dawnford"), "Lv 60, Blessing of Might", "the other paladin: Might")
-- no reaction: the row leaves after 2 minutes, hidden for an hour, only for buffs
nx:Click() eq(what("Maela Dawnford"), "Lv 60, Asked just now", "third paladin asked") M.advance(70) eq(what("Maela Dawnford"), "Lv 60, Asked 1 min ago", "minutes counted")
M.advance(60) ok(not row("Maela Dawnford"), "no reaction: row gone after 2 minutes")
local hid = Core.hiddenPlayers() eq(#hid, 1, "listed as hidden") eq(hid[1].why, "No reaction, hidden for buffs only", "with the reason")
M.advance(3500) aura(20217, "Borin") ok(row("Maela Dawnford") and row("Maela Dawnford").ask[1]:IsShown(), "may be asked again after an hour")

-- buffed without asking: no whisper. A buff from elsewhere: rows for it go
start() people() M.advance(2) aura(21564, "Stranger") M.advance(8) eq(#E.whispers, 0, "no thanks without asking") ok(not row("Kira Stonewell"), "priest row gone, buff is there")
-- 10 minutes left counts as due; short buffs do not
E.auras = {} aura(21564, "Stranger", 500) M.advance(2) ok(row("Kira Stonewell"), "Fortitude with 8 minutes left is due")
start() Core.setWant("thorns", true) aura(9910, "Thalen", 500) ok(not Core.isMissing("thorns"), "a 10 minute buff is not due while it runs")
-- a paladin whose blessing is on you is left alone
start() unit("nameplate2", "Borin", "Deepforge", "PALADIN") aura(20217, "Borin") M.advance(2) ok(not row("Borin Deepforge"), "one blessing per paladin")
-- unknown caster, one asked player fits
start() people() M.advance(2) row("Kira Stonewell").ask[1]:Click() aura(10938, nil) eq(what("Kira Stonewell"), "Lv 60, Gave you Fortitude", "caster unknown: the only fitting player")
-- thanks can be switched off
start() people() M.advance(2) Core.S().thanks = false row("Kira Stonewell").ask[1]:Click() aura(10938, "Kira") M.advance(8) eq(#E.whispers, 1, "thanks off")

-- two languages
start({ both = true }) people() M.advance(2)
local r = row("Kira Stonewell") eq(r.ask[1].label:GetText(), "Ask EN", "Ask EN") eq(r.ask[2].label:GetText(), "Ask DE", "Ask DE")
r.ask[2]:Click() local de = false for _, s in ipairs(W.TEMPLATES.de.fort) do if s:gsub("{name}", "Kira") == E.whispers[1].text then de = true end end ok(de, "Ask DE whispers German")
aura(10938, "Kira") M.advance(7) de = false for _, s in ipairs(W.TEMPLATES.de.thanks) do if s:gsub("{name}", "Kira") == E.whispers[2].text then de = true end end ok(de, "asked in German: thanks in German")
E.WSWAskNextDE:Click() eq(#E.whispers, 3, "Ask next DE") Core.setAsk("de", false) ok(not E.WSWAskNextDE:Click(), "German off: its button is off")
ok(not Core.setAsk("en", false) and Core.S().askEN, "one language stays on")
Core.S().lang = "de" Core.setAsk("de", true) Mini.refresh() r = row("Maela Dawnford") or row("Borin Deepforge") eq(r.ask[1].label:GetText(), "Frag DE", "German window: Frag DE first")

-- one click asks one player, never more
start() people() M.advance(2) ok(not Mini.ui.all and not Core.askEveryone, "no button that asks everybody") Mini.ui.next.en:Click() M.advance(20) local to = {} for _, w in ipairs(E.whispers) do to[w.to] = true end
local n = 0 for _ in pairs(to) do n = n + 1 end eq(n, 1, "Ask next asks exactly one player")

-- hide players
start() people() M.advance(2) row("Kira Stonewell").x:Click() ok(not row("Kira Stonewell"), "x hides") M.advance(3590) ok(not row("Kira Stonewell"), "still hidden") M.advance(20) ok(row("Kira Stonewell"), "back after an hour")
row("Kira Stonewell").x:Click("RightButton") ok(W.Theme.pop:IsShown(), "right-click opens the menu") W.Theme.pop.items[3]:Click() eq(Core.ignoredList()["Kira Stonewell"].till, 0, "always")
W.UI.show(true) W.Settings.open("ignored") local list = W.Settings.ui.contents.ignored.list ok(list[1]:IsShown() and list[1].left:GetText() == "Always", "listed in Settings") ok(W.Settings.ui.contents.ignored.warn:IsShown() ~= nil and W.Settings.ui.contents.ignored.warn.title:GetText():find("NOT"), "red box: not the game's ignore list")
list[1].back:Click() M.advance(1) ok(row("Kira Stonewell"), "Bring back") Core.ignore("Kira Stonewell", "today", "PRIEST") ok(Core.ignoredList()["Kira Stonewell"].till > Core.now(), "today")

-- who is not listed
start() unit("nameplate1", "Low", "Paladin", "PALADIN", 10) unit("nameplate2", "Away", "Priest", "PRIEST", 60, { afk = true }) unit("nameplate3", "Dead", "Druid", "DRUID", 60, { dead = true })
unit("nameplate4", "Red", "Priest", "PRIEST", 60, { faction = "Horde" }) M.advance(2)
eq(what("Low Paladin"), "Lv 10, Blessing of Might", "a level 10 paladin has only Might") ok(not row("Away Priest") and not row("Dead Druid") and not row("Red Priest"), "away, dead and enemy players are left out")
E.units.nameplate1 = nil M.advance(9) ok(not row("Low Paladin"), "walked away: row gone")
-- saved over a reload
start() people() M.advance(2) row("Kira Stonewell").ask[1]:Click() local db = E.WSWDB start({ db = db }) people() M.advance(2)
eq(what("Kira Stonewell"), "Lv 60, Asked just now", "asked is remembered after a reload") ok(not Core.ask("Kira Stonewell", "fort", "en"), "and nobody is asked twice")

-- combat and dungeons
start() people() M.advance(2) E.fire("PLAYER_REGEN_DISABLED") M.combat = true ok(not Mini.ui.frame:IsShown(), "closed in combat") M.advance(5) E.fire("UNIT_AURA", "player") M.advance(1) Mini.show(true) ok(not Mini.ui.frame:IsShown(), "stays closed in combat")
E.WSWAskNextEN:Click() eq(#E.whispers, 0, "the key does nothing in combat") M.combat = false E.fire("PLAYER_REGEN_ENABLED") ok(Mini.ui.frame:IsShown(), "comes back after combat")
E.blocked = true row("Kira Stonewell").ask[1]:Click() eq(#E.whispers, 0, "no whisper where the game blocks them") ok(not Core.askRec("Kira Stonewell", "buffs"), "and the player does not count as asked") M.advance(2) ok(not Mini.ui.frame:IsShown(), "closes in a dungeon")
-- closing by hand
start() people() M.advance(2) Mini.ui.close:Click() M.advance(5) ok(not Mini.ui.frame:IsShown(), "closed by hand stays closed") E.SlashCmdList.WSW("") ok(Mini.ui.frame:IsShown(), "/wsw opens it")
Mini.show(false) Mini.dismissed = nil Core.S().open = "never" M.advance(3) ok(not Mini.ui.frame:IsShown(), "never opens by itself") Core.S().open, E.resting = "city", false M.advance(3) ok(not Mini.ui.frame:IsShown(), "only in cities") E.resting = true M.advance(2) ok(Mini.ui.frame:IsShown(), "in a city it opens")
start() people() M.advance(2) for i, a in ipairs({ { 9885, "A" }, { 10938, "B" }, { 25898, "C" }, { 25291, "D" } }) do aura(a[1], a[2]) end M.advance(3) ok(not Mini.ui.frame:IsShown(), "closes with all buffs")

-- portals
start() unit("nameplate1", "Sanna", "Whitlock", "MAGE", 60) unit("nameplate2", "Perrin", "Ashdown", "MAGE", 44) unit("nameplate3", "Tiny", "Mage", "MAGE", 20) M.advance(2)
Mini.show(true) Mini.ui.tabs.portals:Click() local R = Mini.ui.rows
ok(R[1].name:GetText():find("^Stormwind.*Lv 40%+"), "Alliance cities") eq(R[1].what:GetText(), "2 mages near you: Lv 60, 44", "two mages") eq(R[3].what:GetText(), "1 mage near you: Lv 60", "Darnassus needs level 50")
Core.S().tip = "1g" R[1].ask[1]:Click() ok(E.whispers[1].text:lower():find("sw") and E.whispers[1].text:find(" 1g$"), "portal whisper with tip")
ok(what(E.whispers[1].to):find("^Lv %d+, Stormwind: Asked just now"), "asked mage in the list")
E.fire("CHAT_MSG_WHISPER", "ok", E.whispers[1].to) E.map = 1453 E.fire("PLAYER_ENTERING_WORLD", false, false) M.advance(9) eq(#E.whispers, 2, "arrived: thanks") eq(E.whispers[2].to, E.whispers[1].to, "to the same mage")
local other = E.CreateFrame("Frame") other:RegisterEvent("WHO_LIST_UPDATE")
Mini.ui.search:Click() eq(E.whoQuery, 'c-"Mage" z-"Hillsbrad Foothills" 40-60', "who search") ok(not rawget(other, "events").WHO_LIST_UPDATE, "other windows stay quiet")
E.who = { { fullName = "Far Mage", level = 60, filename = "MAGE" }, { fullName = "Some Rogue", level = 60, filename = "ROGUE" } } E.fire("WHO_LIST_UPDATE") M.advance(1)
ok(rawget(other, "events").WHO_LIST_UPDATE, "and listen again afterwards") ok(Core.whoMages["Far Mage"] and not Core.whoMages["Some Rogue"], "mages found")
E.targets = {} Core.ignore("Sanna Whitlock", "hour") Core.ignore("Perrin Ashdown", "hour") Mini.refresh() ok(R[1].what:GetText():find("1"), "far mage counted") R[1].ask[1]:Click() eq(E.whispers[#E.whispers].to, "Far Mage", "far mage whispered") eq(#E.targets, 0, "far mage is not targeted")
start({ faction = "Horde" }) Mini.show(true) Mini.ui.tabs.portals:Click() ok(Mini.ui.rows[1].name:GetText():find("^Orgrimmar"), "Horde cities")

-- sentences
start({ both = true }) for _, l in ipairs({ "en", "de" }) do for _, b in ipairs(Core.BUFFS) do eq(#W.TEMPLATES[l][b.key], 5, l .. " " .. b.key) end for _, p in ipairs(Core.PORTALS) do eq(#W.TEMPLATES[l][p.key], 5, l .. " " .. p.key) end eq(#W.TEMPLATES[l].thanks, 5, l .. " thanks") end
Core.setMode("en", "fort", "own") ok(Core.sentence("en", "fort", "Kira Stonewell") ~= "", "empty own sentences fall back to the template") Core.own("en", "fort")[2] = "Yo {NAME}, |cffff0000stam|r pls\n" eq(Core.sentence("en", "fort", "Kira Stonewell"), "Yo Kira, cffff0000stam r pls", "own sentence, cleaned")
Core.setMode("en", "fort", "template") Core.setMode("en", "fort", "own") eq(Core.own("en", "fort")[2]:sub(1, 2), "Yo", "own sentences stay saved")
local long = Core.safe(("ä"):rep(200)) ok(#long <= 255 and #long % 2 == 0, "never cuts a letter in half")
W.UI.show(true) W.UI.selectTab("sentences") local P = W.UI.pages.sentences P.key = "fort" P:Refresh() P.copy:Click() eq(Core.own("en", "fort")[2]:sub(1, 2), "Yo", "copy asks before it overwrites") P.copy:Click() eq(Core.own("en", "fort")[1], W.TEMPLATES.en.fort[1], "copied")

-- every page, every class, both languages and looks; every German text exists
local missing, L0 = {}, nil
for _, class in ipairs({ "ROGUE", "DRUID", "MAGE" }) do
  start({ class = class, locale = "deDE" }) people() M.advance(2)
  for _, look in ipairs({ "modern", "blizzard" }) do
    Core.S().look = look W.UI.applySettings() W.UI.show(true)
    for _, t in ipairs({ "buffs", "portals", "sentences", "settings" }) do W.UI.selectTab(t) end
    W.UI.pages.buffs.more:Click() W.UI.selectTab("buffs")
    for _, p in ipairs({ "howto", "general", "asking", "busy", "arrow", "small", "ignored", "data" }) do W.Settings.open(p) W.Settings.resetPage(p) end
  end
  W.Settings.ui.query = "fenster" W.Settings.refresh() ok(W.Settings.ui.resultRows[1]:IsShown(), "settings search") W.Settings.ui.query = nil
end
for _, f in ipairs({ "Core", "Mini", "UI", "Settings", "Options", "Theme", "Tour", "" }) do
  local s = io.open("WSW/WSW" .. (f ~= "" and "_" .. f or "") .. ".lua"):read("*a")
  local function need(k) k = k:gsub('\\"', '"'):gsub("\\n", "\n") if not W.DE[k] then missing[#missing + 1] = k end end
  for k in s:gmatch('L%("([^"\\]+)"') do need(k) end
  for a, b in s:gmatch('[rR]ow%(c, "([^"]+)", "([^"]+)"') do need(a) need(b) end
  for k in s:gmatch('title = "(.-)"') do need(k) end for k in s:gmatch('text = "(.-)"') do need(k) end for a, b in s:gmatch('  { "(%d%. [^"]+)", "([^"]+)"') do need(a) need(b) end for k in s:gmatch('desc = "(.-)"') do need(k) end for k in s:gmatch('name = "(.-)"') do if k ~= "WSW" then need(k) end end
end
for _, k in ipairs({ "You hid this player", "No reaction, hidden for buffs only", "You need these", "Of little use to you", "Buffs", "Sentences" }) do if not W.DE[k] then missing[#missing + 1] = k end end
eq(#missing, 0, "German text missing for: " .. table.concat(missing, " / "))

-- the guided tour: made-up players, nothing whispered, nothing saved
start({ first = true }) unit("nameplate1", "Real", "Druid", "DRUID") M.advance(2) local Tour = W.Tour local function step() return Tour.step and Tour.STEPS[Tour.step].key end
eq(W.UI.pages.first.quick.level.value, 1, "welcome page: all levels") Core.S().minLevel = 60 W.UI.refresh() eq(W.UI.pages.first.quick.level.value, 60, "welcome page: level slider") eq(W.UI.pages.first.quick.level.val:GetText(), "60", "its label") eq(W.UI.pages.first.quick.rows[3].title:GetText(), "Lowest level for buffs", "its row") Core.S().minLevel = 1 W.UI.pages.first.tour:Click() ok(Tour.ui.box:IsShown() and Mini.ui.frame:IsShown() and not W.UI.ui.frame:IsShown(), "the tour opens next to the small window") eq(step(), "window", "first step") ok(not row("Real Druid") and row("Kira Stonewell"), "only made-up players")
ok(Core.S().setupDone, "the welcome page does not come again") Tour.ui.next:Click() eq(step(), "ask", "Next") M.advance(8) eq(step(), "ask", "waits for the click")
local first = Mini.cands[1].name row(first).ask[1]:Click() eq(step(), "answer", "Ask moves on") ok(Tour.ui.stage.arrow:IsShown() and Tour.ui.stage.name:GetText():find(first), "arrow on the stage") ok(Tour.ui.stage.say:GetText():find("^To "), "shows the whisper")
M.advance(4.5) ok(what(first):find("Gave you"), "the made-up player answers with the buff") Tour.ui.back:Click() M.advance(8) eq(step(), "ask", "the thank-you does not push the tour on") Tour.ui.next:Click() ok(Core.askRec(Tour.ui.who, "buffs"), "Next asks for you")
Tour.ui.next:Click() eq(step(), "next", "Ask next step") Mini.ui.next.en:Click() M.advance(1) Tour.ui.next:Click() eq(step(), "icon", "icon step") ok(Mini.ui.rows[1]:IsShown(), "somebody is there")
Mini.ui.rows[1].find:Click() ok(Tour.ui.stage.arrow:IsShown() and Tour.ui.stage.say:GetText():find("nothing whispered"), "icon: only the arrow") Tour.ui.next:Click() for _ = 1, 9 do local r = Mini.ui.rows[1] if r:IsShown() and r.who then r.x:Click() end end M.advance(1)
Tour.ui.next:Click() eq(step(), "portals", "portals step") ok(Mini.ui.search:IsShown(), "portals tab") Mini.ui.rows[1].ask[1]:Click() Tour.ui.next:Click() eq(step(), "gear", "last step") eq(Tour.ui.next.label:GetText(), "Done", "Done")
Tour.ui.back:Click() Tour.ui.back:Click() ok(Mini.cands[1], "refilled after hiding everybody") Tour.go(4) Mini.ui.next.en:Click() M.advance(4.5) Tour.go(8) Tour.ui.next:Click() ok(not Tour.step and not Tour.ui.box:IsShown() and not Tour.ui.glow:IsShown() and not Core.demo, "the tour ends")
M.advance(20) eq(#E.whispers, 0, "the tour never whispers, not even a late thank-you") eq(#E.targets, 0, "the tour targets nobody") ok(row("Real Druid") and not row("Kira Stonewell"), "real players are back") ok(not next(E.WSWDB.asked["Aric Vale"] or {}) and not next(E.WSWDB.ignored), "nothing saved")
Core.S().minLevel = 60 Core.setWant("motw", false) E.SlashCmdList.WSW("tour") eq(#Core.missing(), 4, "the tour works with any settings") E.fire("PLAYER_REGEN_DISABLED") M.combat = true ok(Tour.step and not Tour.ui.box:IsShown(), "a fight hides the tour") M.combat = false E.fire("PLAYER_REGEN_ENABLED") ok(Tour.ui.box:IsShown(), "and it goes on")
eq(E.key("ESCAPE"), "window", "Escape") ok(not Tour.step and Mini.ui.frame:IsShown(), "Escape ends the tour only") E.SlashCmdList.WSW("tour") Mini.ui.close:Click() ok(not Tour.step and not Core.demo, "closing the small window ends it")
E.SlashCmdList.WSW("tour") Core.setDemo(false) ok(not Tour.step, "sample data off ends it") M.combat = true E.SlashCmdList.WSW("tour") ok(not Tour.step, "not in combat") M.combat = false
W.UI.show(true) W.Settings.open("howto") local hp = W.Settings.ui.contents.howto ok(hp:IsShown() and hp.quick.level.value == Core.S().minLevel, "Settings page How to use WSW") hp.tour:Click() ok(Tour.step == 1 and not W.UI.ui.frame:IsShown(), "it starts the tour") Tour.stop()
W.UI.show(true) W.Settings.ui.query = "level" W.Settings.refresh() local hits = 0 for _, r in ipairs(W.Settings.ui.resultRows) do if r:IsShown() then hits = hits + 1 end end eq(hits, 1, "search lists the level once") W.Settings.ui.query = nil
W.UI.startFirst() ok(W.UI.pages.first:IsShown(), "welcome page") W.UI.ui.frame:Hide() W.UI.show(true) ok(not W.UI.ui.first and W.UI.pages[W.UI.activeTab]:IsShown(), "closing it brings the tabs back")
-- a sample thank-you never goes out for real
start() Core.setDemo(true) Mini.show(true) M.advance(1) row("Kira Stonewell").ask[1]:Click() M.advance(4.5) Core.setDemo(false) M.advance(20) eq(#E.whispers, 0, "sample data off: the sample thank-you is not sent")
-- sample data: nothing whispered, nothing saved
start() Core.setDemo(true) Mini.show(true) M.advance(1) ok(row("Kira Stonewell"), "sample players") row("Kira Stonewell").ask[1]:Click() M.advance(6) eq(#E.whispers, 0, "sample: no whisper") ok(E.WSWDB.asked["Aric Vale"] == nil or next(E.WSWDB.asked["Aric Vale"]) == nil, "sample: nothing saved") eq(#E.targets, 0, "sample: no targeting")
Core.setDemo(false) M.advance(1) ok(not row("Kira Stonewell"), "sample off")
-- menus and the small window close with Escape or a click elsewhere
start() people() M.advance(2) local x, pop = row("Kira Stonewell").x, nil
x:Click("RightButton") pop = W.Theme.pop ok(pop:IsShown(), "menu open") pop.over = true E.fire("GLOBAL_MOUSE_DOWN", "LeftButton") ok(pop:IsShown(), "a click in the menu keeps it") pop.over = false
E.fire("GLOBAL_MOUSE_DOWN", "LeftButton") ok(not pop:IsShown(), "a click elsewhere closes the menu") ok(not Core.isIgnored("Kira Stonewell"), "and hides nobody")
x:Click("RightButton") eq(E.key("W"), "game", "other keys reach the game") ok(pop:IsShown(), "and keep the menu") eq(E.key("ESCAPE"), "window", "Escape is used by the menu") ok(not pop:IsShown() and Mini.ui.frame:IsShown(), "Escape closes only the menu")
x:Click("RightButton") x:Click("RightButton") ok(not pop:IsShown(), "a second right-click closes the menu")
W.UI.show(true) W.Settings.open("small") eq(E.key("ESCAPE"), "window", "Escape: the big window first") ok(Mini.ui.frame:IsShown() and not W.UI.ui.frame:IsShown(), "the small one stays")
eq(E.key("ESCAPE"), "window", "then the small window") M.advance(3) ok(not Mini.ui.frame:IsShown(), "and it stays closed")
E.SlashCmdList.WSW("") Core.S().miniEscape = false Core.changed() eq(E.key("ESCAPE"), "game", "setting off: Escape goes to the game") ok(Mini.ui.frame:IsShown(), "and the small window stays")
row("Kira Stonewell").x:Click("RightButton") E.key("ESCAPE") ok(not pop:IsShown(), "the menu still closes") row("Kira Stonewell").x:Click("RightButton") E.fire("PLAYER_REGEN_DISABLED") M.combat = true ok(not pop:IsShown(), "a fight closes the menu") eq(E.key("ESCAPE"), "game", "nothing is caught in combat") M.combat = false
W.UI.show(true) W.UI.selectTab("portals") local dd = W.UI.pages.portals.tip dd:Click() ok(dd.menu:IsShown(), "drop-down open") E.fire("GLOBAL_MOUSE_DOWN", "LeftButton") ok(not dd.menu:IsShown(), "drop-down closes too") dd:Click() E.key("ESCAPE") ok(not dd.menu:IsShown() and W.UI.ui.frame:IsShown(), "Escape closes the list, not the window")
-- hover over a city: who the mages are
start() unit("nameplate1", "Sanna", "Whitlock", "MAGE", 60) unit("nameplate2", "Perrin", "Ashdown", "MAGE", 44) unit("nameplate3", "Kira", "Stonewell", "PRIEST") M.advance(2)
local tipT, tipL E.GameTooltip.SetText = function(_, s) tipT, tipL = s, "" end E.GameTooltip.AddLine = function(_, s) tipL = s end
local function hover(f) tipT, tipL = nil, nil f:GetScript("OnEnter")(f) return tipL or "" end
hover(Mini.ui.rows[1]) eq(tipT, nil, "no city tooltip on a player")
Core.whoMages["Far Mage"] = { name = "Far Mage", class = "MAGE", level = 52, t = E.GetTime() } Mini.show(true) Mini.ui.tabs.portals:Click()
local s = hover(Mini.ui.rows[1]) eq(tipT, "Portal: Stormwind", "city tooltip") ok(s:find("Near you.*Sanna Whitlock.*Lv 60.*Perrin Ashdown.*Lv 44.*Somewhere.*Far Mage.*Lv 52"), "every counted mage with level")
s = hover(Mini.ui.rows[3].ask[1]) ok(s:find("Sanna") and not s:find("Perrin"), "Darnassus: only level 50 and up, also on the button")
E.units.nameplate1, E.units.nameplate2 = nil, nil Core.whoMages = {} M.advance(9) ok(hover(Mini.ui.rows[1]):find("No level 40 mage"), "nobody there")
-- a click on the class icon: target and arrow, no whisper
start() people() M.advance(2) Core.S().arrow = false row("Thalen Brightoak").find:Click()
eq(E.targets[1], "/targetexact Thalen Brightoak", "icon: targets") ok(Mini.ui.arrow:IsShown() and Mini.ui.arrow.name == "Thalen Brightoak", "icon: arrow, even with the arrow setting off")
eq(#E.whispers, 0, "icon: no whisper") ok(not Core.askRec("Thalen Brightoak", "buffs") and row("Thalen Brightoak").ask[1]:IsShown(), "icon: does not count as asked")
M.advance(21) ok(not Mini.ui.arrow:IsShown(), "the arrow leaves after 20 seconds")
row("Thalen Brightoak").ask[1]:Click() E.targets = {} row("Thalen Brightoak").find:Click() eq(E.targets[1], "/targetexact Thalen Brightoak", "icon works for asked players too") eq(#E.whispers, 1, "still one whisper")
local plate = E.C_NamePlate.GetNamePlateForUnit E.C_NamePlate.GetNamePlateForUnit = function() end E.chat = {} row("Kira Stonewell").find:Click() ok(E.chat[1] and E.chat[1]:find("not on your screen"), "out of view: says so") E.C_NamePlate.GetNamePlateForUnit = plate E.fire("NAME_PLATE_UNIT_ADDED", "nameplate1") ok(Mini.ui.arrow:IsShown(), "and the arrow comes when they are in view")
Mini.show(true) Mini.ui.tabs.portals:Click() ok(not Mini.ui.rows[1].find:IsShown(), "no icon button on cities")
-- paladins: the next one switches to the other blessing right after the ask
start() people() M.advance(2) row("Borin Deepforge").ask[1]:Click() eq(what("Maela Dawnford"), "Lv 60, Blessing of Might", "asked for Kings: the next paladin gets Might at once")
unit("nameplate5", "Third", "Pala", "PALADIN") M.advance(2) eq(what("Third Pala"), "Lv 60, Blessing of Kings", "third paladin: Kings in reserve")
start() people() M.advance(2) row("Borin Deepforge").ask[1]:Click() E.fire("CHAT_MSG_WHISPER", "sec", "Borin Deepforge") M.advance(150) eq(what("Maela Dawnford"), "Lv 60, Blessing of Might", "after a reply Kings stays with that paladin")
-- key bindings: WSW never catches keys, Escape goes through the game's own list
start() people() M.advance(2) ok(Mini.ui.frame:IsShown(), "small window open") for _, k in ipairs({ "W", "1", "SPACE", "F1" }) do eq(E.key(k), "game", "key " .. k .. " reaches the game") end
E.fire("PLAYER_REGEN_DISABLED") M.combat = true eq(E.key("1"), "game", "in combat too") eq(E.key("ESCAPE"), "game", "Escape in combat: the game's") M.combat = false E.fire("PLAYER_REGEN_ENABLED") ok(Mini.ui.frame:IsShown(), "back after the fight")
M.stack = "ShowUIPanel" E.closeSpecial() ok(Mini.ui.frame:IsShown(), "opening the map keeps the small window") M.stack = nil eq(E.key("ESCAPE"), "window", "Escape works after that") ok(not Mini.ui.frame:IsShown(), "and closes it") eq(E.key("ESCAPE"), "game", "the next Escape is the game's")
Mini.show(true) Mini.show(false) eq(E.key("ESCAPE"), "game", "closed with the mouse: Escape is free")
start() people() M.advance(2) Mini.show(false) W.UI.show(true) W.Theme.syncEscape() eq(E.key("ESCAPE"), "window", "big window alone") ok(not W.UI.ui.frame:IsShown(), "closed by Escape")
-- the arrow's own settings
start() people() M.advance(2) row("Borin Deepforge").find:Click()
do local a, S = Mini.ui.arrow, Core.S() local f = a:GetScript("OnUpdate") M.advance(1)
  for v, w in pairs({ [50] = 42, [100] = 84, [200] = 168 }) do S.arrowSize = v f(a) eq(a.t:GetWidth(), w, "arrow size " .. v) end S.arrowSize = 100
  local seen, blinks = {}, {} a.t.SetVertexColor = function(_, r, g, b) seen = { r, g, b } end
  for _, c in ipairs(Mini.COLORS) do S.arrowColor = c[1] f(a) local want = c[3] or W.Theme.classColor("PALADIN") ok(seen[1] == want[1] and seen[2] == want[2] and seen[3] == want[3], "arrow colour " .. c[1]) end
  for _, o in ipairs(Mini.FLASHES) do S.arrowFlash = o[1] local lo, hi = 9, -9 local al, gl a.SetAlpha = function(_, v) al = v end a.glow.SetAlpha = function(_, v) gl = v end
    for _ = 1, 60 do M.advance(0.03) f(a) lo, hi = math.min(lo, gl), math.max(hi, gl) if al < 1 then blinks[o[1]] = true end end
    eq(a.glow:IsShown(), o[1] ~= "none", "light " .. o[1]) ok((hi - lo > 0.3) == (o[1] == "pulse" or o[1] == "flash" or o[1] == "none"), "light changes: " .. o[1]) end
  ok(blinks.blink and not (blinks.none or blinks.steady or blinks.pulse or blinks.flash), "only the blinking arrow blinks") S.arrowColor, S.arrowFlash = "gone", "gone" f(a) ok(true, "unknown values do no harm")
  W.UI.show(true) W.Settings.open("arrow") ok(W.Settings.ui.contents.arrow.preview, "preview") W.Settings.resetPage("arrow") eq(S.arrowColor .. S.arrowFlash .. S.arrowSize, "goldpulse100", "reset")
end
-- the lowest level to ask
start() unit("nameplate1", "Low", "Druid", "DRUID", 40) unit("nameplate2", "High", "Druid", "DRUID", 60) unit("nameplate3", "Mid", "Mage", "MAGE", 45) unit("nameplate4", "Top", "Mage", "MAGE", 60) M.advance(2)
ok(row("Low Druid") and row("High Druid"), "level 1: everybody") eq(#Core.mages("stormwind"), 2, "both mages")
Core.S().minLevel = 60 W.UI.applySettings() ok(not row("Low Druid") and row("High Druid"), "only level 60") eq(#Core.mages("stormwind"), 2, "portals are not touched") ok(not Core.giversText(Core.BUFF.motw):find("Low"), "not named as a giver")
Mini.ui.next.en:Click() M.advance(1) eq(#E.whispers, 1, "one ask") Mini.ui.next.en:Click() eq(E.whispers[1].to .. #E.whispers, "High Druid1", "Ask next never takes the low one")
Core.S().minLevel = 40 W.UI.applySettings() ok(row("Low Druid"), "exactly the level is enough") Core.S().minLevel = 41 W.UI.applySettings() ok(not row("Low Druid"), "one below is not")
start() unit("nameplate1", "Low", "Druid", "DRUID", 40) unit("nameplate2", "Hidden", "Level", "DRUID", -1) Core.S().minLevel = 60 Mini.show(true) M.advance(2) ok(not row("Low Druid") and not row("Hidden Level"), "unknown level: not taken for a 60") ok(Mini.ui.empty:IsShown() and Mini.ui.empty:GetText():find("below level 60"), "the window says why")
Core.S().minLevel = 35 W.UI.applySettings() ok(row("Hidden Level"), "level 30 sees ??: that is 40 or more")
W.UI.show(true) W.Settings.open("asking") W.Settings.resetPage("asking") eq(Core.S().minLevel, 1, "reset: everybody")
-- the arrow test on the current target
start() people() M.advance(2) W.UI.show(true) W.Settings.open("arrow") E.chat = {} Mini.testArrow() ok(E.chat[1] and E.chat[1]:find("Target somebody first"), "test without a target")
Core.S().arrow = false E.units.target = { name = "Hogger", level = 11 } Mini.testArrow() ok(Mini.ui.arrow:IsShown(), "test arrow on a creature, even with the arrow off") eq(#E.whispers, 0, "test whispers nothing")
M.advance(4) Mini.ui.arrow:GetScript("OnUpdate")(Mini.ui.arrow) ok(Mini.ui.arrow:IsShown(), "still there after 4 seconds") M.advance(1.5) Mini.ui.arrow:GetScript("OnUpdate")(Mini.ui.arrow) ok(not Mini.ui.arrow:IsShown(), "gone after 5 seconds")
Mini.testArrow() E.units.target = nil E.fire("PLAYER_TARGET_CHANGED") ok(not Mini.ui.arrow:IsShown(), "target gone: arrow gone")
row("Kira Stonewell").find:Click() M.advance(6) Mini.ui.arrow:GetScript("OnUpdate")(Mini.ui.arrow) ok(Mini.ui.arrow:IsShown(), "a normal arrow still stays 20 seconds")
E.units.target = { name = "Hogger", level = 11 } local gp = E.C_NamePlate.GetNamePlateForUnit E.C_NamePlate.GetNamePlateForUnit = function() end E.chat = {} Mini.testArrow() ok(E.chat[1] and E.chat[1]:find("no nameplate"), "no nameplate: says so") E.C_NamePlate.GetNamePlateForUnit = gp
-- tip: only the amount, only on portals
start() for _, k in ipairs({ "30s", "40s", "50s", "60s", "70s", "80s", "90s", "1g", "2g", "3g" }) do Core.S().tip = k
  for _, lang in ipairs({ "en", "de" }) do local s, found = Core.sentence(lang, "stormwind", "Kira Stonewell") for _, x in ipairs(W.TEMPLATES[lang].stormwind) do if x:gsub("{name}", "Kira") .. " " .. k == s then found = true end end ok(found, "tip " .. k .. " " .. lang) end end
ok(not Core.sentence("en", "kings", "Kira Stonewell"):find("3g"), "no tip on buffs")
for _, k in ipairs({ "off", "5g" }) do Core.S().tip = k ok(not Core.sentence("en", "stormwind", "Kira Stonewell"):find("%d[sg]$"), "no tip: " .. k) end Core.S().tip = "off"
-- levels
start() unit("nameplate1", "Kira", "Stonewell", "PRIEST", 58) unit("nameplate2", "Odd", "Druid", "DRUID", -1) M.advance(2)
eq(what("Kira Stonewell"), "Lv 58, Fortitude", "level in the row") eq(what("Odd Druid"), "Lv ??, Mark of the Wild", "hidden level")
eq(Core.giversText(Core.BUFF.fort), "Kira Stonewell (Lv 58)", "level in the big window")
row("Kira Stonewell").ask[1]:Click() E.units.nameplate1 = nil M.advance(200) eq(Core.hiddenPlayers()[1].level, 58, "level remembered in Hidden players")
for k, v in pairs({ stormwind = { 40, 20 }, ironforge = { 40, 20 }, darnassus = { 50, 30 }, orgrimmar = { 40, 20 }, undercity = { 40, 20 }, thunderbluff = { 50, 30 } }) do eq(Core.PORTAL[k].min, v[1], k .. " portal") eq(Core.PORTAL[k].tp, v[2], k .. " teleport") end
-- busy players: a banker, auctioneer, innkeeper or flight master as their target
start() people() M.advance(2) local function npc(slot, id, more) E.units[slot] = { name = "Npc" .. id, npc = true, guid = "Creature-0-1-1-1-" .. id .. "-0000000001" } end
ok(row("Kira Stonewell") and row("Thalen Brightoak"), "everybody is listed") npc("nameplate1target", 2455) npc("nameplate4target", 6740) M.advance(2) ok(not row("Kira Stonewell") and not row("Thalen Brightoak") and row("Borin Deepforge"), "banker and innkeeper: left out")
npc("nameplate2target", 8670) npc("nameplate3target", 352) M.advance(2) eq(#Mini.cands, 0, "auctioneer and flight master too") ok(Mini.ui.empty:IsShown() and Mini.ui.empty:GetText():find("busy"), "says why the list is empty") eq(W.WSW, nil, "no global") ok(not Core.ask("x", "motw", "en"), "nobody to ask")
for k, who in pairs({ skipBank = "Kira Stonewell", skipInn = "Thalen Brightoak", skipAuction = "Borin Deepforge", skipFlight = "Maela Dawnford" }) do Core.S()[k] = false Core.changed() ok(row(who) and #Mini.cands == 1, k .. " off lists only them") Core.S()[k] = true end
E.units.nameplate1target = nil M.advance(2) ok(not row("Kira Stonewell"), "still busy for a moment") M.advance(4) ok(row("Kira Stonewell"), "back when done")
npc("nameplate1target", 777777) M.advance(2) ok(row("Kira Stonewell"), "another NPC does not matter") E.units.npc = E.units.nameplate1target E.fire("BANKFRAME_OPENED") M.advance(2) ok(not row("Kira Stonewell"), "learned a new banker") eq(E.WSWDB.npcs[777777], "bank", "saved") eq(Core.learned(), 1, "counted")
E.units.npc = nil E.fire("AUCTION_HOUSE_SHOW") E.units.npc = { name = "Box", guid = "GameObject-0-1-1-1-55-01", npc = true } E.fire("AUCTION_HOUSE_SHOW") E.units.npc = { name = "Some", surname = "Player", guid = "Player-1-x" } E.fire("BANKFRAME_OPENED") eq(Core.learned(), 1, "things and players are not learned")
npc("npc", 777778) E.fire("CONFIRM_BINDER", "Goldshire") eq(E.WSWDB.npcs[777778], "inn", "learned an innkeeper") npc("npc", 777779) E.fire("TAXIMAP_OPENED", 1) eq(E.WSWDB.npcs[777779], "flight", "learned a flight master") npc("npc", 2455) E.fire("AUCTION_HOUSE_SHOW") eq(E.WSWDB.npcs[2455], nil, "known ones stay")
E.Enum = E.Enum or {} E.Enum.PlayerInteractionType = { Banker = 8, Merchant = 5, Auctioneer = 21, TaxiNode = 6, Binder = 20 } npc("npc", 777780) E.fire("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", 5) eq(E.WSWDB.npcs[777780], nil, "a merchant is not learned") E.fire("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", 21) eq(E.WSWDB.npcs[777780], "auction", "learned by the window type")
start() unit("nameplate1", "Sanna", "Whitlock", "MAGE") npc("nameplate1target", 2455) E.issecretvalue = function(v) return type(v) == "string" and v:find("^Creature") ~= nil end M.advance(2) eq(select(2, Core.mages("stormwind")), 1, "a secret NPC never hides anybody") E.issecretvalue = nil
M.advance(2) eq(select(2, Core.mages("stormwind")), 0, "busy mage: not for portals") eq(select(3, Core.mages("stormwind")), 1, "counted as busy") Core.S().miniTab = "portals" Mini.show(true) ok(Mini.ui.rows[1].what:GetText():find("busy"), "the city says so")
do local seen = {} for kind, ids in pairs(W.NPCS) do ok(#ids > 20, kind .. " list") for _, id in ipairs(ids) do ok(not seen[id], "NPC " .. id .. " twice") seen[id] = true end end end

-- only buffs or only portals
start() people() unit("nameplate5", "Sanna", "Whitlock", "MAGE") M.advance(2) ok(Mini.ui.tabs.buffs:IsShown() and Mini.ui.tabs.portals:IsShown() and not Mini.ui.only:IsShown(), "both on: tabs")
ok(Core.setOn("portals", false), "portals off") ok(not Core.setOn("buffs", false) and Core.on("buffs"), "one always stays on") ok(not Mini.ui.tabs.portals:IsShown() and Mini.ui.only:GetText() == "Buffs", "no tabs in the small window") Core.S().miniTab = "portals" Mini.refresh() ok(row("Kira Stonewell") and not Mini.ui.search:IsShown(), "always the buffs")
W.UI.show(true) W.UI.selectTab("portals") ok(W.UI.activeTab == "buffs" and not W.UI.ui.tabs.portals:IsShown() and W.UI.ui.tabs.sentences:IsShown(), "no portals tab") eq(#W.UI.pages.sentences:Keys(), 5, "sentences: 4 buffs and thanks")
E.SlashCmdList.WSW("portals") ok(W.UI.activeTab == "settings" and W.Settings.ui.contents.general:IsShown(), "/wsw portals leads to the switch") W.UI.ui.frame:Hide() E.SlashCmdList.WSW("tour") eq(#W.Tour.STEPS, 7, "tour without portals") W.Tour.stop(true)
Core.setOn("portals", true) Core.setOn("buffs", false) M.advance(2) ok(not Mini.ui.frame:IsShown() or Mini.manual, "buffs off") Mini.show(false) M.advance(9) ok(not Mini.ui.frame:IsShown(), "does not open by itself") Mini.show(true) M.advance(2) ok(Mini.ui.frame:IsShown() and Mini.ui.search:IsShown() and Mini.ui.only:GetText() == "Portals", "portals only") eq(Mini.ui.next.en:GetAttribute("macrotext1"), "", "Ask next has nobody")
W.UI.show(true) W.UI.selectTab("buffs") eq(W.UI.activeTab, "portals", "no buffs tab") eq(#W.UI.pages.sentences:Keys(), 4, "sentences: 3 portals and thanks") for _, p in ipairs({ "howto", "asking", "small" }) do W.Settings.open(p) local h = 0 for _, r in ipairs(W.Settings.ui.contents[p].rows) do ok(r:IsShown() == (r.kind ~= "buffs"), "rows about buffs are gone") end end
W.Settings.ui.query = "level" W.Settings.refresh() ok(not W.Settings.ui.resultRows[1] or not W.Settings.ui.resultRows[1]:IsShown(), "nor found by the search") W.Settings.ui.query = nil W.UI.ui.frame:Hide() E.SlashCmdList.WSW("tour") eq(W.Tour.STEPS[1].key .. #W.Tour.STEPS, "portals2", "tour about portals only") W.Tour.next() W.Tour.next() ok(not W.Tour.step, "and it ends")
W.Settings.resetPage("general") ok(Core.on("buffs") and Core.on("portals"), "reset switches both on") do local db = { settings = { lang = "en", askEN = true, buffsOn = false, portalsOn = false } } start({ db = db }) ok(Core.on("buffs"), "never both off") end

-- names off
start() E.cvars.nameplateShowFriendlyPlayers = "0" Mini.show(true) ok(Mini.ui.names:IsShown(), "names off: offers to switch them on") Mini.ui.names:Click() eq(E.cvars.nameplateShowFriendlyPlayers, "1", "switched on") ok(not Mini.ui.names:IsShown(), "and the hint is gone")
-- secret values never crash
start() E.issecretvalue = function(v) return v == "Kira" or v == 60 end people() M.advance(3) ok(true, "secret values")
-- a reload during a fight
M.reset() E = M.newClient({ first = "Aric", surname = "Vale" }) W = M.load(E, "WSW") M.combat = true E.fire("ADDON_LOADED", "WSW") E.fire("PLAYER_LOGIN") E.SlashCmdList.WSW("")
ok(not W.UI.ui.frame, "waits for the end of the fight") M.combat = false E.fire("PLAYER_REGEN_ENABLED") ok(W.UI.ui.frame ~= nil and W.UI.ui.frame:IsShown(), "then starts") E.fire("PLAYER_REGEN_ENABLED")
-- commands, delete, options page
start() for _, c in ipairs({ "settings", "buffs", "ignored", "hidden", "about", "help", "reset-window", "" }) do E.SlashCmdList.WSW(c) end
E.optionsPanel:GetScript("OnShow")(E.optionsPanel) eq(W.Options.ui.partOf:GetText(), "Part of WASD AddOn Suite by 3mbr4ce", "options page: suite line")
-- the About page and the suite line, in both languages, without a reload
W.UI.ui.frame:Hide() W.Options.ui.open:GetScript("OnClick")(W.Options.ui.open) ok(W.UI.ui.frame:IsShown() and W.Settings.ui.contents.about:IsShown(), "the options button opens the About page")
W.Settings.open("general") W.Settings.ui.suite:GetScript("OnClick")(W.Settings.ui.suite) ok(W.Settings.ui.contents.about:IsShown(), "the suite line opens it") W.Settings.open("general") E.SlashCmdList.WSW("about") ok(W.Settings.ui.contents.about:IsShown(), "/wsw about opens it")
do local a = W.Settings.ui.contents.about.about eq(#a.list, 4, "all four addons") eq(a.list[1].name:GetText() .. a.list[4].cmd:GetText(), "AWA - Azeroth Weighing & Assay/wsw", "in the right order") eq(W.VERSION, W.VERSION:match("^%d+%.%d+%.%d+$"), "three-part version")
  a.links[1].box:SetText("x") a.links[1].box.onChange("x") eq(a.links[1].box:GetText(), W.Suite.LINKS[1].url, "links are read-only") eq(a.partOf:GetText(), "Part of WASD AddOn Suite by 3mbr4ce", "English")
  Core.S().lang = "de" Core.changed() W.Settings.refresh() eq(a.partOf:GetText(), "Teil der WASD AddOn Suite von 3mbr4ce", "German at once") eq(W.Settings.ui.suite.label:GetText(), a.partOf:GetText(), "also in the list") eq(a.paras[2]:GetText(), W.Suite.story("WSW", "de"), "the story in German")
  E.optionsPanel:GetScript("OnShow")(E.optionsPanel) eq(W.Options.ui.open:GetText(), "Info-Seite öffnen", "options page in German") Core.S().lang = "en" end
for f in io.popen("ls WSW/*.lua WSW/*.md WSW/*.toc WSW/*.txt"):lines() do local h = io.open(f) local s = h:read("*a"):gsub("%-%-[^\n]*", ""):lower() h:close() for _, w in ipairs({ "ko%-?fi", "coffee", "kaffee", "donat", "spende" }) do ok(not s:find(w), f .. ": no " .. w) end end
W.Settings.deleteAll() ok(W.UI.pages.first:IsShown() and not Core.S().setupDone, "delete everything starts fresh")
local un = {} for k in pairs(M.unknown) do un[#un + 1] = k end table.sort(un) if os.getenv("V") then print("widget calls without a mock: " .. table.concat(un, " ")) end
print(pass .. " passed, " .. fail .. " failed") os.exit(fail == 0 and 0 or 1)
