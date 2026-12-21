local category = YaworsCleanUI.rootCategory
local Profiles = YaworsCleanUI.Profiles
local addDropdown = YaworsCleanUI.addDropdown
local addSectionHeader = YaworsCleanUI.addSectionHeader
local addButton = YaworsCleanUI.addButton
local addEditBox = YaworsCleanUI.addEditBox
local refreshRow = YaworsCleanUI.refreshRow

local RENAME_DIALOG = "YAWORSCLEANUI_PROFILE_RENAME"
local CONFIRM_DIALOG = "YAWORSCLEANUI_PROFILE_CONFIRM"
local MAX_NAME_LETTERS = 32

-- Profile names are never empty, so an empty value can't clash with one
local NO_PROFILE = ""

-- What the dropdowns show. Only the active profile is saved, by Profiles itself.
local selection = {
    active = Profiles.getActiveName(),
    copySource = NO_PROFILE,
    deleteTarget = NO_PROFILE,
}

local PROFILES_GROUP = {
    id = "profiles",
    -- Blizzard's Defaults button sets Current Profile to NO_PROFILE, which switchTo ignores,
    -- so a reset never switches profiles. Never a function: Blizzard calls a function default
    -- unprotected while registering the setting, which taints its settings table and blocks
    -- clicks on action buttons.
    defaults = {
        active = NO_PROFILE,
        copySource = NO_PROFILE,
        deleteTarget = NO_PROFILE,
    },
    getValues = function()
        selection.active = Profiles.getActiveName()
        return selection
    end,
    registeredSettings = {},
}

local newName = ""
local newNameRow, createButtonRow

-- Popups and buttons change profiles without touching a setting, so the open page must be told
local function refreshRows()
    if not Profiles.exists(selection.copySource) then
        selection.copySource = NO_PROFILE
    end
    if not Profiles.exists(selection.deleteTarget) then
        selection.deleteTarget = NO_PROFILE
    end
    YaworsCleanUI.notifyGroupChanged(PROFILES_GROUP)
    -- Renaming or deleting a profile can make the typed name taken or free
    refreshRow(createButtonRow)
end

local function getEnteredName(dialog)
    return Profiles.parseName(dialog:GetEditBox():GetText(), dialog.data)
end

local function updateAcceptButton(dialog)
    dialog:GetButton1():SetEnabled(getEnteredName(dialog) ~= nil)
end

local function acceptName(dialog)
    local name = getEnteredName(dialog)
    if not name then return end
    Profiles.rename(dialog.data, name)
    refreshRows()
end

-- data: the name of the profile being renamed
StaticPopupDialogs[RENAME_DIALOG] = {
    text = "New name for the profile \"%s\":",
    button1 = ACCEPT,
    button2 = CANCEL,
    hasEditBox = true,
    maxLetters = MAX_NAME_LETTERS,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    OnShow = function(dialog)
        local editBox = dialog:GetEditBox()
        editBox:SetText(dialog.data)
        editBox:HighlightText()
        editBox:SetFocus()
        updateAcceptButton(dialog)
    end,
    OnAccept = acceptName,
    EditBoxOnTextChanged = function(editBox)
        updateAcceptButton(editBox:GetParent())
    end,
    EditBoxOnEnterPressed = function(editBox)
        local dialog = editBox:GetParent()
        if getEnteredName(dialog) then
            acceptName(dialog)
            dialog:Hide()
        end
    end,
    EditBoxOnEscapePressed = function(editBox)
        editBox:GetParent():Hide()
    end,
}

-- data: { onAccept = function() }
StaticPopupDialogs[CONFIRM_DIALOG] = {
    text = "%s",
    button1 = YES,
    button2 = NO,
    showAlert = true,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    OnAccept = function(dialog)
        dialog.data.onAccept()
        refreshRows()
    end,
}

local function askToConfirm(text, onAccept)
    -- Arguments: dialog, two values for the text's placeholders, data passed to its handlers
    StaticPopup_Show(CONFIRM_DIALOG, text, nil, { onAccept = onAccept })
end

local function renameActiveProfile()
    local name = Profiles.getActiveName()
    StaticPopup_Show(RENAME_DIALOG, name, nil, name)
end

local function resetActiveProfile()
    local name = Profiles.getActiveName()
    askToConfirm(("Reset every setting in the profile \"%s\" to its default value? This affects every character that uses it."):format(name),
        function() Profiles.reset(name) end)
end

local function isNewNameValid()
    return Profiles.parseName(newName) ~= nil
end

local function setNewName(text)
    newName = text
    refreshRow(createButtonRow)
end

local function createProfile()
    if not isNewNameValid() then return end
    Profiles.create(newName, selection.copySource)
    newName = ""
    refreshRow(newNameRow)
    refreshRows()
end

local function deleteProfile()
    local name = selection.deleteTarget
    local characters = Profiles.getCharacters(name)
    local usage = "No character uses it."
    if #characters > 0 then
        usage = ("These characters use it and will go back to %s:\n\n%s"):format(
            Profiles.COMMON_NAME, table.concat(characters, "\n"))
    end
    askToConfirm(("Delete the profile \"%s\"?\n\n%s"):format(name, usage),
        function() Profiles.delete(name) end)
end

local function getProfileChoices()
    local choices = {}
    for _, name in ipairs(Profiles.getNames()) do
        table.insert(choices, { name, name })
    end
    return choices
end

local function getCopySourceChoices()
    local choices = getProfileChoices()
    table.insert(choices, 1, { NO_PROFILE, "Default values" })
    return choices
end

local function getDeleteTargetChoices()
    local choices = getProfileChoices()
    -- Common always comes first and can't be deleted, so the placeholder takes its place
    choices[1] = { NO_PROFILE, "Choose a profile" }
    return choices
end

local function hasDeletableProfiles()
    return #Profiles.getNames() > 1
end

addDropdown(category, PROFILES_GROUP, "active", "Current Profile",
    "Profile settings of this character. Other characters keep theirs. Characters that never switched share Common.",
    getProfileChoices, function() Profiles.switchTo(selection.active) end)
addButton(category, "Rename profile", "Renames the selected profile. Characters that use it keep it.",
    renameActiveProfile):AddShownPredicate(function()
        return Profiles.getActiveName() ~= Profiles.COMMON_NAME
    end)
addButton(category, "Reset profile", "Sets everything in the selected profile back to default values.",
    resetActiveProfile)

addSectionHeader(category, "New profile")
addDropdown(category, PROFILES_GROUP, "copySource", "Start from",
    "The new profile starts with default values or with a copy of another profile's settings.",
    getCopySourceChoices, function() end)
newNameRow = addEditBox(category, "Name",
    "Name of the new profile. It can't be empty or already used by another profile.",
    MAX_NAME_LETTERS, function() return newName end, setNewName, createProfile)
createButtonRow = addButton(category, "Create profile",
    "Creates the profile and switches this character to it.", createProfile)
-- Blizzard disables the button while this returns false
createButtonRow:AddModifyPredicate(isNewNameValid)

addSectionHeader(category, "Delete profile"):AddShownPredicate(hasDeletableProfiles)
addDropdown(category, PROFILES_GROUP, "deleteTarget", "Profile",
    "Profile to delete. Common can't be deleted.",
    getDeleteTargetChoices, function() end):AddShownPredicate(hasDeletableProfiles)
addButton(category, "Delete profile", "Lists the characters that use the profile and asks before deleting it.",
    deleteProfile):AddShownPredicate(function()
        return selection.deleteTarget ~= NO_PROFILE
    end)
