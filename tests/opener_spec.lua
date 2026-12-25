-- Opening what is in the bags (Core\Opener.lua).

describe("the bags", function()
    local client, Addon

    ---@param saved table?
    local function start(saved)
        client = NewClient({ saved = saved }):login()
        Addon = client.Addon
    end

    before_each(function()
        start()
    end)

    after_each(function()
        assert.are.same({}, client.errors)
    end)

    it("have everything opened that says it can be, one by one", function()
        client:put(1, 3):put(5):put(2)
        assert.are.same({}, client.used, "not in the same moment")
        client:advance(10)
        assert.are.same({ "Clam", "Clam", "Clam", "Satchel" }, client.used)
        assert.are.equal(5, C_Item.GetItemCount(2))
        assert.are.same({}, client.printed)
    end)

    it("have nothing more than one thing a second opened", function()
        client:put(1, 3):advance(0.5)
        assert.are.equal(1, #client.used)
        client:put(2):advance(0.4)
        assert.are.equal(1, #client.used)
        client:advance(1)
        assert.are.equal(2, #client.used)
    end)

    it("are looked through too for what was in them at login", function()
        client = NewClient()
        client.bags[0][3] = { id = 1, count = 1 }
        client:login()
        client:fire("PLAYER_ENTERING_WORLD", true, false):advance(3)
        assert.are.same({ "Clam" }, client.used)
    end)

    it("keep the lockbox shut until somebody picked it", function()
        client:put(3):advance(5)
        assert.are.same({}, client.used)
        client.items[3].lines = { "Lockbox", "<Right Click to Open>" }
        client:fire("BAG_UPDATE_DELAYED"):advance(5)
        assert.are.same({ "Lockbox" }, client.used)
    end)

    it("keep a second lockbox shut when the first of its kind was picked and opened", function()
        local open = { "Lockbox", "<Right Click to Open>" }
        client.bags[0][1] = { id = 3, count = 1, lines = open }
        client:fire("BAG_UPDATE_DELAYED"):advance(5)
        assert.are.same({ "Lockbox" }, client.used)
        client:put(3):advance(10)
        assert.are.same({ "Lockbox" }, client.used)
        assert.are.same({}, client.printed)
    end)

    it("keep what needs a key shut until it was used", function()
        client.items[3].lines = { "Satchel", "Locked", "Requires Tazan's Key", "<Right Click to Open>" }
        client:put(3):advance(5)
        assert.are.same({}, client.used)
    end)

    it("have a kind that nobody can open read only once", function()
        client:put(2):advance(2)
        local scans = client.scans
        client:put(2):put(2):advance(5)
        assert.are.equal(scans, client.scans)
    end)

    it("wait for an item the client doesn't know yet", function()
        client.unknown[1] = true
        client:put(1):advance(5)
        assert.are.same({}, client.used)
        client.unknown[1] = nil
        client:fire("ITEM_DATA_LOAD_RESULT", 1, true):advance(3)
        assert.are.same({ "Clam" }, client.used)
    end)

    it("keep the free slots you want", function()
        client.bags[0].size = 4
        client.bags[1] = { size = 8, family = 1 } -- a quiver, no room for loot
        client:put(1, 2):put(2):put(5):advance(5)
        assert.are.same({}, client.used, "one free, two to keep")
        Addon.db.profile.keepFree = 1
        client:fire("BAG_UPDATE_DELAYED"):advance(10)
        assert.are.same({ "Clam", "Clam", "Satchel" }, client.used)
    end)

    for what, set in pairs({
        ["in combat"] = "inCombat",
        ["while you cast"] = "casting",
        ["while you channel"] = "channeling",
        ["while you are dead"] = "dead",
        ["in stealth"] = "stealthed",
        ["with an item on the cursor"] = "holding",
    }) do
        it("are left alone " .. what .. ", and opened after", function()
            client[set] = true
            client:put(1):advance(10)
            assert.are.same({}, client.used)
            client[set] = nil
            client:advance(5)
            assert.are.same({ "Clam" }, client.used)
        end)
    end

    for what, events in pairs({
        ["a merchant or the bank"] = {
            { "PLAYER_INTERACTION_MANAGER_FRAME_SHOW", 5 },
            { "PLAYER_INTERACTION_MANAGER_FRAME_HIDE", 5 },
        },
        ["a trade"] = { { "TRADE_SHOW" }, { "TRADE_CLOSED" } },
        ["loot"] = { { "LOOT_OPENED" }, { "LOOT_CLOSED" } },
    }) do
        it("are left alone at " .. what .. ": a click there would do something else", function()
            client:fire(unpack(events[1]))
            client:put(1):advance(10)
            assert.are.same({}, client.used)
            client:fire(unpack(events[2])):advance(5)
            assert.are.same({ "Clam" }, client.used)
        end)
    end

    it("are not held up for good by a window that closed on a loading screen", function()
        client:fire("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", 5):put(1)
        client:fire("PLAYER_ENTERING_WORLD", false, false):advance(5)
        assert.are.same({ "Clam" }, client.used)
    end)

    it("have an item that is being moved skipped", function()
        client:put(1):put(5)
        client.bags[0][1].held = true
        client:advance(5)
        assert.are.same({ "Satchel" }, client.used)
    end)

    it("have what won't open given up after three tries, and said once", function()
        client:put(4):put(1):advance(20)
        assert.are.same({ "Odd Box", "Odd Box", "Odd Box", "Clam" }, client.used)
        assert.is_true(client:printedContains("[Odd Box]"))
        assert.are.equal(1, #client.printed)
        client:put(1):advance(5)
        assert.are.equal(5, #client.used)
        client.items[4].loot = 2
        client:slash("open"):advance(5)
        assert.are.equal("Odd Box", client.used[6])
    end)

    it("are said to be opened when you want that", function()
        Addon.db.profile.say = true
        client:put(1):advance(5)
        assert.is_true(client:printedContains("Opening"))
        assert.is_true(client:printedContains("[Clam]"))
    end)

    it("stay shut when switched off, but for the command", function()
        Addon:SetOpening(false)
        client:put(1, 2):advance(5)
        assert.are.same({}, client.used)
        client:slash("open"):advance(10)
        assert.are.same({ "Clam", "Clam" }, client.used)
        client:put(1):advance(5)
        assert.are.equal(2, #client.used, "once")
        Addon:SetOpening(true)
        client:advance(5)
        assert.are.equal(3, #client.used)
    end)

    it("have what you want left alone stay shut, after a restart too", function()
        client:slash("leave |Hitem:1::::|h[Clam]|h")
        client:put(1):put(5):advance(5)
        assert.are.same({ "Satchel" }, client.used)
        client:fire("PLAYER_LOGOUT")
        start(_G[TOC_NAME .. "DB"])
        client:put(1):advance(5)
        assert.are.same({}, client.used)
        client:slash("leave 1"):advance(5)
        assert.are.same({ "Clam" }, client.used)
        client:slash("leave clam")
        assert.is_true(client:printedContains("no item"))
        client:slash("leave 99")
        assert.are.equal("99", Addon.db.profile.leave[99])
    end)
end)

describe("the general page", function()
    it("switches opening, and lists what is left alone", function()
        local client = NewClient():login()
        local Addon = client.Addon
        local function args()
            return LibStub("AceConfigRegistry-3.0"):GetOptionsTable(TOC_NAME, "dialog", "test-1").args.general.args
        end
        assert.is_true(args().opening.get())
        args().opening.set(nil, false)
        assert.is_false(Addon.db.profile.opening)
        assert.are.equal(2, args().keepFree.get({ "keepFree" }))
        args().keepFree.set({ "keepFree" }, 5)
        assert.are.equal(5, Addon.db.profile.keepFree)
        assert.is_true(args().left.hidden())
        assert.is_string(args().leave.validate(nil, "nothing"))
        assert.is_true(args().leave.validate(nil, "1"))
        assert.are.equal("", args().leave.get())
        args().leave.set(nil, "1")
        args().leave.set(nil, "1")
        assert.is_false(args().left.hidden())
        assert.are.same({ [1] = "Clam" }, args().left.values())
        assert.is_true(args().left.get())
        args().left.set(nil, 1)
        assert.are.same({}, args().left.values())
        assert.are.same({}, client.errors)
    end)
end)
