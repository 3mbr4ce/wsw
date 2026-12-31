-- WSW: Whisper Some Wishes - a page in the game's Options > AddOns list: open WSW, About, links.
-- WSW's own settings live in its window (/wsw > Settings); this page only points there.
local ADDON, WSW = ...
local UI = WSW.UI
local L = function(...) return WSW.L(...) end

local Options = {}
WSW.Options = Options

Options.ABOUT_TEXT = "Hey, I'm 3mbr4ce. Right now I spend most of my time in WoW Forever. I'm a pretty casual player, "
  .. "but I know the game, my class and addons really well.\n\n"
  .. "WSW started with a simple wish: standing in a city before a dungeon, I wanted my buffs without typing the same "
  .. "whisper ten times. It finds the players near you who can help, asks them politely and says thanks.\n\n"
  .. "I build my addons for the way I play and figured some of you might enjoy them too. All of them are on my "
  .. "CurseForge page, and everything is free to use."

Options.LINKS = {
  { "Linktree", "https://linktr.ee/3mbr4ce" },
  { "CurseForge", "https://www.curseforge.com/members/3mbr4ce/projects" },
}

-- read-only text field: the link can be selected and copied with Ctrl+C
local function linkBox(parent, url)
  local eb = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
  eb:SetSize(360, 20)
  eb:SetAutoFocus(false)
  eb:SetText(url)
  eb:SetCursorPosition(0)
  eb:SetScript("OnTextChanged", function(self, user) if user then self:SetText(url) self:HighlightText() end end)
  eb:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
  eb:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  eb:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  return eb
end

local function closeGameOptions()
  if SettingsPanel and SettingsPanel.IsShown and SettingsPanel:IsShown() then
    if HideUIPanel then pcall(HideUIPanel, SettingsPanel) else SettingsPanel:Hide() end
  end
end

local function build(panel)
  local icon = panel:CreateTexture(nil, "ARTWORK")
  icon:SetSize(64, 64)
  icon:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -16)
  icon:SetTexture(WSW.Theme.MEDIA .. "Logo")
  local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalHuge")
  title:SetPoint("TOPLEFT", icon, "TOPRIGHT", 12, -6)
  title:SetText("WSW - " .. WSW.TAGLINE)
  local version = panel:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
  version:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
  version:SetText(L("Version %s", WSW.VERSION) .. "   by 3mbr4ce   /wsw")
  local note = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  note:SetPoint("TOPLEFT", icon, "BOTTOMLEFT", 0, -14)
  note:SetWidth(560)
  note:SetJustifyH("LEFT")
  note:SetText(L("Asks players near you for buffs and portals. All settings are in WSW's own window."))

  local open = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
  open:SetSize(200, 26)
  open:SetPoint("TOPLEFT", note, "BOTTOMLEFT", 0, -14)
  open:SetText(L("Open WSW settings"))
  open:SetScript("OnClick", function()
    closeGameOptions()
    UI.show(true)
    if WSW.Settings then WSW.Settings.open("general") end
  end)
  local dash = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
  dash:SetSize(170, 26)
  dash:SetPoint("LEFT", open, "RIGHT", 8, 0)
  dash:SetText(L("Open WSW"))
  dash:SetScript("OnClick", function()
    closeGameOptions()
    WSW.Mini.show(true)
  end)

  local aboutHead = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
  aboutHead:SetPoint("TOPLEFT", open, "BOTTOMLEFT", 0, -24)
  aboutHead:SetText(L("About"))
  local about = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  about:SetPoint("TOPLEFT", aboutHead, "BOTTOMLEFT", 0, -8)
  about:SetWidth(580)
  about:SetJustifyH("LEFT")
  if about.SetSpacing then about:SetSpacing(2) end
  about:SetText(L(Options.ABOUT_TEXT))

  local prev = about
  for i, link in ipairs(Options.LINKS) do
    local lab = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    lab:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 0, i == 1 and -16 or -8)
    lab:SetWidth(140)
    lab:SetJustifyH("LEFT")
    lab:SetText(link[1])
    local eb = linkBox(panel, link[2])
    eb:SetPoint("LEFT", lab, "RIGHT", 10, 0)
    prev = lab
  end
  local hint = panel:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
  hint:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 0, -10)
  hint:SetText(L("Click a link and press Ctrl+C to copy it."))
end

function Options.register()
  if Options.category or not (Settings and Settings.RegisterCanvasLayoutCategory) then return end
  local panel = CreateFrame("Frame")
  panel.name = "WSW"
  panel:Hide()
  panel:SetScript("OnShow", function(self)
    if not self.built then self.built = true build(self) end
  end)
  local category = Settings.RegisterCanvasLayoutCategory(panel, "WSW - Whisper Some Wishes")
  Settings.RegisterAddOnCategory(category)
  Options.category, Options.panel = category, panel
end

-- opens this page in the game's Options (used by /wsw about)
function Options.open()
  if Options.category and Settings and Settings.OpenToCategory then
    pcall(Settings.OpenToCategory, Options.category:GetID())
  end
end
