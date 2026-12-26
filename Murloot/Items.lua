-- Icon and rarity of an item, from the game. It may have to fetch an item first and says so with an event.
local _, ns = ...
local Items = {}
ns.Items = Items
local UNKNOWN = "Interface\\Icons\\INV_Misc_QuestionMark"
local waiting = {} -- item id -> true: asked, false: answered. An item is asked for once per session.

-- changed(id) runs when the game has answered, also when it does not know the item.
function Items.listen(changed)
    local events = CreateFrame("Frame")
    events:RegisterEvent("ITEM_DATA_LOAD_RESULT")
    events:SetScript("OnEvent", function(_, _, id)
        if not waiting[id] then return end -- asked by another addon
        waiting[id] = false
        changed(id)
    end)
end

-- Shows an item on an icon of Theme.icon and colors its name. White until the game knows the item.
function Items.paint(id, icon, name)
    local quality = C_Item.GetItemQualityByID(id)
    if not quality and waiting[id] == nil then
        waiting[id] = true -- before the call: the answer can come at once
        C_Item.RequestLoadItemDataByID(id)
    end
    local red, green, blue = 1, 1, 1
    if quality then red, green, blue = C_Item.GetItemQualityColor(quality) end
    icon.picture:SetTexture(C_Item.GetItemIconByID(id) or UNKNOWN)
    icon.edge:SetColorTexture(red, green, blue)
    if name then name:SetTextColor(red, green, blue) end
end
