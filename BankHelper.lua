local addonName = ...

local BankHelper = CreateFrame("Frame")
_G[addonName] = BankHelper
local L = setmetatable(_G.BankHelperLocale or {}, { __index = function(_, key) return key end })

local DOUBLE_CLICK_WINDOW = 0.35
local ITEM_BUTTON_SIZE = 40
local ITEM_BUTTON_SPACING = 6
local ITEM_SECTION_HEADER_HEIGHT = 22
local ITEM_SECTION_SPACING = 14
local CONTENT_RIGHT_PADDING = 24
local UNKNOWN_EXPANSION_ID = 999
local OTHER_EXPANSION_ID = 998
local BANK_MODE_CHARACTER = "character"
local BANK_MODE_GUILD = "guild"
local GUILD_BANK_SLOTS_PER_TAB = MAX_GUILDBANK_SLOTS_PER_TAB or 98
local ENABLE_GUILD_PERMISSION_HINT = false

local function GetGuildBankInteractionType()
    if Enum and Enum.PlayerInteractionType and Enum.PlayerInteractionType.GuildBanker then
        return Enum.PlayerInteractionType.GuildBanker
    end

    return 10
end

local EXPANSIONS = {
    { id = 0, label = L.EXPANSION_CLASSIC, shortLabel = L.SHORT_CLASSIC },
    { id = 1, label = L.EXPANSION_TBC, shortLabel = L.SHORT_TBC },
    { id = 2, label = L.EXPANSION_WOTLK, shortLabel = L.SHORT_WOTLK },
    { id = 3, label = L.EXPANSION_CATA, shortLabel = L.SHORT_CATA },
    { id = 4, label = L.EXPANSION_MOP, shortLabel = L.SHORT_MOP },
    { id = 5, label = L.EXPANSION_WOD, shortLabel = L.SHORT_WOD },
    { id = 6, label = L.EXPANSION_LEGION, shortLabel = L.SHORT_LEGION },
    { id = 7, label = L.EXPANSION_BFA, shortLabel = L.SHORT_BFA },
    { id = 8, label = L.EXPANSION_SL, shortLabel = L.SHORT_SL },
    { id = 9, label = L.EXPANSION_DF, shortLabel = L.SHORT_DF },
    { id = 10, label = L.EXPANSION_TWW, shortLabel = L.SHORT_TWW },
    { id = 11, label = L.EXPANSION_MIDNIGHT, shortLabel = L.SHORT_MIDNIGHT },
    { id = OTHER_EXPANSION_ID, label = L.EXPANSION_OTHER, shortLabel = L.SHORT_OTHER },
    { id = UNKNOWN_EXPANSION_ID, label = L.EXPANSION_UNKNOWN, shortLabel = L.SHORT_UNKNOWN },
}

local ITEM_GROUPS = {
    { id = "equipment", label = L.GROUP_EQUIPMENT },
    { id = "quest", label = L.GROUP_QUEST },
    { id = "consumables", label = L.GROUP_CONSUMABLES },
    { id = "profession_materials", label = L.GROUP_PROFESSION_MATERIALS },
    { id = "recipes", label = L.GROUP_RECIPES },
    { id = "containers", label = L.GROUP_CONTAINERS },
    { id = "gems", label = L.GROUP_GEMS },
    { id = "enhancements", label = L.GROUP_ENHANCEMENTS },
    { id = "profession_items", label = L.GROUP_PROFESSION_ITEMS },
    { id = "collectibles_events", label = L.GROUP_COLLECTIBLES_EVENTS },
    { id = "miscellaneous", label = L.GROUP_MISCELLANEOUS },
    { id = "legacy_obsolete", label = L.GROUP_LEGACY_OBSOLETE },
}

local EXPANSION_BY_ID = {}
for _, expansion in ipairs(EXPANSIONS) do
    EXPANSION_BY_ID[expansion.id] = expansion
end

local ITEM_GROUP_BY_ID = {}
local ITEM_GROUP_ORDER = {}
for index, group in ipairs(ITEM_GROUPS) do
    ITEM_GROUP_BY_ID[group.id] = group
    ITEM_GROUP_ORDER[group.id] = index
end

local function GetCharacterBankType()
    if Enum and Enum.BankType and Enum.BankType.Character then
        return Enum.BankType.Character
    end

    return 0
end

local function GetBagIndex(fieldName, fallback)
    if Enum and Enum.BagIndex and Enum.BagIndex[fieldName] ~= nil then
        return Enum.BagIndex[fieldName]
    end

    return fallback
end

local function GetItemClassValue(fieldName, fallback)
    if Enum and Enum.ItemClass and Enum.ItemClass[fieldName] ~= nil then
        return Enum.ItemClass[fieldName]
    end

    return fallback
end

local function GetItemMiscSubclassValue(fieldName, fallback)
    if Enum and Enum.ItemMiscellaneousSubclass and Enum.ItemMiscellaneousSubclass[fieldName] ~= nil then
        return Enum.ItemMiscellaneousSubclass[fieldName]
    end

    return fallback
end

local ITEM_CLASS_CONSUMABLE = GetItemClassValue("Consumable", 0)
local ITEM_CLASS_CONTAINER = GetItemClassValue("Container", 1)
local ITEM_CLASS_WEAPON = GetItemClassValue("Weapon", 2)
local ITEM_CLASS_GEM = GetItemClassValue("Gem", 3)
local ITEM_CLASS_ARMOR = GetItemClassValue("Armor", 4)
local ITEM_CLASS_REAGENT = GetItemClassValue("Reagent", 5)
local ITEM_CLASS_PROJECTILE = GetItemClassValue("Projectile", 6)
local ITEM_CLASS_TRADEGOODS = GetItemClassValue("Tradegoods", 7)
local ITEM_CLASS_ITEM_ENHANCEMENT = GetItemClassValue("ItemEnhancement", 8)
local ITEM_CLASS_RECIPE = GetItemClassValue("Recipe", 9)
local ITEM_CLASS_CURRENCY_TOKEN_OBSOLETE = GetItemClassValue("CurrencyTokenObsolete", 10)
local ITEM_CLASS_QUIVER = GetItemClassValue("Quiver", 11)
local ITEM_CLASS_QUEST = GetItemClassValue("Questitem", 12)
local ITEM_CLASS_KEY = GetItemClassValue("Key", 13)
local ITEM_CLASS_PERMANENT_OBSOLETE = GetItemClassValue("PermanentObsolete", 14)
local ITEM_CLASS_MISCELLANEOUS = GetItemClassValue("Miscellaneous", 15)
local ITEM_CLASS_GLYPH = GetItemClassValue("Glyph", 16)
local ITEM_CLASS_BATTLEPET = GetItemClassValue("Battlepet", 17)
local ITEM_CLASS_WOW_TOKEN = GetItemClassValue("WoWToken", 18)
local ITEM_CLASS_PROFESSION = GetItemClassValue("Profession", 19)

local ITEM_MISC_COMPANION_PET = GetItemMiscSubclassValue("CompanionPet", 2)
local ITEM_MISC_HOLIDAY = GetItemMiscSubclassValue("Holiday", 3)
local ITEM_MISC_MOUNT = GetItemMiscSubclassValue("Mount", 5)
local ITEM_MISC_MOUNT_EQUIPMENT = GetItemMiscSubclassValue("MountEquipment", 6)

local function GetCharacterBankBagIDs()
    local bagIDs = {}

    if C_Bank and C_Bank.FetchNumPurchasedBankTabs then
        local purchasedTabs = C_Bank.FetchNumPurchasedBankTabs(GetCharacterBankType())
        if purchasedTabs and purchasedTabs > 0 then
            local firstTab = GetBagIndex("CharacterBankTab_1", 6)
            for offset = 0, purchasedTabs - 1 do
                table.insert(bagIDs, firstTab + offset)
            end
            return bagIDs
        end
    end

    local bankBag = GetBagIndex("Bank", -1)
    if C_Container.GetContainerNumSlots(bankBag) > 0 then
        table.insert(bagIDs, bankBag)
    end

    for bagID = 5, 11 do
        if C_Container.GetContainerNumSlots(bagID) > 0 then
            table.insert(bagIDs, bagID)
        end
    end

    local reagentBank = GetBagIndex("Reagentbank", -3)
    if reagentBank and C_Container.GetContainerNumSlots(reagentBank) > 0 then
        table.insert(bagIDs, reagentBank)
    end

    return bagIDs
end

local function NormalizeExpansionID(expansionID)
    if expansionID == nil then
        return UNKNOWN_EXPANSION_ID
    end

    if EXPANSION_BY_ID[expansionID] then
        return expansionID
    end

    return OTHER_EXPANSION_ID
end

local function GetExpansionMeta(expansionID)
    return EXPANSION_BY_ID[NormalizeExpansionID(expansionID)] or EXPANSION_BY_ID[UNKNOWN_EXPANSION_ID]
end

local function GetItemInfoWithExpansion(itemInfo)
    if C_Item and C_Item.GetItemInfo then
        return C_Item.GetItemInfo(itemInfo)
    end

    return GetItemInfo(itemInfo)
end

local function GetItemInfoInstantSafe(itemInfo)
    if C_Item and C_Item.GetItemInfoInstant then
        return C_Item.GetItemInfoInstant(itemInfo)
    end

    return GetItemInfoInstant(itemInfo)
end

local function EnsureTableKeys(target)
    for _, expansion in ipairs(EXPANSIONS) do
        if target[expansion.id] == nil then
            target[expansion.id] = {}
        end
    end
end

local function CreateItemsByExpansion()
    local target = {}
    EnsureTableKeys(target)
    return target
end

local function ExtractItemIDFromLink(itemLink)
    if type(itemLink) ~= "string" then
        return nil
    end

    local itemID = itemLink:match("item:(%d+)")
    if itemID then
        return tonumber(itemID)
    end

    return nil
end
function BankHelper:Print(message)
    DEFAULT_CHAT_FRAME:AddMessage("|cff66c2ffBankHelper|r: " .. message)
end

function BankHelper:IsDebugTraceEnabled()
    return self.db and self.db.debugTrace == true
end

function BankHelper:SetDebugTraceEnabled(enabled)
    if self.db then
        self.db.debugTrace = enabled and true or false
    end
end

function BankHelper:CreateDebugFrame()
    if self.debugFrame then
        return
    end

    local frame = CreateFrame("Frame", "BankHelperTraceFrame", UIParent, "BasicFrameTemplateWithInset")
    frame:SetSize(760, 300)
    frame:SetPoint("CENTER", UIParent, "CENTER", 250, -250)
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    frame:Hide()
    table.insert(UISpecialFrames, frame:GetName())

    frame.TitleText:SetText("BankHelper Trace")

    local clearButton = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    clearButton:SetSize(60, 20)
    clearButton:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -28, -30)
    clearButton:SetText("Clear")

    local scrollFrame = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
    scrollFrame:SetPoint("TOPLEFT", frame, "TOPLEFT", 12, -34)
    scrollFrame:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -30, 12)

    local editBox = CreateFrame("EditBox", nil, scrollFrame)
    editBox:SetMultiLine(true)
    editBox:SetAutoFocus(false)
    editBox:SetFontObject(ChatFontNormal)
    editBox:SetWidth(680)
    editBox:SetScript("OnEscapePressed", editBox.ClearFocus)
    editBox:SetScript("OnTextChanged", function(editBoxWidget, userInput)
        scrollFrame:UpdateScrollChildRect()
        if not userInput then
            local scrollRange = math.max(0, editBoxWidget:GetHeight() - scrollFrame:GetHeight())
            scrollFrame:SetVerticalScroll(scrollRange)
        end
    end)
    scrollFrame:SetScrollChild(editBox)

    clearButton:SetScript("OnClick", function()
        self.debugLines = {}
        editBox:SetText("")
    end)

    self.debugFrame = frame
    self.debugFrameScrollFrame = scrollFrame
    self.debugEditBox = editBox
    self.debugLines = self.debugLines or {}
end

function BankHelper:ShowDebugFrame()
    self:CreateDebugFrame()
    self.debugFrame:Show()
end

function BankHelper:AppendDebugLine(line)
    self.debugLines = self.debugLines or {}
    table.insert(self.debugLines, line)
    if #self.debugLines > 500 then
        table.remove(self.debugLines, 1)
    end

    self:CreateDebugFrame()
    self.debugEditBox:SetText(table.concat(self.debugLines, "\n"))
    self.debugEditBox:SetCursorPosition(self.debugEditBox:GetNumLetters())
    self.debugFrameScrollFrame:UpdateScrollChildRect()
    local scrollRange = math.max(0, self.debugEditBox:GetHeight() - self.debugFrameScrollFrame:GetHeight())
    self.debugFrameScrollFrame:SetVerticalScroll(scrollRange)
end

function BankHelper:PrintDebug(message)
    if not self:IsDebugTraceEnabled() then
        return
    end

    local timestamp = GetTime and GetTime() or 0
    local line = string.format("[%.3f] %s", timestamp, tostring(message))
    self:ShowDebugFrame()
    self:AppendDebugLine(line)
end

function BankHelper:TraceDebug(message, ...)
    if not self:IsDebugTraceEnabled() then
        return
    end

    if select("#", ...) > 0 then
        self:PrintDebug(string.format(message, ...))
        return
    end

    self:PrintDebug(message)
end

function BankHelper:InitializeDatabase()
    BankHelperDB = BankHelperDB or {}
    BankHelperDB.otherItems = BankHelperDB.otherItems or {}
    if BankHelperDB.autoSwitchToOtherTab == nil then
        BankHelperDB.autoSwitchToOtherTab = true
    end
    if BankHelperDB.debugTrace == nil then
        BankHelperDB.debugTrace = false
    end
    self.db = BankHelperDB
end

function BankHelper:IsAutoSwitchToOtherTabEnabled()
    return self.db and self.db.autoSwitchToOtherTab == true
end

function BankHelper:SetAutoSwitchToOtherTabEnabled(enabled)
    self.db.autoSwitchToOtherTab = enabled and true or false
end

function BankHelper:FormatEnabledState(enabled)
    if enabled then
        return L.STATE_ON
    end

    return L.STATE_OFF
end

function BankHelper:IsUserOtherItem(itemID)
    return itemID and self.db and self.db.otherItems and self.db.otherItems[itemID] == true
end

function BankHelper:SetUserOtherItem(itemID, enabled)
    if not itemID then
        return
    end

    self.db.otherItems[itemID] = enabled and true or nil
end

function BankHelper:GetResolvedItemName(itemID, itemLink)
    local name = select(1, GetItemInfoWithExpansion(itemLink or itemID))
    if name then
        return name
    end

    return string.format("item:%d", itemID)
end

function BankHelper:GetHoveredItem()
    if self.hoveredItemData and self.hoveredItemData.itemID then
        return self.hoveredItemData.itemID, self.hoveredItemData.itemLink
    end

    if GameTooltip and GameTooltip.GetItem then
        local _, itemLink = GameTooltip:GetItem()
        local itemID = ExtractItemIDFromLink(itemLink)
        if itemID then
            return itemID, itemLink
        end
    end

    return nil, nil
end

function BankHelper:ResolveItemFromInput(input)
    local trimmed = strtrim(input or "")
    if trimmed ~= "" then
        local directItemID = tonumber(trimmed)
        if directItemID then
            return directItemID, nil
        end

        local linkedItemID = ExtractItemIDFromLink(trimmed)
        if linkedItemID then
            return linkedItemID, trimmed
        end
    end

    return self:GetHoveredItem()
end

function BankHelper:RefreshAfterOverrideChange()
    if self:IsAnyBankOpen() then
        self:ScanBank()
        return
    end

    self:RefreshTabs()
    self:RefreshVisibleItems()
end

function BankHelper:InitializeModeState()
    if self.modeData then
        return
    end

    self.modeData = {}
    self.modeData[BANK_MODE_CHARACTER] = {
        itemsByExpansion = CreateItemsByExpansion(),
        isAvailable = false,
    }
    self.modeData[BANK_MODE_GUILD] = {
        itemsByExpansion = CreateItemsByExpansion(),
        isAvailable = false,
        accessibleTabs = 0,
        totalTabs = 0,
    }
    self.activeBankMode = self.activeBankMode or BANK_MODE_CHARACTER
    self.itemsByExpansion = self.modeData[self.activeBankMode].itemsByExpansion
end

function BankHelper:GetModeData(mode)
    if not self.modeData then
        self:InitializeModeState()
    end
    return self.modeData[mode or BANK_MODE_CHARACTER]
end

function BankHelper:SyncActiveItemsByExpansion()
    if not self.modeData then
        self:InitializeModeState()
    end

    local modeData = self.modeData[self.activeBankMode] or self.modeData[BANK_MODE_CHARACTER]
    self.itemsByExpansion = modeData.itemsByExpansion
end

function BankHelper:IsAnyBankOpen()
    return self.characterBankOpen == true or self.guildBankOpen == true
end

function BankHelper:IsModeOpen(mode)
    if mode == BANK_MODE_GUILD then
        return self.guildBankOpen == true
    end

    return self.characterBankOpen == true
end

function BankHelper:GetModeLabel(mode)
    if mode == BANK_MODE_GUILD then
        return L.MODE_GUILD
    end

    return L.MODE_CHARACTER
end

function BankHelper:SetActiveBankMode(mode)
    if not self.modeData or not self.modeData[mode] then
        return
    end

    self.activeBankMode = mode
    self:SyncActiveItemsByExpansion()
    self:RefreshWindowState()
    self:RefreshVisibleItems()
end

function BankHelper:AddItemToOther(input)
    local itemID, itemLink = self:ResolveItemFromInput(input)
    if not itemID then
        self:Print(L.MSG_HOVER_ADDOTHER)
        return
    end

    self:SetUserOtherItem(itemID, true)
    self:Print(string.format(L.MSG_GROUPED_UNDER_OTHER, self:GetResolvedItemName(itemID, itemLink)))
    self:RefreshAfterOverrideChange()
end

function BankHelper:RemoveItemFromOther(input)
    local itemID, itemLink = self:ResolveItemFromInput(input)
    if not itemID then
        self:Print(L.MSG_HOVER_REMOVEOTHER)
        return
    end

    if not self:IsUserOtherItem(itemID) then
        self:Print(string.format(L.MSG_NOT_IN_OTHER, self:GetResolvedItemName(itemID, itemLink)))
        return
    end

    self:SetUserOtherItem(itemID, false)
    self:Print(string.format(L.MSG_REMOVED_FROM_OTHER_LIST, self:GetResolvedItemName(itemID, itemLink)))
    self:RefreshAfterOverrideChange()
end

function BankHelper:ToggleOtherOverrideForItem(itemData)
    if not itemData or not itemData.itemID then
        return
    end

    if self:IsUserOtherItem(itemData.itemID) and self.selectedExpansionID == OTHER_EXPANSION_ID then
        self:SetUserOtherItem(itemData.itemID, false)
        self.selectedExpansionID = itemData.sourceExpansionID or EXPANSIONS[1].id
        self:Print(string.format(L.MSG_REMOVED_FROM_OTHER, itemData.itemName))
        self:RefreshAfterOverrideChange()
        return
    end

    self:SetUserOtherItem(itemData.itemID, true)
    if self:IsAutoSwitchToOtherTabEnabled() then
        self.selectedExpansionID = OTHER_EXPANSION_ID
    end
    self:Print(string.format(L.MSG_ADDED_TO_OTHER, itemData.itemName))
    self:RefreshAfterOverrideChange()
end

function BankHelper:ListOtherItems()
    local itemIDs = {}
    for itemID in pairs(self.db.otherItems) do
        table.insert(itemIDs, itemID)
    end

    table.sort(itemIDs)

    if #itemIDs == 0 then
        self:Print(L.MSG_OTHER_LIST_EMPTY)
        return
    end

    self:Print(L.MSG_OTHER_LIST_HEADER)
    for _, itemID in ipairs(itemIDs) do
        self:Print(string.format(L.MSG_OTHER_LIST_ENTRY, self:GetResolvedItemName(itemID), itemID))
    end
end

function BankHelper:PrintHelp()
    self:Print(L.CMD_TOGGLE)
    self:Print(L.CMD_ADDOTHER)
    self:Print(L.CMD_REMOVEOTHER)
    self:Print(L.CMD_LISTOTHER)
    self:Print(L.CMD_AUTOSWITCH)
    self:Print(L.CMD_SETTINGS)
    self:Print(L.CMD_ADDOTHER_ID)
    self:Print("/bankhelper debugtrace on|off - toggle debug event trace.")
    self:Print("/bankhelper debugshow - open the debug trace window.")
    self:Print("/bankhelper debugclear - clear the debug trace window.")
end
function BankHelper:HandleSlashCommand(message)
    local command, rest = strsplit(" ", strtrim(message or ""), 2)
    command = (command or ""):lower()
    rest = rest or ""

    if command == "" then
        self:CreateMainFrame()
        if self.frame:IsShown() then
            self:HideWindow()
        else
            self:ShowWindow()
            if self:IsAnyBankOpen() then
                self:ScanBank()
            else
                self:RefreshWindowState()
                self:RefreshVisibleItems()
            end
        end
        return
    end

    if command == "addother" then
        self:AddItemToOther(rest)
        return
    end

    if command == "removeother" or command == "delother" then
        self:RemoveItemFromOther(rest)
        return
    end

    if command == "listother" then
        self:ListOtherItems()
        return
    end

    if command == "autoswitchother" then
        local value = strtrim(rest):lower()
        if value == "on" then
            self:SetAutoSwitchToOtherTabEnabled(true)
            self:Print(L.MSG_AUTOSWITCH_ON)
            return
        end

        if value == "off" then
            self:SetAutoSwitchToOtherTabEnabled(false)
            self:Print(L.MSG_AUTOSWITCH_OFF)
            return
        end

        self:Print(string.format(L.MSG_AUTOSWITCH_STATUS, self:FormatEnabledState(self:IsAutoSwitchToOtherTabEnabled())))
        return
    end

    if command == "settings" then
        self:OpenSettingsPanel()
        return
    end

    if command == "debugtrace" then
        local value = strtrim(rest):lower()
        if value == "on" then
            self:SetDebugTraceEnabled(true)
            self:ShowDebugFrame()
            self:Print("Debug trace is now ON.")
            return
        end

        if value == "off" then
            self:SetDebugTraceEnabled(false)
            self:Print("Debug trace is now OFF.")
            return
        end

        self:Print("Debug trace is " .. self:FormatEnabledState(self:IsDebugTraceEnabled()) .. ". Use /bankhelper debugtrace on|off.")
        return
    end

    if command == "debugshow" then
        self:ShowDebugFrame()
        return
    end

    if command == "debugclear" then
        self.debugLines = {}
        if self.debugEditBox then
            self.debugEditBox:SetText("")
        end
        self:ShowDebugFrame()
        return
    end

    if command == "help" then
        self:PrintHelp()
        return
    end

    self:Print(L.MSG_UNKNOWN_COMMAND)
end

function BankHelper:ScheduleScan(delay)
    if self.scanScheduled then
        self:TraceDebug("ScheduleScan skipped: scan already scheduled")
        return
    end

    local resolvedDelay = delay or 0.1
    self:TraceDebug("ScheduleScan queued: delay=%.2f activeMode=%s characterOpen=%s guildOpen=%s", resolvedDelay, tostring(self.activeBankMode), tostring(self.characterBankOpen), tostring(self.guildBankOpen))
    self.scanScheduled = true
    C_Timer.After(resolvedDelay, function()
        self.scanScheduled = false
        self:TraceDebug("ScheduleScan fired: activeMode=%s anyBankOpen=%s", tostring(self.activeBankMode), tostring(self:IsAnyBankOpen()))
        if self:IsAnyBankOpen() then
            self:ScanBank()
        end
    end)
end

function BankHelper:GetCharacterLocationLabel(bagID, slot)
    local firstCharacterTab = GetBagIndex("CharacterBankTab_1", 6)
    local lastCharacterTab = GetBagIndex("CharacterBankTab_6", 11)

    if bagID >= firstCharacterTab and bagID <= lastCharacterTab then
        return string.format(L.LOC_BANK_TAB_SLOT, (bagID - firstCharacterTab) + 1, slot)
    end

    if bagID == GetBagIndex("Bank", -1) then
        return string.format(L.LOC_BANK_SLOT, slot)
    end

    if bagID == GetBagIndex("Reagentbank", -3) then
        return string.format(L.LOC_REAGENT_BANK_SLOT, slot)
    end

    return string.format(L.LOC_BAG_SLOT, bagID, slot)
end

function BankHelper:GetGuildLocationLabel(tabIndex, slot, tabName)
    local baseLabel = string.format(L.LOC_GUILD_BANK_SLOT, tabIndex, slot)
    if tabName and tabName ~= "" then
        return string.format("%s: %s", baseLabel, tabName)
    end

    return baseLabel
end

function BankHelper:RequestItemLoad(itemLink)
    if not itemLink then
        return
    end

    local item = Item:CreateFromItemLink(itemLink)
    if not item then
        return
    end

    item:ContinueOnItemLoad(function()
        self:ScheduleScan(0.05)
    end)
end

function BankHelper:GetItemGroupMeta(groupID)
    return ITEM_GROUP_BY_ID[groupID] or ITEM_GROUP_BY_ID.miscellaneous
end

function BankHelper:DetermineItemGroup(classID, subClassID, itemEquipLoc)
    if classID == ITEM_CLASS_WEAPON or classID == ITEM_CLASS_ARMOR then
        return self:GetItemGroupMeta("equipment")
    end

    if classID == ITEM_CLASS_QUEST then
        return self:GetItemGroupMeta("quest")
    end

    if classID == ITEM_CLASS_CONSUMABLE then
        return self:GetItemGroupMeta("consumables")
    end

    if classID == ITEM_CLASS_REAGENT or classID == ITEM_CLASS_TRADEGOODS then
        return self:GetItemGroupMeta("profession_materials")
    end

    if classID == ITEM_CLASS_RECIPE then
        return self:GetItemGroupMeta("recipes")
    end

    if classID == ITEM_CLASS_CONTAINER then
        return self:GetItemGroupMeta("containers")
    end

    if classID == ITEM_CLASS_GEM then
        return self:GetItemGroupMeta("gems")
    end

    if classID == ITEM_CLASS_ITEM_ENHANCEMENT then
        return self:GetItemGroupMeta("enhancements")
    end

    if classID == ITEM_CLASS_PROFESSION then
        return self:GetItemGroupMeta("profession_items")
    end

    if classID == ITEM_CLASS_BATTLEPET then
        return self:GetItemGroupMeta("collectibles_events")
    end

    if classID == ITEM_CLASS_MISCELLANEOUS and (
        subClassID == ITEM_MISC_COMPANION_PET or
        subClassID == ITEM_MISC_HOLIDAY or
        subClassID == ITEM_MISC_MOUNT or
        subClassID == ITEM_MISC_MOUNT_EQUIPMENT
    ) then
        return self:GetItemGroupMeta("collectibles_events")
    end

    if classID == ITEM_CLASS_PROJECTILE or
        classID == ITEM_CLASS_CURRENCY_TOKEN_OBSOLETE or
        classID == ITEM_CLASS_QUIVER or
        classID == ITEM_CLASS_PERMANENT_OBSOLETE or
        classID == ITEM_CLASS_GLYPH then
        return self:GetItemGroupMeta("legacy_obsolete")
    end

    if classID == ITEM_CLASS_MISCELLANEOUS or classID == ITEM_CLASS_KEY or classID == ITEM_CLASS_WOW_TOKEN then
        return self:GetItemGroupMeta("miscellaneous")
    end

    return self:GetItemGroupMeta("miscellaneous")
end

function BankHelper:CompareItemRecords(left, right)
    if left.itemGroupOrder ~= right.itemGroupOrder then
        return left.itemGroupOrder < right.itemGroupOrder
    end

    if left.itemSubType ~= right.itemSubType then
        return left.itemSubType < right.itemSubType
    end

    if left.itemName ~= right.itemName then
        return left.itemName < right.itemName
    end

    if left.itemID and right.itemID and left.itemID ~= right.itemID then
        return left.itemID < right.itemID
    end

    local leftContainer = left.bagID or (1000 + (left.guildTab or 0))
    local rightContainer = right.bagID or (1000 + (right.guildTab or 0))
    if leftContainer ~= rightContainer then
        return leftContainer < rightContainer
    end

    return (left.slot or 0) < (right.slot or 0)
end

function BankHelper:BuildItemRecord(sourceData)
    local itemLink = sourceData.itemLink
    local itemID = sourceData.itemID or ExtractItemIDFromLink(itemLink)
    local infoKey = itemLink or itemID
    if not infoKey then
        return nil
    end

    local name, resolvedLink, _, _, _, _, _, _, _, iconFileID, _, _, _, _, expansionID = GetItemInfoWithExpansion(infoKey)
    local _, itemType, itemSubType, itemEquipLoc, instantIconFileID, classID, subClassID = GetItemInfoInstantSafe(infoKey)

    if not name and itemLink then
        self:RequestItemLoad(itemLink)
    end

    local sourceExpansionID = NormalizeExpansionID(expansionID)
    local normalizedExpansionID = sourceExpansionID
    if self:IsUserOtherItem(itemID) then
        normalizedExpansionID = OTHER_EXPANSION_ID
    end

    local sourceExpansionMeta = GetExpansionMeta(sourceExpansionID)
    local expansionMeta = GetExpansionMeta(normalizedExpansionID)
    local itemGroup = self:DetermineItemGroup(classID, subClassID, itemEquipLoc)

    return {
        sourceType = sourceData.sourceType or BANK_MODE_CHARACTER,
        bagID = sourceData.bagID,
        guildTab = sourceData.guildTab,
        guildTabName = sourceData.guildTabName,
        slot = sourceData.slot,
        count = sourceData.count or 1,
        icon = sourceData.icon or iconFileID or instantIconFileID,
        itemID = itemID,
        itemLink = resolvedLink or itemLink,
        itemName = name or ("Item " .. (itemID or sourceData.slot or 0)),
        itemType = itemType or "",
        itemSubType = itemSubType or "",
        itemEquipLoc = itemEquipLoc or "",
        classID = classID,
        subClassID = subClassID,
        quality = sourceData.quality,
        sourceExpansionID = sourceExpansionID,
        sourceExpansionLabel = sourceExpansionMeta.label,
        expansionID = normalizedExpansionID,
        expansionLabel = expansionMeta.label,
        itemGroupID = itemGroup.id,
        itemGroupLabel = itemGroup.label,
        itemGroupOrder = ITEM_GROUP_ORDER[itemGroup.id] or ITEM_GROUP_ORDER.miscellaneous,
        locationLabel = sourceData.locationLabel or "",
        isLocked = sourceData.isLocked,
        canWithdraw = sourceData.canWithdraw ~= false,
        isReadOnly = sourceData.isReadOnly == true,
    }
end

function BankHelper:BuildCharacterBankItemRecord(bagID, slot, containerInfo)
    return self:BuildItemRecord({
        sourceType = BANK_MODE_CHARACTER,
        bagID = bagID,
        slot = slot,
        count = containerInfo.stackCount or 1,
        icon = containerInfo.iconFileID,
        itemID = containerInfo.itemID,
        itemLink = containerInfo.hyperlink,
        quality = containerInfo.quality,
        locationLabel = self:GetCharacterLocationLabel(bagID, slot),
        isLocked = containerInfo.isLocked,
    })
end

function BankHelper:GetGuildTabMeta(tabIndex)
    local name, _, isViewable, _, _, remainingWithdrawals = GetGuildBankTabInfo(tabIndex)
    local canView, _, _, stacksPerDay = GetGuildBankTabPermissions(tabIndex)

    if canView == nil then
        canView = isViewable
    end

    return {
        name = name or string.format(L.GUILD_TAB_FALLBACK, tabIndex),
        canView = canView ~= false,
        remainingWithdrawals = remainingWithdrawals,
        stacksPerDay = stacksPerDay,
    }
end

function BankHelper:CanWithdrawFromGuildTab(tabMeta)
    if not tabMeta or not tabMeta.canView then
        return false
    end

    if tabMeta.remainingWithdrawals ~= nil then
        return tabMeta.remainingWithdrawals ~= 0
    end

    if tabMeta.stacksPerDay ~= nil then
        return tabMeta.stacksPerDay ~= 0
    end

    return true
end

function BankHelper:RequestGuildBankTabs()
    local modeData = self:GetModeData(BANK_MODE_GUILD)
    modeData.totalTabs = GetNumGuildBankTabs() or 0
    modeData.accessibleTabs = 0
    self.guildQueryInProgress = false
    local currentTab = GetCurrentGuildBankTab and GetCurrentGuildBankTab() or "nil"
    self:TraceDebug("RequestGuildBankTabs start: totalTabs=%d currentTab=%s", modeData.totalTabs or 0, tostring(currentTab))

    for tabIndex = 1, modeData.totalTabs do
        local tabMeta = self:GetGuildTabMeta(tabIndex)
        self:TraceDebug("Guild tab meta: tab=%d canView=%s remainingWithdrawals=%s stacksPerDay=%s", tabIndex, tostring(tabMeta.canView), tostring(tabMeta.remainingWithdrawals), tostring(tabMeta.stacksPerDay))
        if tabMeta.canView then
            modeData.accessibleTabs = modeData.accessibleTabs + 1
            if QueryGuildBankTab then
                self:TraceDebug("QueryGuildBankTab(%d)", tabIndex)
                QueryGuildBankTab(tabIndex)
                self.guildQueryInProgress = true
            end
        end
    end

    if self.guildQueryInProgress then
        local token = (self.guildQueryToken or 0) + 1
        self.guildQueryToken = token
        self:TraceDebug("Guild query wait timer started: token=%d", token)
        C_Timer.After(0.6, function()
            if self.guildQueryToken == token then
                self.guildQueryInProgress = false
                local timerCurrentTab = GetCurrentGuildBankTab and GetCurrentGuildBankTab() or "nil"
                self:TraceDebug("Guild query wait timer completed: token=%d activeMode=%s guildOpen=%s currentTab=%s", token, tostring(self.activeBankMode), tostring(self.guildBankOpen), tostring(timerCurrentTab))
                self:RefreshStatusText()
                if self.guildBankOpen and self.activeBankMode == BANK_MODE_GUILD then
                    self:ScheduleScan(0.05)
                end
            end
        end)
    end

    self:RefreshStatusText()
end

function BankHelper:ScanCharacterBank()
    local itemsByExpansion = CreateItemsByExpansion()

    local bagIDs = GetCharacterBankBagIDs()
    for _, bagID in ipairs(bagIDs) do
        local slotCount = C_Container.GetContainerNumSlots(bagID)
        for slot = 1, slotCount do
            local containerInfo = C_Container.GetContainerItemInfo(bagID, slot)
            if containerInfo and (containerInfo.hyperlink or containerInfo.itemID) then
                local itemRecord = self:BuildCharacterBankItemRecord(bagID, slot, containerInfo)
                if itemRecord then
                    table.insert(itemsByExpansion[itemRecord.expansionID], itemRecord)
                end
            end
        end
    end

    for _, expansion in ipairs(EXPANSIONS) do
        table.sort(itemsByExpansion[expansion.id], function(left, right)
            return self:CompareItemRecords(left, right)
        end)
    end

    local modeData = self:GetModeData(BANK_MODE_CHARACTER)
    modeData.itemsByExpansion = itemsByExpansion
    self:SyncActiveItemsByExpansion()
    self:RefreshWindowState()
    self:RefreshVisibleItems()
end

function BankHelper:ScanGuildBank()
    local itemsByExpansion = CreateItemsByExpansion()
    local modeData = self:GetModeData(BANK_MODE_GUILD)

    modeData.totalTabs = GetNumGuildBankTabs() or 0
    modeData.accessibleTabs = 0
    local currentTab = GetCurrentGuildBankTab and GetCurrentGuildBankTab() or "nil"
    self:TraceDebug("ScanGuildBank start: totalTabs=%d queryInProgress=%s activeMode=%s currentTab=%s", modeData.totalTabs or 0, tostring(self.guildQueryInProgress), tostring(self.activeBankMode), tostring(currentTab))

    for tabIndex = 1, modeData.totalTabs do
        local tabMeta = self:GetGuildTabMeta(tabIndex)
        if tabMeta.canView then
            modeData.accessibleTabs = modeData.accessibleTabs + 1
            local canWithdraw = true
            local isReadOnly = false
            -- Disabled for now: Blizzard currently mirrors guild-bank withdraw data
            -- from the currently selected tab across all tabs, so the hint is unreliable.
            if ENABLE_GUILD_PERMISSION_HINT then
                canWithdraw = self:CanWithdrawFromGuildTab(tabMeta)
                isReadOnly = not canWithdraw
            end
            self:TraceDebug("ScanGuildBank tab=%d currentTab=%s remainingWithdrawals=%s stacksPerDay=%s canWithdraw=%s", tabIndex, tostring(currentTab), tostring(tabMeta.remainingWithdrawals), tostring(tabMeta.stacksPerDay), tostring(canWithdraw))
            for slot = 1, GUILD_BANK_SLOTS_PER_TAB do
                local icon, count, locked, _, quality = GetGuildBankItemInfo(tabIndex, slot)
                local itemLink = GetGuildBankItemLink(tabIndex, slot)
                local itemID = ExtractItemIDFromLink(itemLink)
                if itemLink or itemID then
                    local itemRecord = self:BuildItemRecord({
                        sourceType = BANK_MODE_GUILD,
                        guildTab = tabIndex,
                        guildTabName = tabMeta.name,
                        slot = slot,
                        count = count or 1,
                        icon = icon,
                        itemID = itemID,
                        itemLink = itemLink,
                        quality = quality,
                        locationLabel = self:GetGuildLocationLabel(tabIndex, slot, tabMeta.name),
                        isLocked = locked and true or false,
                        canWithdraw = canWithdraw,
                        isReadOnly = isReadOnly,
                    })
                    if itemRecord then
                        table.insert(itemsByExpansion[itemRecord.expansionID], itemRecord)
                    end
                end
            end
        end
    end

    for _, expansion in ipairs(EXPANSIONS) do
        table.sort(itemsByExpansion[expansion.id], function(left, right)
            return self:CompareItemRecords(left, right)
        end)
    end

    local totalItems = 0
    for _, expansion in ipairs(EXPANSIONS) do
        totalItems = totalItems + #(itemsByExpansion[expansion.id] or {})
    end

    self:TraceDebug("ScanGuildBank finish: accessibleTabs=%d totalItems=%d", modeData.accessibleTabs or 0, totalItems)
    modeData.itemsByExpansion = itemsByExpansion
    self:SyncActiveItemsByExpansion()
    self:RefreshWindowState()
    self:RefreshVisibleItems()
end

function BankHelper:ScanBank()
    if self.activeBankMode == BANK_MODE_GUILD then
        self:ScanGuildBank()
        return
    end

    self:ScanCharacterBank()
end

function BankHelper:GetCurrentExpansionItems()
    local expansionID = self.selectedExpansionID or EXPANSIONS[1].id
    return (self.itemsByExpansion and self.itemsByExpansion[expansionID]) or {}
end

function BankHelper:GetCurrentExpansionGroups()
    local groupedItems = {}
    for _, group in ipairs(ITEM_GROUPS) do
        groupedItems[group.id] = {
            meta = group,
            items = {},
        }
    end

    for _, itemData in ipairs(self:GetCurrentExpansionItems()) do
        local groupID = itemData.itemGroupID or "miscellaneous"
        if not groupedItems[groupID] then
            groupedItems[groupID] = {
                meta = self:GetItemGroupMeta(groupID),
                items = {},
            }
        end
        table.insert(groupedItems[groupID].items, itemData)
    end

    local orderedGroups = {}
    for _, group in ipairs(ITEM_GROUPS) do
        if #groupedItems[group.id].items > 0 then
            table.insert(orderedGroups, groupedItems[group.id])
        end
    end

    return orderedGroups
end

function BankHelper:EnsureItemButton(index)
    self.itemButtons = self.itemButtons or {}
    if self.itemButtons[index] then
        return self.itemButtons[index]
    end

    local button = CreateFrame("Button", nil, self.content, "BackdropTemplate")
    button:SetSize(ITEM_BUTTON_SIZE, ITEM_BUTTON_SIZE)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8x8",
        edgeFile = "Interface\\Buttons\\WHITE8x8",
        edgeSize = 1,
    })
    button:SetBackdropColor(0.06, 0.06, 0.08, 0.95)
    button:SetBackdropBorderColor(0.22, 0.22, 0.26, 1)

    button.icon = button:CreateTexture(nil, "ARTWORK")
    button.icon:SetPoint("TOPLEFT", 2, -2)
    button.icon:SetPoint("BOTTOMRIGHT", -2, 2)
    button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    button.count = button:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
    button.count:SetPoint("BOTTOMRIGHT", -3, 3)
    button.count:SetJustifyH("RIGHT")

    button.overlay = button:CreateTexture(nil, "OVERLAY")
    button.overlay:SetAllPoints()
    button.overlay:SetColorTexture(1, 1, 1, 0)

    button:SetScript("OnEnter", function(itemButton)
        local itemData = itemButton.itemData
        if not itemData or not itemData.itemLink then
            return
        end

        self.hoveredItemData = itemData
        GameTooltip:SetOwner(itemButton, "ANCHOR_RIGHT")
        GameTooltip:SetHyperlink(itemData.itemLink)
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(itemData.expansionLabel, 0.4, 0.8, 1)
        GameTooltip:AddLine(itemData.itemGroupLabel, 1, 0.82, 0.2)
        GameTooltip:AddLine(itemData.locationLabel, 0.85, 0.85, 0.85)
        if self:IsUserOtherItem(itemData.itemID) then
            GameTooltip:AddLine(L.TOOLTIP_USER_OVERRIDE, 1, 0.82, 0.2)
            GameTooltip:AddLine(string.format(L.TOOLTIP_RESTORE_OTHER, itemData.sourceExpansionLabel), 1, 0.5, 0.2)
        else
            GameTooltip:AddLine(L.TOOLTIP_MOVE_TO_OTHER, 1, 0.82, 0.2)
        end
        if itemData.sourceType == BANK_MODE_GUILD and itemData.isReadOnly then
            GameTooltip:AddLine(L.TOOLTIP_GUILD_READONLY, 1, 0.32, 0.32)
        else
            GameTooltip:AddLine(L.TOOLTIP_DOUBLECLICK, 0.35, 1, 0.35)
        end
        GameTooltip:AddLine(L.TOOLTIP_DEBUG_HINT, 0.6, 0.85, 1)
        GameTooltip:Show()
        self.hoveredItemButton = itemButton
        self:UpdateDebugTooltip(itemButton)
    end)

    button:SetScript("OnLeave", function(itemButton)
        if self.hoveredItemData == itemButton.itemData then
            self.hoveredItemData = nil
        end
        if self.hoveredItemButton == itemButton then
            self.hoveredItemButton = nil
        end
        self:HideDebugTooltip()
        GameTooltip:Hide()
    end)

    button:SetScript("OnClick", function(itemButton, mouseButton)
        if mouseButton ~= "LeftButton" then
            return
        end

        if IsAltKeyDown() then
            self:ToggleOtherOverrideForItem(itemButton.itemData)
            return
        end

        self:HandleItemClick(itemButton)
    end)

    self.itemButtons[index] = button
    return button
end

function BankHelper:EnsureSectionHeader(index)
    self.sectionHeaders = self.sectionHeaders or {}
    if self.sectionHeaders[index] then
        return self.sectionHeaders[index]
    end

    local header = CreateFrame("Frame", nil, self.content)
    header:SetHeight(ITEM_SECTION_HEADER_HEIGHT)

    header.text = header:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    header.text:SetPoint("LEFT", header, "LEFT", 0, 0)
    header.text:SetJustifyH("LEFT")

    header.line = header:CreateTexture(nil, "BORDER")
    header.line:SetColorTexture(0.35, 0.35, 0.4, 0.75)
    header.line:SetHeight(1)
    header.line:SetPoint("LEFT", header.text, "RIGHT", 8, 0)
    header.line:SetPoint("RIGHT", header, "RIGHT", -4, 0)

    self.sectionHeaders[index] = header
    return header
end

function BankHelper:IsDebugTooltipModifierDown()
    return IsShiftKeyDown() and IsControlKeyDown()
end

function BankHelper:HideDebugTooltip()
    if self.debugTooltip then
        self.debugTooltip:Hide()
    end
end

function BankHelper:UpdateDebugTooltip(itemButton)
    if not self.debugTooltip then
        return
    end

    local itemData = itemButton and itemButton.itemData or self.hoveredItemData
    if not itemData or not self:IsDebugTooltipModifierDown() then
        self:HideDebugTooltip()
        return
    end

    local infoKey = itemData.itemLink or itemData.itemID
    local name, resolvedLink, quality, itemLevel, itemMinLevel, itemType, itemSubType, itemStackCount, itemEquipLoc, iconFileID, sellPrice, classID, subClassID, bindType, expansionID = GetItemInfoWithExpansion(infoKey)
    local instantItemID, instantItemType, instantItemSubType, instantEquipLoc, instantIcon, instantClassID, instantSubClassID = GetItemInfoInstantSafe(infoKey)

    self.debugTooltip:SetOwner(UIParent, "ANCHOR_NONE")
    self.debugTooltip:ClearAllPoints()
    if GameTooltip and GameTooltip:IsShown() then
        self.debugTooltip:SetPoint("TOPLEFT", GameTooltip, "TOPRIGHT", 12, 0)
    elseif itemButton then
        self.debugTooltip:SetPoint("TOPLEFT", itemButton, "TOPRIGHT", 12, 0)
    else
        self.debugTooltip:SetPoint("CENTER", UIParent, "CENTER", 340, 0)
    end

    self.debugTooltip:ClearLines()
    self.debugTooltip:AddLine(L.DEBUG_TITLE, 1, 0.82, 0.2)
    self.debugTooltip:AddDoubleLine(L.DEBUG_COMPUTED_EXPANSION, tostring(itemData.expansionLabel), 0.8, 0.8, 0.8, 1, 1, 1)
    self.debugTooltip:AddDoubleLine(L.DEBUG_COMPUTED_GROUP, tostring(itemData.itemGroupLabel), 0.8, 0.8, 0.8, 1, 1, 1)
    self.debugTooltip:AddDoubleLine(L.DEBUG_SOURCE_EXPANSION_ID, tostring(itemData.sourceExpansionID), 0.8, 0.8, 0.8, 1, 1, 1)
    self.debugTooltip:AddDoubleLine(L.DEBUG_USER_OVERRIDE, tostring(self:IsUserOtherItem(itemData.itemID)), 0.8, 0.8, 0.8, 1, 1, 1)
    self.debugTooltip:AddLine(" ")
    self.debugTooltip:AddDoubleLine("itemID", tostring(itemData.itemID), 0.8, 0.8, 0.8, 1, 1, 1)
    self.debugTooltip:AddDoubleLine("sourceType", tostring(itemData.sourceType), 0.8, 0.8, 0.8, 1, 1, 1)
    self.debugTooltip:AddDoubleLine("bagID", tostring(itemData.bagID), 0.8, 0.8, 0.8, 1, 1, 1)
    self.debugTooltip:AddDoubleLine("guildTab", tostring(itemData.guildTab), 0.8, 0.8, 0.8, 1, 1, 1)
    self.debugTooltip:AddDoubleLine("slot", tostring(itemData.slot), 0.8, 0.8, 0.8, 1, 1, 1)
    self.debugTooltip:AddDoubleLine("count", tostring(itemData.count), 0.8, 0.8, 0.8, 1, 1, 1)
    self.debugTooltip:AddDoubleLine("canWithdraw", tostring(itemData.canWithdraw), 0.8, 0.8, 0.8, 1, 1, 1)
    self.debugTooltip:AddDoubleLine("quality", tostring(quality or itemData.quality), 0.8, 0.8, 0.8, 1, 1, 1)
    self.debugTooltip:AddDoubleLine("itemLevel", tostring(itemLevel), 0.8, 0.8, 0.8, 1, 1, 1)
    self.debugTooltip:AddDoubleLine("itemMinLevel", tostring(itemMinLevel), 0.8, 0.8, 0.8, 1, 1, 1)
    self.debugTooltip:AddDoubleLine("bindType", tostring(bindType), 0.8, 0.8, 0.8, 1, 1, 1)
    self.debugTooltip:AddDoubleLine("expansionID", tostring(expansionID), 0.8, 0.8, 0.8, 1, 1, 1)
    self.debugTooltip:AddDoubleLine("sellPrice", tostring(sellPrice), 0.8, 0.8, 0.8, 1, 1, 1)
    self.debugTooltip:AddDoubleLine("itemType", tostring(itemType), 0.8, 0.8, 0.8, 1, 1, 1)
    self.debugTooltip:AddDoubleLine("itemSubType", tostring(itemSubType), 0.8, 0.8, 0.8, 1, 1, 1)
    self.debugTooltip:AddDoubleLine("itemEquipLoc", tostring(itemEquipLoc), 0.8, 0.8, 0.8, 1, 1, 1)
    self.debugTooltip:AddDoubleLine("classID", tostring(classID), 0.8, 0.8, 0.8, 1, 1, 1)
    self.debugTooltip:AddDoubleLine("subClassID", tostring(subClassID), 0.8, 0.8, 0.8, 1, 1, 1)
    self.debugTooltip:AddDoubleLine("iconFileID", tostring(iconFileID or instantIcon), 0.8, 0.8, 0.8, 1, 1, 1)
    self.debugTooltip:AddDoubleLine("itemStackCount", tostring(itemStackCount), 0.8, 0.8, 0.8, 1, 1, 1)
    self.debugTooltip:AddLine(" ")
    self.debugTooltip:AddDoubleLine("instantItemID", tostring(instantItemID), 0.8, 0.8, 0.8, 1, 1, 1)
    self.debugTooltip:AddDoubleLine("instantItemType", tostring(instantItemType), 0.8, 0.8, 0.8, 1, 1, 1)
    self.debugTooltip:AddDoubleLine("instantItemSubType", tostring(instantItemSubType), 0.8, 0.8, 0.8, 1, 1, 1)
    self.debugTooltip:AddDoubleLine("instantEquipLoc", tostring(instantEquipLoc), 0.8, 0.8, 0.8, 1, 1, 1)
    self.debugTooltip:AddDoubleLine("instantClassID", tostring(instantClassID), 0.8, 0.8, 0.8, 1, 1, 1)
    self.debugTooltip:AddDoubleLine("instantSubClassID", tostring(instantSubClassID), 0.8, 0.8, 0.8, 1, 1, 1)
    self.debugTooltip:AddLine(" ")
    self.debugTooltip:AddLine(L.DEBUG_ITEMLINK, 0.4, 0.8, 1)
    self.debugTooltip:AddLine(tostring(resolvedLink or itemData.itemLink), 1, 1, 1, true)
    self.debugTooltip:Show()
end
function BankHelper:HandleItemClick(button)
    local itemData = button.itemData
    if not itemData then
        return
    end

    local now = GetTime()
    if self.lastClickedButton == button and (now - (self.lastClickTime or 0)) <= DOUBLE_CLICK_WINDOW then
        self.lastClickedButton = nil
        self.lastClickTime = 0
        self:MoveItemToBags(itemData)
        return
    end

    self.lastClickedButton = button
    self.lastClickTime = now
end

function BankHelper:MoveItemToBags(itemData)
    if not itemData then
        return
    end

    if itemData.sourceType == BANK_MODE_GUILD then
        if not self.guildBankOpen then
            self:Print(L.MSG_OPEN_GUILD_BANK_FIRST)
            return
        end

        if ENABLE_GUILD_PERMISSION_HINT and not itemData.canWithdraw then
            self:Print(L.MSG_GUILD_TAB_READONLY)
            return
        end
    elseif not self.characterBankOpen then
        self:Print(L.MSG_OPEN_BANK_FIRST)
        return
    end

    if itemData.isLocked then
        return
    end

    if InCombatLockdown() then
        self:Print(L.MSG_COMBAT_BLOCK)
        return
    end

    local success, err
    if itemData.sourceType == BANK_MODE_GUILD then
        if not AutoStoreGuildBankItem then
            self:Print(string.format(L.MSG_MOVE_FAILED, "AutoStoreGuildBankItem unavailable"))
            return
        end
        success, err = pcall(AutoStoreGuildBankItem, itemData.guildTab, itemData.slot)
    else
        success, err = pcall(C_Container.UseContainerItem, itemData.bagID, itemData.slot)
    end

    if not success then
        self:Print(string.format(L.MSG_MOVE_FAILED, tostring(err)))
        return
    end

    self:ScheduleScan(0.1)
end

function BankHelper:RefreshTabs()
    if not self.tabButtons then
        return
    end

    self:SyncActiveItemsByExpansion()

    for index, expansion in ipairs(EXPANSIONS) do
        local button = self.tabButtons[index]
        local itemCount = #(self.itemsByExpansion[expansion.id] or {})
        button:SetText(string.format("%s (%d)", expansion.shortLabel, itemCount))

        if expansion.id == self.selectedExpansionID then
            button:Disable()
            button:GetFontString():SetTextColor(1, 0.82, 0.2)
        else
            button:Enable()
            button:GetFontString():SetTextColor(1, 0.82, 0)
        end
    end
end

function BankHelper:RefreshModeButtons()
    if not self.modeButtons then
        return
    end

    for mode, button in pairs(self.modeButtons) do
        local isOpen = self:IsModeOpen(mode)
        local isSelected = mode == self.activeBankMode

        if isOpen and not isSelected then
            button:Enable()
        else
            button:Disable()
        end

        local fontString = button:GetFontString()
        if fontString then
            if not isOpen then
                fontString:SetTextColor(0.55, 0.55, 0.55)
            elseif isSelected then
                fontString:SetTextColor(1, 0.82, 0.2)
            else
                fontString:SetTextColor(1, 0.82, 0)
            end
        end
    end
end

function BankHelper:GetWindowStatusText()
    if not self:IsAnyBankOpen() then
        return L.STATUS_NO_BANK_OPEN
    end

    local modeLabel = self:GetModeLabel(self.activeBankMode)
    if self.activeBankMode == BANK_MODE_GUILD then
        local modeData = self:GetModeData(BANK_MODE_GUILD)
        local detail = string.format(L.STATUS_GUILD_TABS, modeData.accessibleTabs or 0, modeData.totalTabs or 0)
        if self.guildQueryInProgress then
            detail = detail .. " | " .. L.STATUS_GUILD_LOADING
        end
        return modeLabel .. " | " .. detail
    end

    return modeLabel .. " | " .. L.STATUS_CHARACTER_READY
end

function BankHelper:RefreshStatusText()
    if self.statusText then
        self.statusText:SetText(self:GetWindowStatusText())
    end
end

function BankHelper:RefreshWindowState()
    self:SyncActiveItemsByExpansion()
    self:RefreshModeButtons()
    self:RefreshStatusText()
    self:RefreshTabs()
end

function BankHelper:RefreshVisibleItems()
    if not self.frame then
        return
    end

    local groups = self:GetCurrentExpansionGroups()
    local width = math.max(self.scrollFrame:GetWidth(), 1)
    local contentWidth = math.max(width - CONTENT_RIGHT_PADDING, ITEM_BUTTON_SIZE)
    local columns = math.max(1, math.floor((contentWidth + ITEM_BUTTON_SPACING) / (ITEM_BUTTON_SIZE + ITEM_BUTTON_SPACING)))
    local visibleButtonCount = 0
    local visibleHeaderCount = 0
    local currentY = 0

    self.emptyState:Hide()

    for _, groupData in ipairs(groups) do
        visibleHeaderCount = visibleHeaderCount + 1
        local header = self:EnsureSectionHeader(visibleHeaderCount)
        header:ClearAllPoints()
        header:SetPoint("TOPLEFT", self.content, "TOPLEFT", 0, -currentY)
        header:SetPoint("TOPRIGHT", self.content, "TOPRIGHT", -4, -currentY)
        header.text:SetText(string.format("%s (%d)", groupData.meta.label, #groupData.items))
        header:Show()

        currentY = currentY + ITEM_SECTION_HEADER_HEIGHT

        for itemIndex, itemData in ipairs(groupData.items) do
            visibleButtonCount = visibleButtonCount + 1
            local button = self:EnsureItemButton(visibleButtonCount)
            local column = (itemIndex - 1) % columns
            local row = math.floor((itemIndex - 1) / columns)
            local xOffset = column * (ITEM_BUTTON_SIZE + ITEM_BUTTON_SPACING)
            local yOffset = currentY + (row * (ITEM_BUTTON_SIZE + ITEM_BUTTON_SPACING))

            button:ClearAllPoints()
            button:SetPoint("TOPLEFT", self.content, "TOPLEFT", xOffset, -yOffset)
            button.itemData = itemData
            button.icon:SetTexture(itemData.icon or 134400)
            button.count:SetText(itemData.count and itemData.count > 1 and itemData.count or "")

            local qualityColor = ITEM_QUALITY_COLORS[itemData.quality or 1] or ITEM_QUALITY_COLORS[1]
            button:SetBackdropBorderColor(qualityColor.r, qualityColor.g, qualityColor.b, 1)

            local overlayR, overlayG, overlayB = 1, 1, 1
            local overlayA = itemData.isLocked and 0.16 or 0
            if itemData.sourceType == BANK_MODE_GUILD and itemData.isReadOnly then
                overlayR, overlayG, overlayB = 1, 0.2, 0.2
                if overlayA < 0.12 then
                    overlayA = 0.12
                end
            end
            button.overlay:SetColorTexture(overlayR, overlayG, overlayB, overlayA)
            button:Show()
        end

        local groupRows = math.max(1, math.ceil(#groupData.items / columns))
        currentY = currentY + (groupRows * (ITEM_BUTTON_SIZE + ITEM_BUTTON_SPACING))
        currentY = currentY + ITEM_SECTION_SPACING
    end

    for index = visibleButtonCount + 1, #(self.itemButtons or {}) do
        self.itemButtons[index]:Hide()
        self.itemButtons[index].itemData = nil
    end

    for index = visibleHeaderCount + 1, #(self.sectionHeaders or {}) do
        self.sectionHeaders[index]:Hide()
    end

    if visibleButtonCount == 0 then
        local expansionMeta = GetExpansionMeta(self.selectedExpansionID)
        if not self:IsAnyBankOpen() then
            if self.activeBankMode == BANK_MODE_GUILD then
                self.emptyState:SetText(L.MSG_OPEN_GUILD_BANK_TO_SCAN)
            else
                self.emptyState:SetText(L.MSG_OPEN_BANK_TO_SCAN)
            end
        elseif self.activeBankMode == BANK_MODE_GUILD then
            self.emptyState:SetText(string.format(L.MSG_EMPTY_STATE_GUILD, expansionMeta.label))
        else
            self.emptyState:SetText(string.format(L.MSG_EMPTY_STATE_CHARACTER, expansionMeta.label))
        end
        self.emptyState:Show()
    end

    local contentHeight = math.max(currentY, self.scrollFrame:GetHeight())
    self.content:SetSize(contentWidth, contentHeight)
end

function BankHelper:SelectExpansion(expansionID)
    self.selectedExpansionID = expansionID
    self:RefreshTabs()
    self:RefreshVisibleItems()
end

function BankHelper:CreateMainFrame()
    if self.frame then
        return
    end

    local frame = CreateFrame("Frame", "BankHelperFrame", UIParent, "BasicFrameTemplateWithInset")
    frame:SetSize(980, 680)
    frame:SetPoint("CENTER", UIParent, "CENTER", 250, 0)
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    frame:Hide()
    table.insert(UISpecialFrames, frame:GetName())

    frame.TitleText:SetText(L.ADDON_TITLE)

    local subtitle = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    subtitle:SetPoint("TOPLEFT", 16, -34)
    subtitle:SetWidth(940)
    subtitle:SetJustifyH("LEFT")
    subtitle:SetWordWrap(true)
    subtitle:SetText(L.WINDOW_SUBTITLE)

    local modeCharacterButton = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    modeCharacterButton:SetSize(144, 22)
    modeCharacterButton:SetPoint("TOPLEFT", frame, "TOPLEFT", 16, -60)
    modeCharacterButton:SetText(L.MODE_CHARACTER)
    modeCharacterButton:SetScript("OnClick", function()
        self:SetActiveBankMode(BANK_MODE_CHARACTER)
    end)

    local modeGuildButton = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    modeGuildButton:SetSize(144, 22)
    modeGuildButton:SetPoint("LEFT", modeCharacterButton, "RIGHT", 8, 0)
    modeGuildButton:SetText(L.MODE_GUILD)
    modeGuildButton:SetScript("OnClick", function()
        self:SetActiveBankMode(BANK_MODE_GUILD)
    end)

    local statusText = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    statusText:SetPoint("LEFT", modeGuildButton, "RIGHT", 12, 0)
    statusText:SetPoint("RIGHT", frame, "RIGHT", -16, 0)
    statusText:SetJustifyH("LEFT")
    statusText:SetWordWrap(true)
    statusText:SetText(L.STATUS_NO_BANK_OPEN)

    local tabButtons = {}
    for index, expansion in ipairs(EXPANSIONS) do
        local button = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
        button:SetSize(128, 22)

        local column = (index - 1) % 7
        local row = math.floor((index - 1) / 7)
        button:SetPoint("TOPLEFT", frame, "TOPLEFT", 16 + (column * 134), -92 - (row * 28))
        button:SetText(expansion.shortLabel)
        button:SetScript("OnClick", function()
            self:SelectExpansion(expansion.id)
        end)
        tabButtons[index] = button
    end

    local scrollFrame = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
    scrollFrame:SetPoint("TOPLEFT", frame, "TOPLEFT", 18, -156)
    scrollFrame:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -30, 16)

    local content = CreateFrame("Frame", nil, scrollFrame)
    content:SetSize(1, 1)
    scrollFrame:SetScrollChild(content)

    local emptyState = content:CreateFontString(nil, "OVERLAY", "GameFontDisableLarge")
    emptyState:SetPoint("TOPLEFT", content, "TOPLEFT", 0, 0)
    emptyState:SetText(L.MSG_OPEN_BANK_TO_SCAN)
    emptyState:Hide()

    local debugTooltip = CreateFrame("GameTooltip", "BankHelperDebugTooltip", UIParent, "GameTooltipTemplate")
    debugTooltip:SetClampedToScreen(true)

    self.frame = frame
    self.tabButtons = tabButtons
    self.modeButtons = {
        [BANK_MODE_CHARACTER] = modeCharacterButton,
        [BANK_MODE_GUILD] = modeGuildButton,
    }
    self.statusText = statusText
    self.scrollFrame = scrollFrame
    self.content = content
    self.emptyState = emptyState
    self.debugTooltip = debugTooltip
end
function BankHelper:ShowWindow()
    self:CreateMainFrame()
    self:TraceDebug("ShowWindow: activeMode=%s", tostring(self.activeBankMode))
    self.frame:Show()
    self:RefreshWindowState()
    self:RefreshVisibleItems()
end

function BankHelper:HideWindow()
    if self.frame then
        self.frame:Hide()
    end

    self.hoveredItemData = nil
    self.hoveredItemButton = nil
    self:HideDebugTooltip()
end

function BankHelper:HandleBankOpened(mode)
    self:TraceDebug("HandleBankOpened: mode=%s", tostring(mode))
    if mode == BANK_MODE_GUILD then
        self.guildBankOpen = true
        self:GetModeData(BANK_MODE_GUILD).isAvailable = true
    else
        self.characterBankOpen = true
        self:GetModeData(BANK_MODE_CHARACTER).isAvailable = true
    end

    self.bankOpen = true
    self.activeBankMode = mode
    self:SyncActiveItemsByExpansion()
    self:ShowWindow()

    if mode == BANK_MODE_GUILD then
        local modeData = self:GetModeData(BANK_MODE_GUILD)
        modeData.itemsByExpansion = CreateItemsByExpansion()
        self:SyncActiveItemsByExpansion()
        self:RefreshVisibleItems()
        self:TraceDebug("Guild bank open flow: cleared previous items, requesting tabs")
        self:RequestGuildBankTabs()
    else
        self:ScheduleScan(0)
    end
end

function BankHelper:HandleBankClosed(mode)
    self:TraceDebug("HandleBankClosed: mode=%s", tostring(mode))
    if mode == BANK_MODE_GUILD then
        self.guildBankOpen = false
        self:GetModeData(BANK_MODE_GUILD).isAvailable = false
    else
        self.characterBankOpen = false
        self:GetModeData(BANK_MODE_CHARACTER).isAvailable = false
    end

    self.lastClickedButton = nil
    self.lastClickTime = 0
    self.bankOpen = self:IsAnyBankOpen()

    if self.bankOpen then
        if self.guildBankOpen then
            self.activeBankMode = BANK_MODE_GUILD
        else
            self.activeBankMode = BANK_MODE_CHARACTER
        end
        self:SyncActiveItemsByExpansion()
        self:RefreshWindowState()
        self:RefreshVisibleItems()
        return
    end

    self:HideWindow()
end

function BankHelper:OnEvent(event, ...)
    if event == "ADDON_LOADED" then
        local loadedAddonName = ...
        if loadedAddonName ~= addonName then
            return
        end

        self:InitializeDatabase()
        self:InitializeModeState()
        if self.RegisterSettingsPanel then
            self:RegisterSettingsPanel()
        end
        self:CreateMainFrame()
        self.selectedExpansionID = self.selectedExpansionID or EXPANSIONS[1].id

        SLASH_BANKHELPER1 = "/bankhelper"
        SlashCmdList.BANKHELPER = function(message)
            self:HandleSlashCommand(message)
        end

        self:UnregisterEvent("ADDON_LOADED")
        return
    end

    if event == "BANKFRAME_OPENED" then
        self:TraceDebug("Event: BANKFRAME_OPENED")
        self:HandleBankOpened(BANK_MODE_CHARACTER)
        return
    end

    if event == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" then
        local interactionType = ...
        self:TraceDebug("Event: PLAYER_INTERACTION_MANAGER_FRAME_SHOW interactionType=%s", tostring(interactionType))
        if interactionType == GetGuildBankInteractionType() then
            self:HandleBankOpened(BANK_MODE_GUILD)
            return
        end
    end

    if event == "GUILDBANKFRAME_OPENED" then
        self:TraceDebug("Event: GUILDBANKFRAME_OPENED")
        self:HandleBankOpened(BANK_MODE_GUILD)
        return
    end

    if event == "MODIFIER_STATE_CHANGED" then
        if self.hoveredItemButton then
            self:UpdateDebugTooltip(self.hoveredItemButton)
        end
        return
    end

    if event == "BANKFRAME_CLOSED" then
        self:TraceDebug("Event: BANKFRAME_CLOSED")
        self:HandleBankClosed(BANK_MODE_CHARACTER)
        return
    end

    if event == "PLAYER_INTERACTION_MANAGER_FRAME_HIDE" then
        local interactionType = ...
        self:TraceDebug("Event: PLAYER_INTERACTION_MANAGER_FRAME_HIDE interactionType=%s", tostring(interactionType))
        if interactionType == GetGuildBankInteractionType() then
            self:HandleBankClosed(BANK_MODE_GUILD)
            return
        end
    end

    if event == "GUILDBANKFRAME_CLOSED" then
        self:TraceDebug("Event: GUILDBANKFRAME_CLOSED")
        self:HandleBankClosed(BANK_MODE_GUILD)
        return
    end

    if event == "BAG_UPDATE_DELAYED" and self.characterBankOpen then
        self:ScheduleScan(0.05)
        return
    end

    if event == "GUILDBANK_UPDATE_TABS" or event == "GUILDBANKBAGSLOTS_CHANGED" then
        self:TraceDebug("Event: %s", event)

        if not self.guildBankOpen then
            local hasGuildBankContext = false
            if GetNumGuildBankTabs and (GetNumGuildBankTabs() or 0) > 0 then
                hasGuildBankContext = true
            elseif GuildBankFrame and GuildBankFrame:IsShown() then
                hasGuildBankContext = true
            end

            if hasGuildBankContext then
                self:TraceDebug("Guild bank fallback activation via %s", event)
                self:HandleBankOpened(BANK_MODE_GUILD)
                return
            end
        end

        if self.guildBankOpen then
            self:ScheduleScan(0.05)
            return
        end
    end
end

BankHelper:SetScript("OnEvent", function(_, event, ...)
    BankHelper:OnEvent(event, ...)
end)

BankHelper:RegisterEvent("ADDON_LOADED")
BankHelper:RegisterEvent("BANKFRAME_OPENED")
BankHelper:RegisterEvent("BANKFRAME_CLOSED")
BankHelper:RegisterEvent("PLAYER_INTERACTION_MANAGER_FRAME_SHOW")
BankHelper:RegisterEvent("PLAYER_INTERACTION_MANAGER_FRAME_HIDE")
BankHelper:RegisterEvent("GUILDBANKFRAME_OPENED")
BankHelper:RegisterEvent("GUILDBANKFRAME_CLOSED")
BankHelper:RegisterEvent("BAG_UPDATE_DELAYED")
BankHelper:RegisterEvent("GUILDBANK_UPDATE_TABS")
BankHelper:RegisterEvent("GUILDBANKBAGSLOTS_CHANGED")
BankHelper:RegisterEvent("MODIFIER_STATE_CHANGED")


