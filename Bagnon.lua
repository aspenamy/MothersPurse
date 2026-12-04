-------------------------------------------------------------------------------
-- Bagnon support
--
-- Bagnon is built on BagBrother, which has no plugin API for item visuals, so
-- the marks are drawn right after each item updates. Bagnon loads BagBrother's
-- code under its own name, so its item class is Bagnon.ContainerItem (older
-- versions had it under BagBrother). Items from another character's bags
-- (cached) don't get marks, since they aren't really in your bags. Runs
-- behind the safety switch in Hookups.lua.
-------------------------------------------------------------------------------

local _, ns = ...

local hookup = ns.NewHookup("bagnon", "Bagnon", "Bagnon won't show marks")

local function FindBagnon()
  for _, name in ipairs({ "Bagnon", "BagBrother" }) do
    local addon = _G[name]
    if type(addon) == "table" and type(addon.ContainerItem) == "table" then
      return addon, name
    end
  end
end

ns.On("Loaded", function()
  local addon, name = FindBagnon()
  if not (addon and hookup:Start(name)) then return end
  local Item = addon.ContainerItem
  if not hookup:Require({
    { name .. ".ContainerItem:Update", type(Item.Update) == "function" },
    { name .. ".ContainerItem:UpdateBorder", type(Item.UpdateBorder) == "function" },
    { name .. ".ContainerItem:GetBag", type(Item.GetBag) == "function" },
    { name .. ".ContainerItem:IsCached", type(Item.IsCached) == "function" },
  }) then return end

  local painted = setmetatable({}, { __mode = "k" })   -- buttons seen so far

  local function Paint(button)
    painted[button] = true
    if button:IsCached() then
      ns.PaintButton(button, nil, nil)
    else
      ns.PaintButton(button, button:GetBag(), button:GetID())
    end
  end

  hooksecurefunc(Item, "Update", hookup:Guard(Paint))
  -- Search and item locks redo the border on their own, which resets the
  -- icon's grey, so junk is painted again after it.
  hooksecurefunc(Item, "UpdateBorder", hookup:Guard(Paint))

  hookup:OnTurnOff(function()
    for button in pairs(painted) do ns.PaintButton(button, nil, nil) end
  end)

  local Refresh = hookup:Guard(function()
    for button in pairs(painted) do
      if button:IsVisible() then Paint(button) end
    end
  end)
  ns.On("MarksChanged", Refresh)
  ns.On("SettingsChanged", Refresh)
end)
