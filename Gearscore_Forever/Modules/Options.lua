-- Options.lua - GearScore (Forever)
-- Fenêtre d'options et bouton de la minicarte.

local _, NS = ...
local L = NS.L
local S, C = NS.Skin, NS.Skin.C

local ICON = "Interface\\AddOns\\Gearscore_Forever\\Media\\icon.tga"

-- =========================================================
-- FENÊTRE D'OPTIONS
-- =========================================================

local WIDTH = 424
local HEADER_H, FOOTER_H, PADDING, GAP = 62, 30, 14, 8
local ROW_H = 36
local ENCHANT_W = 440 -- colonne de gauche : enchantements, groupe

local SECTIONS = {
  { label = "Enchant check", enchantCheck = true, options = {} },
  { label = "Group GearScore and enchants", raidEnchants = true, folded = true, options = {} },
  { label = "Tooltips", options = {
    { "item",    "Score of the item under the mouse" },
    { "diff",    "+12 GS compared with the item you wear" },
    { "itemilvl", "Item level of the item under the mouse" },
    { "player",  "Score of players you mouse over" },
    { "ilvl",    "Average item level next to the score" },
    { "spec",    "Main talent tree and points per tree (Fire 0/48/3)" },
    { "tot",     "Target of players you mouse over (Target: You)" },
    { "auto",    "Inspect players automatically on mouseover" },
  } },
  { label = "Players and groups", options = {
    { "nearby",  "One by one, out of combat" },
    { "lfg",     "Known scores of listed players" },
    { "share",   "Sent to your guild, your group and addon users" },
  } },
  { label = "Character & inspect", options = {
    { "sheet",    "GS with iLvl below it on your character sheet" },
    { "inspect",  "GS with iLvl below it in the inspect window" },
    { "enchants", "Enchant name next to each equipment slot" },
    { "talentbutton", "Opens the full talent trees of the inspected player" },
  } },
  { label = "Interface", options = {
    { "minimap", "Show the minimap button" },
  }, language = true },
}

local panel
local switches = {}
local languageSelector, confirm, scoreValue, scoreSub

-- Les textes déjà affichés ne changent qu'au rechargement de l'interface :
-- la langue n'est enregistrée qu'une fois le rechargement accepté (le menu
-- garde l'ancienne langue tant que rien n'est enregistré).
local function SelectLanguage(value)
  confirm:Ask(L["The interface will reload to apply the language."], function()
    NS.DB().language = value
    ReloadUI()
  end)
end

local function CreateRow(parent, name, desc, y)
  local opt = NS.OPTIONS[name]
  local row = CreateFrame("Button", nil, parent)
  row:SetPoint("TOPLEFT", 4, -y)
  row:SetPoint("TOPRIGHT", -4, -y)
  row:SetHeight(ROW_H)

  local wash = row:CreateTexture(nil, "BACKGROUND")
  wash:SetAllPoints()
  wash:SetColorTexture(1, 1, 1, 0.035)
  S.HoverFade(row, wash)

  local title = S.Text(row, 13)
  local switch = S.Switch(row, function(p)
    title:SetTextColor(S.LerpColor(C.muted, C.text, p))
  end)
  switch:SetPoint("RIGHT", -10, 0)

  title:SetPoint("TOPLEFT", 10, -4)
  title:SetPoint("RIGHT", switch, "LEFT", -10, 0)
  title:SetWordWrap(false)
  title:SetText(L[opt.label])

  local sub = S.Text(row, 11, "muted")
  sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -2)
  sub:SetPoint("RIGHT", switch, "LEFT", -10, 0)
  sub:SetWordWrap(false)
  sub:SetText(L[desc] .. "  |cff5c6a7c/gs " .. name .. "|r")

  row:SetScript("OnClick", function()
    local db = NS.DB()
    db[opt.key] = not db[opt.key]
    NS.RefreshDisplays()
  end)
  switches[opt.key] = switch
end

local function CreateLanguageRow(parent, y)
  local label = S.Text(parent, 13)
  label:SetPoint("TOPLEFT", 14, -y - 11)
  label:SetText(L["Language"])

  -- Automatique + chaque langue écrite dans sa langue et son alphabet.
  local choices = { { value = "auto", label = L["Automatic"] } }
  for _, lang in ipairs(NS.LANGUAGES) do
    choices[#choices + 1] = { value = lang[1], label = lang[2], font = NS.FontPath(lang[1]) }
  end
  languageSelector = S.Dropdown(parent, choices, 140,
    function() return NS.DB().language or "auto" end, SelectLanguage)
  languageSelector:SetPoint("TOPRIGHT", -14, -y - 6)
end

-- Thème : l'interface de l'addon ou celle du jeu (Forever). Les fenêtres sont
-- construites différemment : changer de thème recharge l'interface.
local THEMES = {
  { value = "default", label = "Default" },
  { value = "forever", label = "Forever" },
}

local function CreateThemeSelector(parent)
  local choices = {}
  for i, t in ipairs(THEMES) do choices[i] = { value = t.value, label = L[t.label] } end
  return S.Dropdown(parent, choices, 96, function() return NS.DB().theme or "default" end, function(value)
    confirm:Ask(L["The interface will reload to apply the theme."], function()
      NS.DB().theme = value ~= "default" and value or nil
      ReloadUI()
    end)
  end)
end

-- Thème Forever : le titre et l'icône sont ceux de la fenêtre du jeu ; la
-- rangée sous le titre porte le score du personnage et le choix du thème.
local function CreateGameHeader(f)
  scoreValue = S.Text(f.titleBar, 18)
  scoreValue:SetPoint("LEFT", 6, 0)

  scoreSub = S.Text(f.titleBar, 11, "muted")
  scoreSub:SetPoint("BOTTOMLEFT", scoreValue, "BOTTOMRIGHT", 6, 2)

  local theme = CreateThemeSelector(f.titleBar)
  theme:SetPoint("RIGHT", -4, 0)
end

local function CreateHeader(f)
  if S.FOREVER then return CreateGameHeader(f) end
  local logo = f:CreateTexture(nil, "ARTWORK")
  logo:SetSize(38, 38)
  logo:SetPoint("TOPLEFT", 14, -12)
  logo:SetTexture(S.MEDIA .. "Logo")

  local title = S.Text(f, 15)
  title:SetPoint("TOPLEFT", logo, "TOPRIGHT", 10, -3)
  title:SetText("GearScore")

  local sub = S.Text(f, 11, "muted")
  sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -3)
  sub:SetText("Forever  ·  v" .. (NS.VERSION or "?"))

  -- Résumé du personnage, à gauche du bouton de fermeture
  scoreValue = S.Text(f, 18)
  scoreValue:SetPoint("TOPRIGHT", -42, -12)
  scoreValue:SetJustifyH("RIGHT")

  scoreSub = S.Text(f, 11, "muted")
  scoreSub:SetPoint("TOPRIGHT", scoreValue, "BOTTOMRIGHT", 0, -2)
  scoreSub:SetJustifyH("RIGHT")

  local theme = CreateThemeSelector(f)
  theme:SetPoint("TOPRIGHT", -130, -19)

  local rule = S.Rule(f, C.border, 1)
  rule:SetPoint("TOPLEFT", PADDING, -HEADER_H + 1)
  rule:SetPoint("TOPRIGHT", -PADDING, -HEADER_H + 1)
end

local function CreatePanel()
  local db = NS.DB()
  S.ApplyTheme(db.theme) -- avant toute création (changer de thème recharge l'interface)

  local f = S.Window("GearscoreForeverOptions", WIDTH + ENCHANT_W + GAP, 400,
    "GearScore Forever  |cffd0d0d0v" .. (NS.VERSION or "?") .. "|r", ICON)
  f.baseScale = 0.8 -- fenêtre réduite de 20 %
  tinsert(UISpecialFrames, "GearscoreForeverOptions") -- Échap ferme la fenêtre

  confirm = S.Confirm(f, L["Reload"], L["Cancel"])
  CreateHeader(f)

  db.collapsed = type(db.collapsed) == "table" and db.collapsed or {}

  -- Haut du contenu ; thème Forever : dans la zone sombre, sous le titre.
  local top = S.FOREVER and f.top + 10 or HEADER_H + 4
  local bottom = S.FOREVER and FOOTER_H + 10 or FOOTER_H

  -- Deux colonnes : enchantements à gauche, options à droite. La fenêtre
  -- suit la plus haute pendant que les sections se replient.
  -- La section du groupe, ouverte, descend jusqu'au bas de celle de droite.
  local sections, leftSections = {}, {}
  local groupSection
  local function Relayout()
    local right, left = 0, 0
    for _, s in ipairs(sections) do right = right + s:GetHeight() + GAP end
    for _, s in ipairs(leftSections) do
      if s ~= groupSection then left = left + s:GetHeight() + GAP end
    end
    NS.FitRaidEnchants(right - left - GAP)
    left = left + groupSection:GetHeight() + GAP
    f:SetHeight(top + bottom + math.max(left, right))
    S.FitScreen(f)
  end
  local rightX = PADDING + ENCHANT_W + GAP

  local previous
  for _, section in ipairs(SECTIONS) do
    local key = section.label
    local bodyHeight = #section.options * ROW_H + 4 + (section.language and ROW_H or 0)
    if section.enchantCheck then bodyHeight = NS.EnchantCheckHeight() end
    if section.raidEnchants then bodyHeight = NS.RaidEnchantHeight() end
    local leftColumn = section.enchantCheck or section.raidEnchants or section.left
    local s = S.Section(f, L[section.label], bodyHeight,
      -- folded : replié tant que le joueur ne l'a pas ouvert (false = ouvert)
      function()
        local c = NS.DB().collapsed[key]
        if c == nil then return not section.folded end
        return not c
      end,
      function(open) NS.DB().collapsed[key] = not open end,
      Relayout)
    if leftColumn then
      local above = leftSections[#leftSections]
      if above then
        s:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, -GAP)
      else
        s:SetPoint("TOPLEFT", PADDING, -top)
      end
      s:SetWidth(ENCHANT_W)
    elseif previous then
      s:SetPoint("TOPLEFT", previous, "BOTTOMLEFT", 0, -GAP)
      s:SetPoint("TOPRIGHT", previous, "BOTTOMRIGHT", 0, -GAP)
    else
      s:SetPoint("TOPLEFT", rightX, -top)
      s:SetPoint("TOPRIGHT", -PADDING, -top)
    end

    local y = 0
    for _, o in ipairs(section.options) do
      CreateRow(s.body, o[1], o[2], y)
      y = y + ROW_H
    end
    if section.language then CreateLanguageRow(s.body, y) end
    if section.enchantCheck then NS.BuildEnchantCheck(s, Relayout) end
    if section.raidEnchants then
      groupSection = s
      NS.BuildRaidEnchants(s, Relayout)
    end

    if leftColumn then
      leftSections[#leftSections + 1] = s
    else
      sections[#sections + 1] = s
      previous = s
    end
  end
  Relayout()

  -- Pied : commandes utiles
  local hint = S.Text(f, 11, "dim")
  hint:SetPoint("BOTTOM", 0, S.FOREVER and 20 or 12)
  hint:SetText("/gs   ·   /gs target   ·   /gs group   ·   /gs announce   ·   /gs talents")

  f:HookScript("OnShow", function() NS.UpdateOptionsPanel() end)
  return f
end

function NS.UpdateOptionsPanel()
  if not (panel and panel:IsVisible()) then return end
  local db = NS.DB()
  for key, switch in pairs(switches) do
    switch:SetOn(db[key], true)
  end
  languageSelector.Refresh()
  NS.UpdateEnchantCheck()
  NS.UpdateRaidEnchants()

  local entry = NS.GetPlayerEntry()
  if entry.score > 0 then
    scoreValue:SetText(entry.score)
    local r, g, b = NS.GetQuality(entry.score) -- 4e valeur : le libellé
    scoreValue:SetTextColor(r, g, b)
    scoreSub:SetText("GS  ·  iLvl " .. entry.ilvl)
  else
    scoreValue:SetText("-")
    scoreValue:SetTextColor(S.Color(C.dim))
    scoreSub:SetText("GS")
  end
end

function NS.ToggleOptions()
  panel = panel or CreatePanel()
  S.Toggle(panel)
end

-- =========================================================
-- BOUTON DE LA MINICARTE
-- =========================================================
-- Clic gauche : options. Glisser : déplacer autour de la minicarte.

local button

local function PlaceButton()
  local angle = math.rad(NS.DB().minimapAngle or 220)
  local radius = (Minimap:GetWidth() / 2) + 10
  button:ClearAllPoints()
  button:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
end

local function OnDragUpdate()
  local mx, my = Minimap:GetCenter()
  local scale = Minimap:GetEffectiveScale()
  local cx, cy = GetCursorPosition()
  cx, cy = cx / scale, cy / scale
  NS.DB().minimapAngle = math.deg(math.atan2(cy - my, cx - mx))
  PlaceButton()
end

local function CreateButton()
  local b = CreateFrame("Button", "GearscoreForeverMinimapButton", Minimap)
  b:SetSize(31, 31)
  b:SetFrameStrata("MEDIUM")
  b:SetFrameLevel(8)
  b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  b:RegisterForDrag("LeftButton")
  b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

  local icon = b:CreateTexture(nil, "BACKGROUND")
  icon:SetSize(20, 20)
  icon:SetPoint("TOPLEFT", 7, -5)
  icon:SetTexture(ICON)

  local border = b:CreateTexture(nil, "OVERLAY")
  border:SetSize(53, 53)
  border:SetPoint("TOPLEFT")
  border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

  b:SetScript("OnClick", NS.ToggleOptions)
  b:SetScript("OnDragStart", function(self) self:SetScript("OnUpdate", OnDragUpdate) end)
  b:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
  b:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:AddLine("GearScore (Forever)")
    GameTooltip:AddLine(L["Click: options"], 1, 1, 1)
    GameTooltip:AddLine(L["Drag: move"], 1, 1, 1)
    GameTooltip:Show()
  end)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  return b
end

function NS.UpdateMinimap()
  if not Minimap then return end
  if not NS.DB().showMinimap then
    if button then button:Hide() end
    return
  end
  button = button or CreateButton()
  PlaceButton()
  button:Show()
end

-- =========================================================
-- PAGE DANS LES OPTIONS DU JEU (Échap > Options > AddOns)
-- =========================================================
-- Les réglages restent dans la fenêtre de l'addon : la page présente
-- l'addon et l'ouvre.

local function CloseGameSettings()
  if SettingsPanel and SettingsPanel:IsShown() then HideUIPanel(SettingsPanel) end
  if InterfaceOptionsFrame and InterfaceOptionsFrame:IsShown() then HideUIPanel(InterfaceOptionsFrame) end
  if GameMenuFrame and GameMenuFrame:IsShown() then HideUIPanel(GameMenuFrame) end
end

function NS.OpenOptions()
  panel = panel or CreatePanel()
  if not panel:IsShown() then S.Toggle(panel) end
end

local function BuildSettingsPage(page)
  S.ApplyTheme(NS.DB().theme) -- les boutons suivent le thème choisi

  local icon = page:CreateTexture(nil, "ARTWORK")
  icon:SetSize(40, 40)
  icon:SetPoint("TOPLEFT", 16, -16)
  icon:SetTexture(ICON)

  local title = S.Text(page, 18, "title")
  title:SetPoint("LEFT", icon, "RIGHT", 12, 4)
  title:SetText("GearScore (Forever)")

  local version = S.Text(page, 12, "muted")
  version:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -3)
  version:SetText("v" .. (NS.VERSION or "?"))

  local hint = S.Text(page, 13)
  hint:SetPoint("TOPLEFT", icon, "BOTTOMLEFT", 0, -18)
  hint:SetPoint("RIGHT", page, "RIGHT", -16, 0)
  hint:SetText(L["All settings are in the addon window. You can also open it with /gs config."])

  local open = S.Button(page, L["Open options"], 200, function()
    CloseGameSettings()
    NS.OpenOptions()
  end, true)
  open:SetPoint("TOPLEFT", hint, "BOTTOMLEFT", 0, -14)
end

local function RegisterSettingsPage()
  local page = CreateFrame("Frame")
  page.name = "GearScore (Forever)"
  -- construite au premier affichage : thème et langue sont alors chargés
  page:SetScript("OnShow", function(self)
    if not self.built then self.built = true; BuildSettingsPage(self) end
  end)
  if Settings and Settings.RegisterCanvasLayoutCategory then
    local category = Settings.RegisterCanvasLayoutCategory(page, page.name)
    Settings.RegisterAddOnCategory(category)
  elseif InterfaceOptions_AddCategory then
    InterfaceOptions_AddCategory(page)
  end
end
RegisterSettingsPage()

-- =========================================================
-- MENU DES ADDONS DU JEU
-- =========================================================
-- Entrée dans le menu natif des addons (bouton en haut à droite de la
-- minicarte), toujours présente, même si le bouton rond est masqué.
local function AddToCompartment()
  local compartment = AddonCompartmentFrame
  if not (compartment and compartment.RegisterAddon) then return end
  pcall(compartment.RegisterAddon, compartment, {
    text = "GearScore (Forever)",
    icon = ICON,
    notCheckable = true,
    func = function() NS.ToggleOptions() end,
    funcOnEnter = function(menuButton)
      GameTooltip:SetOwner(menuButton, "ANCHOR_LEFT")
      GameTooltip:AddLine("GearScore (Forever)")
      GameTooltip:AddLine(L["Click: options"], 1, 1, 1)
      GameTooltip:Show()
    end,
    funcOnLeave = function() GameTooltip:Hide() end,
  })
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
events:SetScript("OnEvent", function(_, event)
  if event == "PLAYER_LOGIN" then
    NS.UpdateMinimap()
    AddToCompartment()
  else
    NS.UpdateOptionsPanel() -- le score du personnage a changé
  end
end)
