-- The text under the mouse.
local _, ns = ...
local Tip = {}
ns.Tip = Tip

-- read(frame) gives the text when the mouse comes, or nil for none. row: the button this frame lies on, which stays lit.
function Tip.attach(frame, read, row)
    frame:SetScript("OnEnter", function()
        if row then row:LockHighlight() end
        local text = read(frame)
        if not text then return end
        GameTooltip:SetOwner(frame, "ANCHOR_RIGHT")
        GameTooltip:SetText(text, .94, .9, .84, 1, true)
        GameTooltip:Show()
    end)
    frame:SetScript("OnLeave", function()
        if row then row:UnlockHighlight() end
        if GameTooltip:IsOwned(frame) then GameTooltip:Hide() end
    end)
end

-- A part of a row that has its own text and lets clicks through.
function Tip.area(row, read)
    local area = CreateFrame("Frame", nil, row)
    area:SetMouseClickEnabled(false)
    area:SetMouseMotionEnabled(true)
    Tip.attach(area, read, row.LockHighlight and row)
    return area
end
