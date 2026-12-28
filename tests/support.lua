-- A fake client for the specs. Only what the addon may call exists here; anything else is an error.
local frames = dofile("tests/frames.lua")
local support = { files = { "Text", "Format", "Fold", "Lines", "Data", "Names", "Sources", "Drops", "Search", "Places", "Saved",
    "MobFilter", "Soon", "Items", "Theme", "Tip", "ScrollList", "Window", "KeyFocus", "FieldArt", "SearchBox", "ResultList",
    "ItemSheet", "WowheadLink", "DropKind", "MobSwitches", "MobList", "Detail", "Finder", "Commands",
    "MinimapButton", "GameOptions", "HoverKey", "Login" } } -- the order of Murloot.toc, checked by modules_test.py

-- Every module but one, with its entries, in one flat table.
local function contents(ns, except)
    local flat = {}
    for name, module in pairs(ns) do
        if name ~= except then
            flat[name] = module
            for key, value in pairs(module) do flat[name .. "." .. tostring(key)] = value end
        end
    end
    return flat
end

-- Loads one file. It may add its own module, and must leave the others as they are.
local function loadModule(file, ns)
    local before = contents(ns)
    assert(loadfile("Murloot/" .. file .. ".lua"))("Murloot", ns)
    local after = contents(ns, file)
    for key, value in pairs(before) do assert(after[key] == value, file .. " changes ns." .. key) end
    for key in pairs(after) do assert(before[key] ~= nil, file .. " adds ns." .. key) end
end

math.atan2 = math.atan -- the client's Lua is older than the one of the specs

-- The addon may create these globals only.
setmetatable(_G, { __newindex = function(_, name, value)
    assert(support.globals[name], "new global " .. tostring(name))
    rawset(_G, name, value)
end })
support.globals = { SLASH_MURLOOT1 = true, BINDING_NAME_MURLOOT_ITEM = true, MurlootItemKey = true, MurlootDB = true, MurlootNames = true, MurlootSources = true, MurlootDrops = true }

local function color(r, g, b) return { GetRGB = function() return r, g, b end } end
support.white, support.green = color(1, 1, 1), color(0, 1, 0)

-- The game's item functions. session.items: what the game knows, id -> { quality, icon }; session.sheets: id -> tooltip data.
local function itemFunctions(session)
    session.items, session.sheets, session.asked = {}, {}, {}
    local function known(id, field) return session.items[id] and session.items[id][field] end
    rawset(_G, "C_Item", {
        GetItemQualityByID = function(id) return known(id, 1) end,
        GetItemIconByID = function(id) return known(id, 2) end,
        GetItemQualityColor = function(quality) return quality / 10, .5, .5, "" end,
        RequestLoadItemDataByID = function(id) session.asked[#session.asked + 1] = id end,
    })
    rawset(_G, "C_TooltipInfo", { GetItemByID = function(id) return session.sheets[id] end })
    -- The game's answer to a request. Without a quality it does not know the item.
    function session.answer(id, quality)
        session.items[id] = quality and { quality, "icon" .. id }
        session.event("ITEM_DATA_LOAD_RESULT", id, quality ~= nil)
    end
end

-- Starts a fresh session and loads the addon like the game at login.
-- options: locale, answer = { loaded, reason }, data = function that does what the files of Murloot_Data do, saved = MurlootDB,
-- screen = { width, height }, mapScale = the scale of the minimap, lateText = the client tells a changed text on the next frame.
function support.login(options)
    options = options or {}
    local session = { options = options, loads = 0, ns = {} }
    local function set(name, value) rawset(_G, name, value) end
    set("SlashCmdList", {})
    set("ADDON_DISABLED", "Disabled")
    set("SELL_PRICE", "Sell Price")
    set("GameTooltipMoneyFormat", {})
    set("MoneyFormatterUtil", { FormatMoney = function(price, format)
        assert(format == GameTooltipMoneyFormat)
        return price .. "c"
    end })
    set("HIGHLIGHT_FONT_COLOR", support.white)
    set("NORMAL_FONT_COLOR", color(1, .82, 0))
    set("GetLocale", function() return options.locale or "enUS" end)
    MurlootNames, MurlootSources, MurlootDrops, MurlootDB = nil, nil, nil, nil
    set("C_AddOns", {
        GetAddOnMetadata = function(addon, field) return addon == "Murloot" and field == "Version" and "9.8.7-rc.6" or nil end,
        LoadAddOn = function(addon)
            assert(addon == "Murloot_Data")
            session.loads = session.loads + 1
            local answer = options.answer or { true }
            -- The game runs the files at the first load only.
            if answer[1] and not session.ran then
                session.ran = true;
                (options.data or support.sample)()
            end
            return answer[1], answer[2]
        end,
    })
    set("C_Map", {
        GetMapInfo = function(map) return ({ [1436] = { name = "Westfall" }, [1433] = { name = "" } })[map] end,
        GetAreaInfo = function(area) return ({ [12] = "Elwynn Forest", [1581] = "The Deadmines" })[area] end,
    })
    frames.install(session)
    itemFunctions(session)
    for _, file in ipairs(support.files) do loadModule(file, session.ns) end
    local before = #session.frames
    MurlootDB = options.saved -- the game loads it after the files
    session.event("PLAYER_LOGIN")
    -- Before: the screen, the minimap, the game's options, the tooltip of a chat link and the frame that waits for the login.
    assert(before == 5 and #session.frames == 7, "only the minimap button and an empty page of the options are made at login")
    return session
end

-- What the window shows: every visible text, from top to bottom and left to right. frame: a part of it only.
function support.texts(frame)
    local found = {}
    local function read(object)
        if not object.shown then return end
        if object.kind == "FontString" and (object.text or "") ~= "" then
            local left, _ = object:span(1)
            local _, top = object:span(2)
            found[#found + 1] = { text = object.text, left = left, top = top }
        end
        for _, child in ipairs(object.children) do read(child) end
    end
    assert(frame:IsVisible())
    read(frame)
    table.sort(found, function(a, b)
        if math.abs(a.top - b.top) > 4 then return a.top > b.top end
        return a.left < b.left
    end)
    for place, text in ipairs(found) do found[place] = text.text end
    return found
end

-- The visible frame that shows this text.
function support.find(text, frame)
    for _, child in ipairs((frame or MurlootWindow).children) do
        if child.shown then
            if child.kind == "FontString" and child.text == text then return child.parent, child end
            local found, label = support.find(text, child)
            if found then return found, label end
        end
    end
end

-- The small data files made by names_test.py and drops_test.py.
function support.sample()
    dofile("tests/sample/Names.lua")
    dofile("tests/sample/Sources.lua")
    dofile("tests/sample/Drops.lua")
end

-- A session with the data already loaded.
function support.loaded(options)
    local session = support.login(options)
    assert(session.ns.Data.load())
    return session.ns, session
end

-- An id as in the data files, for made-up lines.
function support.code(id)
    local letters = ""
    for _ = 1, 4 do letters, id = string.char(65 + id % 26) .. letters, id // 26 end
    return letters
end

function support.equal(got, expected)
    if got ~= expected then error(("expected %s, got %s"):format(tostring(expected), tostring(got)), 2) end
end

return support
