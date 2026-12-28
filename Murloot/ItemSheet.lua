-- The full sheet of an item, line by line as in the game's own tooltip. A long one scrolls.
local _, ns = ...
local Items, Theme = ns.Items, ns.Theme
local ItemSheet = {}
ns.ItemSheet = ItemSheet
local WIDTH, EDGE, GAP = 323, 8, 5 -- of the text; space above and below it, and after each line
local sheet, icon, scroll, text, data
local lines, used, height = {}, 0, 0

local function newLine()
    local left, right = Theme.label(text, #lines == 0 and 17 or 14, "text"), Theme.label(text, 14, "text", "RIGHT")
    left:SetWordWrap(true)
    left:SetSpacing(4)
    lines[#lines + 1] = { left = left, right = right }
    return lines[#lines]
end

local function addLine(leftText, leftColor, rightText, rightColor)
    used = used + 1
    local line = lines[used] or newLine()
    line.right:SetPoint("TOPRIGHT", 0, -height)
    line.right:SetText(rightText or "")
    line.right:SetTextColor((rightColor or NORMAL_FONT_COLOR):GetRGB())
    line.left:SetPoint("TOPLEFT", 0, -height)
    line.left:SetWidth(rightText and WIDTH - 12 - line.right:GetStringWidth() or WIDTH)
    line.left:SetText(leftText)
    line.left:SetTextColor((leftColor or NORMAL_FONT_COLOR):GetRGB())
    height = height + line.left:GetStringHeight() + GAP
end

-- Reads the sheet from the game and draws it. The name comes from our data when the game has no sheet.
function ItemSheet.show(id, name)
    data = C_TooltipInfo.GetItemByID(id)
    used, height = 0, 0
    for _, line in ipairs(data and data.lines or {}) do
        if line.leftText and line.leftText ~= "" then
            addLine(line.leftText, line.leftColor, line.rightText, line.rightColor)
        end
        if line.price then
            addLine(SELL_PRICE .. ": " .. MoneyFormatterUtil.FormatMoney(line.price, GameTooltipMoneyFormat), HIGHLIGHT_FONT_COLOR)
        end
    end
    if used == 0 then addLine(name, HIGHLIGHT_FONT_COLOR) end
    for place = used + 1, #lines do -- of a longer sheet before; what stands below may count as something to scroll
        for _, label in pairs(lines[place]) do
            label:SetText("")
            label:ClearAllPoints()
        end
    end
    text:SetHeight(height - GAP) -- without the last gap: rounding or a tall coin must not leave something to scroll
    Items.paint(id, icon)
end

-- Makes the sheet as high as its text, or this high.
function ItemSheet.fit(most) sheet:SetHeight(math.min(most, height + 2 * EDGE)) end
function ItemSheet.toTop() scroll:SetVerticalScroll(0) end

-- Gives the frame of the sheet. changed() runs when the game has more to say about the item shown.
function ItemSheet.create(parent, changed)
    icon = Theme.icon(parent, 42)
    icon.edge:SetPoint("TOPLEFT", 20, -12)
    sheet = CreateFrame("Frame", nil, parent)
    sheet:SetPoint("TOPLEFT", 73, -12)
    sheet:SetWidth(WIDTH + 22)
    Theme.box(sheet, "sheet", "sheetEdge")
    scroll = CreateFrame("ScrollFrame", nil, sheet)
    scroll:SetPoint("TOPLEFT", 11, -EDGE)
    scroll:SetPoint("BOTTOMRIGHT", -11, EDGE)
    text = CreateFrame("Frame", nil, scroll)
    text:SetSize(WIDTH, 1)
    scroll:SetScrollChild(text)
    scroll:EnableMouseWheel(true)
    local bar = CreateFrame("EventFrame", nil, sheet, "MinimalScrollBar")
    bar:SetPoint("TOPRIGHT", -2, -3)
    bar:SetPoint("BOTTOMRIGHT", -2, 3)
    ScrollUtil.InitScrollFrameWithScrollBar(scroll, bar)
    bar:SetHideIfUnscrollable(true)

    sheet:RegisterEvent("TOOLTIP_DATA_UPDATE")
    sheet:SetScript("OnEvent", function(_, _, instance)
        if data and sheet:IsVisible() and (not instance or instance == data.dataInstanceID) then changed() end
    end)
    return sheet, icon
end
