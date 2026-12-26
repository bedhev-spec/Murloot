-- /murloot. Until the window exists, it loads the item data and says whether that worked.
local name, ns = ...
local Text, Data = ns.Text, ns.Data

SLASH_MURLOOT1 = "/murloot"
SlashCmdList.MURLOOT = function()
    local version = C_AddOns.GetAddOnMetadata(name, "Version")
    local loaded, reason = Data.load()
    if loaded then
        print(Text.ready:format(version))
    else
        reason = tostring(reason)
        print(Text.failed:format(version, _G["ADDON_" .. reason] or reason))
    end
end
