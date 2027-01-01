-- WSW: Whisper Some Wishes - the engine: what is saved, which buffs you need, who is near, who was asked, the
-- whispers, the thank-you and the city search for portals. No windows in here (see WSW_Mini and WSW_UI).
local ADDON, WSW = ...

local Core = {}
WSW.Core = Core
local L = function(...) return WSW.L(...) end

WSW.VERSION = "5.0.0"
WSW.TAGLINE = "Whisper Some Wishes"

Core.SESSION = 3600        -- a player is asked once per buffing session: again after one hour
Core.ROW_WAIT = 120        -- no reaction: the row leaves after 2 minutes
Core.ROW_REPLY = 300       -- a reply keeps the row for 5 minutes
Core.ROW_GAVE = 10         -- "Gave you Kings" stays for 10 seconds
Core.BUSY = 4              -- seconds a player still counts as busy after they let go of the banker
Core.GRACE = 6             -- seconds a player stays listed after the game lost sight of them
Core.DUE = 600             -- a one-hour buff counts as missing when 10 minutes are left
Core.GIVE_WINDOW = 900     -- a buff this long after asking still counts as the answer

----------------------------------------------------------------------------------------------------
-- Safe calls. The client may hand out "secret" values: never compare or save those.
----------------------------------------------------------------------------------------------------

local function Secret(v)
  if not issecretvalue then return false end
  local ok, s = pcall(issecretvalue, v)
  return (not ok) or (s and true or false)
end
local function Str(v) if not Secret(v) and type(v) == "string" and v ~= "" then return v end end
local function Num(v) if not Secret(v) then return tonumber(v) end end
local function Yes(v) return not Secret(v) and v and true or false end
local function call(fn, ...)
  if type(fn) ~= "function" then return nil end
  local r = { pcall(fn, ...) }
  if not r[1] then return nil end
  return unpack(r, 2, 16)
end
Core.Secret, Core.Str, Core.Num, Core.call = Secret, Str, Num, call

----------------------------------------------------------------------------------------------------
-- Buffs and portals
----------------------------------------------------------------------------------------------------

-- in the order they are asked for; ids = every rank and the group version; min = level at which the class learns it
Core.BUFFS = {
  { key = "motw", name = "Mark of the Wild", class = "DRUID", dur = 3600, min = 1,
    ids = { 1126, 5232, 6756, 5234, 8907, 9884, 9885, 21849, 21850 } },
  { key = "fort", name = "Fortitude", class = "PRIEST", dur = 3600, min = 1,
    ids = { 1243, 1244, 1245, 2791, 10937, 10938, 21562, 21564 } },
  { key = "kings", name = "Blessing of Kings", class = "PALADIN", dur = 3600, min = 20, blessing = true,
    ids = { 20217, 25898 } },
  { key = "might", name = "Blessing of Might", class = "PALADIN", dur = 3600, min = 4, blessing = true,
    ids = { 19740, 19834, 19835, 19836, 19837, 19838, 25291, 25782, 25916 } },
  { key = "wisdom", name = "Blessing of Wisdom", class = "PALADIN", dur = 3600, min = 14, blessing = true,
    ids = { 19742, 19850, 19852, 19853, 19854, 25290, 25894, 25918 } },
  { key = "intellect", name = "Arcane Intellect", class = "MAGE", dur = 3600, min = 1,
    ids = { 1459, 1460, 1461, 10156, 10157, 23028 } },
  { key = "spirit", name = "Divine Spirit", class = "PRIEST", dur = 3600, min = 30,
    ids = { 14752, 14818, 14819, 27841, 27681 } },
  { key = "thorns", name = "Thorns", class = "DRUID", dur = 600, min = 6, extra = true,
    ids = { 467, 782, 1075, 8914, 9756, 9910 } },
  { key = "shadow", name = "Shadow Protection", class = "PRIEST", dur = 600, min = 30, extra = true,
    ids = { 976, 10957, 10958, 27683 } },
  { key = "fearward", name = "Fear Ward", class = "PRIEST", dur = 180, min = 20, extra = true, ids = { 6346 } },
  { key = "amplify", name = "Amplify Magic", class = "MAGE", dur = 600, min = 18, extra = true,
    ids = { 1008, 8455, 10169, 10170 } },
  { key = "dampen", name = "Dampen Magic", class = "MAGE", dur = 600, min = 12, extra = true,
    ids = { 604, 8450, 8451, 10173, 10174 } },
  { key = "unending", name = "Unending Breath", class = "WARLOCK", dur = 600, min = 16, extra = true, ids = { 5697 } },
  { key = "waterbreath", name = "Water Breathing", class = "SHAMAN", dur = 600, min = 22, extra = true, ids = { 131 } },
  { key = "waterwalk", name = "Water Walking", class = "SHAMAN", dur = 600, min = 28, extra = true, ids = { 546 } },
  { key = "detect", name = "Detect Invisibility", class = "WARLOCK", dur = 600, min = 26, extra = true,
    ids = { 132, 2970, 11743 } },
}
Core.BUFF, Core.byId = {}, {}
for i, b in ipairs(Core.BUFFS) do
  b.order = i
  Core.BUFF[b.key] = b
  for _, id in ipairs(b.ids) do Core.byId[id] = b.key end
end

Core.PORTALS = {
  { key = "stormwind", name = "Stormwind", faction = "Alliance", min = 40, tp = 20, map = 1453 },
  { key = "ironforge", name = "Ironforge", faction = "Alliance", min = 40, tp = 20, map = 1455 },
  { key = "darnassus", name = "Darnassus", faction = "Alliance", min = 50, tp = 30, map = 1457 },
  { key = "orgrimmar", name = "Orgrimmar", faction = "Horde", min = 40, tp = 20, map = 1454 },
  { key = "undercity", name = "Undercity", faction = "Horde", min = 40, tp = 20, map = 1458 },
  { key = "thunderbluff", name = "Thunder Bluff", faction = "Horde", min = 50, tp = 30, map = 1456 },
}
Core.PORTAL = {}
for _, p in ipairs(Core.PORTALS) do Core.PORTAL[p.key] = p end

-- which of the main buffs do something for a class (Mark of the Wild, Fortitude and Kings help everyone)
local MAIN = {
  ROGUE = { "might" }, WARRIOR = { "might" },
  MAGE = { "wisdom", "intellect", "spirit" }, WARLOCK = { "wisdom", "intellect", "spirit" }, PRIEST = { "wisdom", "intellect", "spirit" },
  HUNTER = { "wisdom", "intellect" },
}
local HYBRID = { DRUID = true, SHAMAN = true, PALADIN = true }
Core.HYBRID = HYBRID

-- "need", "extra" (can help, off by default) or "hidden" (does nothing for you, or you cast it yourself)
function Core.fit(key, class, role)
  local b = Core.BUFF[key]
  if b.class == class and not b.blessing then return "hidden" end
  if b.extra then return "extra" end
  if key == "motw" or key == "fort" or key == "kings" then return "need" end
  if HYBRID[class] then
    if key == "intellect" then return "need" end
    if key == "might" then return role == "melee" and "need" or "extra" end
    return role == "melee" and "extra" or "need"
  end
  for _, k in ipairs(MAIN[class] or {}) do if k == key then return "need" end end
  return "hidden"
end

----------------------------------------------------------------------------------------------------
-- Saved data
----------------------------------------------------------------------------------------------------

Core.DEFAULTS = {
  -- lang, askEN, askDE: set on the first start from the language of the game
  look = "modern", uiScale = 100, minimap = true, minimapAngle = 220,
  open = "always",        -- the small window opens by itself: always | city | never
  miniScale = 100,
  miniEscape = true,      -- Escape closes the small window
  arrow = true,           -- the arrow over the player you ask
  arrowSize = 100, arrowFlash = "pulse", arrowColor = "gold",   -- how it looks, see Mini.FLASHES and Mini.COLORS
  minLevel = 1,           -- only players from this level on are asked for buffs, 1 = everybody
  thanks = true,
  tip = "off",            -- the tip offered in a portal whisper
  miniTab = "buffs",
  buffsOn = true, portalsOn = true,       -- the two halves of WSW, at least one stays on
  skipAuction = true, skipBank = true, skipInn = true, skipFlight = true,   -- leave out players who are busy with these NPCs
}

function Core.initDB()
  if type(WSWDB) ~= "table" then WSWDB = {} end
  local db = WSWDB
  db.v = 1
  for _, k in ipairs({ "settings", "own", "mode", "ignored", "asked", "chars", "npcs" }) do
    if type(db[k]) ~= "table" then db[k] = {} end
  end
  local s = db.settings
  if s.lang == nil then
    local de = call(GetLocale) == "deDE"
    s.lang, s.askEN, s.askDE = de and "de" or "en", true, de
  end
  for k, v in pairs(Core.DEFAULTS) do if s[k] == nil then s[k] = v end end
  if not s.askEN and not s.askDE then s.askEN = true end
  if not s.buffsOn and not s.portalsOn then s.buffsOn = true end
  for _, l in ipairs({ "en", "de" }) do
    if type(db.own[l]) ~= "table" then db.own[l] = {} end
    if type(db.mode[l]) ~= "table" then db.mode[l] = {} end
  end
  return db
end
function Core.S() return WSWDB.settings end

-- the languages you ask in, your addon language first
function Core.langs()
  local s, out = Core.S(), {}
  for _, l in ipairs(s.lang == "de" and { "de", "en" } or { "en", "de" }) do
    if l == "en" and s.askEN or l == "de" and s.askDE then out[#out + 1] = l end
  end
  return out
end
function Core.setAsk(lang, on)
  local s = Core.S()
  local mine, other = lang == "en" and "askEN" or "askDE", lang == "en" and "askDE" or "askEN"
  s[mine] = on and true or false
  if not on and not s[other] then s[mine] = true return false end   -- one language always stays on
  Core.changed()
  return true
end

-- "buffs" or "portals": is this half of WSW switched on?
function Core.on(kind) return Core.S()[kind .. "On"] ~= false end
function Core.setOn(kind, on)
  local other = kind == "buffs" and "portals" or "buffs"
  if not on and not Core.on(other) then return false end            -- one of the two always stays on
  Core.S()[kind .. "On"] = on and true or false
  if WSW.Tour then WSW.Tour.stop(true) end                          -- its steps have changed
  Core.changed()
  return true
end

local listeners = {}
function Core.onChange(fn) listeners[#listeners + 1] = fn end
function Core.changed() for _, fn in ipairs(listeners) do fn() end end

function Core.now() return time() end

----------------------------------------------------------------------------------------------------
-- Names. A player on Forever is "First Surname".
----------------------------------------------------------------------------------------------------

function Core.clean(name)
  name = Str(name)
  if not name then return nil end
  local first, rest = name:match("^([^%-%s]+)%-(.+)$")
  if first then name = (rest:find("%d") or rest:find("Pv")) and first or (first .. " " .. rest) end
  if name:find("[%c%[%];/|]") then return nil end
  return (name:gsub("^%s+", ""):gsub("%s+$", ""))
end
function Core.unitName(unit)
  local first, last = call(UnitName, unit)
  first, last = Str(first), Str(last)
  if not first or first == UNKNOWNOBJECT then return nil end
  if last and not first:find(" ", 1, true) then first = first .. " " .. last end
  return Core.clean(first)
end
function Core.firstName(name) return (name or ""):match("^%S+") or name end
function Core.me() if not Core.meName then Core.meName = Core.unitName("player") end return Core.meName or "?" end

----------------------------------------------------------------------------------------------------
-- You: class, role, wanted buffs (per character)
----------------------------------------------------------------------------------------------------

function Core.char()
  local me = Core.me()
  local c = WSWDB.chars[me]
  if type(c) ~= "table" then c = { buffs = {}, portals = {}, role = "auto" } WSWDB.chars[me] = c end
  return c
end
function Core.class() local _, c = call(UnitClass, "player") return Str(c) or "ROGUE" end
function Core.faction() return Str(call(UnitFactionGroup, "player")) end

-- melee or caster, for druids, shamans and paladins: from the talents, else from the bigger attribute
function Core.autoRole()
  local si = C_SpecializationInfo
  if si then
    local i = Num(call(si.GetSpecialization))
    if i and i > 0 then
      local _, _, _, _, role, stat = call(si.GetSpecializationInfo, i)
      stat, role = Num(stat), Str(role)
      if role == "HEALER" or stat == 4 then return "caster" end
      if role == "TANK" or stat == 1 or stat == 2 then return "melee" end
    end
  end
  local str, agi, int = Num(call(UnitStat, "player", 1)), Num(call(UnitStat, "player", 2)), Num(call(UnitStat, "player", 4))
  if str and int then return math.max(str, agi or 0) > int and "melee" or "caster" end
  return "caster"
end
function Core.role()
  local r = Core.char().role
  if r == "melee" or r == "caster" then return r end
  return Core.autoRole()
end
function Core.fitMe(key) return Core.fit(key, Core.class(), Core.role()) end
function Core.wants(key)
  if Core.demo and Core.demo.tour then return Core.fitMe(key) == "need" end   -- the tour works with any settings
  local v = Core.char().buffs[key]
  if v == nil then return Core.fitMe(key) == "need" end
  return v
end
function Core.setWant(key, on)
  on = on and true or false
  Core.char().buffs[key] = nil
  if on ~= (Core.fitMe(key) == "need") then Core.char().buffs[key] = on end
  Core.changed()
end
function Core.resetWants() Core.char().buffs, Core.char().role = {}, "auto" Core.changed() end

function Core.cities()
  local out, f = {}, Core.faction()
  for _, p in ipairs(Core.PORTALS) do if p.faction == f then out[#out + 1] = p end end
  return out
end
function Core.wantsCity(key) return Core.demo ~= nil and Core.demo.tour or Core.char().portals[key] ~= false end
function Core.setCity(key, on) Core.char().portals[key] = (not on) and false or nil Core.changed() end

----------------------------------------------------------------------------------------------------
-- When WSW may work
----------------------------------------------------------------------------------------------------

function Core.inCombat() return Yes(call(InCombatLockdown)) end

-- the game blocks whispers from addons in dungeons, raids and running PvP matches
function Core.chatBlocked()
  if Core.demo then return false end
  if C_ChatInfo and Yes(call(C_ChatInfo.InChatMessagingLockdown)) then return true end
  local r = C_RestrictedActions
  local t = Enum and Enum.AddOnRestrictionType and Enum.AddOnRestrictionType.Chat
  if r and t and r.GetAddOnRestrictionState then
    local st = Num(call(r.GetAddOnRestrictionState, t))
    if st and st > 0 then return true end
  end
  return false
end
function Core.inInstance() local a, kind = call(IsInInstance) return Yes(a), Str(kind) end
function Core.inCity() return Yes(call(IsResting)) end

----------------------------------------------------------------------------------------------------
-- Your buffs right now
----------------------------------------------------------------------------------------------------

Core.have = {}           -- [buff key] = { left until (time) or nil, from = name }
local lastAura = {}      -- [buff key] = { id, ends }
local scanned = false
local names              -- [the game's own name of the spell] = buff key

local function spellNames()
  if names then return names end
  names = {}
  local get = C_Spell and C_Spell.GetSpellName
  if get then
    for id, key in pairs(Core.byId) do
      local n = Str(call(get, id))
      if n then names[n] = key end
    end
  end
  return names
end

local function eachAura(fn)
  local au = C_UnitAuras
  if not au then return false end
  local list = call(au.GetUnitAuras, "player", "HELPFUL", 255)
  if type(list) == "table" and not Secret(list) then
    for _, a in ipairs(list) do fn(a) end
    return true
  end
  if au.GetAuraDataByIndex then
    for i = 1, 255 do
      local a = call(au.GetAuraDataByIndex, "player", i, "HELPFUL")
      if type(a) ~= "table" then break end
      fn(a)
    end
    return true
  end
  return false
end

-- who cast it: a name when the game shows the player, and always the player's id when the game tells it
local function casterOf(a)
  local unit = Str(a.sourceUnit)
  local name = unit and Core.unitName(unit)
  local guid = unit and Str(call(UnitGUID, unit))
    or C_UnitAuras.GetAuraCasterGUID and Str(call(C_UnitAuras.GetAuraCasterGUID, "player", a.auraInstanceID))
  return name or guid and Core.byGuid[guid] or nil, guid
end

-- reads your buffs; a new or renewed one is reported to Core.gotBuff
function Core.scanBuffs()
  if Core.demo then return end
  if C_Secrets and Yes(call(C_Secrets.ShouldAurasBeSecret)) then return end
  local found, fresh = {}, {}
  local t, up = Core.now(), GetTime()
  local ok = eachAura(function(a)
    local id, name = Num(a.spellId), Str(a.name)
    local key = id and Core.byId[id] or name and spellNames()[name]
    if not key then return end
    local ends = Num(a.expirationTime)
    if ends and ends <= 0 then ends = nil end
    local inst = Num(a.auraInstanceID) or 0
    local from, guid = casterOf(a)
    local was = lastAura[key]
    found[key] = { ends = ends and (t + (ends - up)) or nil, from = from, guid = guid, inst = inst, raw = ends }
    if scanned and (not was or (was.inst ~= inst) or (ends and was.raw and ends > was.raw + 5)) then fresh[#fresh + 1] = key end
  end)
  if not ok then return end
  Core.have, lastAura, scanned = found, found, true
  for _, key in ipairs(fresh) do Core.gotBuff(key, found[key].from, found[key].guid) end
end

function Core.isMissing(key)
  local h = Core.have[key]
  if not h then return true end
  local b = Core.BUFF[key]
  return b.dur >= 3600 and h.ends ~= nil and h.ends - Core.now() < Core.DUE
end

-- the wanted buffs you do not have (or that run out soon), in asking order
function Core.missing()
  local out = {}
  if not Core.on("buffs") then return out end
  for _, b in ipairs(Core.BUFFS) do if Core.wants(b.key) and Core.isMissing(b.key) then out[#out + 1] = b end end
  return out
end

----------------------------------------------------------------------------------------------------
-- Players near you
----------------------------------------------------------------------------------------------------

Core.seen = {}           -- [name] = { name, class, level, guid, t, first, unit }
Core.byGuid = {}
Core.whoMages = {}       -- [name] = { name, class, level, t }: found with "Search the whole city"
local order = 0

local units = { "target", "mouseover" }
for i = 1, 40 do units[#units + 1] = "nameplate" .. i end
for i = 1, 4 do units[#units + 1] = "party" .. i end
for i = 1, 40 do units[#units + 1] = "raid" .. i end
local GIVERS = { DRUID = true, PRIEST = true, PALADIN = true, MAGE = true, WARLOCK = true, SHAMAN = true }

-- Busy players: they have a banker, an auctioneer, an innkeeper or a flight master as a target
local BUSY = { auction = "skipAuction", bank = "skipBank", inn = "skipInn", flight = "skipFlight" }
local npcKind = {}
for kind, ids in pairs(WSW.NPCS) do for _, id in ipairs(ids) do npcKind[id] = kind end end

-- the number of an NPC; nil for players, things, and when the game keeps it secret
function Core.npcId(unit)
  if not Yes(call(UnitExists, unit)) or Yes(call(UnitIsPlayer, unit)) then return nil end
  local id = UnitCreatureID and Num(call(UnitCreatureID, unit))
  if id then return id end
  local guid = Str(call(UnitGUID, unit))
  return guid and tonumber(guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-"))
end
function Core.npcKind(id) return id and (npcKind[id] or WSWDB.npcs[id]) or nil end
-- what keeps a player busy right now: "auction", "bank", "inn", "flight" or nil. Only what you want to skip counts.
function Core.busy(p)
  if Core.demo or not p.busy or GetTime() - p.busyT > Core.BUSY then return nil end
  return Core.S()[BUSY[p.busy]] and p.busy or nil
end

-- you use an NPC yourself: WSW remembers what it is
function Core.learn(kind)
  local id = Core.npcId("npc")
  if not id or Core.npcKind(id) then return end
  WSWDB.npcs[id] = kind
  local name = Str((call(UnitName, "npc"))) or "?"
  WSW.say(kind == "auction" and L("Learned: %s is a new auctioneer.", name) or kind == "bank" and L("Learned: %s is a new banker.", name)
    or kind == "inn" and L("Learned: %s is a new innkeeper.", name) or L("Learned: %s is a new flight master.", name))
end
function Core.learned() local n = 0 for _ in pairs(WSWDB.npcs) do n = n + 1 end return n end

local function look(unit, t)
  if not Yes(call(UnitExists, unit)) or not Yes(call(UnitIsPlayer, unit)) or Yes(call(UnitIsUnit, unit, "player")) then return end
  local _, class = call(UnitClass, unit)
  class = Str(class)
  if not class or not GIVERS[class] then return end
  if Str(call(UnitFactionGroup, unit)) ~= Core.faction() then return end
  if Yes(call(UnitIsDeadOrGhost, unit)) or Yes(call(UnitIsAFK, unit)) or Yes(call(UnitIsDND, unit)) then return end
  if UnitIsConnected and not Yes(call(UnitIsConnected, unit)) then return end
  if (unit:find("^party") or unit:find("^raid")) and UnitIsVisible and not Yes(call(UnitIsVisible, unit)) then return end
  local name = Core.unitName(unit)
  if not name then return end
  local p = Core.seen[name]
  if not p then order = order + 1 p = { name = name, first = order } Core.seen[name] = p end
  p.class, p.level, p.guid, p.t, p.unit = class, Num(call(UnitLevel, unit)) or 0, Str(call(UnitGUID, unit)), t, unit
  if p.guid then Core.byGuid[p.guid] = name end
  local kind = Core.npcKind(Core.npcId(unit .. "target"))
  if kind then p.busy, p.busyT = kind, t end
end

function Core.scanPlayers()
  if Core.demo then return end
  local t = GetTime()
  for _, u in ipairs(units) do look(u, t) end
  for name, p in pairs(Core.seen) do if t - p.t > Core.GRACE then Core.seen[name] = nil end end
  for name, p in pairs(Core.whoMages) do if t - p.t > 600 then Core.whoMages[name] = nil end end
end

function Core.near(name) return Core.seen[name] or Core.whoMages[name] end

-- "Lv 60"; the game hides the level of players far above you
function Core.levelText(level) return "Lv " .. ((level or 0) > 0 and level or "??") end
-- the level of a player: as seen now, else as remembered
function Core.levelOf(name, saved)
  local p = Core.near(name)
  return p and p.level and p.level > 0 and p.level or saved
end

----------------------------------------------------------------------------------------------------
-- Asked and ignored players
----------------------------------------------------------------------------------------------------

-- asked[name] = { class, buffs = rec, portals = rec }, rec = { t, lang, key, reply, gave, gaveKey, thanked }
function Core.asked()
  if Core.demo then return Core.demo.asked end
  local me = Core.me()
  if type(WSWDB.asked[me]) ~= "table" then WSWDB.asked[me] = {} end
  return WSWDB.asked[me]
end
function Core.askRec(name, kind)
  local a = Core.asked()[name]
  local r = a and a[kind]
  if r and Core.now() - r.t < Core.SESSION then return r end
end
function Core.ignoredList() return Core.demo and Core.demo.ignored or WSWDB.ignored end
function Core.isIgnored(name)
  local i = Core.ignoredList()[name]
  if not i then return false end
  if i.till ~= 0 and i.till <= Core.now() then Core.ignoredList()[name] = nil return false end
  return true
end
-- how: "hour", "today" or "always"
function Core.ignore(name, how, class)
  local t = Core.now()
  local till = 0
  if how == "today" then
    local d = date("*t", t)
    till = time({ year = d.year, month = d.month, day = d.day + 1, hour = 0, min = 0, sec = 0 })
  elseif how ~= "always" then till = t + 3600 end
  local a = Core.asked()[name]
  Core.ignoredList()[name] = { till = till, class = class, level = Core.levelOf(name, a and a.level) }
  Core.changed()
end
function Core.bringBack(name)
  Core.ignoredList()[name] = nil
  Core.asked()[name] = nil
  Core.changed()
end

function Core.cleanUp()
  local t = Core.now()
  for me, list in pairs(WSWDB.asked) do
    if type(list) ~= "table" then WSWDB.asked[me] = nil else
      for name, a in pairs(list) do
        for _, kind in ipairs({ "buffs", "portals" }) do
          if a[kind] and (t - (a[kind].t or 0) >= Core.SESSION or a[kind].t > t + 60) then a[kind] = nil end
        end
        if not a.buffs and not a.portals then list[name] = nil end
      end
    end
  end
  for name, i in pairs(WSWDB.ignored) do if i.till ~= 0 and i.till <= t then WSWDB.ignored[name] = nil end end
end

-- the list in Settings: { name, class, why, till (0 = always) }
function Core.hiddenPlayers()
  local out, t = {}, Core.now()
  for name, i in pairs(Core.ignoredList()) do
    if Core.isIgnored(name) then out[#out + 1] = { name = name, class = i.class, level = Core.levelOf(name, i.level), why = "You hid this player", till = i.till } end
  end
  for name, a in pairs(Core.asked()) do
    if not Core.ignoredList()[name] then
      for _, k in ipairs({ { "buffs", "No reaction, hidden for buffs only" }, { "portals", "No reaction, hidden for portals only" } }) do
        local r = Core.askRec(name, k[1])
        if r and not r.gave and not r.reply and t - r.t >= Core.ROW_WAIT then
          out[#out + 1] = { name = name, class = a.class, level = Core.levelOf(name, a.level), why = k[2], till = r.t + Core.SESSION }
        end
      end
    end
  end
  table.sort(out, function(a, b) if a.name ~= b.name then return a.name < b.name end return a.why < b.why end)
  return out
end

----------------------------------------------------------------------------------------------------
-- Who to ask for what
----------------------------------------------------------------------------------------------------

-- the lowest level you want to ask for buffs (Settings, Asking). A player whose level the game hides ("??") is at least 10 above you
local function highEnough(level)
  local min = tonumber(Core.S().minLevel) or 1
  if min <= 1 or Core.demo and Core.demo.tour then return true end
  if level < 0 then level = (Num(call(UnitLevel, "player")) or 0) + 10 end
  return level >= min
end
local function hasSpell(p, b) return p.class == b.class and (p.level <= 0 or p.level >= b.min) end
local function canGive(p, b) return hasSpell(p, b) and highEnough(p.level) end
-- is somebody near you left out only because of that level?
function Core.tooLowNear()
  for _, b in ipairs(Core.missing()) do
    for name, p in pairs(Core.seen) do
      if hasSpell(p, b) and not highEnough(p.level) and not Core.askRec(name, "buffs") and not Core.isIgnored(name) then return true end
    end
  end
  return false
end

-- is somebody near you left out only because they are busy?
function Core.busyNear()
  for _, b in ipairs(Core.missing()) do
    for name, p in pairs(Core.seen) do
      if canGive(p, b) and Core.busy(p) and not Core.askRec(name, "buffs") and not Core.isIgnored(name) then return true end
    end
  end
  return false
end

-- Candidates for buffs: { name, class, key }, the next one to ask first. Each player gets one buff to be asked for.
-- Buffs already asked for go to the end of a player's options, so a second paladin is asked for the other blessing.
-- A paladin whose blessing is on you is not asked for another one: it would replace the first.
function Core.buffCandidates()
  local missing = Core.missing()
  if #missing == 0 then return {} end
  local pending, t = {}, Core.now()
  for name, a in pairs(Core.asked()) do
    local r = Core.askRec(name, "buffs")
    if r and not r.gave and (t - r.t < Core.ROW_WAIT or r.reply and t - r.reply < Core.ROW_REPLY) then pending[r.key] = true end
  end
  local blessed = {}
  for key, h in pairs(Core.have) do
    if Core.BUFF[key].blessing and not Core.isMissing(key) then
      if h.from then blessed[h.from] = true end
      if h.guid then blessed[h.guid] = true end
    end
  end
  local people = {}
  for name, p in pairs(Core.seen) do
    if not Core.askRec(name, "buffs") and not Core.isIgnored(name) and not Core.busy(p)
      and not (p.class == "PALADIN" and (blessed[name] or p.guid and blessed[p.guid])) then people[#people + 1] = p end
  end
  table.sort(people, function(a, b) return a.first < b.first end)
  local used, out = {}, {}
  for _, p in ipairs(people) do
    local best
    for _, b in ipairs(missing) do
      if canGive(p, b) then
        local n = (used[b.key] or 0) + (pending[b.key] and 1 or 0)
        if not best or n < best.n then best = { b = b, n = n } end
      end
    end
    if best then
      local key = best.b.key
      out[#out + 1] = { name = p.name, class = p.class, level = p.level, key = key, rank = best.n, order = best.b.order, first = p.first }
      used[key] = (used[key] or 0) + 1
    end
  end
  table.sort(out, function(a, b)
    if a.rank ~= b.rank then return a.rank < b.rank end
    if a.order ~= b.order then return a.order < b.order end
    return a.first < b.first
  end)
  return out
end

-- the players near you who can give this buff: "Kira Stonewell (Lv 60), ..."
function Core.giversText(b)
  local list, out = {}, {}
  for _, p in pairs(Core.seen) do if canGive(p, b) then list[#list + 1] = p end end
  table.sort(list, function(x, y) return x.first < y.first end)
  for i, p in ipairs(list) do
    if i > 8 then out[i] = "..." break end
    out[i] = p.name .. " (" .. Core.levelText(p.level) .. ")"
  end
  return table.concat(out, ", ")
end

-- the mages who can open a portal to this city, near ones first; how many are near; how many are near but busy
function Core.mages(key)
  local p, out, near, busy = Core.PORTAL[key], {}, 0, 0
  local function add(m, far)
    if m.class == "MAGE" and m.level >= p.min and not Core.askRec(m.name, "portals") and not Core.isIgnored(m.name) then
      if not far and Core.busy(m) then busy = busy + 1 return end
      out[#out + 1] = { name = m.name, class = "MAGE", level = m.level, key = key, far = far, first = m.first or 0 }
      if not far then near = near + 1 end
    end
  end
  for _, m in pairs(Core.seen) do add(m, false) end
  for name, m in pairs(Core.whoMages) do if not Core.seen[name] then add(m, true) end end
  table.sort(out, function(a, b)
    if a.far ~= b.far then return not a.far end
    if a.first ~= b.first then return a.first < b.first end
    return a.name < b.name
  end)
  return out, near, busy
end

-- the rows of players already asked: gave, replied, waiting
function Core.askedRows(kind)
  local out, t = {}, Core.now()
  if not Core.on(kind) then return out end
  for name, a in pairs(Core.asked()) do
    local r = Core.askRec(name, kind)
    if r and not Core.isIgnored(name) then
      local state
      if r.gave then if t - r.gave < Core.ROW_GAVE then state = "gave" end
      elseif r.reply then if t - r.reply < Core.ROW_REPLY then state = "reply" end
      elseif t - r.t < Core.ROW_WAIT and (Core.near(name) or kind == "portals") then
        if kind == "portals" or not Core.wants(r.key) or Core.isMissing(r.key) then state = "wait" end
      end
      if state then out[#out + 1] = { name = name, class = a.class, level = Core.levelOf(name, a.level), key = r.key, state = state, rec = r } end
    end
  end
  local w = { gave = 1, reply = 2, wait = 3 }
  table.sort(out, function(a, b)
    if a.state ~= b.state then return w[a.state] < w[b.state] end
    if a.rec.t ~= b.rec.t then return a.rec.t > b.rec.t end
    return a.name < b.name
  end)
  return out
end

----------------------------------------------------------------------------------------------------
-- Sentences
----------------------------------------------------------------------------------------------------

function Core.mode(lang, key) return WSWDB.mode[lang][key] == "own" and "own" or "template" end
function Core.setMode(lang, key, mode) WSWDB.mode[lang][key] = mode == "own" and "own" or nil end
function Core.own(lang, key)
  local o = WSWDB.own[lang][key]
  if type(o) ~= "table" then o = { "", "", "", "", "" } WSWDB.own[lang][key] = o end
  return o
end
function Core.copyTemplate(lang, key)
  local o = Core.own(lang, key)
  for i, s in ipairs(WSW.TEMPLATES[lang][key]) do o[i] = s end
end

-- one line that is safe to whisper: no colour codes, no line breaks, at most 255 bytes, never half a letter
function Core.safe(s)
  s = tostring(s or ""):gsub("[%c|]", " "):gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
  if #s > 255 then
    local n = 255
    while n > 0 and (s:byte(n + 1) or 0) >= 128 and (s:byte(n + 1) or 0) < 192 do n = n - 1 end
    s = s:sub(1, n)
  end
  return s
end

Core.TIPS = { "off", "30s", "40s", "50s", "60s", "70s", "80s", "90s", "1g", "2g", "3g" }
-- only the amount goes behind the whisper: "sw portal plz :D 50s"
local function tipText()
  for i = 2, #Core.TIPS do if Core.TIPS[i] == Core.S().tip then return " " .. Core.TIPS[i] end end
  return ""
end

local lastPick = {}
function Core.sentence(lang, key, name)
  local list = {}
  if Core.mode(lang, key) == "own" then
    for _, s in ipairs(Core.own(lang, key)) do if Core.safe(s) ~= "" then list[#list + 1] = s end end
  end
  if #list == 0 then list = WSW.TEMPLATES[lang][key] end
  local id = lang .. key
  local i = math.random(#list)
  if #list > 1 and list[i] == lastPick[id] then i = i % #list + 1 end
  lastPick[id] = list[i]
  local first = Core.firstName(name):gsub("%%", "%%%%")
  local text = list[i]:gsub("{[Nn][Aa][Mm][Ee]}", first)
  if Core.PORTAL[key] then text = text .. tipText() end
  return Core.safe(text)
end

----------------------------------------------------------------------------------------------------
-- Asking and thanking
----------------------------------------------------------------------------------------------------

function Core.whisper(name, text)
  if Core.demo then      -- never sent
    if not WSW.Tour.whisper(name, text) then WSW.say(L("Sample, not sent. To %s: %s", name, text)) end
    return true
  end
  if Core.chatBlocked() then return false end
  local send = C_ChatInfo and C_ChatInfo.SendChatMessage or SendChatMessage
  return (pcall(send, text, "WHISPER", nil, name))
end

-- asks one player once; returns true when the whisper went out
function Core.ask(name, key, lang)
  local kind = Core.PORTAL[key] and "portals" or "buffs"
  local p = Core.near(name)
  if not p or Core.askRec(name, kind) or Core.isIgnored(name) then return false end
  if not Core.whisper(name, Core.sentence(lang, key, name)) then
    WSW.say(L("The game does not let addons whisper here. Try again outside."))
    return false
  end
  local list = Core.asked()
  list[name] = list[name] or {}
  list[name].class, list[name].guid, list[name].level = p.class, p.guid, Core.levelOf(name)
  list[name][kind] = { t = Core.now(), lang = lang, key = key }
  if Core.demo then Core.demo.answer(name, kind) end
  Core.changed()
  return true
end

local function thank(name, rec)
  if rec.thanked then return end
  rec.thanked = true
  if not Core.S().thanks then return end
  local lang = rec.lang
  if not Core.S()[lang == "de" and "askDE" or "askEN"] then lang = Core.langs()[1] end
  local demo = Core.demo      -- a sample thank-you must never go out for real after the sample data was switched off
  C_Timer.After(3 + math.random() * 3, function()
    if Core.demo == demo then Core.whisper(name, Core.sentence(lang, "thanks", name)) end
  end)
end

-- a buff landed on you: was it someone you asked?
function Core.gotBuff(key, from, guid)
  local class, t = Core.BUFF[key].class, Core.now()
  local name = from
  if not name and guid then
    for n, a in pairs(Core.asked()) do if a.guid == guid then name = n end end
    if not name then return end
  elseif not name then
    -- the game did not tell who it was: only sure when exactly one asked player fits
    for n, a in pairs(Core.asked()) do
      local r = Core.askRec(n, "buffs")
      if r and r.key == key and not r.gave and t - r.t < Core.GIVE_WINDOW then
        if name then return end
        name = n
      end
    end
  end
  local a = name and Core.asked()[name]
  local r = a and Core.askRec(name, "buffs")
  if not r or r.gave or t - r.t >= Core.GIVE_WINDOW or (a.class and a.class ~= class) then return end
  r.gave, r.gaveKey = t, key
  thank(name, r)
  Core.changed()
end

-- you came out of a loading screen in a city a mage was asked for: thank the one it must have been
function Core.arrived(map)
  local fits, replied, t = {}, {}, Core.now()
  for name in pairs(Core.asked()) do
    local r = Core.askRec(name, "portals")
    if r and not r.gave and Core.PORTAL[r.key] and Core.PORTAL[r.key].map == map and t - r.t < Core.GIVE_WINDOW then
      fits[#fits + 1] = name
      if r.reply then replied[#replied + 1] = name end
    end
  end
  local name = #fits == 1 and fits[1] or #replied == 1 and replied[1]
  if not name then return end
  local r = Core.askRec(name, "portals")
  r.gave, r.gaveKey = t, r.key
  thank(name, r)
  Core.changed()
end

-- a whisper came in
function Core.gotWhisper(sender, guid)
  local name = guid and Core.byGuid[guid] or Core.clean(sender)
  local a = name and Core.asked()[name]
  if not a then return end
  for _, kind in ipairs({ "buffs", "portals" }) do
    local r = Core.askRec(name, kind)
    if r and not r.gave then r.reply = Core.now() end
  end
  Core.changed()
end

----------------------------------------------------------------------------------------------------
-- "Search the whole city": one /who for mages in your zone
----------------------------------------------------------------------------------------------------

local whoFrames, whoWait
local function whoDone()
  if whoFrames then
    for _, f in ipairs(whoFrames) do pcall(f.RegisterEvent, f, "WHO_LIST_UPDATE") end
    whoFrames = nil
    pcall(C_FriendList.SetWhoToUi, false)
  end
end

function Core.searchCity()
  if Core.demo then WSW.say(L("Sample data is on, so WSW does not search.")) return end
  if not (C_FriendList and C_FriendList.SendWho) then return end
  if whoWait then return end
  local min = 60
  for _, c in ipairs(Core.cities()) do if Core.wantsCity(c.key) then min = math.min(min, c.min) end end
  local class = LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE.MAGE or "Mage"
  local zone = Str(call(GetRealZoneText)) or ""
  -- the game's own windows would pop up with the result: they do not listen for this one search
  whoFrames = {}
  if GetFramesRegisteredForEvent then
    for _, f in ipairs({ GetFramesRegisteredForEvent("WHO_LIST_UPDATE") }) do
      if f ~= Core.frame and pcall(f.UnregisterEvent, f, "WHO_LIST_UPDATE") then whoFrames[#whoFrames + 1] = f end
    end
  end
  whoWait = GetTime()
  local mine = whoWait
  pcall(C_FriendList.SetWhoToUi, true)
  local ok = pcall(C_FriendList.SendWho, string.format('%s"%s" %s"%s" %d-60', WHO_TAG_CLASS or "c-", class, WHO_TAG_ZONE or "z-", zone, min),
    Enum and Enum.SocialWhoOrigin and Enum.SocialWhoOrigin.Social or 1)
  if not ok then whoWait = nil whoDone() WSW.say(L("The search did not work. Try again in a moment.")) return end
  Core.changed()
  C_Timer.After(8, function()
    if whoWait == mine then whoWait = nil whoDone() WSW.say(L("No answer from the search. The game allows only one every few seconds.")) Core.changed() end
  end)
end
function Core.searching() return whoWait ~= nil end

function Core.whoResult()
  if not whoWait then return end
  whoWait = nil
  local n = Num(call(C_FriendList.GetNumWhoResults)) or 0
  local found = 0
  for i = 1, n do
    local w = call(C_FriendList.GetWhoInfo, i)
    if type(w) == "table" and w.filename == "MAGE" then
      local name = Core.clean(w.fullName)
      if name and name ~= Core.me() then
        Core.whoMages[name] = { name = name, class = "MAGE", level = Num(w.level) or 0, t = GetTime() }
        found = found + 1
      end
    end
  end
  whoDone()
  WSW.say(found == 1 and L("Found 1 mage in this zone.") or L("Found %d mages in this zone.", found))
  Core.changed()
end

----------------------------------------------------------------------------------------------------
-- Names over other players: WSW sees players near you through them
----------------------------------------------------------------------------------------------------

local function cvar(name)
  local get = C_CVar and C_CVar.GetCVar or GetCVar
  return Str(call(get, name))
end
function Core.namesOn() return cvar("nameplateShowFriendlyPlayers") ~= "0" and cvar("nameplateShowAll") ~= "0" end
function Core.setNames(on)
  if Core.inCombat() then WSW.say(L("Not in combat. Try again after the fight.")) return false end
  local set = C_CVar and C_CVar.SetCVar or SetCVar
  call(set, "nameplateShowFriendlyPlayers", on and "1" or "0")
  if on then call(set, "nameplateShowAll", "1") end
  Core.changed()
  return true
end

-- the nameplate of a player, for the arrow
function Core.plateOf(name)
  if not (C_NamePlate and C_NamePlate.GetNamePlateForUnit) then return nil end
  for i = 1, 40 do
    local u = "nameplate" .. i
    if Yes(call(UnitExists, u)) and Core.unitName(u) == name then return call(C_NamePlate.GetNamePlateForUnit, u) end
  end
end
-- your target, for the arrow test: a name (or just "target", when the game keeps it secret) and the class
function Core.targetName()
  if not Yes(call(UnitExists, "target")) then return nil end
  return Core.unitName("target") or "target", Str((select(2, call(UnitClass, "target"))))
end
function Core.targetPlate()
  return C_NamePlate and C_NamePlate.GetNamePlateForUnit and call(C_NamePlate.GetNamePlateForUnit, "target") or nil
end

----------------------------------------------------------------------------------------------------
-- Events
----------------------------------------------------------------------------------------------------

function Core.tick()
  if Core.inCombat() then return end
  Core.scanPlayers()
  if WSW.Mini then WSW.Mini.tick() end
end

-- what the window that just opened says about the NPC
local WINDOW = { Banker = "bank", CharacterBanker = "bank", Auctioneer = "auction", TaxiNode = "flight", Binder = "inn" }
local OPENED = { BANKFRAME_OPENED = "bank", AUCTION_HOUSE_SHOW = "auction", TAXIMAP_OPENED = "flight", CONFIRM_BINDER = "inn" }
local function windowKind(event, id)
  if OPENED[event] then return OPENED[event] end
  local types = Enum and Enum.PlayerInteractionType
  id = types and Num(id)
  if id then for name, kind in pairs(WINDOW) do if types[name] == id then return kind end end end
end

function Core.start()
  local f = CreateFrame("Frame")
  Core.frame = f
  for _, e in ipairs({ "UNIT_AURA", "CHAT_MSG_WHISPER", "WHO_LIST_UPDATE", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_DISABLED",
    "PLAYER_REGEN_ENABLED", "PLAYER_UPDATE_RESTING", "ZONE_CHANGED_NEW_AREA", "PLAYER_TALENT_UPDATE", "PLAYER_SPECIALIZATION_CHANGED",
    "TRAIT_CONFIG_UPDATED", "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED", "PLAYER_TARGET_CHANGED",
    "PLAYER_INTERACTION_MANAGER_FRAME_SHOW", "BANKFRAME_OPENED", "AUCTION_HOUSE_SHOW", "TAXIMAP_OPENED", "CONFIRM_BINDER" }) do pcall(f.RegisterEvent, f, e) end
  f:SetScript("OnEvent", function(_, event, ...)
    if event == "UNIT_AURA" then
      if (...) == "player" and not f.auraSoon then
        f.auraSoon = true
        C_Timer.After(0.2, function() f.auraSoon = nil Core.scanBuffs() if WSW.Mini then WSW.Mini.refresh() end end)
      end
    elseif event == "CHAT_MSG_WHISPER" then
      local _, sender = ...
      Core.gotWhisper(Str(sender), Str((select(12, ...))))
    elseif event == "WHO_LIST_UPDATE" then Core.whoResult()
    elseif event == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" or OPENED[event] then
      local kind = windowKind(event, (...))
      if kind then Core.learn(kind) end
    elseif event == "PLAYER_ENTERING_WORLD" then
      local login, reload = ...
      WSW.Mini.dismissed = nil
      wipe(Core.seen) wipe(Core.whoMages)
      C_Timer.After(1.5, function()
        Core.scanBuffs()
        if not login and not reload and C_Map then Core.arrived(Num(call(C_Map.GetBestMapForUnit, "player"))) end
        Core.changed()
      end)
    elseif event == "PLAYER_REGEN_DISABLED" then WSW.Mini.combat(true)
    elseif event == "PLAYER_REGEN_ENABLED" then Core.scanBuffs() WSW.Mini.combat(false)
    elseif event == "NAME_PLATE_UNIT_ADDED" or event == "NAME_PLATE_UNIT_REMOVED" or event == "PLAYER_TARGET_CHANGED" then WSW.Mini.placeArrow()
    else Core.changed() end
  end)
  Core.cleanUp()
  C_Timer.NewTicker(1, Core.tick)
  C_Timer.NewTicker(60, function() if not Core.demo then Core.cleanUp() end end)
end

----------------------------------------------------------------------------------------------------
-- Sample data: made-up players, nothing is whispered and nothing is saved
----------------------------------------------------------------------------------------------------

local SAMPLE = { { "Kira Stonewell", "PRIEST", 60 }, { "Borin Deepforge", "PALADIN", 58 }, { "Maela Dawnford", "PALADIN", 60 },
  { "Thalen Brightoak", "DRUID", 47 }, { "Sanna Whitlock", "MAGE", 60 }, { "Perrin Ashdown", "MAGE", 44 } }

-- everybody asked or hidden: start over, so that somebody is left to ask
function Core.refillDemo()
  if not Core.demo then return end
  Core.have, Core.demo.asked, Core.demo.ignored = {}, {}, {}
  Core.changed()
end

-- tour = for the guided tour: everybody answers with a buff, and your own buff and level settings do not matter
function Core.setDemo(on, tour)
  if on == (Core.demo ~= nil) then return end
  wipe(Core.seen) wipe(Core.whoMages)
  if on then
    local keep = Core.have
    Core.demo = { asked = {}, ignored = {}, keep = keep, tour = tour, answer = function(name, kind)
      local mine = Core.demo
      if name:find("^T") and not tour then
        C_Timer.After(5, function() if Core.demo == mine then Core.gotWhisper(name) end end)
      elseif kind == "buffs" then
        C_Timer.After(4, function()
          local r = Core.demo == mine and Core.askRec(name, "buffs")
          if r then Core.have[r.key] = { from = name } Core.gotBuff(r.key, name) end
        end)
      end
    end }
    Core.have = {}
    for i, s in ipairs(SAMPLE) do Core.seen[s[1]] = { name = s[1], class = s[2], level = s[3], t = GetTime(), first = i } end
  else
    Core.have, Core.demo = Core.demo.keep, nil
    Core.scanBuffs()
  end
  Core.changed()
end
