-- The game's search field art around a text field, gold while the player types in it.
local _, ns = ...
local Theme = ns.Theme
local FieldArt = {}
ns.FieldArt = FieldArt
local SIDE, EDGE = 8, 6 -- of the border, in units; EDGE is 12 of the 40 rows of the art

-- Nine pieces cut by hand: stretched whole, the client also stretches the top and bottom border.
-- Gives a function that lights the border or not.
function FieldArt.draw(field)
    local lights = {}
    local across = { { "left", "LEFT", 0, "LEFT", SIDE }, { "middle", "LEFT", SIDE, "RIGHT", -SIDE }, { "right", "RIGHT", -SIDE, "RIGHT", 0 } }
    local down = { { "TOP", 0, "TOP", -EDGE, 0, .3 }, { "TOP", -EDGE, "BOTTOM", EDGE, .3, .7 }, { "BOTTOM", EDGE, "BOTTOM", 0, .7, 1 } }
    for _, column in ipairs(across) do
        local name, fromX, left, toX, right = column[1], column[2], column[3], column[4], column[5]
        for _, row in ipairs(down) do
            for level = 0, 1 do
                local piece = field:CreateTexture(nil, "BACKGROUND", nil, level)
                piece:SetAtlas("common-search-border-" .. name)
                piece:SetTexCoord(0, 1, row[5], row[6])
                piece:SetPoint("TOPLEFT", field, row[1] .. fromX, left, row[2])
                piece:SetPoint("BOTTOMRIGHT", field, row[3] .. toX, right, row[4])
                if level == 1 then -- the same piece again, as light
                    piece:SetBlendMode("ADD")
                    piece:SetVertexColor(Theme.rgb("title"))
                    piece:Hide()
                    lights[#lights + 1] = piece
                end
            end
        end
    end
    return function(lit)
        for _, light in ipairs(lights) do light:SetShown(lit) end
    end
end
