local rootCategory = Settings.RegisterVerticalLayoutCategory("Yawor's Clean UI")
YaworsCleanUI.rootCategory = rootCategory
local subcategories = {}

-- Each settings/ file creates its own subcategory, so a TOC that leaves a feature out
-- (the Forever build) gets no empty page. Pages appear in TOC load order.
function YaworsCleanUI.addCategory(name)
    local subcategory = Settings.RegisterVerticalLayoutSubcategory(rootCategory, name)
    table.insert(subcategories, subcategory)
    return subcategory
end

-- group is a key of the active profile, or a table for values stored elsewhere:
-- { id = name unique within the addon, defaults = table, getValues = function returning
-- the live table, registeredSettings = {} }
local function resolveGroup(group)
    if type(group) == "table" then
        return group
    end
    return {
        id = group,
        defaults = YaworsCleanUI.DEFAULTS[group],
        getValues = function() return YaworsCleanUI.activeProfile[group] end,
        registeredSettings = {},
    }
end

-- For a table group whose live table was swapped. The panel's RepairDisplay only updates
-- which rows are visible; NotifyUpdate makes each row re-read its value.
function YaworsCleanUI.notifyGroupChanged(group)
    for _, setting in ipairs(group.registeredSettings) do
        setting:NotifyUpdate()
    end
end

function YaworsCleanUI.addCheckbox(category, group, key, name, tooltip, callback)
    local source = resolveGroup(group)
    -- RegisterProxySetting delegates storage to our own getter/setter rather
    -- than a CVar; the key must be globally unique across all addons.
    local setting = Settings.RegisterProxySetting(
        category,
        "YaworsCleanUI_" .. source.id .. "_" .. key,
        Settings.VarType.Boolean,
        name,
        source.defaults[key],
        function() return source.getValues()[key] end,
        function(value)
            source.getValues()[key] = value
            callback()
        end
    )
    table.insert(source.registeredSettings, setting)
    return Settings.CreateCheckbox(category, setting, tooltip)
end

function YaworsCleanUI.addColorPicker(category, group, colorKey, name, tooltip, callback)
    local source = resolveGroup(group)
    local defaultColor = source.defaults[colorKey]
    local defaultHex = CreateColor(defaultColor.r, defaultColor.g, defaultColor.b):GenerateHexColor()
    local setting = Settings.RegisterProxySetting(
        category,
        "YaworsCleanUI_" .. source.id .. "_" .. colorKey,
        Settings.VarType.String,
        name,
        defaultHex,
        function()
            local colorTable = source.getValues()[colorKey]
            return CreateColor(colorTable.r, colorTable.g, colorTable.b):GenerateHexColor()
        end,
        function(value)
            local color = CreateColorFromHexString(value)
            local colorTable = source.getValues()[colorKey]
            colorTable.r = color.r
            colorTable.g = color.g
            colorTable.b = color.b
            callback()
        end
    )
    table.insert(source.registeredSettings, setting)
    return Settings.CreateColorSwatch(category, setting, tooltip)
end

function YaworsCleanUI.addSlider(category, group, key, name, tooltip, minValue, maxValue, callback)
    local source = resolveGroup(group)
    local setting = Settings.RegisterProxySetting(
        category,
        "YaworsCleanUI_" .. source.id .. "_" .. key,
        Settings.VarType.Number,
        name,
        source.defaults[key],
        function() return source.getValues()[key] end,
        function(value)
            source.getValues()[key] = value
            callback()
        end
    )
    table.insert(source.registeredSettings, setting)
    local options = Settings.CreateSliderOptions(minValue, maxValue, 1)
    options:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right)
    return Settings.CreateSlider(category, setting, options, tooltip)
end

-- choices is a list of { value, label } pairs, shown in that order, or a function
-- returning one when the list can change
function YaworsCleanUI.addDropdown(category, group, key, name, tooltip, choices, callback)
    local source = resolveGroup(group)
    local setting = Settings.RegisterProxySetting(
        category,
        "YaworsCleanUI_" .. source.id .. "_" .. key,
        Settings.VarType.String,
        name,
        source.defaults[key],
        function() return source.getValues()[key] end,
        function(value)
            source.getValues()[key] = value
            callback()
        end
    )
    table.insert(source.registeredSettings, setting)
    local function getOptions()
        local container = Settings.CreateControlTextContainer()
        for _, choice in ipairs(type(choices) == "function" and choices() or choices) do
            container:Add(choice[1], choice[2])
        end
        return container:GetData()
    end
    return Settings.CreateDropdown(category, setting, getOptions, tooltip)
end

-- A button row for actions that aren't settings, so nothing is saved
function YaworsCleanUI.addButton(category, buttonText, tooltip, onClick)
    -- An empty name makes Blizzard drop the label and anchor the button on the left,
    -- where the label would sit. The final true adds buttonText as a search tag.
    local initializer = CreateSettingsButtonInitializer("", buttonText, onClick, tooltip, true)
    SettingsPanel:GetLayout(category):AddInitializer(initializer)
    return initializer
end

-- A text input row. Like a button row it isn't a setting: onTextChanged receives the text
-- and getText returns what to show, since the list reuses row frames while scrolling.
function YaworsCleanUI.addEditBox(category, name, tooltip, maxLetters, getText, onTextChanged, onEnterPressed)
    -- Blizzard has no text input row, so this builds one on the bare row template
    local initializer = Settings.CreateElementInitializer("SettingsListElementTemplate", { name = name, tooltip = tooltip })
    initializer:AddSearchTags(name)

    -- The bare template has no height of its own; 26 matches Blizzard's other rows
    function initializer:GetExtent()
        return 26
    end

    function initializer:InitFrame(frame)
        -- Templates built on this one call OnLoad from XML; the bare one doesn't
        if not frame.cbrHandles then
            frame:OnLoad()
        end
        frame:Init(self)

        local editBox = frame.YaworsCleanUIEditBox
        if not editBox then
            editBox = CreateFrame("EditBox", nil, frame, "InputBoxTemplate")
            editBox:SetAutoFocus(false)
            -- Lines up with the dropdown boxes; the border starts 5 left of the edit box
            editBox:SetPoint("LEFT", frame, "CENTER", -13, 0)
            editBox:SetSize(215, 22)
            frame.YaworsCleanUIEditBox = editBox
        end
        editBox:SetMaxLetters(maxLetters)
        editBox:SetScript("OnTextChanged", function() onTextChanged(editBox:GetText()) end)
        editBox:SetScript("OnEnterPressed", onEnterPressed)
        editBox:SetText(getText())
        editBox:Show()
    end

    -- Other addons can get the same frame from the template's pool, so leave nothing behind
    function initializer:Resetter(frame)
        local editBox = frame.YaworsCleanUIEditBox
        editBox:SetScript("OnTextChanged", nil)
        editBox:SetScript("OnEnterPressed", nil)
        editBox:ClearFocus()
        editBox:Hide()
        frame:Release()
    end

    function initializer:refreshFrame(frame)
        frame.YaworsCleanUIEditBox:SetText(getText())
    end

    SettingsPanel:GetLayout(category):AddInitializer(initializer)
    return initializer
end

-- Updates a button's enabled state (see AddModifyPredicate) or an edit box's text.
-- Does nothing while the row isn't on screen; it is up to date when it next appears.
function YaworsCleanUI.refreshRow(initializer)
    local frame = SettingsPanel:GetSettingsList().ScrollBox:FindFrame(initializer)
    if not frame then return end
    if initializer.refreshFrame then
        initializer:refreshFrame(frame)
    else
        frame:EvaluateState()
    end
end

-- Adds a section subheader within a category, rendered smaller than the category
-- title. Appends at the current position, so call it between controls to group them.
function YaworsCleanUI.addSectionHeader(category, name)
    local layout = SettingsPanel:GetLayout(category)
    local initializer = CreateSettingsListSectionHeaderInitializer(name)
    layout:AddInitializer(initializer)
    return initializer
end

-- Defer registration until ADDON_LOADED so that settings/ sub-files, which are
-- listed after this file in the TOC, have all run and added their controls first.
local registrationFrame = CreateFrame("Frame")
registrationFrame:RegisterEvent("ADDON_LOADED")
registrationFrame:SetScript("OnEvent", function(self, event, addonName)
    if addonName ~= "YaworsCleanUI" then return end
    Settings.RegisterAddOnCategory(rootCategory)
    for _, subcategory in ipairs(subcategories) do
        Settings.RegisterAddOnCategory(subcategory)
    end
    self:UnregisterEvent("ADDON_LOADED")
end)
