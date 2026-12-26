-- /murloot and an item name or link.
local name, ns = ...
local Text, Data, ChatList = ns.Text, ns.Data, ns.ChatList

SLASH_MURLOOT1 = "/murloot"
SlashCmdList.MURLOOT = function(typed)
    local version = C_AddOns.GetAddOnMetadata(name, "Version")
    if not typed:find("%S") then return print(Text.usage:format(version)) end
    local loaded, reason = Data.load()
    if loaded then
        ChatList.show(typed)
    elseif reason then
        print(Text.failed:format(version, _G["ADDON_" .. reason] or reason))
    else
        print(Text.damaged:format(version))
    end
end
