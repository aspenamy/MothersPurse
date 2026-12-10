-------------------------------------------------------------------------------
-- Moving bank marks to the bank
--
-- When the bank opens, items in your bags marked for the bank move into the
-- character bank or the Warband bank, whichever the "Move bank items to"
-- setting says. It's the same as right-clicking each one. Items the Warband
-- bank won't take (soulbound ones) stay in your bags, and so does anything
-- that doesn't fit. Hold Shift while opening the bank to skip it.
--
-- The mark stays on the item, so a stack marked for the bank goes back
-- every time, and taking a marked item out of the bank to use it means
-- unmarking it first.
-------------------------------------------------------------------------------

local _, ns = ...

local BANK_TYPES = {
  character = Enum.BankType and Enum.BankType.Character,
  account = Enum.BankType and Enum.BankType.Account,
}

local function FreeSlots(bankType)
  local free = 0
  local ok, tabs = pcall(C_Bank.FetchPurchasedBankTabIDs, bankType)
  if not ok or type(tabs) ~= "table" then return 0 end
  for _, bag in ipairs(tabs) do
    free = free + (C_Container.GetContainerNumFreeSlots(bag) or 0)
  end
  return free
end

local function Allowed(bankType, bag, slot)
  if not C_Bank.IsItemAllowedInBankType then return true end
  local ok, allowed = pcall(C_Bank.IsItemAllowedInBankType, bankType, ItemLocation:CreateFromBagAndSlot(bag, slot))
  return ok and allowed
end

local function MoveToBank()
  local settings = ns.Settings()
  if not (settings and settings.enabled) or InCombatLockdown() then return end
  local bankType = BANK_TYPES[settings.bankMove]
  if not (bankType and C_Bank and C_Bank.CanUseBank and C_Bank.CanUseBank(bankType)) then return end

  local free = FreeSlots(bankType)
  local moved, full, refused = 0, 0, 0
  for bag = ns.FIRST_BAG, ns.LAST_BAG do
    for slot = 1, C_Container.GetContainerNumSlots(bag) do
      local info = C_Container.GetContainerItemInfo(bag, slot)
      if info and not info.isLocked and ns.GetMark(bag, slot) == ns.BANK then
        if not Allowed(bankType, bag, slot) then
          refused = refused + 1
        elseif free <= 0 then
          full = full + 1
        else
          C_Container.UseContainerItem(bag, slot, nil, bankType)
          free = free - 1
          moved = moved + 1
        end
      end
    end
  end

  local where = settings.bankMove == "account" and "Warband bank" or "bank"
  if moved > 0 then
    ns.Print("moved %d item%s to your %s.", moved, moved == 1 and "" or "s", where)
  end
  if full > 0 then
    ns.Print("%d item%s marked for the bank didn't fit.", full, full == 1 and "" or "s")
  end
  if refused > 0 then
    ns.Print("%d item%s marked for the bank can't go in the %s.", refused, refused == 1 and "" or "s", where)
  end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("BANKFRAME_OPENED")
ev:SetScript("OnEvent", function()
  if IsShiftKeyDown() then return end
  -- The bank's tabs can still be filling in as it opens.
  C_Timer.After(0.5, MoveToBank)
end)
