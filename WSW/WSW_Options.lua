-- WSW: Whisper Some Wishes - a short page in the game's Options > AddOns list. Everything about WSW and the
-- WASD AddOn Suite is on the About page in WSW's own window; the button here opens it.
local ADDON, WSW = ...
local L = function(...) return WSW.L(...) end

local Options = {}
WSW.Options = Options

local function closeGameOptions()
  if SettingsPanel and SettingsPanel.IsShown and SettingsPanel:IsShown() then
    if HideUIPanel then pcall(HideUIPanel, SettingsPanel) else SettingsPanel:Hide() end
  end
end

local function build(panel)
  local logo = panel:CreateTexture(nil, "ARTWORK")
  logo:SetSize(64, 64)
  logo:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -16)
  logo:SetTexture(WSW.Theme.MEDIA .. "Logo")
  local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalHuge")
  title:SetPoint("TOPLEFT", logo, "TOPRIGHT", 12, -2)
  title:SetText("WSW - " .. WSW.TAGLINE)
  local version = panel:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
  version:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -5)
  local wasd = panel:CreateTexture(nil, "ARTWORK")
  wasd:SetSize(20, 20)
  wasd:SetPoint("TOPLEFT", version, "BOTTOMLEFT", 0, -4)
  wasd:SetTexture(WSW.Theme.MEDIA .. "Suite\\WASD")
  local partOf = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  partOf:SetPoint("LEFT", wasd, "RIGHT", 6, 0)
  local open = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
  open:SetSize(200, 26)
  open:SetPoint("TOPLEFT", logo, "BOTTOMLEFT", 0, -20)
  open:SetScript("OnClick", function()
    closeGameOptions()
    WSW.Settings.about()
  end)
  Options.ui = { version = version, partOf = partOf, open = open }
end

-- again every time the page opens, so it follows the language
local function refresh()
  local ui = Options.ui
  ui.version:SetText(L("Version %s", WSW.VERSION) .. " · /wsw")
  ui.partOf:SetText(WSW.Suite.text("partOf", WSW.lang()))
  ui.open:SetText(L("Open the About page"))
end

function Options.register()
  if Options.category or not (Settings and Settings.RegisterCanvasLayoutCategory) then return end
  local panel = CreateFrame("Frame")
  panel.name = "WSW"
  panel:Hide()
  panel:SetScript("OnShow", function(self)
    if not Options.ui then build(self) end
    refresh()
  end)
  local category = Settings.RegisterCanvasLayoutCategory(panel, "WSW - Whisper Some Wishes")
  Settings.RegisterAddOnCategory(category)
  Options.category, Options.panel = category, panel
end
