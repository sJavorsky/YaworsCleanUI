local Migrations = {}
YaworsCleanUI.Migrations = Migrations

-- Add an entry when a release renames or reshapes saved settings, keyed by that
-- release's version and kept in ascending order. New keys alone need no entry;
-- applyDefaults fills them in. Each migrate upgrades a save to its own version.
-- Since 1.5.0 settings live in database.profiles, so a later entry must upgrade every
-- profile in that table. Entries before 1.5.0 see the older flat save.
local MIGRATIONS = {
    {
        version = "1.1.0",
        migrate = function(database)
            -- Player Position: the Manual offset checkbox became the Position dropdown
            local playerPosition = database.playerPosition
            if playerPosition and playerPosition.manualOffset ~= nil then
                playerPosition.positionMode = playerPosition.manualOffset and "manual" or "dynamic"
                playerPosition.manualOffset = nil
            end

            -- Preview checkboxes became buttons, so their state is no longer saved
            if database.moveElements then
                database.moveElements.toastPreview = nil
                database.moveElements.eyePreview = nil
            end
            if database.cursorPosition then
                database.cursorPosition.previewTrackers = nil
            end
        end,
    },
    {
        version = "1.3.0",
        migrate = function(database)
            -- Cursor Position: flat values became one set per role. Every set starts
            -- as a copy of the old values, so switching mode changes nothing at first.
            local values = database.cursorPosition
            if not values then return end
            database.cursorPosition = {
                settings = {
                    common = values,
                    -- CopyTable is Blizzard's deep copy; the colors are nested tables
                    melee = CopyTable(values),
                    range = CopyTable(values),
                    tank = CopyTable(values),
                    healer = CopyTable(values),
                },
            }
        end,
    },
    {
        version = "1.5.0",
        migrate = function(database)
            -- Profile settings: the account's only set of settings became the Common profile
            local common = {}
            for key, value in pairs(database) do
                if key ~= "settingsVersion" then
                    common[key] = value
                end
            end
            for key in pairs(common) do
                database[key] = nil
            end
            database.profiles = { [YaworsCleanUI.Profiles.COMMON_NAME] = common }
        end,
    },
}

Migrations.SETTINGS_VERSION = MIGRATIONS[#MIGRATIONS].version

local function isNewerVersion(version, baselineVersion)
    local parts = { strsplit(".", version) }
    local baselineParts = { strsplit(".", baselineVersion) }
    for i = 1, math.max(#parts, #baselineParts) do
        local part = tonumber(parts[i]) or 0
        local baselinePart = tonumber(baselineParts[i]) or 0
        if part ~= baselinePart then
            return part > baselinePart
        end
    end
    return false
end

function Migrations.migrate(database)
    -- Saves from before versioning have no version and predate every migration
    local savedVersion = database.settingsVersion or "0.0.0"
    for _, migration in ipairs(MIGRATIONS) do
        if isNewerVersion(migration.version, savedVersion) then
            migration.migrate(database)
            savedVersion = migration.version
            database.settingsVersion = savedVersion
        end
    end
end
