local addonName, ns = ...

-- The options, in the game's own AddOns settings and in a window of their own (`options` of the
-- slash command): the general page, then Profiles.

---@type Addon
local Addon = ns
local L = Addon.L

-- The entries of AceDBOptions' own Profiles page. AceDBOptions hands every addon the same args
-- table, and other addons write into it, so only these are copied.
local PROFILE_OPTIONS = {
    "desc",
    "descreset",
    "reset",
    "current",
    "choosedesc",
    "new",
    "choose",
    "copydesc",
    "copyfrom",
    "deldesc",
    "delete",
}

-- The options' own window: the size it opens at and the least it can be dragged to. AceGUI's
-- frames are shared between addons, so its own least size comes back when the window closes.
local WINDOW_WIDTH, WINDOW_HEIGHT = 560, 520
local MIN_WIDTH, MIN_HEIGHT = 460, 400
local ACEGUI_MIN_WIDTH, ACEGUI_MIN_HEIGHT = 400, 200

-- The AceGUI frames the window has been on, each hooked once.
---@type table<Frame, true>
local hookedFrames = {}

---Gives a frame the window closed on back AceGUI's own least size.
---@param frame Frame
local function ResetBounds(frame)
    frame:SetResizeBounds(ACEGUI_MIN_WIDTH, ACEGUI_MIN_HEIGHT)
end

---The Profiles page: AceDBOptions' group with a copy of only its own entries.
---@return table
local function ProfileOptions()
    local shared = LibStub("AceDBOptions-3.0"):GetOptionsTable(Addon.db)
    -- GetOptionsTable always sets args.
    local sharedArgs = shared.args --[[@as table<string, AceConfig.OptionsTable>]]
    ---@type table<string, AceConfig.OptionsTable>
    local args = {}
    for _, key in ipairs(PROFILE_OPTIONS) do
        args[key] = sharedArgs[key]
    end
    return { type = "group", name = shared.name, desc = shared.desc, handler = shared.handler, order = 100, args = args }
end

---An option kept in the profile under its own name.
---@param option table
---@return table option
local function Setting(option)
    ---@param info table AceConfig's
    ---@return boolean|number
    option.get = function(info)
        return Addon.db.profile[info[#info]] --[[@as boolean|number]]
    end
    ---@param info table AceConfig's
    ---@param value boolean|number
    option.set = function(info, value)
        Addon.db.profile[info[#info]] = value
        Addon:SetOpening(Addon.db.profile.opening)
    end
    return option
end

---The general page's own entries.
---@return table<string, table>
local function OpenerOptions()
    return {
        desc = { type = "description", name = C_AddOns.GetAddOnMetadata(Addon.NAME, "Notes"), order = 1 },
        opening = {
            type = "toggle",
            name = L.OPENING_ON,
            desc = L.OPENING_ON_DESC,
            order = 2,
            width = "full",
            ---@return boolean
            get = function()
                return Addon.db.profile.opening
            end,
            ---@param _ table AceConfig's info
            ---@param value boolean
            set = function(_, value)
                Addon:SetOpening(value)
            end,
        },
        say = Setting({ type = "toggle", name = L.SAY, order = 3, width = "full" }),
        keepFree = Setting({
            type = "range",
            name = L.KEEP_FREE,
            desc = L.KEEP_FREE_DESC,
            order = 4,
            width = 1.5,
            min = 1,
            max = 20,
            step = 1,
        }),
        leave = {
            type = "input",
            name = L.LEAVE,
            desc = L.LEAVE_DESC,
            order = 5,
            width = "full",
            ---@param _ table AceConfig's info
            ---@param text string
            ---@return boolean|string
            validate = function(_, text)
                return Addon.ItemID(text) ~= nil or L.NO_ITEM
            end,
            ---@return string
            get = function()
                return ""
            end,
            ---@param _ table AceConfig's info
            ---@param text string
            set = function(_, text)
                Addon:LeaveAlone(Addon.ItemID(text) --[[@as number]], true)
            end,
        },
        left = {
            type = "multiselect",
            name = L.LEFT,
            desc = L.LEFT_DESC,
            order = 6,
            ---@return boolean
            hidden = function()
                return next(Addon.db.profile.leave) == nil
            end,
            ---@return table<number, string>
            values = function()
                return Addon.db.profile.leave
            end,
            ---@return boolean
            get = function()
                return true
            end,
            ---@param _ table AceConfig's info
            ---@param itemID number
            set = function(_, itemID)
                Addon:LeaveAlone(itemID, false)
            end,
        },
    }
end

---@return table
function Addon:GetOptionsTable()
    local general = OpenerOptions()
    -- Only in a copy straight from the repository (Core\Dev.lua).
    general.dev = Addon.DevOptions and Addon:DevOptions() or nil
    return {
        type = "group",
        name = addonName,
        childGroups = "tab",
        args = {
            general = {
                type = "group",
                name = L.GENERAL,
                order = 1,
                args = general,
            },
            profiles = ProfileOptions(),
        },
    }
end

function Addon:SetupOptions()
    LibStub("AceConfig-3.0"):RegisterOptionsTable(addonName, function()
        return self:GetOptionsTable()
    end)
    local dialog = LibStub("AceConfigDialog-3.0")
    dialog:SetDefaultSize(addonName, WINDOW_WIDTH, WINDOW_HEIGHT)
    dialog:AddToBlizOptions(addonName, addonName, nil, "general")
    -- Every other tab becomes a page under it, in the window's order.
    ---@type table<string, { name: string, order: number }>
    local tabs = self:GetOptionsTable().args
    ---@type string[]
    local keys = {}
    for key in pairs(tabs) do
        if key ~= "general" then keys[#keys + 1] = key end
    end
    ---@param a string
    ---@param b string
    table.sort(keys, function(a, b)
        return tabs[a].order < tabs[b].order
    end)
    for _, key in ipairs(keys) do
        dialog:AddToBlizOptions(addonName, tabs[key].name, addonName, key)
    end
end

---Opens the options in their own window, which can be moved and resized, or closes it when open.
function Addon:OpenOptions()
    local dialog = LibStub("AceConfigDialog-3.0")
    if dialog.OpenFrames[addonName] then
        dialog:Close(addonName)
        return
    end
    dialog:Open(addonName)
    local frame = dialog.OpenFrames[addonName].frame --[[@as Frame]]
    frame:SetResizeBounds(MIN_WIDTH, MIN_HEIGHT)
    if not hookedFrames[frame] then
        hookedFrames[frame] = true
        frame:HookScript("OnHide", ResetBounds)
    end
end
