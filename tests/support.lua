-- A fake client for the specs. Only what the addon may call exists here; anything else is an error.
local support = { files = { "Text", "Data", "Commands" } } -- the order of Murloot.toc, checked by modules_test.py

-- Starts a fresh session and loads the addon like the game at login. options: locale, answer = { loaded, reason }.
function support.login(options)
    options = options or {}
    local session = { chat = {}, loads = 0, ns = {} }
    SlashCmdList = {}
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
            return answer[1], answer[2]
        end,
    }
    for _, file in ipairs(support.files) do assert(loadfile("Murloot/" .. file .. ".lua"))("Murloot", session.ns) end
    return session
end

function support.equal(got, expected)
    if got ~= expected then error(("expected %s, got %s"):format(tostring(expected), tostring(got)), 2) end
end

return support
