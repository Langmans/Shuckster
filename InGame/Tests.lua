--@debug@
local _, ns = ...

-- Tests that run in the game, through WoWUnit (an addon of its own: install it to run them). They
-- check what only the real client can say and the busted specs' test client assumes: that the calls
-- exist and what they return. tests/ingame_spec.lua runs the same tests on the test client.

local Unit = WoWUnit
if not Unit then return end

---@type Addon
local Addon = ns
local AreEqual, Exists = Unit.AreEqual, Unit.Exists
local Tests = Unit(Addon.NAME, "PLAYER_LOGIN")

function Tests:CallsExist()
    Exists(C_Timer.After)
    Exists(C_AddOns.GetAddOnMetadata)
    Exists(Settings.RegisterAddOnCategory)
    Exists(Screenshot)
    Exists(C_Container.UseContainerItem)
    Exists(C_Container.GetContainerItemInfo)
    Exists(C_TooltipInfo.GetBagItem)
    Exists(C_Item.IsItemDataCachedByID)
    Exists(C_Item.RequestLoadItemDataByID)
end

function Tests:TooltipWordsExist()
    Exists(ITEM_OPENABLE)
    Exists(LOCKED)
end

function Tests:BackpackHasNoFamily()
    local free, family = C_Container.GetContainerNumFreeSlots(0)
    Exists(free)
    AreEqual(0, family)
end

function Tests:SavedDataIsLoaded()
    Exists(Addon.db)
    AreEqual(Addon.db.sv, _G[Addon.Global("DB")])
end
--@end-debug@
