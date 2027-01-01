-- WSW: Whisper Some Wishes
-- Asks players near you for buffs and portals (WoW: Forever, Interface 16001). /wsw
-- Files: WSW_Locale (English / German), Suite (the texts all four WASD addons share), WSW_Sentences (the whispers), WSW_NPCs (bankers and co), WSW_Theme (look and parts), WSW_Core (engine),
--        WSW_Mini (small window), WSW_Tour (guided tour), WSW_Settings and WSW_UI (big window), WSW_Options (the game's Options > AddOns page),
--        Bindings.xml (keys for "Ask next"), this file (start, slash commands).
local ADDON, WSW = ...
local Core, UI, Mini = WSW.Core, WSW.UI, WSW.Mini
local L = function(...) return WSW.L(...) end

local function open(tab)
  if (tab == "buffs" or tab == "portals") and not Core.on(tab) and Core.S().setupDone then
    WSW.say(L(tab == "buffs" and "Buffs are switched off. Settings, General switches them on." or "Portals are switched off. Settings, General switches them on."))
    UI.show(true)
    WSW.Settings.open("general")
    return
  end
  UI.show(true)
  UI.selectTab(tab)
end

SLASH_WSW1 = "/wsw"
SlashCmdList.WSW = function(msg)
  local cmd = (msg or ""):lower():match("^%s*(%S*)")
  if cmd == "" then if Core.S().setupDone then Mini.show() else UI.show(true) end
  elseif cmd == "buffs" or cmd == "portals" or cmd == "sentences" or cmd == "settings" then open(cmd)
  elseif cmd == "hidden" or cmd == "ignored" then open("settings") if Core.S().setupDone then WSW.Settings.open("ignored") end
  elseif cmd == "tour" then WSW.Tour.start()
  elseif cmd == "about" then WSW.Settings.about()
  elseif cmd == "reset-window" then
    Core.S().pos = nil
    UI.ui.frame:ClearAllPoints()
    UI.ui.frame:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
    Mini.resetPos()
  elseif cmd == "debug" then WSW.debug = not WSW.debug WSW.say("debug " .. (WSW.debug and "on" or "off"))
  else
    WSW.say("WSW " .. WSW.VERSION .. " - " .. WSW.TAGLINE)
    WSW.say(L("/wsw  open or close the small window"))
    WSW.say(L("/wsw settings  open the big window (also: buffs, portals, sentences, hidden)"))
    WSW.say(L("/wsw tour  the guided tour with made-up players"))
    WSW.say(L("/wsw reset-window  put both windows back   /wsw about  links"))
  end
end

function WSW.bindingNames()
  BINDING_HEADER_WSW = "WSW - " .. WSW.TAGLINE
  _G["BINDING_NAME_CLICK WSWAskNextEN:LeftButton"] = L("Ask next (English)")
  _G["BINDING_NAME_CLICK WSWAskNextDE:LeftButton"] = L("Ask next (German)")
end

local boot = CreateFrame("Frame")
boot:RegisterEvent("ADDON_LOADED")
boot:RegisterEvent("PLAYER_LOGIN")
boot:SetScript("OnEvent", function(_, event, name)
  if event == "ADDON_LOADED" and name == ADDON then
    Core.initDB()
    WSW.bindingNames()
  elseif event == "PLAYER_LOGIN" and Core.inCombat() then
    -- a reload during a fight: the secure buttons can only be made after it
    boot:RegisterEvent("PLAYER_REGEN_ENABLED")
  elseif (event == "PLAYER_LOGIN" or event == "PLAYER_REGEN_ENABLED") and not UI.ui.frame then
    Mini.create()
    UI.create()
    Core.start()
    WSW.Options.register()
    if not Core.S().setupDone then UI.show(true) end
  end
end)

-- addon compartment (the addons button by the minimap)
function WSW_OnAddonCompartmentClick(_, button)
  if button == "RightButton" or not Core.S().setupDone then UI.show() else Mini.show() end
end
