-- Fonts, colors and art of the WoW: Forever look, all of it the client's own.
local _, ns = ...
local Theme = {}
ns.Theme = Theme

local colors = {
    title = "FFD100", text = "FFFFFF", body = "EFE6D6", muted = "BCAA90", caption = "E8CFA5", faint = "8F7F69", off = "A08F77",
    line = "5E4D37", rule = "33281D", edge = "3F2A1A", strip = "21130B", list = "120D0A", side = "0E0A08",
    sheet = "090810", sheetEdge = "8B8B9B", field = "0A0705", world = "9A7A4C",
}

function Theme.rgb(name)
    local value = tonumber(colors[name], 16)
    return math.floor(value / 65536) / 255, math.floor(value / 256) % 256 / 255, value % 256 / 255
end

-- A text in the client's own font, on one line unless the caller lets it wrap.
function Theme.font(text, size, color)
    text:SetFont(GameFontNormal:GetFont(), size, "")
    text:SetShadowColor(0, 0, 0, 1)
    text:SetShadowOffset(1, -1)
    text:SetTextColor(Theme.rgb(color))
end
function Theme.label(parent, size, color, side)
    local label = parent:CreateFontString(nil, "ARTWORK")
    Theme.font(label, size, color)
    label:SetJustifyH(side or "LEFT")
    label:SetWordWrap(false)
    return label
end

function Theme.fill(parent, color, alpha, layer, level)
    local fill = parent:CreateTexture(nil, layer or "BACKGROUND", nil, level)
    local red, green, blue = Theme.rgb(color)
    fill:SetColorTexture(red, green, blue, alpha)
    return fill
end

-- Fills a frame and draws a thin line around it.
function Theme.box(frame, ground, line)
    Theme.fill(frame, line, 1, "BACKGROUND", 0):SetAllPoints()
    local inside = Theme.fill(frame, ground, 1, "BACKGROUND", 1)
    inside:SetPoint("TOPLEFT", 1, -1)
    inside:SetPoint("BOTTOMRIGHT", -1, 1)
end

-- Art stretched between edges that keep their size: the client's own edges, or these when the art has none.
function Theme.stretch(texture, atlas, left, top, right, bottom)
    texture:SetAtlas(atlas)
    local info = C_Texture.GetAtlasInfo(atlas)
    if not (info and info.sliceData) then texture:SetTextureSliceMargins(left, top, right, bottom) end
end

-- The window's stone, darker and browner than the game's grey one.
function Theme.stone(texture)
    texture:SetTexture("Interface\\FrameGeneral\\UI-Background-Rock", "REPEAT", "REPEAT")
    texture:SetHorizTile(true)
    texture:SetVertTile(true)
    texture:SetVertexColor(.72, .66, .6)
end

-- A place for an item: a picture in a thin edge of the rarity color. Painted by Items.
function Theme.icon(parent, size)
    local edge = parent:CreateTexture(nil, "ARTWORK", nil, 0)
    local picture = parent:CreateTexture(nil, "ARTWORK", nil, 1)
    edge:SetSize(size, size)
    picture:SetPoint("TOPLEFT", edge, 1, -1)
    picture:SetPoint("BOTTOMRIGHT", edge, -1, 1)
    picture:SetTexCoord(.07, .93, .07, .93) -- without the grey border inside the game's icons
    return { edge = edge, picture = picture }
end
