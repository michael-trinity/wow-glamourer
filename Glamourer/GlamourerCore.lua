local addonName, Glamourer = ...
local L = Glamourer.L

local function strtrim(s)
  if type(s) ~= "string" then
    return ""
  end
  return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

local INVENTORY_SLOTS = { 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19 }

local function getItemIdFromLink(link)
  if not link or link == "" then
    return nil
  end
  local id = link:match("item:(%d+)")
  return id and tonumber(id) or nil
end

local function initDB()
  if type(GlamourerDB) ~= "table" then
    GlamourerDB = {}
  end
  if type(GlamourerDB.outfits) ~= "table" then
    GlamourerDB.outfits = {}
  end
  if type(GlamourerDB.specOutfit) ~= "table" then
    GlamourerDB.specOutfit = {}
  end
  if GlamourerDB.switchOnSpecChange == nil then
    GlamourerDB.switchOnSpecChange = false
  end
  if GlamourerDB.debugLogs == nil then
    GlamourerDB.debugLogs = true
  end
  if type(GlamourerDB.logs) ~= "table" then
    GlamourerDB.logs = {}
  end
  if type(GlamourerDB.applyDelay) ~= "number" then
    GlamourerDB.applyDelay = 0.03
  end
  if GlamourerDB.unequipMissingSlots == nil then
    GlamourerDB.unequipMissingSlots = true
  end
  if type(GlamourerDB.minimap) ~= "table" then
    GlamourerDB.minimap = {}
  end
  if type(GlamourerDB.minimap.angle) ~= "number" then
    GlamourerDB.minimap.angle = 225
  end
  if GlamourerDB.minimap.hide == nil then
    GlamourerDB.minimap.hide = false
  end
  if type(GlamourerDB.nextOutfitId) ~= "number" then
    GlamourerDB.nextOutfitId = 1
  end
end

function Glamourer.Print(msg)
  local p = "|cffaa88ff[" .. L.ADDON_NAME .. "]|r "
  DEFAULT_CHAT_FRAME:AddMessage(p .. tostring(msg))
end

function Glamourer.PrintError(msg)
  UIErrorsFrame:AddMessage(tostring(msg), 1, 0.2, 0.2, 1)
end

local function logToDb(line)
  initDB()
  local t = GlamourerDB.logs
  tinsert(t, date("%H:%M:%S") .. " " .. tostring(line))
  local max = 250
  if #t > max then
    for i = 1, (#t - max) do
      tremove(t, 1)
    end
  end
end

function Glamourer.Log(fmt, ...)
  if not GlamourerDB or not GlamourerDB.debugLogs then
    return
  end
  local ok, line = pcall(string.format, tostring(fmt), ...)
  if not ok then
    line = tostring(fmt)
  end
  logToDb(line)
  Glamourer.Print(line)
end

function Glamourer.GetDebugLogsEnabled()
  initDB()
  return GlamourerDB.debugLogs and true or false
end

function Glamourer.SetDebugLogsEnabled(v)
  initDB()
  GlamourerDB.debugLogs = v and true or false
end

function Glamourer.GetMinimapHidden()
  initDB()
  return GlamourerDB.minimap.hide and true or false
end

function Glamourer.SetMinimapHidden(v)
  initDB()
  GlamourerDB.minimap.hide = v and true or false
  if type(Glamourer.OnMinimapChanged) == "function" then
    Glamourer.OnMinimapChanged()
  end
end

function Glamourer.GetMinimapAngle()
  initDB()
  return tonumber(GlamourerDB.minimap.angle) or 225
end

function Glamourer.SetMinimapAngle(angle)
  initDB()
  GlamourerDB.minimap.angle = tonumber(angle) or GlamourerDB.minimap.angle or 225
end

function Glamourer.GetOutfits()
  initDB()
  return GlamourerDB.outfits
end

function Glamourer.GetOutfitById(id)
  initDB()
  for _, o in ipairs(GlamourerDB.outfits) do
    if o.id == id then
      return o
    end
  end
  return nil
end

function Glamourer.CaptureCurrentGear()
  local slots = {}
  for _, invSlot in ipairs(INVENTORY_SLOTS) do
    local link = GetInventoryItemLink("player", invSlot)
    slots[invSlot] = getItemIdFromLink(link)
  end
  return slots
end

--- @return number|nil outfitId
function Glamourer.SaveOutfit(name)
  initDB()
  name = strtrim(type(name) == "string" and name or "")
  if name == "" then
    Glamourer.PrintError(L.ERR_NAME_EMPTY)
    Glamourer.Print(L.ERR_NAME_EMPTY)
    return nil
  end
  local id = GlamourerDB.nextOutfitId
  GlamourerDB.nextOutfitId = id + 1
  local slots = Glamourer.CaptureCurrentGear()
  tinsert(GlamourerDB.outfits, {
    id = id,
    name = name,
    slots = slots,
    icon = "INV_Misc_QuestionMark",
  })
  Glamourer.Print(string.format(L.MSG_SAVED, name))
  if Glamourer.OnOutfitsChanged then
    Glamourer.OnOutfitsChanged()
  end
  return id
end

Glamourer._menuAssignSpec1 = false
Glamourer._menuAssignSpec2 = false

function Glamourer.ApplyMenuSpecAssigns(outfitId)
  if type(outfitId) ~= "number" then
    return
  end
  initDB()
  if Glamourer._menuAssignSpec1 then
    Glamourer.SetSpecOutfit(1, outfitId)
  end
  if Glamourer._menuAssignSpec2 and Glamourer.GetNumTalentGroups() >= 2 then
    Glamourer.SetSpecOutfit(2, outfitId)
  end
  if Glamourer.OnOutfitsChanged then
    Glamourer.OnOutfitsChanged()
  end
end

function Glamourer.UpdateOutfitFromCurrent(outfitId)
  initDB()
  local o = Glamourer.GetOutfitById(outfitId)
  if not o then
    Glamourer.PrintError(L.ERR_NO_OUTFIT)
    Glamourer.Print(L.ERR_NO_OUTFIT)
    return false
  end
  o.slots = Glamourer.CaptureCurrentGear()
  Glamourer.Print(string.format(L.MSG_UPDATED, o.name))
  Glamourer.ApplyMenuSpecAssigns(outfitId)
  return true
end

function Glamourer.GetOutfitIcon(outfitId)
  local o = Glamourer.GetOutfitById(outfitId)
  if not o then
    return "INV_Misc_QuestionMark"
  end
  if (type(o.icon) == "string" and o.icon ~= "") or type(o.icon) == "number" then
    return o.icon
  end
  return "INV_Misc_QuestionMark"
end

function Glamourer.SetOutfitIcon(outfitId, iconTexture)
  initDB()
  local o = Glamourer.GetOutfitById(outfitId)
  if not o then
    Glamourer.PrintError(L.ERR_NO_OUTFIT)
    Glamourer.Print(L.ERR_NO_OUTFIT)
    return false
  end
  if type(iconTexture) == "number" then
    o.icon = iconTexture
  elseif type(iconTexture) == "string" and iconTexture ~= "" then
    o.icon = iconTexture
  else
    o.icon = "INV_Misc_QuestionMark"
  end
  if Glamourer.OnOutfitsChanged then
    Glamourer.OnOutfitsChanged()
  end
  return true
end

function Glamourer.DeleteOutfit(id)
  initDB()
  for i, o in ipairs(GlamourerDB.outfits) do
    if o.id == id then
      tremove(GlamourerDB.outfits, i)
      for g = 1, 2 do
        if GlamourerDB.specOutfit[g] == id then
          GlamourerDB.specOutfit[g] = nil
        end
      end
      Glamourer.Print(L.MSG_DELETED)
      if Glamourer.OnOutfitsChanged then
        Glamourer.OnOutfitsChanged()
      end
      return true
    end
  end
  return false
end

function Glamourer.RenameOutfit(id, newName)
  initDB()
  newName = strtrim(type(newName) == "string" and newName or "")
  if newName == "" then
    Glamourer.PrintError(L.ERR_NAME_EMPTY)
    return false
  end
  local o = Glamourer.GetOutfitById(id)
  if not o then
    return false
  end
  o.name = newName
  Glamourer.Print(L.MSG_RENAMED)
  if Glamourer.OnOutfitsChanged then
    Glamourer.OnOutfitsChanged()
  end
  return true
end

local function findItemInBags(itemId)
  if not itemId then
    return nil
  end
  local _GetContainerNumSlots = (C_Container and C_Container.GetContainerNumSlots) or GetContainerNumSlots
  local _GetContainerItemID = (C_Container and C_Container.GetContainerItemID) or GetContainerItemID
  local _GetContainerItemLink = (C_Container and C_Container.GetContainerItemLink) or GetContainerItemLink
  local maxBag = NUM_BAG_FRAMES or 4
  for bag = 0, maxBag do
    local n = _GetContainerNumSlots and _GetContainerNumSlots(bag) or 0
    if n and n > 0 then
      for slot = 1, n do
        local id = nil
        if _GetContainerItemID then
          id = _GetContainerItemID(bag, slot)
        end
        if not id and _GetContainerItemLink then
          local link = _GetContainerItemLink(bag, slot)
          id = getItemIdFromLink(link)
        end
        if id == itemId then
          return bag, slot
        end
      end
    end
  end
  return nil
end

local applyJobs = {}
local equipTicker = 0
local equipFrame = CreateFrame("Frame")

local function clearCursorSafe()
  if CursorHasItem and CursorHasItem() then
    ClearCursor()
  end
end

local function getEquippedItemId(invSlot)
  return getItemIdFromLink(GetInventoryItemLink("player", invSlot))
end

local function getTotalFreeBagSlots()
  local _GetContainerNumFreeSlots = (C_Container and C_Container.GetContainerNumFreeSlots) or GetContainerNumFreeSlots
  if not _GetContainerNumFreeSlots then
    return 0
  end
  local free = 0
  local maxBag = NUM_BAG_FRAMES or 4
  for bag = 0, maxBag do
    local n = _GetContainerNumFreeSlots(bag)
    if type(n) == "number" then
      free = free + n
    end
  end
  return free
end

local function isTwoHandWeapon(itemId)
  if not itemId then
    return false
  end
  if type(GetItemInfoInstant) == "function" then
    local _, _, _, equipLoc = GetItemInfoInstant(itemId)
    if equipLoc == "INVTYPE_2HWEAPON" or equipLoc == "INVTYPE_RANGED" or equipLoc == "INVTYPE_RANGEDRIGHT" then
      return true
    end
  end
  local link = "item:" .. tostring(itemId)
  local equipLoc = select(9, GetItemInfo(link))
  return equipLoc == "INVTYPE_2HWEAPON" or equipLoc == "INVTYPE_RANGED" or equipLoc == "INVTYPE_RANGEDRIGHT"
end

local function doOneEquip(bag, slot, invSlot)
  local _PickupContainerItem = (C_Container and C_Container.PickupContainerItem) or PickupContainerItem
  clearCursorSafe()
  if _PickupContainerItem then
    _PickupContainerItem(bag, slot)
  end
  if CursorHasItem and CursorHasItem() then
    if type(EquipCursorItem) == "function" then
      EquipCursorItem(invSlot)
    else
      PickupInventoryItem(invSlot)
    end
  end
  if CursorHasItem and CursorHasItem() then
    clearCursorSafe()
    return false
  end
  clearCursorSafe()
  return true
end

local function putCursorItemIntoBags()
  if not (CursorHasItem and CursorHasItem()) then
    return true
  end
  if type(PutItemInBackpack) == "function" then
    PutItemInBackpack()
    if not CursorHasItem() then
      return true
    end
  end
  if type(PutItemInBag) ~= "function" then
    return false
  end
  for bag = 1, (NUM_BAG_FRAMES or 4) do
    PutItemInBag(bag)
    if not CursorHasItem() then
      return true
    end
  end
  return not CursorHasItem()
end

local function doOneUnequip(invSlot)
  clearCursorSafe()
  if not GetInventoryItemLink("player", invSlot) then
    return true
  end
  PickupInventoryItem(invSlot)
  if CursorHasItem and CursorHasItem() then
    local ok = putCursorItemIntoBags()
    clearCursorSafe()
    return ok
  end
  clearCursorSafe()
  return true
end

local applyMissingAny
local applyQuietFlag
local applyDelaySec

local function inCombat()
  return type(InCombatLockdown) == "function" and InCombatLockdown() or false
end

local function getApplyDelay()
  initDB()
  local d = tonumber(GlamourerDB.applyDelay) or 0.03
  if d < 0 then
    d = 0
  end
  if d > 0.25 then
    d = 0.25
  end
  return d
end

function Glamourer.SetApplyDelay(seconds)
  initDB()
  local v = tonumber(seconds)
  if not v then
    return false
  end
  if v < 0 then
    v = 0
  end
  if v > 0.25 then
    v = 0.25
  end
  GlamourerDB.applyDelay = v
  return true
end

local function linkForItemId(id)
  if not id then
    return nil
  end
  return "item:" .. tostring(id)
end

function Glamourer.FindOutfitByName(name)
  initDB()
  if type(name) ~= "string" then
    return nil
  end
  local needle = strtrim(name):lower()
  if needle == "" then
    return nil
  end
  for _, o in ipairs(GlamourerDB.outfits) do
    if type(o.name) == "string" and o.name:lower() == needle then
      return o
    end
  end
  return nil
end

function Glamourer.GetOutfitDisplayName(outfitId)
  local o = Glamourer.GetOutfitById(outfitId)
  return (o and o.name) or tostring(outfitId or "?")
end

local function buildBagItemCounts()
  local counts = {}
  local _GetContainerNumSlots = (C_Container and C_Container.GetContainerNumSlots) or GetContainerNumSlots
  local _GetContainerItemID = (C_Container and C_Container.GetContainerItemID) or GetContainerItemID
  local _GetContainerItemLink = (C_Container and C_Container.GetContainerItemLink) or GetContainerItemLink
  local maxBag = NUM_BAG_FRAMES or 4
  for bag = 0, maxBag do
    local n = _GetContainerNumSlots and _GetContainerNumSlots(bag) or 0
    for slot = 1, n do
      local id = nil
      if _GetContainerItemID then
        id = _GetContainerItemID(bag, slot)
      end
      if not id and _GetContainerItemLink then
        local link = _GetContainerItemLink(bag, slot)
        id = getItemIdFromLink(link)
      end
      if id then
        counts[id] = (counts[id] or 0) + 1
      end
    end
  end
  return counts
end

--- Count how many items from an outfit are currently present in bags.
--- Handles duplicates (e.g., two rings) by consuming counts.
--- @return number have
--- @return number total
--- @return number missing
function Glamourer.CountOutfitItemsInBags(outfitId)
  initDB()
  local o = Glamourer.GetOutfitById(outfitId)
  if not o or type(o.slots) ~= "table" then
    return 0, 0, 0
  end
  local counts = buildBagItemCounts()
  local have, total, missing = 0, 0, 0
  for _, invSlot in ipairs(INVENTORY_SLOTS) do
    local itemId = o.slots[invSlot]
    if itemId then
      total = total + 1
      -- Count equipped items first (so wearing the set doesn't show as missing).
      local equippedId = getItemIdFromLink(GetInventoryItemLink("player", invSlot))
      if equippedId and equippedId == itemId then
        have = have + 1
      else
        local c = counts[itemId] or 0
        if c > 0 then
          have = have + 1
          counts[itemId] = c - 1
        else
          missing = missing + 1
        end
      end
    end
  end
  return have, total, missing
end

function Glamourer.CreateOrUpdateOutfitMacro(outfitId)
  initDB()
  local o = Glamourer.GetOutfitById(outfitId)
  if not o then
    Glamourer.PrintError(L.ERR_NO_OUTFIT)
    return nil
  end
  local fullName = tostring(o.name or ("Outfit" .. tostring(outfitId)))
  local macroName = fullName
  if #macroName > 16 then
    macroName = macroName:sub(1, 16)
  end
  local body = "#showtooltip\n/glam equip " .. tostring(outfitId)
  local icon = ((type(o.icon) == "string" and o.icon ~= "" and o.icon) or (type(o.icon) == "number" and o.icon)) or "INV_Misc_QuestionMark"
  local idx = GetMacroIndexByName(macroName)
  local numGlobal = 0
  if GetNumMacros then
    numGlobal = (GetNumMacros()) or 0
  end
  if idx and idx > 0 then
    -- Prefer character macro. If it's global, delete it and recreate as character.
    if idx <= numGlobal and DeleteMacro then
      DeleteMacro(idx)
      idx = 0
    else
      if EditMacro then
        EditMacro(idx, macroName, icon, body, 1)
      end
      Glamourer.Print(string.format(L.MSG_MACRO_UPDATED, macroName))
      return idx
    end
  end
  if not CreateMacro then
    return nil
  end
  local created = CreateMacro(macroName, icon, body, true)
  if not created or created == 0 then
    Glamourer.PrintError(L.ERR_MACRO_FAILED)
    Glamourer.Print(L.ERR_MACRO_FAILED)
    return nil
  end
  Glamourer.Print(string.format(L.MSG_MACRO_CREATED, macroName))
  return GetMacroIndexByName and GetMacroIndexByName(macroName) or created
end

local function runApplyStep()
  equipFrame:SetScript("OnUpdate", nil)
  if inCombat() then
    applyJobs = {}
    return
  end
  if #applyJobs == 0 then
    return
  end
  local job = tremove(applyJobs, 1)
  if job.kind == "unequip" then
    Glamourer.Log(L.LOG_UNEQUIP_WANT_EMPTY, job.invSlot)
    if not GetInventoryItemLink("player", job.invSlot) then
      Glamourer.Log(L.LOG_UNEQUIP_SKIP_EMPTY, job.invSlot)
    else
      Glamourer.Log(L.LOG_UNEQUIP_START, job.invSlot)
      local ok = doOneUnequip(job.invSlot)
      Glamourer.Log(L.LOG_UNEQUIP_DONE, job.invSlot)
      if not ok then
        applyJobs = {}
        applyMissingAny = true
        if not applyQuietFlag then
          Glamourer.PrintError(L.ERR_BAG_SPACE)
          Glamourer.Print(L.ERR_BAG_SPACE)
        end
        Glamourer.Log(L.LOG_APPLY_DONE, tostring(true))
        return
      end
    end
  else
    Glamourer.Log(L.LOG_APPLY_SLOT_WANT, job.invSlot, tostring(job.itemId))

    local equippedId = getEquippedItemId(job.invSlot)
    if equippedId and equippedId == job.itemId then
      Glamourer.Log(L.LOG_APPLY_SLOT_ALREADY, job.invSlot)
    else
      local bag, slot = findItemInBags(job.itemId)
      if bag and slot then
        Glamourer.Log(L.LOG_APPLY_FIND_OK, job.invSlot, bag, slot)
        Glamourer.Log(L.LOG_APPLY_PICKUP, job.invSlot, bag, slot)
        local ok = doOneEquip(bag, slot, job.invSlot)
        Glamourer.Log(L.LOG_APPLY_EQUIP_DONE, job.invSlot)
        if not ok then
          applyJobs = {}
          applyMissingAny = true
          if not applyQuietFlag then
            Glamourer.PrintError(L.ERR_BAG_SPACE)
            Glamourer.Print(L.ERR_BAG_SPACE)
          end
          Glamourer.Log(L.LOG_APPLY_DONE, tostring(true))
          return
        end
      else
        Glamourer.Log(L.LOG_APPLY_FIND_FAIL, job.invSlot)
        applyMissingAny = true
      end
    end
  end
  if #applyJobs > 0 then
    equipTicker = 0
    equipFrame:SetScript("OnUpdate", function(self, elapsed)
      equipTicker = equipTicker + elapsed
      if equipTicker >= (applyDelaySec or 0.03) then
        runApplyStep()
      end
    end)
  else
    if applyMissingAny and not applyQuietFlag then
      Glamourer.PrintError(L.ERR_NOT_FOUND)
    end
    Glamourer.Log(L.LOG_APPLY_DONE, tostring(applyMissingAny and true or false))
  end
end

function Glamourer.ApplyOutfit(id, quiet)
  initDB()
  if inCombat() then
    if not quiet then
      Glamourer.PrintError(L.ERR_IN_COMBAT)
    end
    return false
  end
  local outfit = Glamourer.GetOutfitById(id)
  if not outfit or type(outfit.slots) ~= "table" then
    if not quiet then
      Glamourer.PrintError(L.ERR_NO_OUTFIT)
    end
    return false
  end
  Glamourer.Log(L.LOG_APPLY_START, outfit.name or "?", id)
  -- Preflight bag-space warning: if we need to unequip N items, require N free slots.
  local unequipCount = 0
  if GlamourerDB.unequipMissingSlots then
    for _, invSlot in ipairs(INVENTORY_SLOTS) do
      if outfit.slots[invSlot] == nil and GetInventoryItemLink("player", invSlot) then
        unequipCount = unequipCount + 1
      end
    end
  end
  -- Extra safety for 2H weapon forcing offhand unequip.
  do
    local wantMH = outfit.slots[16]
    local wantOH = outfit.slots[17]
    local hasOH = getEquippedItemId(17) ~= nil
    if wantMH and hasOH and not wantOH and isTwoHandWeapon(wantMH) then
      unequipCount = math.max(unequipCount, 1)
    end
  end
  if unequipCount > 0 and getTotalFreeBagSlots() < unequipCount then
    if not quiet then
      Glamourer.PrintError(L.ERR_BAG_SPACE)
      Glamourer.Print(L.ERR_BAG_SPACE)
    end
    return false
  end
  applyJobs = {}
  applyMissingAny = false
  applyQuietFlag = quiet and true or false
  applyDelaySec = getApplyDelay()
  for _, invSlot in ipairs(INVENTORY_SLOTS) do
    local itemId = outfit.slots[invSlot]
    if itemId then
      tinsert(applyJobs, { kind = "equip", invSlot = invSlot, itemId = itemId })
    elseif GlamourerDB.unequipMissingSlots then
      tinsert(applyJobs, { kind = "unequip", invSlot = invSlot })
    end
  end
  if #applyJobs == 0 then
    if not quiet then
      Glamourer.PrintError(L.ERR_NOT_FOUND)
    end
    return false
  end
  equipTicker = 0
  runApplyStep()
  if not quiet then
    Glamourer.Print(string.format(L.MSG_APPLIED, outfit.name))
  end
  return true
end

function Glamourer.GetSwitchOnSpec()
  initDB()
  return GlamourerDB.switchOnSpecChange and true or false
end

function Glamourer.SetSwitchOnSpec(v)
  initDB()
  GlamourerDB.switchOnSpecChange = v and true or false
end

function Glamourer.GetSpecOutfit(talentGroup)
  initDB()
  return GlamourerDB.specOutfit[talentGroup]
end

function Glamourer.SetSpecOutfit(talentGroup, outfitId)
  initDB()
  if outfitId == nil or outfitId == false then
    GlamourerDB.specOutfit[talentGroup] = nil
  else
    GlamourerDB.specOutfit[talentGroup] = outfitId
  end
end

function Glamourer.GetNumTalentGroups()
  if not GetNumTalentGroups then
    return 1
  end
  local ok, n = pcall(function()
    return GetNumTalentGroups()
  end)
  if ok and type(n) == "number" and n >= 1 then
    return n
  end
  ok, n = pcall(function()
    return GetNumTalentGroups(false, false)
  end)
  if ok and type(n) == "number" and n >= 1 then
    return n
  end
  return 1
end

local specDelayFrame = CreateFrame("Frame")
local specDelayRemain = 0
local specPendingOutfitId = nil

local function scheduleSpecOutfit(outfitId)
  specPendingOutfitId = outfitId
  specDelayRemain = 0.45
  specDelayFrame:SetScript("OnUpdate", function(self, elapsed)
    if not specPendingOutfitId then
      self:SetScript("OnUpdate", nil)
      return
    end
    specDelayRemain = specDelayRemain - elapsed
    if specDelayRemain <= 0 then
      local oid = specPendingOutfitId
      specPendingOutfitId = nil
      self:SetScript("OnUpdate", nil)
      Glamourer.ApplyOutfit(oid, true)
    end
  end)
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_LOGIN")
pcall(function()
  eventFrame:RegisterEvent("ACTIVE_TALENT_GROUP_CHANGED")
end)

eventFrame:SetScript("OnEvent", function(_, event, arg1)
  if event == "ADDON_LOADED" and arg1 == addonName then
    initDB()
  elseif event == "PLAYER_LOGIN" then
    initDB()
    if not Glamourer._sessionHintPrinted then
      Glamourer._sessionHintPrinted = true
      Glamourer.Print(L.SLASH_HINT)
    end
  elseif event == "ACTIVE_TALENT_GROUP_CHANGED" then
    initDB()
    if not GlamourerDB.switchOnSpecChange then
      return
    end
    if Glamourer.GetNumTalentGroups() < 2 then
      return
    end
    local grp = 1
    if GetActiveTalentGroup then
      grp = GetActiveTalentGroup() or 1
    end
    local oid = GlamourerDB.specOutfit[grp]
    if oid and Glamourer.GetOutfitById(oid) then
      scheduleSpecOutfit(oid)
    end
  end
end)

SLASH_GLAMOURER1 = "/glamourer"
SLASH_GLAMOURER2 = "/glam"
SlashCmdList["GLAMOURER"] = function(msg)
  msg = msg or ""
  local cmd, rest = msg:match("^(%S+)%s*(.-)$")
  cmd = cmd and cmd:lower() or ""
  rest = strtrim(rest or "")

  if cmd == "equip" or cmd == "apply" then
    local oid = tonumber(rest)
    if not oid and rest ~= "" then
      local o = Glamourer.FindOutfitByName(rest)
      oid = o and o.id or nil
    end
    if oid then
      Glamourer.ApplyOutfit(oid, false)
    else
      Glamourer.PrintError(L.ERR_NO_OUTFIT)
      Glamourer.Print(L.ERR_NO_OUTFIT)
    end
    return
  end

  if cmd == "macro" then
    local oid = tonumber(rest)
    if not oid and rest ~= "" then
      local o = Glamourer.FindOutfitByName(rest)
      oid = o and o.id or nil
    end
    if not oid then
      Glamourer.PrintError(L.ERR_NO_OUTFIT)
      Glamourer.Print(L.ERR_NO_OUTFIT)
      return
    end
    local idx = Glamourer.CreateOrUpdateOutfitMacro(oid)
    if idx and type(PickupMacro) == "function" then
      local ok = pcall(PickupMacro, idx)
      if not ok then
        Glamourer.Print(L.ERR_MACRO_PICKUP_FAILED)
      end
    elseif idx then
      Glamourer.Print(L.ERR_MACRO_PICKUP_FAILED)
    end
    return
  end

  if type(Glamourer.ToggleUI) == "function" then
    Glamourer.ToggleUI()
  else
    Glamourer.Print(L.ERR_UI_FAILED)
  end
end
