local _, ns = ...

-- Opens what is in the bags: every item whose tooltip says a right-click opens it, one at a time, and only
-- while a click on it does just that.

---@type Addon
local Addon = ns
local L = Addon.L

local WAIT = 0.3 -- seconds after the bags changed, for a round of changes to end
local GAP = 1 -- seconds at least between two items
local RECHECK = 2 -- seconds until a look whether what stood in the way is over
local ANY_ITEM = 0 -- the item family (warcraft.wiki.gg/wiki/ItemFamily) of a bag that takes everything
local TRIES = 3 -- times an item may stay as it was before it is given up

-- The items, by ID, whose tooltip says nothing of opening. Any other is read each time: of two lockboxes one may
-- have been picked.
---@type table<number, boolean>
local closed = {}
-- What won't open, though its tooltip says so: a unique item in it that you have, for one.
---@type table<number, boolean>
local stuck = {}
-- The windows open now in which a click on an item sells, stores or gives it.
---@type table<number|string, boolean>
local windows = {}

local waiting = false -- a look is on its way
local once = false -- asked by the command: until nothing is left, also when switched off
local nextAt = 0 -- when the next item may be opened
-- The last item opened, how many there were, and how often that did nothing.
local lastID, lastCount, tries = 0, 0, 0

---Whether something else is going on, which opening would disturb or be disturbed by.
---@return boolean
local function IsBusy()
    return next(windows) ~= nil
        or InCombatLockdown()
        or UnitIsDeadOrGhost("player")
        or IsStealthed()
        or CursorHasItem()
        or UnitCastingInfo("player") ~= nil
        or UnitChannelInfo("player") ~= nil
end

---Whether as many slots are free as you want. A quiver or a herb bag has no room for loot.
---@return boolean
local function HasRoom()
    local count = 0
    for bag = 0, NUM_BAG_SLOTS do
        local free, family = C_Container.GetContainerNumFreeSlots(bag)
        if family == ANY_ITEM then count = count + free end
    end
    return count >= Addon.db.profile.keepFree
end

---Whether the item in a slot can be opened now; not while it needs a key or somebody to pick it.
---@param bag number
---@param slot number
---@param itemID number
---@return boolean
local function CanOpen(bag, slot, itemID)
    if closed[itemID] then return false end
    if not C_Item.IsItemDataCachedByID(itemID) then
        C_Item.RequestLoadItemDataByID(itemID)
        return false
    end
    local tooltip = C_TooltipInfo.GetBagItem(bag, slot)
    if not tooltip then return false end
    local openable = false
    for _, line in ipairs(tooltip.lines) do
        if line.leftText == LOCKED then return false end
        if line.leftText == ITEM_OPENABLE then openable = true end
    end
    if not openable then closed[itemID] = true end
    return openable
end

---The first item to open.
---@return number? bag
---@return number? slot
---@return ContainerItemInfo? info
local function Find()
    local leave = Addon.db.profile.leave
    for bag = 0, NUM_BAG_SLOTS do
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            if info and not info.isLocked and not stuck[info.itemID] and not leave[info.itemID] then
                if CanOpen(bag, slot, info.itemID) then return bag, slot, info end
            end
        end
    end
end

---Counts a try, and gives an item up of which there are still as many after the last ones.
---@param info ContainerItemInfo
---@return boolean goOn
local function CountTry(info)
    local count = C_Item.GetItemCount(info.itemID)
    tries = info.itemID == lastID and count >= lastCount and tries + 1 or 0
    lastID, lastCount = info.itemID, count
    if tries < TRIES then return true end
    stuck[info.itemID] = true
    lastID = 0
    Addon:Print(L.WONT_OPEN:format(info.hyperlink, Addon.SLASH_ALIAS))
    return false
end

---Looks again in a while; not twice at the same time.
---@param seconds number
local function Queue(seconds)
    if waiting then return end
    waiting = true
    C_Timer.After(seconds, function()
        waiting = false
        Addon:OpenNext()
    end)
end

---Opens the next item, when it is time.
function Addon:OpenNext()
    if not (self.db.profile.opening or once) then return end
    if IsBusy() then return Queue(RECHECK) end
    if GetTime() < nextAt then return Queue(nextAt - GetTime()) end
    if not HasRoom() then return end
    local bag, slot, info = Find()
    if not bag or not slot or not info then
        once = false
        return
    end
    if CountTry(info) then
        nextAt = GetTime() + GAP
        if self.db.profile.say then self:Print(L.OPENING:format(info.hyperlink)) end
        self.Log("open", info.hyperlink)
        C_Container.UseContainerItem(bag, slot)
    end
    Queue(GAP)
end

---@param on boolean
function Addon:SetOpening(on)
    self.db.profile.opening = on
    Queue(WAIT)
end

---Opens everything there is now, also what was given up before.
function Addon:OpenAll()
    once = true
    wipe(stuck)
    Queue(WAIT)
end

---The ID in an item's link, or typed as a number.
---@param text string
---@return number?
function Addon.ItemID(text)
    return tonumber(text:match("item:(%d+)") or text)
end

---Leaves an item alone from now on, or no more.
---@param itemID number
---@param on boolean
function Addon:LeaveAlone(itemID, on)
    self.db.profile.leave[itemID] = on and (C_Item.GetItemNameByID(itemID) or tostring(itemID)) or nil
    Queue(WAIT)
end

---@param window number|string
---@param isOpen boolean
local function SetWindow(window, isOpen)
    windows[window] = isOpen or nil
    if not isOpen then Queue(WAIT) end
end

function Addon:OnEnable()
    local function Look()
        Queue(WAIT)
    end
    self:RegisterEvent("BAG_UPDATE_DELAYED", Look)
    self:RegisterEvent("ITEM_DATA_LOAD_RESULT", Look)
    self:RegisterEvent("PLAYER_ENTERING_WORLD", function()
        wipe(windows)
        Look()
    end)
    ---@param _ string the event
    ---@param window number
    self:RegisterEvent("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", function(_, window)
        SetWindow(window, true)
    end)
    ---@param _ string the event
    ---@param window number
    self:RegisterEvent("PLAYER_INTERACTION_MANAGER_FRAME_HIDE", function(_, window)
        SetWindow(window, false)
    end)
    for shown, closed in pairs({ TRADE_SHOW = "TRADE_CLOSED", LOOT_OPENED = "LOOT_CLOSED" }) do
        self:RegisterEvent(shown, function()
            SetWindow(shown, true)
        end)
        self:RegisterEvent(closed, function()
            SetWindow(shown, false)
        end)
    end
end
