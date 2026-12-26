-- A fake client for the specs. Only what the addon may call exists here; anything else is an error.
local support = { files = { "Text", "Format", "Fold", "Lines", "Data", "Names", "Drops", "Search", "Places", "ChatList",
    "Commands" } } -- the order of Murloot.toc, checked by modules_test.py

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

-- The addon may create these globals only.
setmetatable(_G, { __newindex = function(_, name, value)
    assert(support.globals[name], "new global " .. tostring(name))
    rawset(_G, name, value)
end })
support.globals = { SLASH_MURLOOT1 = true, SlashCmdList = true, ADDON_DISABLED = true, GetLocale = true, C_AddOns = true,
    C_Map = true, MurlootNames = true, MurlootDrops = true }

-- Starts a fresh session and loads the addon like the game at login.
-- options: locale, answer = { loaded, reason }, data = function that does what the files of Murloot_Data do.
function support.login(options)
    options = options or {}
    local session = { chat = {}, loads = 0, ns = {} }
    SlashCmdList, MurlootNames, MurlootDrops = {}, nil, nil
    ADDON_DISABLED = "Disabled"
    function GetLocale() return options.locale or "enUS" end
    function print(text) session.chat[#session.chat + 1] = text end
    C_AddOns = {
        GetAddOnMetadata = function(addon, field)
            assert(addon == "Murloot" and field == "Version")
            return "1.2.3"
        end,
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
    }
    C_Map = {
        GetMapInfo = function(map) return ({ [1436] = { name = "Westfall" }, [1433] = { name = "" } })[map] end,
        GetAreaInfo = function(area) return ({ [12] = "Elwynn Forest" })[area] end,
    }
    for _, file in ipairs(support.files) do loadModule(file, session.ns) end
    return session
end

-- The small data files made by names_test.py and drops_test.py.
function support.sample()
    dofile("tests/sample/Names.lua")
    dofile("tests/sample/Drops.lua")
end

-- A session with the data already loaded.
function support.loaded(options)
    local session = support.login(options)
    assert(session.ns.Data.load())
    return session.ns, session
end

function support.equal(got, expected)
    if got ~= expected then error(("expected %s, got %s"):format(tostring(expected), tostring(got)), 2) end
end

return support
