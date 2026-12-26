-- A long list of equal rows in the game's own scrolling list: it makes the rows that fit on screen and uses them again.
local _, ns = ...
local ScrollList = {}
ns.ScrollList = ScrollList

-- build(row) runs once for each new row, paint(row, index) each time a row gets a line of the list.
-- place: where the list goes in its parent: left, top, bottom and width. The scroll bar stands to its right.
function ScrollList.create(parent, kind, height, place, build, paint)
    local box = CreateFrame("Frame", nil, parent, "WowScrollBoxList")
    box:SetPoint("TOPLEFT", place.left, -place.top)
    box:SetPoint("BOTTOMLEFT", place.left, place.bottom)
    box:SetWidth(place.width)
    local bar = CreateFrame("EventFrame", nil, parent, "MinimalScrollBar")
    bar:SetPoint("TOPLEFT", box, "TOPRIGHT", place.gap, 0)
    bar:SetPoint("BOTTOMLEFT", box, "BOTTOMRIGHT", place.gap, 0)

    local view = CreateScrollBoxListLinearView()
    view:SetElementExtent(height)
    view:SetElementInitializer(kind, function(row, index)
        if not row.built then
            row.built = true
            build(row)
        end
        paint(row, index)
    end)
    ScrollUtil.InitScrollBoxListWithScrollBar(box, bar, view)

    local list = {}
    -- The caller changes its data first: this paints the first rows at once. Emptied before, because the game would paint
    -- the new lines at the old place too.
    function list.show(count)
        box:FlushDataProvider()
        box:SetDataProvider(CreateIndexRangeDataProvider(count))
    end
    -- Paints the rows on screen again, without moving the list.
    function list.repaint()
        box:ForEachFrame(function(row, index) paint(row, index) end) -- a returned value would stop it
    end
    function list.setShown(shown)
        box:SetShown(shown)
        bar:SetShown(shown)
    end
    return list
end
