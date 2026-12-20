local Profiles = {}
YaworsCleanUI.Profiles = Profiles

-- Every character uses this profile until it switches, so it can't be renamed or deleted
Profiles.COMMON_NAME = "Common"

local activeName = Profiles.COMMON_NAME

local function applyDefaults(target, defaults)
    for key, default in pairs(defaults) do
        if type(default) == "table" then
            if type(target[key]) ~= "table" then
                target[key] = {}
            end
            applyDefaults(target[key], default)
        elseif target[key] == nil then
            target[key] = default
        end
    end
end

-- Forever has rulesets instead of realms. No API returns the ruleset's name, only
-- whether each rule is active.
local function getRulesetName()
    local isRoleplay = C_GameRules.IsGameRuleActive(Enum.GameRule.RPRuleset)
    if C_GameRules.IsGameRuleActive(Enum.GameRule.PvPRuleset) then
        return isRoleplay and "RP-PvP" or "PvP"
    elseif isRoleplay then
        return "RP"
    elseif C_GameRules.IsGameRuleActive(Enum.GameRule.HardcoreRuleset) then
        return "Hardcore"
    end
    return "PvE"
end

-- "Name - Realm" in retail, "Name Surname - Ruleset" in Forever
local function getCharacterKey()
    -- In Forever the second value is the surname; in retail it's the realm, nil for the player
    local name, surname = UnitName("player")
    if YaworsCleanUI.isRetail then
        return name .. " - " .. GetRealmName()
    end
    if surname and surname ~= "" then
        name = name .. " " .. surname
    end
    return name .. " - " .. getRulesetName()
end

local function activate(name)
    local profile = YaworsCleanUIDB.profiles[name]
    applyDefaults(profile, YaworsCleanUI.DEFAULTS)
    activeName = name
    YaworsCleanUI.activeProfile = profile
end

function Profiles.load()
    local database = YaworsCleanUIDB
    database.profiles = database.profiles or {}
    database.profiles[Profiles.COMMON_NAME] = database.profiles[Profiles.COMMON_NAME] or {}
    -- Account-wide rather than a per-character saved variable, so deleting a profile
    -- can name the other characters that use it. Characters on Common have no entry.
    database.characterProfiles = database.characterProfiles or {}

    local name = database.characterProfiles[getCharacterKey()]
    activate(Profiles.exists(name) and name or Profiles.COMMON_NAME)
end

function Profiles.getActiveName()
    return activeName
end

function Profiles.exists(name)
    return name ~= nil and YaworsCleanUIDB.profiles[name] ~= nil
end

-- Common first, the rest alphabetically
function Profiles.getNames()
    local names = {}
    for name in pairs(YaworsCleanUIDB.profiles) do
        if name ~= Profiles.COMMON_NAME then
            table.insert(names, name)
        end
    end
    table.sort(names, function(left, right) return left:lower() < right:lower() end)
    table.insert(names, 1, Profiles.COMMON_NAME)
    return names
end

-- Returns the key (see getCharacterKey) of every character that switched to the profile
function Profiles.getCharacters(name)
    local characters = {}
    for characterKey, profileName in pairs(YaworsCleanUIDB.characterProfiles) do
        if profileName == name then
            table.insert(characters, characterKey)
        end
    end
    table.sort(characters)
    return characters
end

-- Returns the trimmed name, or nil when it's empty or taken. Case is ignored, so no
-- profile can pass for Common. currentName lets a rename change only the case.
function Profiles.parseName(text, currentName)
    local name = strtrim(text)
    if name == "" then return nil end
    for existingName in pairs(YaworsCleanUIDB.profiles) do
        if existingName ~= currentName and existingName:lower() == name:lower() then
            return nil
        end
    end
    return name
end

function Profiles.switchTo(name)
    if name == activeName or not Profiles.exists(name) then return end
    YaworsCleanUIDB.characterProfiles[getCharacterKey()] = name ~= Profiles.COMMON_NAME and name or nil
    activate(name)
    YaworsCleanUI.applyAllModules()
end

-- Copies sourceName's settings, or starts from the default values without one
function Profiles.create(text, sourceName)
    local name = Profiles.parseName(text)
    if not name then return end
    local source = sourceName and YaworsCleanUIDB.profiles[sourceName]
    -- CopyTable is Blizzard's deep copy; activate fills an empty profile with defaults
    YaworsCleanUIDB.profiles[name] = source and CopyTable(source) or {}
    Profiles.switchTo(name)
end

function Profiles.rename(currentName, text)
    if currentName == Profiles.COMMON_NAME or not Profiles.exists(currentName) then return end
    local name = Profiles.parseName(text, currentName)
    if not name or name == currentName then return end

    local database = YaworsCleanUIDB
    database.profiles[name] = database.profiles[currentName]
    database.profiles[currentName] = nil
    for _, characterKey in ipairs(Profiles.getCharacters(currentName)) do
        database.characterProfiles[characterKey] = name
    end
    if activeName == currentName then
        activeName = name
    end
end

function Profiles.delete(name)
    if name == Profiles.COMMON_NAME or not Profiles.exists(name) then return end
    for _, characterKey in ipairs(Profiles.getCharacters(name)) do
        YaworsCleanUIDB.characterProfiles[characterKey] = nil
    end
    if activeName == name then
        Profiles.switchTo(Profiles.COMMON_NAME)
    end
    YaworsCleanUIDB.profiles[name] = nil
end

function Profiles.reset(name)
    if not Profiles.exists(name) then return end
    YaworsCleanUIDB.profiles[name] = {}
    if activeName == name then
        activate(name)
        YaworsCleanUI.applyAllModules()
    end
end
