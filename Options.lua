-------------------------------------------------------------------------------
-- Options page: Options > AddOns > Mother's Purse
-------------------------------------------------------------------------------

local ADDON_NAME, ns = ...

-- Keys you can mark with. Shift and Ctrl with the same key are its other two
-- rotations.
local KEYS = { "SPACE", "F", "G", "T", "BUTTON3", "BUTTON4", "BUTTON5" }

local optionsCategory

local MARK_TIPS = {
  junk = "Sell All Junk sells it.",
  fav = "Sell All Junk never sells it.",
  auction = "Glows while the auction house is open. Bound items can't be marked for auction.",
  de = "Sets it aside to disenchant. Sell All Junk never sells it.",
  bank = "Moves to the bank when you open it (see Bank on the main page). Sell All Junk never sells it.",
  keep = "For reagents, flasks and anything else to hang on to. Sell All Junk never sells it.",
  pvp = "For PvP gear. Sell All Junk never sells it.",
}

-------------------------------------------------------------------------------
-- Mark keys page: Options > AddOns > Mother's Purse > Mark keys
--
-- One row per mark and one radio button column per key. Blizzard's settings
-- controls can't lay out a grid, so this page is drawn by hand. The mark the
-- first press puts on is a dropdown on the main page.
-------------------------------------------------------------------------------

local MARK_ICONS = {
  junk = ns.MEDIA .. "Slash", fav = ns.MEDIA .. "Bookmark", auction = "Interface\\MoneyFrame\\UI-GoldIcon",
  de = ns.MEDIA .. "Disenchant", bank = ns.MEDIA .. "Bank", keep = ns.MEDIA .. "Keep", pvp = ns.MEDIA .. "PvP",
}
local COLUMNS = { ns.PLAIN, ns.SHIFT, ns.CTRL, ns.NONE }
local LABEL_X, FIRST_COL_X, COL_W, ROW_H = 20, 200, 100, 28

local function RadioButton(parent)
  local ok, button = pcall(CreateFrame, "CheckButton", nil, parent, "UIRadioButtonTemplate")
  if not ok then button = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate") end
  button:SetSize(20, 20)
  return button
end

local function ShowTip(owner, title, text)
  GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
  GameTooltip:SetText(title, 1, 1, 1)
  GameTooltip:AddLine(text, nil, nil, nil, true)
  GameTooltip:Show()
end

local function BuildMarkKeysPage(parentCategory)
  if not Settings.RegisterCanvasLayoutSubcategory then return end
  local db = ns.Settings()
  local page = CreateFrame("Frame")
  local headers, rows = {}, {}

  local title = page:CreateFontString(nil, "ARTWORK", "GameFontHighlightHuge")
  title:SetPoint("TOPLEFT", 7, -22)
  title:SetText("Mark keys")

  local intro = page:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  intro:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -12)
  intro:SetWidth(600)
  intro:SetJustifyH("LEFT")
  intro:SetText("Pick the key for each mark. Each key steps through its marks from top to bottom, starting with "
    .. "the one picked under First press marks on the main page, then back to regular. Marks set to Off aren't on any key.")

  local top = -110
  local function ColumnX(i) return FIRST_COL_X + (i - 1) * COL_W end
  for i = 1, #COLUMNS do
    local text = page:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    text:SetPoint("TOP", page, "TOPLEFT", ColumnX(i), top)
    headers[i] = text
  end

  local Refresh
  for r, mark in ipairs(ns.MARK_ORDER) do
    local y = top - 24 - (r - 1) * ROW_H
    local row = CreateFrame("Frame", nil, page)
    row:SetPoint("TOPLEFT", LABEL_X, y + 4)
    row:SetSize(FIRST_COL_X - LABEL_X - 40, ROW_H)
    row:EnableMouse(true)
    row:SetScript("OnEnter", function(self) ShowTip(self, ns.MARK_LABELS[mark], MARK_TIPS[mark]) end)
    row:SetScript("OnLeave", GameTooltip_Hide)

    local icon = row:CreateTexture(nil, "ARTWORK")
    icon:SetSize(18, 18)
    icon:SetPoint("LEFT", 0, 0)
    icon:SetTexture(MARK_ICONS[mark])
    local label = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    label:SetPoint("LEFT", icon, "RIGHT", 8, 0)
    label:SetText(ns.MARK_LABELS[mark])

    row.buttons = {}
    for i, modifier in ipairs(COLUMNS) do
      local button = RadioButton(page)
      button:SetPoint("CENTER", page, "TOPLEFT", ColumnX(i), y - 10)
      button:SetScript("OnClick", function()
        db.markKeys[mark] = modifier
        ns.ApplySetting("markKeys")
        Refresh()
      end)
      row.buttons[i] = button
    end
    rows[mark] = row
  end

  Refresh = function()
    local keyName = GetBindingText(db.key)
    headers[1]:SetText(keyName)
    headers[2]:SetText("Shift+" .. keyName)
    headers[3]:SetText("Ctrl+" .. keyName)
    headers[4]:SetText("Off")
    for mark, row in pairs(rows) do
      for i, modifier in ipairs(COLUMNS) do
        row.buttons[i]:SetChecked(db.markKeys[mark] == modifier)
      end
    end
  end
  page:SetScript("OnShow", Refresh)

  -- The settings window's Defaults button.
  page.OnDefault = function()
    for mark, modifier in pairs(ns.MARK_KEY_DEFAULTS) do db.markKeys[mark] = modifier end
    ns.ApplySetting("markKeys")
    Refresh()
  end
  page.OnRefresh = Refresh
  page.OnCommit = function() end

  Settings.RegisterCanvasLayoutSubcategory(parentCategory, page, "Mark keys")
end

local function BuildOptionsPage()
  if not (Settings and Settings.RegisterVerticalLayoutCategory and Settings.RegisterAddOnSetting) then
    return
  end
  local db = ns.Settings()
  local category, layout = Settings.RegisterVerticalLayoutCategory("Mother's Purse")
  optionsCategory = category

  local function AddHeader(text)
    if CreateSettingsListSectionHeaderInitializer and layout then
      pcall(function() layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(text)) end)
    end
  end

  local function Register(key, label, default)
    local setting = Settings.RegisterAddOnSetting(category, "MothersPurse_" .. key, key, db, type(default), label, default)
    setting:SetValueChangedCallback(function() ns.ApplySetting(key) end)
    return setting
  end

  AddHeader("Marking")
  Settings.CreateCheckbox(category, Register("enabled", "Enable marking", true),
    "Hovering a bag item borrows the mark key, and marks show in your bags.")

  do
    local setting = Register("key", "Mark key", "SPACE")
    local function GetOptions()
      local container = Settings.CreateControlTextContainer()
      for _, key in ipairs(KEYS) do container:Add(key, GetBindingText(key)) end
      return container:GetData()
    end
    Settings.CreateDropdown(category, setting, GetOptions,
      "Press it over a bag item to step through its marks, then back to regular. Shift and Ctrl with it step "
        .. "through their own marks. Which marks go on which key is set on the Mark keys page. It only takes over "
        .. "the key while you're pointing at your bags.")
  end

  do
    -- Only marks that are on a key, plus the current pick so it never shows blank.
    local setting = Register("firstMark", "First press marks", ns.JUNK)
    local function GetOptions()
      local container = Settings.CreateControlTextContainer()
      for _, mark in ipairs(ns.MARK_ORDER) do
        if db.markKeys[mark] ~= ns.NONE or db.firstMark == mark then
          container:Add(mark, ns.MARK_LABELS[mark])
        end
      end
      return container:GetData()
    end
    Settings.CreateDropdown(category, setting, GetOptions,
      "Which mark the first press puts on an item, on whichever key that mark is on. The rest on that key follow in order.")
  end

  Settings.CreateCheckbox(category, Register("hints", "Show key hints on tooltips", true),
    "Adds a line to the bottom of bag item tooltips saying what the key will do, like Mark as junk.")
  Settings.CreateCheckbox(category, Register("sound", "Sound when marking", true),
    "Plays a sound each time you mark or unmark an item, a coin for auction marks and a gem for the rest.")
  Settings.CreateCheckbox(category, Register("autoJunk", "Treat grey items as junk", true),
    "Grey items show as junk and sell with the rest, unless you mark them as something else.")

  AddHeader("Vendor")
  Settings.CreateCheckbox(category, Register("sellButton", "Sell marked junk with Sell All Junk", true),
    "Blizzard's Sell All Junk button on vendors sells what you marked as junk along with the grey items it always sells, "
      .. "12 per click so you can buy any of them back, and never sells items with any other mark. "
      .. "Turn it off to give the button back to Blizzard.")
  Settings.CreateCheckbox(category, Register("autoSell", "Sell junk when a vendor opens (BetterBags)", true),
    "With BetterBags on, your junk sells through BetterBags' seller as soon as you open a vendor. Hold Shift while opening the vendor to skip it.")

  AddHeader("Auction house")
  Settings.CreateCheckbox(category, Register("ahGlow", "Highlight auction items", true),
    "While the auction house is open, items marked for auction glow in your bags so they're easy to find.")

  AddHeader("Bank")
  do
    local setting = Register("bankMove", "Move bank items to", "character")
    local function GetOptions()
      local container = Settings.CreateControlTextContainer()
      container:Add("character", "Bank")
      container:Add("account", "Warband bank")
      container:Add("off", "Don't move them")
      return container:GetData()
    end
    Settings.CreateDropdown(category, setting, GetOptions,
      "When you open the bank, items in your bags marked for the bank move there. Items the Warband bank won't take "
        .. "stay in your bags. Hold Shift while opening the bank to skip it. The mark stays on, so unmark an item before "
        .. "taking it out of the bank to keep it in your bags.")
  end

  AddHeader("Marks")
  do
    local setting = Register("forgetDays", "Forget marks on old gear", 90)
    local function GetOptions()
      local container = Settings.CreateControlTextContainer()
      container:Add(0, "Never")
      for _, days in ipairs({ 30, 90, 180 }) do container:Add(days, ("After %d days"):format(days)) end
      return container:GetData()
    end
    Settings.CreateDropdown(category, setting, GetOptions,
      "Gear is marked one copy at a time, so a mark on a piece you no longer have is never needed again. "
      .. "This forgets marks on gear that hasn't been in your bags or bank for that long. Items on an alt, in the mail "
      .. "or on the auction house keep their marks until they've been gone that long. Marks on stackable items, like "
      .. "herbs, are never forgotten, so the next ones you pick up are marked too.")
  end
  if CreateSettingsButtonInitializer and layout then
    pcall(function()
      layout:AddInitializer(CreateSettingsButtonInitializer(
        "Junk marks", "Clear", function()
          ns.ClearMarks(ns.JUNK)
          ns.Print("cleared junk marks.")
        end, "Removes every junk mark.", true))
      layout:AddInitializer(CreateSettingsButtonInitializer(
        "All marks", "Clear", function()
          ns.ClearMarks(nil)
          ns.Print("cleared all marks.")
        end, "Removes every mark of every kind.", true))
    end)
  end

  -- One checkbox per installed addon that has a hookup (Hookups.lua).
  local first = true
  for _, hookup in ipairs(ns.hookups) do
    if hookup.present and Settings.RegisterProxySetting then
      if first then
        AddHeader("Other addons")
        first = false
      end
      local setting = Settings.RegisterProxySetting(category, "MothersPurse_hookup_" .. hookup.id, "boolean",
        "Work with " .. hookup.label, true,
        function() return hookup:IsEnabled() end,
        function(value) hookup:SetEnabled(value) end)
      Settings.CreateCheckbox(category, setting,
        ("Shows marks in %s and keeps them in sync. Turning it off takes effect right away, and turning it back on needs a /reload. "
          .. "If %s changes in an update and this stops working, it turns itself off and says so in chat.\n\nRight now: %s")
          :format(hookup.label, hookup.label, hookup:StatusText()))
    end
  end

  BuildMarkKeysPage(category)
  Settings.RegisterAddOnCategory(category)
end

function ns.OpenOptions()
  if optionsCategory and Settings and Settings.OpenToCategory then
    Settings.OpenToCategory(optionsCategory:GetID())
  else
    ns.Print("the options page isn't available, so use the /purse commands instead.")
  end
end

ns.On("Loaded", BuildOptionsPage)
