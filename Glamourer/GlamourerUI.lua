local addonName, Glamourer = ...
local L = Glamourer.L

local selectedOutfitId = nil
local listButtons = {}

local function outfitNameById(id)
  if not id then
    return L.LABEL_NONE
  end
  local o = Glamourer.GetOutfitById(id)
  return o and o.name or L.LABEL_NONE
end

local function refreshSpecLabels(spec1Text, spec2Text)
  spec1Text:SetText(string.format(L.LABEL_CURRENT_SPEC1, outfitNameById(Glamourer.GetSpecOutfit(1))))
  spec2Text:SetText(string.format(L.LABEL_CURRENT_SPEC2, outfitNameById(Glamourer.GetSpecOutfit(2))))
end

local function refreshOutfitList(scrollChild, spec1Text, spec2Text)
  for i = #listButtons, 1, -1 do
    listButtons[i]:Hide()
    listButtons[i]:SetParent(nil)
    listButtons[i] = nil
  end
  local outfits = Glamourer.GetOutfits()
  local rowH = 40
  local y = -4
  if #outfits == 0 then
    local empty = scrollChild.emptyLabel
    if not empty then
      empty = scrollChild:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
      empty:SetPoint("TOPLEFT", 8, -8)
      empty:SetWidth(260)
      empty:SetJustifyH("LEFT")
      scrollChild.emptyLabel = empty
    end
    empty:SetText(L.LIST_EMPTY)
    empty:Show()
    scrollChild:SetHeight(80)
    selectedOutfitId = nil
    refreshSpecLabels(spec1Text, spec2Text)
    return
  end
  if scrollChild.emptyLabel then
    scrollChild.emptyLabel:Hide()
  end
  for i, o in ipairs(outfits) do
    local btn = CreateFrame("Button", nil, scrollChild, "UIPanelButtonTemplate")
    btn:SetSize(278, rowH)
    btn:SetPoint("TOPLEFT", 4, y)
    btn:SetText(o.name)
    local fs = btn:GetFontString()
    if fs then
      fs:SetJustifyH("LEFT")
    end
    if not btn.iconBtn then
      btn.iconBtn = CreateFrame("Button", nil, btn)
      btn.iconBtn:SetSize(26, 26)
      btn.iconBtn:SetPoint("LEFT", 6, 0)
      btn.iconBtn:SetFrameLevel(btn:GetFrameLevel() + 5)
      btn.iconBtn:RegisterForDrag("LeftButton")
      btn.iconBtn.icon = btn.iconBtn:CreateTexture(nil, "ARTWORK")
      btn.iconBtn.icon:SetAllPoints(btn.iconBtn)
      btn.iconBtn.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
      btn.iconBtn.hl = btn.iconBtn:CreateTexture(nil, "HIGHLIGHT")
      btn.iconBtn.hl:SetAllPoints(btn.iconBtn)
      btn.iconBtn.hl:SetTexture("Interface\\Buttons\\UI-Panel-Button-Highlight")
      btn.iconBtn.hl:SetBlendMode("ADD")
      btn.iconBtn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(L.ICON_DRAG_HINT, 1, 1, 1)
        GameTooltip:Show()
      end)
      btn.iconBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end
    local tex = (Glamourer.GetOutfitIcon and Glamourer.GetOutfitIcon(o.id)) or "INV_Misc_QuestionMark"
    if type(tex) == "string" and not tex:find("\\", 1, true) and not tex:find("/", 1, true) and not tex:find("^%d+$") then
      tex = "Interface\\Icons\\" .. tex
    end
    btn.iconBtn.icon:SetTexture(tex)
    btn.iconBtn:SetScript("OnDragStart", function()
      if not Glamourer.CreateOrUpdateOutfitMacro then
        return
      end
      local idx = Glamourer.CreateOrUpdateOutfitMacro(o.id)
      if idx and type(PickupMacro) == "function" then
        pcall(PickupMacro, idx)
      end
    end)
    btn.iconBtn:SetScript("OnMouseDown", function(self, b)
      if b == "LeftButton" then
        self:GetScript("OnDragStart")()
      end
    end)

    if not btn.status then
      btn.status = btn:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
      btn.status:SetJustifyH("LEFT")
    end
    local have, total, missing = 0, 0, 0
    if Glamourer.CountOutfitItemsInBags then
      have, total, missing = Glamourer.CountOutfitItemsInBags(o.id)
    end
    btn.status:SetText(string.format(L.ITEMS_STATUS, have, total, missing))

    if fs then
      fs:ClearAllPoints()
      fs:SetPoint("TOPLEFT", btn, "TOPLEFT", 40, -8)
      fs:SetPoint("RIGHT", -10, 0)
    end

    -- Keep the second line tightly spaced under the name line.
    btn.status:ClearAllPoints()
    if fs then
      btn.status:SetPoint("TOPLEFT", fs, "BOTTOMLEFT", 0, -2)
      btn.status:SetPoint("RIGHT", -10, 0)
    else
      btn.status:SetPoint("TOPLEFT", btn, "TOPLEFT", 40, -26)
      btn.status:SetPoint("RIGHT", -10, 0)
    end
    btn.outfitId = o.id
    btn:SetScript("OnClick", function()
      selectedOutfitId = o.id
      for _, x in ipairs(listButtons) do
        if x.outfitId == selectedOutfitId then
          x:LockHighlight()
        else
          x:UnlockHighlight()
        end
      end
    end)
    tinsert(listButtons, btn)
    y = y - rowH - 2
  end
  scrollChild:SetHeight(math.max(80, -y + 8))
  refreshSpecLabels(spec1Text, spec2Text)
end

local mainFrame

local function getDialogEditBox(dialog)
  if not dialog then
    return nil
  end
  if type(dialog.GetEditBox) == "function" then
    local eb = dialog:GetEditBox()
    if eb and eb.GetText then
      return eb
    end
  end
  local n = dialog.GetName and dialog:GetName()
  if n then
    local eb = _G[n .. "EditBox"] or _G[n .. "WideEditBox"]
    if eb and eb.GetText then
      return eb
    end
  end
  if dialog.editBox and dialog.editBox.GetText then
    return dialog.editBox
  end
  if dialog.wideEditBox and dialog.wideEditBox.GetText then
    return dialog.wideEditBox
  end
  if dialog.WideEditBox and dialog.WideEditBox.GetText then
    return dialog.WideEditBox
  end
  return nil
end

local function doSaveFromPopup(dialog)
  local eb = getDialogEditBox(dialog)
  local raw = eb and eb:GetText() or ""
  local name = (type(raw) == "string" and raw:gsub("^%s+", ""):gsub("%s+$", "")) or ""
  if name == "" then
    Glamourer.PrintError(L.ERR_NAME_EMPTY)
    Glamourer.Print(L.ERR_NAME_EMPTY)
    return
  end
  local newId = Glamourer.SaveOutfit(name)
  if newId then
    Glamourer.ApplyMenuSpecAssigns(newId)
    if dialog and dialog.Hide then
      dialog:Hide()
    else
      StaticPopup_Hide("GLAMOURER_SAVE_OUTFIT")
    end
  end
end

-- Use a real dropdown frame so outside clicks close it.
local glamMenuOwner = CreateFrame("Frame", "GlamourerMenuOwner", UIParent, "UIDropDownMenuTemplate")
glamMenuOwner:Hide()

-- =========================
-- Icon picker (WoW icon list)
-- =========================
local iconPicker
local iconPickerIcons = nil
local iconPickerFiltered = nil
local iconPickerPage = 1
local iconPickerPerPage = 40
local iconPickerSelected = nil
local iconPickerOutfitId = nil

local function getMacroIconList()
  if iconPickerIcons then
    return iconPickerIcons
  end
  -- Some clients only populate macro icon lists after the Blizzard macro UI is loaded.
  if type(UIParentLoadAddOn) == "function" then
    pcall(UIParentLoadAddOn, "Blizzard_MacroUI")
  end
  local t = {}
  -- Support both APIs:
  -- 1) GetMacroIcons() -> returns list
  -- 2) GetMacroIcons(tbl) -> fills tbl (Clique-style)
  if type(GetMacroIcons) == "function" then
    local filled = {}
    local ok = pcall(GetMacroIcons, filled)
    if ok and #filled > 0 then
      for i = 1, #filled do
        local v = filled[i]
        if (type(v) == "string" and v ~= "") or type(v) == "number" then
          tinsert(t, v)
        end
      end
    else
      local list = { GetMacroIcons() }
      for _, v in ipairs(list) do
        if (type(v) == "string" and v ~= "") or type(v) == "number" then
          tinsert(t, v)
        end
      end
    end
  end
  if type(GetMacroItemIcons) == "function" then
    local filled = {}
    local ok = pcall(GetMacroItemIcons, filled)
    if ok and #filled > 0 then
      for i = 1, #filled do
        local v = filled[i]
        if (type(v) == "string" and v ~= "") or type(v) == "number" then
          tinsert(t, v)
        end
      end
    else
      local list = { GetMacroItemIcons() }
      for _, v in ipairs(list) do
        if (type(v) == "string" and v ~= "") or type(v) == "number" then
          tinsert(t, v)
        end
      end
    end
  end
  iconPickerIcons = t
  return iconPickerIcons
end

local function filterIcons(query)
  local all = getMacroIconList()
  local q = (type(query) == "string" and query:lower()) or ""
  local out = {}
  if q == "" then
    for i = 1, #all do
      out[i] = all[i]
    end
  else
    for i = 1, #all do
      local v = all[i]
      if type(v) == "string" then
        if v:lower():find(q, 1, true) then
          tinsert(out, v)
        end
      end
    end
  end
  iconPickerFiltered = out
  iconPickerPage = 1
end

local function iconPickerUpdateGrid()
  if not iconPicker or not iconPickerFiltered then
    return
  end
  local total = #iconPickerFiltered
  local maxPage = math.max(1, math.ceil(total / iconPickerPerPage))
  if iconPickerPage < 1 then iconPickerPage = 1 end
  if iconPickerPage > maxPage then iconPickerPage = maxPage end
  local startIdx = (iconPickerPage - 1) * iconPickerPerPage + 1
  local endIdx = math.min(total, startIdx + iconPickerPerPage - 1)

  iconPicker.pageText:SetText(tostring(iconPickerPage) .. "/" .. tostring(maxPage))
  iconPicker.btnPrev:SetEnabled(iconPickerPage > 1)
  iconPicker.btnNext:SetEnabled(iconPickerPage < maxPage)

  local btns = iconPicker.iconButtons
  local bIndex = 1
  for i = startIdx, endIdx do
    local tex = iconPickerFiltered[i]
    local b = btns[bIndex]
    bIndex = bIndex + 1
    b.texPath = tex
    b.icon:SetTexture(tex)
    b:Show()
    b.sel:SetShown(iconPickerSelected == tex)
  end
  for i = bIndex, #btns do
    local b = btns[i]
    b.texPath = nil
    b:Hide()
    b.sel:Hide()
  end

  iconPicker.btnUse:SetEnabled(iconPickerSelected ~= nil and iconPickerOutfitId ~= nil)
end

local function ensureIconPicker()
  if iconPicker then
    return
  end
  local backdropMixin = (type(BackdropTemplateMixin) == "table") and "BackdropTemplate" or nil
  iconPicker = CreateFrame("Frame", "GlamourerIconPicker", UIParent, backdropMixin)
  iconPicker:SetSize(320, 360)
  iconPicker:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
  iconPicker:SetFrameStrata("DIALOG")
  iconPicker:EnableMouse(true)
  iconPicker:SetMovable(true)
  iconPicker:RegisterForDrag("LeftButton")
  iconPicker:SetScript("OnDragStart", function(self) self:StartMoving() end)
  iconPicker:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
  if iconPicker.SetBackdrop then
    iconPicker:SetBackdrop({
      bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
      edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
      tile = true, tileSize = 32, edgeSize = 16,
      insets = { left = 6, right = 6, top = 6, bottom = 6 },
    })
  end
  iconPicker:Hide()

  local title = iconPicker:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  title:SetPoint("TOP", 0, -12)
  title:SetText(L.ICON_PICKER_TITLE)

  local close = CreateFrame("Button", nil, iconPicker, "UIPanelCloseButton")
  close:SetPoint("TOPRIGHT", -4, -4)
  close:SetScript("OnClick", function() iconPicker:Hide() end)

  local searchLabel = iconPicker:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  searchLabel:SetPoint("TOPLEFT", 16, -44)
  searchLabel:SetText(L.ICON_PICKER_SEARCH)

  local searchBox = CreateFrame("EditBox", nil, iconPicker, "InputBoxTemplate")
  iconPicker.searchBox = searchBox
  searchBox:SetAutoFocus(false)
  searchBox:SetSize(200, 20)
  searchBox:SetPoint("LEFT", searchLabel, "RIGHT", 8, 0)
  searchBox:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  searchBox:SetScript("OnTextChanged", function(self)
    filterIcons(self:GetText() or "")
    iconPickerUpdateGrid()
  end)

  iconPicker.btnPrev = CreateFrame("Button", nil, iconPicker, "UIPanelButtonTemplate")
  iconPicker.btnPrev:SetSize(60, 20)
  iconPicker.btnPrev:SetPoint("TOPLEFT", 16, -74)
  iconPicker.btnPrev:SetText(L.BTN_PREV)
  iconPicker.btnPrev:SetScript("OnClick", function()
    iconPickerPage = iconPickerPage - 1
    iconPickerUpdateGrid()
  end)

  iconPicker.btnNext = CreateFrame("Button", nil, iconPicker, "UIPanelButtonTemplate")
  iconPicker.btnNext:SetSize(60, 20)
  iconPicker.btnNext:SetPoint("LEFT", iconPicker.btnPrev, "RIGHT", 8, 0)
  iconPicker.btnNext:SetText(L.BTN_NEXT)
  iconPicker.btnNext:SetScript("OnClick", function()
    iconPickerPage = iconPickerPage + 1
    iconPickerUpdateGrid()
  end)

  iconPicker.pageText = iconPicker:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  iconPicker.pageText:SetPoint("LEFT", iconPicker.btnNext, "RIGHT", 10, 0)
  iconPicker.pageText:SetText("1/1")

  iconPicker.btnUse = CreateFrame("Button", nil, iconPicker, "UIPanelButtonTemplate")
  iconPicker.btnUse:SetSize(80, 22)
  iconPicker.btnUse:SetPoint("BOTTOMRIGHT", -16, 16)
  iconPicker.btnUse:SetText(L.BTN_USE)
  iconPicker.btnUse:SetEnabled(false)
  iconPicker.btnUse:SetScript("OnClick", function()
    if iconPickerOutfitId and iconPickerSelected and Glamourer.SetOutfitIcon then
      Glamourer.SetOutfitIcon(iconPickerOutfitId, iconPickerSelected)
      Glamourer.Print(string.format(L.MSG_ICON_SET, iconPickerSelected))
    end
    iconPicker:Hide()
  end)

  local btnCancel = CreateFrame("Button", nil, iconPicker, "UIPanelButtonTemplate")
  btnCancel:SetSize(80, 22)
  btnCancel:SetPoint("RIGHT", iconPicker.btnUse, "LEFT", -8, 0)
  btnCancel:SetText(L.BTN_CANCEL)
  btnCancel:SetScript("OnClick", function() iconPicker:Hide() end)

  -- Icon grid
  iconPicker.iconButtons = {}
  local cols = 8
  local size = 32
  local pad = 6
  local startX = 18
  local startY = -110
  for i = 1, iconPickerPerPage do
    local b = CreateFrame("Button", nil, iconPicker)
    b:SetSize(size, size)
    local col = (i - 1) % cols
    local row = math.floor((i - 1) / cols)
    b:SetPoint("TOPLEFT", iconPicker, "TOPLEFT", startX + col * (size + pad), startY - row * (size + pad))
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetAllPoints(b)
    b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    b.sel = b:CreateTexture(nil, "OVERLAY")
    b.sel:SetAllPoints(b)
    b.sel:SetTexture("Interface\\Buttons\\UI-Panel-Button-Highlight")
    b.sel:SetBlendMode("ADD")
    b.sel:Hide()
    b.texPath = nil
    b:SetScript("OnClick", function(self)
      if not self.texPath then
        return
      end
      iconPickerSelected = self.texPath
      iconPickerUpdateGrid()
    end)
    b:Hide()
    tinsert(iconPicker.iconButtons, b)
  end
end

local function openIconPicker(outfitId)
  ensureIconPicker()
  iconPickerOutfitId = outfitId
  iconPickerSelected = (Glamourer.GetOutfitIcon and Glamourer.GetOutfitIcon(outfitId)) or nil
  filterIcons(iconPicker.searchBox and iconPicker.searchBox:GetText() or "")
  iconPickerUpdateGrid()
  iconPicker:Show()
end

local function buildGlamMenuList()
  local dual = Glamourer.GetNumTalentGroups() >= 2
  local updateSub = {}
  local macroSub = {}
  local outfits = Glamourer.GetOutfits()
  if #outfits == 0 then
    tinsert(updateSub, {
      text = L.MENU_NO_OUTFITS,
      notCheckable = 1,
      disabled = 1,
    })
    tinsert(macroSub, {
      text = L.MENU_NO_OUTFITS,
      notCheckable = 1,
      disabled = 1,
    })
  else
    for _, o in ipairs(outfits) do
      local oid = o.id
      tinsert(updateSub, {
        text = o.name,
        notCheckable = 1,
        func = function()
          Glamourer.UpdateOutfitFromCurrent(oid)
        end,
      })
      tinsert(macroSub, {
        text = o.name,
        notCheckable = 1,
        func = function()
          local idx = Glamourer.CreateOrUpdateOutfitMacro and Glamourer.CreateOrUpdateOutfitMacro(oid) or nil
          if idx and type(PickupMacro) == "function" then
            local ok = pcall(PickupMacro, idx)
            if not ok then
              Glamourer.Print(L.ERR_MACRO_PICKUP_FAILED)
            end
          elseif idx then
            Glamourer.Print(L.ERR_MACRO_PICKUP_FAILED)
          end
          CloseDropDownMenus()
        end,
      })
    end
  end
  local list = {
    { text = L.BTN_GLAM, isTitle = 1, notCheckable = 1 },
    {
      text = L.MENU_SAVE_NEW,
      notCheckable = 1,
      func = function()
        StaticPopup_Show("GLAMOURER_SAVE_OUTFIT")
      end,
    },
    {
      text = L.MENU_UPDATE_EXISTING,
      notCheckable = 1,
      hasArrow = 1,
      menuList = updateSub,
    },
    {
      text = L.MENU_CREATE_MACRO,
      notCheckable = 1,
      hasArrow = 1,
      menuList = macroSub,
    },
    {
      text = L.BTN_ICON,
      notCheckable = 1,
      disabled = (selectedOutfitId == nil) and 1 or nil,
      func = function()
        if selectedOutfitId then
          openIconPicker(selectedOutfitId)
        end
        CloseDropDownMenus()
      end,
    },
    {
      text = L.MENU_DEFAULT_SPEC1,
      checked = Glamourer._menuAssignSpec1 and 1 or nil,
      isNotRadio = 1,
      keepShownOnClick = 1,
      func = function()
        Glamourer._menuAssignSpec1 = not Glamourer._menuAssignSpec1
      end,
    },
  }
  if dual then
    tinsert(list, {
      text = L.MENU_DEFAULT_SPEC2,
      checked = Glamourer._menuAssignSpec2 and 1 or nil,
      isNotRadio = 1,
      keepShownOnClick = 1,
      func = function()
        Glamourer._menuAssignSpec2 = not Glamourer._menuAssignSpec2
      end,
    })
  end
  tinsert(list, {
    text = L.OPT_DEBUG_LOGS,
    checked = Glamourer.GetDebugLogsEnabled and Glamourer.GetDebugLogsEnabled() or false,
    isNotRadio = 1,
    keepShownOnClick = 1,
    func = function()
      if Glamourer.SetDebugLogsEnabled then
        Glamourer.SetDebugLogsEnabled(not Glamourer.GetDebugLogsEnabled())
      end
    end,
  })
  tinsert(list, {
    text = L.MENU_MINIMAP_BUTTON,
    checked = (Glamourer.GetMinimapHidden and not Glamourer.GetMinimapHidden()) or true,
    isNotRadio = 1,
    keepShownOnClick = 1,
    func = function()
      if Glamourer.SetMinimapHidden and Glamourer.GetMinimapHidden then
        Glamourer.SetMinimapHidden(not Glamourer.GetMinimapHidden())
      end
    end,
  })
  return list
end

local function openGlamMenu(anchorFrame)
  if not anchorFrame then
    return
  end
  CloseDropDownMenus()
  local list = buildGlamMenuList()
  if type(EasyMenu) == "function" then
    local ok = pcall(function()
      EasyMenu(list, glamMenuOwner, anchorFrame, 0, 0, "MENU")
    end)
    if ok then
      return
    end
    ok = pcall(function()
      EasyMenu(list, glamMenuOwner, anchorFrame, 0, 0, "MENU")
    end)
    if ok then
      return
    end
  end
  UIDropDownMenu_Initialize(glamMenuOwner, function(_, level)
    level = level or 1
    local info = UIDropDownMenu_CreateInfo()
    if level == 1 then
      info.isTitle = true
      info.text = L.BTN_GLAM
      info.notCheckable = true
      UIDropDownMenu_AddButton(info, level)
      info = UIDropDownMenu_CreateInfo()
      info.text = L.MENU_SAVE_NEW
      info.notCheckable = true
      info.func = function()
        CloseDropDownMenus()
        StaticPopup_Show("GLAMOURER_SAVE_OUTFIT")
      end
      UIDropDownMenu_AddButton(info, level)
      info = UIDropDownMenu_CreateInfo()
      info.text = L.MENU_UPDATE_EXISTING
      info.notCheckable = true
      info.hasArrow = true
      info.value = "GLAM_UPDATE"
      UIDropDownMenu_AddButton(info, level)

      info = UIDropDownMenu_CreateInfo()
      info.text = L.MENU_CREATE_MACRO
      info.notCheckable = true
      info.hasArrow = true
      info.value = "GLAM_MACRO"
      UIDropDownMenu_AddButton(info, level)
      info = UIDropDownMenu_CreateInfo()
      info.text = L.MENU_DEFAULT_SPEC1
      info.checked = Glamourer._menuAssignSpec1
      info.isNotRadio = true
      info.keepShownOnClick = 1
      info.func = function()
        Glamourer._menuAssignSpec1 = not Glamourer._menuAssignSpec1
      end
      UIDropDownMenu_AddButton(info, level)
      if Glamourer.GetNumTalentGroups() >= 2 then
        info = UIDropDownMenu_CreateInfo()
        info.text = L.MENU_DEFAULT_SPEC2
        info.checked = Glamourer._menuAssignSpec2
        info.isNotRadio = true
        info.keepShownOnClick = 1
        info.func = function()
          Glamourer._menuAssignSpec2 = not Glamourer._menuAssignSpec2
        end
        UIDropDownMenu_AddButton(info, level)
      end
      info = UIDropDownMenu_CreateInfo()
      info.text = L.OPT_DEBUG_LOGS
      info.checked = Glamourer.GetDebugLogsEnabled and Glamourer.GetDebugLogsEnabled() or false
      info.isNotRadio = true
      info.keepShownOnClick = 1
      info.func = function()
        if Glamourer.SetDebugLogsEnabled then
          Glamourer.SetDebugLogsEnabled(not Glamourer.GetDebugLogsEnabled())
        end
      end
      UIDropDownMenu_AddButton(info, level)
    elseif level == 2 and UIDROPDOWNMENU_MENU_VALUE == "GLAM_UPDATE" then
      local outs = Glamourer.GetOutfits()
      if #outs == 0 then
        info.text = L.MENU_NO_OUTFITS
        info.notCheckable = true
        info.disabled = true
        UIDropDownMenu_AddButton(info, level)
      else
        for _, o in ipairs(outs) do
          info = UIDropDownMenu_CreateInfo()
          info.text = o.name
          info.notCheckable = true
          local oid = o.id
          info.func = function()
            Glamourer.UpdateOutfitFromCurrent(oid)
            CloseDropDownMenus()
          end
          UIDropDownMenu_AddButton(info, level)
        end
      end
    elseif level == 2 and UIDROPDOWNMENU_MENU_VALUE == "GLAM_MACRO" then
      local outs = Glamourer.GetOutfits()
      if #outs == 0 then
        info.text = L.MENU_NO_OUTFITS
        info.notCheckable = true
        info.disabled = true
        UIDropDownMenu_AddButton(info, level)
      else
        for _, o in ipairs(outs) do
          info = UIDropDownMenu_CreateInfo()
          info.text = o.name
          info.notCheckable = true
          local oid = o.id
          info.func = function()
            local idx = Glamourer.CreateOrUpdateOutfitMacro and Glamourer.CreateOrUpdateOutfitMacro(oid) or nil
            if idx and type(PickupMacro) == "function" then
              local ok = pcall(PickupMacro, idx)
              if not ok then
                Glamourer.Print(L.ERR_MACRO_PICKUP_FAILED)
              end
            elseif idx then
              Glamourer.Print(L.ERR_MACRO_PICKUP_FAILED)
            end
            CloseDropDownMenus()
          end
          UIDropDownMenu_AddButton(info, level)
        end
      end
    end
  end, "MENU")
  local ok = pcall(function()
    ToggleDropDownMenu(1, nil, glamMenuOwner, anchorFrame, 0, 0)
  end)
  if not ok and type(UIDropDownMenu_CreateInfo) ~= "function" then
    Glamourer.Print(L.ERR_MENU_FAILED or "Glam menu unavailable; use /glam panel.")
  end
end

Glamourer.OpenGlamMenu = openGlamMenu

-- =========================
-- Minimap button (ring)
-- =========================
local minimapButton

local function updateMinimapButtonPosition()
  if not minimapButton then
    return
  end
  local angle = (Glamourer.GetMinimapAngle and Glamourer.GetMinimapAngle()) or 225
  local r = 80
  local rad = math.rad(angle)
  local x = math.cos(rad) * r
  local y = math.sin(rad) * r
  minimapButton:ClearAllPoints()
  minimapButton:SetPoint("CENTER", Minimap, "CENTER", x, y)
end

local function updateMinimapButtonVisibility()
  if not minimapButton then
    return
  end
  local hidden = Glamourer.GetMinimapHidden and Glamourer.GetMinimapHidden() or false
  minimapButton:SetShown(not hidden)
end

local function ensureMinimapButton()
  if minimapButton or not Minimap then
    return
  end
  minimapButton = CreateFrame("Button", "GlamourerMinimapButton", Minimap)
  minimapButton:SetFrameStrata("MEDIUM")
  -- Match LibDBIcon Classic/TBC sizing so ring lines up.
  minimapButton:SetSize(31, 31)
  minimapButton:SetHighlightTexture(136477) -- Interface\Minimap\UI-Minimap-ZoomButton-Highlight

  local overlay = minimapButton:CreateTexture(nil, "OVERLAY")
  overlay:SetSize(53, 53)
  overlay:SetTexture(136430) -- Interface\Minimap\MiniMap-TrackingBorder
  overlay:SetPoint("TOPLEFT")

  local background = minimapButton:CreateTexture(nil, "BACKGROUND")
  background:SetSize(20, 20)
  background:SetTexture(136467) -- Interface\Minimap\UI-Minimap-Background
  background:SetPoint("TOPLEFT", 7, -5)

  local icon = minimapButton:CreateTexture(nil, "ARTWORK")
  minimapButton.icon = icon
  icon:SetSize(17, 17)
  icon:SetPoint("TOPLEFT", 7, -6)
  -- Prefer .png on clients that support it (Questie-style), fall back to .tga.
  icon:SetTexture("Interface\\AddOns\\Glamourer\\icon.png")
  if not icon:GetTexture() then
    icon:SetTexture("Interface\\AddOns\\Glamourer\\icon.tga")
  end
  if not icon:GetTexture() then
    icon:SetTexture("Interface\\AddOns\\Glamourer\\icon")
  end
  if not icon:GetTexture() then
    icon:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
  end
  icon:SetTexCoord(0.05, 0.95, 0.05, 0.95)

  minimapButton:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  minimapButton:SetScript("OnClick", function(self, btn)
    if btn == "RightButton" then
      openGlamMenu(self)
      return
    end
    if type(Glamourer.ToggleUI) == "function" then
      Glamourer.ToggleUI()
    end
  end)

  minimapButton:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:SetText(L.MINIMAP_TOOLTIP_TITLE, 1, 1, 1)
    GameTooltip:AddLine(L.MINIMAP_TOOLTIP_HINT, 0.8, 0.8, 0.8, true)
    GameTooltip:Show()
  end)
  minimapButton:SetScript("OnLeave", function()
    GameTooltip:Hide()
  end)

  minimapButton:SetMovable(true)
  minimapButton:RegisterForDrag("LeftButton")
  minimapButton:SetScript("OnDragStart", function(self)
    self:LockHighlight()
    self:SetScript("OnUpdate", function()
      local cx, cy = Minimap:GetCenter()
      local mx, my = GetCursorPosition()
      local scale = Minimap:GetEffectiveScale()
      mx, my = mx / scale, my / scale
      local dx, dy = mx - cx, my - cy
      local angle = math.deg(math.atan2(dy, dx))
      Glamourer.SetMinimapAngle(angle)
      updateMinimapButtonPosition()
    end)
  end)
  minimapButton:SetScript("OnDragStop", function(self)
    self:UnlockHighlight()
    self:SetScript("OnUpdate", nil)
  end)

  updateMinimapButtonPosition()
  updateMinimapButtonVisibility()
end

local function buildUI()
  local backdropMixin = (type(BackdropTemplateMixin) == "table") and "BackdropTemplate" or nil
  mainFrame = CreateFrame("Frame", "GlamourerMainFrame", UIParent, backdropMixin)
  mainFrame:SetSize(350, 480)
  mainFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
  if mainFrame.SetBackdrop then
    mainFrame:SetBackdrop({
      bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
      edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
      tile = true,
      tileSize = 32,
      edgeSize = 32,
      insets = { left = 8, right = 8, top = 8, bottom = 8 },
    })
    mainFrame:SetBackdropColor(0, 0, 0, 0.95)
  end
  mainFrame:EnableMouse(true)
  mainFrame:SetMovable(true)
  mainFrame:RegisterForDrag("LeftButton")
  mainFrame:SetScript("OnDragStart", function(self)
    self:StartMoving()
  end)
  mainFrame:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
  end)
  mainFrame:Hide()

  local title = mainFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  title:SetPoint("TOP", 0, -18)
  title:SetText(L.PANEL_TITLE)

  local closeBtn = CreateFrame("Button", nil, mainFrame, "UIPanelCloseButton")
  closeBtn:SetPoint("TOPRIGHT", -4, -4)
  closeBtn:SetScript("OnClick", function()
    mainFrame:Hide()
  end)

  local scroll = CreateFrame("ScrollFrame", nil, mainFrame, "UIPanelScrollFrameTemplate")
  scroll:SetPoint("TOPLEFT", 16, -50)
  scroll:SetPoint("BOTTOMRIGHT", mainFrame, "BOTTOMRIGHT", -36, 200)

  local scrollChild = CreateFrame("Frame", nil, scroll)
  scrollChild:SetWidth(290)
  scrollChild:SetHeight(100)
  scroll:SetScrollChild(scrollChild)

  local spec1Text = mainFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  spec1Text:SetPoint("TOPLEFT", scroll, "BOTTOMLEFT", 0, -12)
  spec1Text:SetWidth(300)
  spec1Text:SetJustifyH("LEFT")

  local spec2Text = mainFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  spec2Text:SetPoint("TOPLEFT", spec1Text, "BOTTOMLEFT", 0, -4)
  spec2Text:SetWidth(300)
  spec2Text:SetJustifyH("LEFT")

  local function fullRefresh()
    refreshOutfitList(scrollChild, spec1Text, spec2Text)
  end

  Glamourer.OnOutfitsChanged = fullRefresh

  local btnGlam = CreateFrame("Button", nil, mainFrame, "UIPanelButtonTemplate")
  btnGlam:SetSize(64, 24)
  btnGlam:SetPoint("BOTTOMLEFT", 20, 120)
  btnGlam:SetText(L.BTN_GLAM)
  btnGlam:SetScript("OnClick", function()
    openGlamMenu(btnGlam)
  end)

  local btnApply = CreateFrame("Button", nil, mainFrame, "UIPanelButtonTemplate")
  btnApply:SetSize(70, 24)
  btnApply:SetPoint("LEFT", btnGlam, "RIGHT", 4, 0)
  btnApply:SetText(L.BTN_APPLY)
  btnApply:SetScript("OnClick", function()
    if not selectedOutfitId then
      Glamourer.PrintError(L.ERR_NO_OUTFIT)
      return
    end
    Glamourer.ApplyOutfit(selectedOutfitId, false)
  end)

  local btnRename = CreateFrame("Button", nil, mainFrame, "UIPanelButtonTemplate")
  btnRename:SetSize(70, 24)
  btnRename:SetPoint("LEFT", btnApply, "RIGHT", 4, 0)
  btnRename:SetText(L.BTN_RENAME)
  btnRename:SetScript("OnClick", function()
    if not selectedOutfitId then
      Glamourer.PrintError(L.ERR_NO_OUTFIT)
      return
    end
    Glamourer._renamePopupId = selectedOutfitId
    StaticPopup_Show("GLAMOURER_RENAME_OUTFIT")
  end)

  local btnIcon = CreateFrame("Button", nil, mainFrame, "UIPanelButtonTemplate")
  btnIcon:SetSize(60, 24)
  btnIcon:SetPoint("LEFT", btnRename, "RIGHT", 4, 0)
  btnIcon:SetText(L.BTN_ICON)
  btnIcon:SetScript("OnClick", function()
    if not selectedOutfitId then
      Glamourer.PrintError(L.ERR_NO_OUTFIT)
      return
    end
    openIconPicker(selectedOutfitId)
  end)

  local btnDelete = CreateFrame("Button", nil, mainFrame, "UIPanelButtonTemplate")
  btnDelete:SetSize(100, 24)
  btnDelete:SetPoint("TOPLEFT", btnGlam, "BOTTOMLEFT", 0, -8)
  btnDelete:SetText(L.BTN_DELETE)
  btnDelete:SetScript("OnClick", function()
    if not selectedOutfitId then
      Glamourer.PrintError(L.ERR_NO_OUTFIT)
      return
    end
    local o = Glamourer.GetOutfitById(selectedOutfitId)
    if o then
      Glamourer._deletePopupId = selectedOutfitId
      StaticPopup_Show("GLAMOURER_DELETE_OUTFIT", o.name)
    end
  end)

  local btnSpec1 = CreateFrame("Button", nil, mainFrame, "UIPanelButtonTemplate")
  btnSpec1:SetSize(150, 22)
  btnSpec1:SetPoint("TOPLEFT", btnDelete, "BOTTOMLEFT", 0, -14)
  btnSpec1:SetText(L.BTN_ASSIGN_SPEC1)
  btnSpec1:SetScript("OnClick", function()
    if not selectedOutfitId then
      Glamourer.PrintError(L.ERR_NO_OUTFIT)
      return
    end
    Glamourer.SetSpecOutfit(1, selectedOutfitId)
    fullRefresh()
  end)

  local btnSpec2 = CreateFrame("Button", nil, mainFrame, "UIPanelButtonTemplate")
  btnSpec2:SetSize(150, 22)
  btnSpec2:SetPoint("LEFT", btnSpec1, "RIGHT", 8, 0)
  btnSpec2:SetText(L.BTN_ASSIGN_SPEC2)
  btnSpec2:SetScript("OnClick", function()
    if not selectedOutfitId then
      Glamourer.PrintError(L.ERR_NO_OUTFIT)
      return
    end
    Glamourer.SetSpecOutfit(2, selectedOutfitId)
    fullRefresh()
  end)

  local specSwitch = CreateFrame("CheckButton", "GlamourerDualSpecSwitch", mainFrame, "UICheckButtonTemplate")
  specSwitch:SetPoint("TOPLEFT", btnSpec1, "BOTTOMLEFT", 0, -10)
  specSwitch:SetChecked(Glamourer.GetSwitchOnSpec())
  local specSwitchLabel = _G[specSwitch:GetName() .. "Text"]
  if not specSwitchLabel then
    specSwitchLabel = specSwitch:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    specSwitchLabel:SetPoint("LEFT", specSwitch, "RIGHT", 4, 0)
  end
  specSwitchLabel:SetText(L.OPT_SPEC_SWITCH)
  local function updateDualSpecControls()
    local dual = Glamourer.GetNumTalentGroups() >= 2
    if dual then
      btnSpec1:Enable()
      btnSpec2:Enable()
      specSwitch:Enable()
      specSwitchLabel:SetTextColor(1, 1, 1)
    else
      btnSpec1:Disable()
      btnSpec2:Disable()
      specSwitch:Disable()
      specSwitchLabel:SetTextColor(0.5, 0.5, 0.5)
    end
  end
  specSwitch:SetScript("OnClick", function(self)
    Glamourer.SetSwitchOnSpec(self:GetChecked())
  end)

  mainFrame:SetScript("OnShow", function()
    fullRefresh()
    specSwitch:SetChecked(Glamourer.GetSwitchOnSpec())
    updateDualSpecControls()
  end)
end

StaticPopupDialogs["GLAMOURER_SAVE_OUTFIT"] = {
  text = L.POPUP_SAVE_TEXT,
  button1 = L.CONFIRM_ACCEPT,
  button2 = L.CONFIRM_CANCEL,
  hasEditBox = true,
  maxLetters = 40,
  timeout = 0,
  whileDead = true,
  hideOnEscape = true,
  OnShow = function(self)
    local eb = getDialogEditBox(self)
    if eb then
      eb:SetText("")
      eb:SetFocus()
    end
    local b1 = self.button1 or (self.GetName and _G[self:GetName() .. "Button1"])
    if b1 and b1.Enable then
      b1:Enable()
    end
  end,
  OnAccept = function(self)
    doSaveFromPopup(self)
  end,
  EditBoxOnEnterPressed = function(self)
    local p = self:GetParent()
    if not p then
      return
    end
    local b1 = p.button1 or (p.GetName and _G[p:GetName() .. "Button1"])
    if b1 and b1.IsEnabled and b1:IsEnabled() and b1.Click then
      b1:Click()
    else
      doSaveFromPopup(p)
    end
  end,
  EditBoxOnEscapePressed = function(self)
    local p = self:GetParent()
    if p and p.Hide then
      p:Hide()
    end
  end,
}

StaticPopupDialogs["GLAMOURER_RENAME_OUTFIT"] = {
  text = L.POPUP_RENAME_TEXT,
  button1 = L.CONFIRM_ACCEPT,
  button2 = L.CONFIRM_CANCEL,
  hasEditBox = true,
  maxLetters = 40,
  timeout = 0,
  whileDead = true,
  hideOnEscape = true,
  OnShow = function(self)
    local eb = getDialogEditBox(self)
    if eb then
      eb:SetText("")
      eb:SetFocus()
    end
  end,
  OnAccept = function(self)
    local id = Glamourer._renamePopupId
    local eb = getDialogEditBox(self)
    if id and eb then
      Glamourer.RenameOutfit(id, eb:GetText())
    end
    Glamourer._renamePopupId = nil
  end,
  EditBoxOnEnterPressed = function(self)
    local dlg = self:GetParent()
    local id = Glamourer._renamePopupId
    if id then
      Glamourer.RenameOutfit(id, self:GetText())
    end
    Glamourer._renamePopupId = nil
    if dlg then
      dlg:Hide()
    end
  end,
  EditBoxOnEscapePressed = function(self)
    self:GetParent():Hide()
  end,
}

StaticPopupDialogs["GLAMOURER_DELETE_OUTFIT"] = {
  text = L.POPUP_DELETE_TEXT,
  button1 = L.CONFIRM_ACCEPT,
  button2 = L.CONFIRM_CANCEL,
  OnAccept = function()
    local outfitId = Glamourer._deletePopupId
    if outfitId then
      Glamourer.DeleteOutfit(outfitId)
      selectedOutfitId = nil
    end
    Glamourer._deletePopupId = nil
  end,
  timeout = 0,
  whileDead = true,
  hideOnEscape = true,
}

buildUI()

function Glamourer.ToggleUI()
  if mainFrame:IsShown() then
    mainFrame:Hide()
  else
    mainFrame:Show()
  end
end

local function pxForScale(frame, pixels)
  local s = frame and frame.GetEffectiveScale and frame:GetEffectiveScale() or 1
  if s == 0 then
    s = 1
  end
  return pixels / s
end

local function ensureCharacterSaveButton()
  if _G["GlamourerCharacterButton"] then
    return
  end
  if not CharacterFrame or not CharacterFrameCloseButton then
    return
  end
  local b = CreateFrame("Button", "GlamourerCharacterButton", CharacterFrame, "UIPanelButtonTemplate")
  b:SetSize(56, 22)
  b:SetPoint(
    "TOPRIGHT",
    CharacterFrameCloseButton,
    "BOTTOMRIGHT",
    pxForScale(CharacterFrameCloseButton, -6),
    pxForScale(CharacterFrameCloseButton, 4)
  )
  b:SetText(L.BTN_GLAM)
  b:SetScript("OnClick", function()
    openGlamMenu(b)
  end)
  b:SetScript("OnMouseUp", function(self, btn)
    if btn == "RightButton" then
      openGlamMenu(self)
    end
  end)
  b:SetShown(PaperDollFrame and PaperDollFrame:IsShown() or false)
  if PaperDollFrame and not PaperDollFrame._GlamourerPaperDollHook then
    PaperDollFrame._GlamourerPaperDollHook = true
    PaperDollFrame:HookScript("OnShow", function()
      if _G["GlamourerCharacterButton"] then
        GlamourerCharacterButton:Show()
      end
    end)
    PaperDollFrame:HookScript("OnHide", function()
      if _G["GlamourerCharacterButton"] then
        GlamourerCharacterButton:Hide()
      end
    end)
  end
end

local loginFrame = CreateFrame("Frame")
loginFrame:RegisterEvent("PLAYER_LOGIN")
loginFrame:SetScript("OnEvent", function()
  if CharacterFrame and not CharacterFrame._GlamourerCharHook then
    CharacterFrame._GlamourerCharHook = true
    CharacterFrame:HookScript("OnShow", function()
      ensureCharacterSaveButton()
      if _G["GlamourerCharacterButton"] then
        GlamourerCharacterButton:SetShown(PaperDollFrame and PaperDollFrame:IsShown() or false)
      end
    end)
  end
  ensureCharacterSaveButton()
  ensureMinimapButton()
end)

-- After core loads, track minimap changes.
if type(Glamourer.OnMinimapChanged) ~= "function" then
  Glamourer.OnMinimapChanged = function()
    updateMinimapButtonPosition()
    updateMinimapButtonVisibility()
  end
end
