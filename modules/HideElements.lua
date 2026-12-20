local module = {}
YaworsCleanUI.HideElements = module

YaworsCleanUI.registerModule(module)

-- Individual bag bar button names. Targeting the container frame alone is not
-- sufficient because Blizzard re-shows children independently.
-- Forever's bag slots are unnamed children of BagsBar, so Forever hides the whole bar.
-- A hidden parent hides its children even when Blizzard re-shows them.
local BAG_FRAME_NAMES = YaworsCleanUI.isRetail and {
    "MainMenuBarBackpackButton",
    "CharacterBag0Slot",
    "CharacterBag1Slot",
    "CharacterBag2Slot",
    "CharacterBag3Slot",
    "CharacterReagentBag0Slot",
    "BagBarExpandToggle",
} or { "BagsBar" }

local eventFrame = CreateFrame("Frame")
-- LOOT_OPENED fires each time the game opens the loot window
eventFrame:RegisterEvent("LOOT_OPENED")
eventFrame:SetScript("OnEvent", function(self, event)
    if YaworsCleanUI.activeProfile.hideElements.looting and LootFrame then
        LootFrame:Hide()
    end
end)

-- HookScript cannot be undone, so the hook reads the live setting each time
-- rather than capturing a boolean at hook time. This allows toggling to work.
local function hookBagFrame(frame)
    if frame.__yawors_hooked then return end
    frame.__yawors_hooked = true
    frame:HookScript("OnShow", function(self)
        if YaworsCleanUI.activeProfile.hideElements.bags then
            self:Hide()
        end
    end)
end

-- Blizzard re-shows the group indicator on group/role changes, so hook OnShow
-- and read the live setting each time rather than capturing it at hook time.
local function getGroupIndicator()
    return PlayerFrame
        and PlayerFrame.PlayerFrameContent
        and PlayerFrame.PlayerFrameContent.PlayerFrameContentContextual
        and PlayerFrame.PlayerFrameContent.PlayerFrameContentContextual.GroupIndicator
end

local function applyGroupIndicatorSettings()
    local frame = getGroupIndicator()
    if not frame then return end
    if not frame.__yawors_hooked then
        frame.__yawors_hooked = true
        frame:HookScript("OnShow", function(self)
            if YaworsCleanUI.activeProfile.hideElements.groupIndicator then
                self:Hide()
            end
        end)
    end
    if YaworsCleanUI.activeProfile.hideElements.groupIndicator then
        frame:Hide()
    end
end

local function applyLootSettings()
    if YaworsCleanUI.activeProfile.hideElements.looting and LootFrame and LootFrame:IsShown() then
        LootFrame:Hide()
    end
end

local function applyBagSettings()
    for _, name in ipairs(BAG_FRAME_NAMES) do
        local frame = _G[name]
        if frame then
            hookBagFrame(frame)
            if YaworsCleanUI.activeProfile.hideElements.bags then
                frame:Hide()
            else
                frame:Show()
            end
        end
    end
end

function module.init()
    module.applySettings()
end

function module.applySettings()
    applyLootSettings()
    applyBagSettings()
    if YaworsCleanUI.isRetail then
        applyGroupIndicatorSettings()
    end
end
