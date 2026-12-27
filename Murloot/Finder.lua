-- Opens the window and joins its parts: typed text -> results -> the chosen item.
local _, ns = ...
local Text, Format, Data, Search = ns.Text, ns.Format, ns.Data, ns.Search
local Items, Soon, Theme, Window = ns.Items, ns.Soon, ns.Theme, ns.Window
local SearchBox, ResultList, Detail = ns.SearchBox, ns.ResultList, ns.Detail
local Finder = {}
ns.Finder = Finder
local window, foot, failure, chosen
local dated = false -- the line at the bottom is written
local sheetChanged = false

local function choose(result)
    chosen = result
    ResultList.select(result and result.code)
    Detail.show(result)
end

-- What the list says instead of results, and the number of items for the head of the window.
local function answer(results)
    if failure then return failure, "" end
    if not results then return Text.start, "" end
    if results.total > #results then return nil, Text.many:format(Format.number(#results)) end
    return Text.none, Format.count(results.total, Text.itemOne, Text.items)
end

local function search(typed)
    local results = not failure and Search.find(typed) or nil
    local stays = false
    for _, result in ipairs(results or {}) do stays = stays or chosen ~= nil and result.code == chosen.code end
    if results and results.link then choose(results[1]) elseif chosen and not stays then choose(nil) end
    local reason, count = answer(results)
    ResultList.show(results, reason)
    SearchBox.showCount(count)
end

-- Paints again what the game has just answered for, once per frame at most.
local redraw = Soon.once(function()
    if not window:IsVisible() then return end -- opening it paints everything
    local stale = sheetChanged
    sheetChanged = false -- before reading the sheet: the game can have more to say during that
    ResultList.repaint()
    if stale then Detail.refresh() end
end)

local function build()
    local head, list, side, bottom
    window, head, list, side, bottom = Window.create(function()
        ResultList.repaint()
        Detail.refresh()
    end)
    SearchBox.create(head, search)
    ResultList.create(list, choose)
    Detail.create(side, function()
        sheetChanged = true
        redraw()
    end)
    foot = Theme.label(bottom, 12, "muted")
    foot:SetPoint("LEFT", 20, -1)
    Items.listen(function(id)
        if not window:IsVisible() then return end
        sheetChanged = sheetChanged or id == Detail.id()
        redraw()
    end)
end

-- Why there is no item data, or nil when it is there.
local function load()
    local loaded, reason = Data.load()
    if loaded then return nil end
    return reason and Text.failed:format(_G["ADDON_" .. reason] or reason) or Text.damaged
end

-- Opens the window, with this item name when there is one. Without the item data it says why, and opening it again tries again.
function Finder.open(typed)
    if not window then build() end
    local before = failure
    failure = load()
    if not failure and not dated then
        dated = true
        foot:SetText(Text.foot:format(Format.day(Data.drops.day), Format.number(Data.mobs())))
    end
    if typed:find("%S") then SearchBox.type(typed) end
    window:Show()
    window:Raise()
    SearchBox.refresh(failure ~= before)
    if not typed:find("%S") then SearchBox.focus() end
end
