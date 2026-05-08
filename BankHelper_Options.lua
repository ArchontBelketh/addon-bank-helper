local BankHelper = _G.BankHelper
local L = setmetatable(_G.BankHelperLocale or {}, { __index = function(_, key) return key end })

if not BankHelper then
    return
end

function BankHelper:OpenSettingsPanel()
    if Settings and self.settingsCategoryID then
        Settings.OpenToCategory(self.settingsCategoryID)
        return
    end

    if InterfaceOptionsFrame_OpenToCategory then
        InterfaceOptionsFrame_OpenToCategory(L.ADDON_TITLE)
        InterfaceOptionsFrame_OpenToCategory(L.ADDON_TITLE)
    end
end

function BankHelper:RegisterSettingsPanel()
    if self.settingsCategoryID then
        return
    end

    local frame = CreateFrame("Frame", "BankHelperSettingsPanel", UIParent)
    frame.name = L.ADDON_TITLE

    local title = frame:CreateFontString(nil, "ARTWORK", "GameFontNormalHuge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText(L.ADDON_TITLE)

    local subtitle = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    subtitle:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -10)
    subtitle:SetWidth(640)
    subtitle:SetJustifyH("LEFT")
    subtitle:SetWordWrap(true)
    subtitle:SetText(L.SETTINGS_SUBTITLE)

    local behaviorHeader = frame:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    behaviorHeader:SetPoint("TOPLEFT", subtitle, "BOTTOMLEFT", 0, -24)
    behaviorHeader:SetText(L.SETTINGS_BEHAVIOR)

    local behaviorText = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    behaviorText:SetPoint("TOPLEFT", behaviorHeader, "BOTTOMLEFT", 0, -8)
    behaviorText:SetWidth(640)
    behaviorText:SetJustifyH("LEFT")
    behaviorText:SetWordWrap(true)
    behaviorText:SetText(L.SETTINGS_BEHAVIOR_TEXT)

    local autoSwitchCheckbox = CreateFrame("CheckButton", "BankHelperAutoSwitchCheckbox", frame, "InterfaceOptionsCheckButtonTemplate")
    autoSwitchCheckbox:SetPoint("TOPLEFT", behaviorText, "BOTTOMLEFT", -4, -16)
    autoSwitchCheckbox:SetScript("OnClick", function(button)
        BankHelper:SetAutoSwitchToOtherTabEnabled(button:GetChecked())
    end)

    local autoSwitchLabel = _G[autoSwitchCheckbox:GetName() .. "Text"]
    if autoSwitchLabel then
        autoSwitchLabel:SetText(L.SETTINGS_AUTOSWITCH)
    end

    local autoSwitchDescription = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    autoSwitchDescription:SetPoint("TOPLEFT", autoSwitchCheckbox, "BOTTOMLEFT", 24, -6)
    autoSwitchDescription:SetWidth(616)
    autoSwitchDescription:SetJustifyH("LEFT")
    autoSwitchDescription:SetWordWrap(true)
    autoSwitchDescription:SetText(L.SETTINGS_AUTOSWITCH_TEXT)

    local commandsHeader = frame:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    commandsHeader:SetPoint("TOPLEFT", autoSwitchDescription, "BOTTOMLEFT", -24, -28)
    commandsHeader:SetText(L.SETTINGS_COMMANDS)

    local commandsText = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    commandsText:SetPoint("TOPLEFT", commandsHeader, "BOTTOMLEFT", 0, -8)
    commandsText:SetWidth(640)
    commandsText:SetJustifyH("LEFT")
    commandsText:SetWordWrap(true)
    commandsText:SetText(table.concat({
        L.SETTINGS_CMD_TOGGLE,
        L.SETTINGS_CMD_OPEN,
        L.SETTINGS_CMD_AUTOSWITCH,
        L.SETTINGS_CMD_ADD,
        L.SETTINGS_CMD_REMOVE,
        L.SETTINGS_CMD_LIST,
        L.SETTINGS_CMD_DEBUGTRACE,
        L.SETTINGS_CMD_DEBUGSHOW,
        L.SETTINGS_CMD_DEBUGCLEAR,
    }, "\n"))

    local tipHeader = frame:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    tipHeader:SetPoint("TOPLEFT", commandsText, "BOTTOMLEFT", 0, -28)
    tipHeader:SetText(L.SETTINGS_TIP)

    local tipText = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    tipText:SetPoint("TOPLEFT", tipHeader, "BOTTOMLEFT", 0, -8)
    tipText:SetWidth(640)
    tipText:SetJustifyH("LEFT")
    tipText:SetWordWrap(true)
    tipText:SetText(L.SETTINGS_TIP_TEXT)

    frame:SetScript("OnShow", function()
        autoSwitchCheckbox:SetChecked(BankHelper:IsAutoSwitchToOtherTabEnabled())
    end)

    if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
        local category = Settings.RegisterCanvasLayoutCategory(frame, L.ADDON_TITLE)
        Settings.RegisterAddOnCategory(category)
        self.settingsCategoryID = category.ID
        self.settingsCategory = category
        return
    end

    if InterfaceOptions_AddCategory then
        InterfaceOptions_AddCategory(frame)
        self.settingsCategoryID = frame.name
    end
end


