-- The three switches over the mob list: elite, rare and dungeon mobs, each shown or hidden.
local _, ns = ...
local Text, Format, Saved, MobFilter = ns.Text, ns.Format, ns.Saved, ns.MobFilter
local Theme, Tip = ns.Theme, ns.Tip
local MobSwitches = {}
ns.MobSwitches = MobSwitches
local GAP, CHECK, DRAGON = 14, 16, 16
local dragons = { elite = "gold", rare = "silver" }
local buttons, item = {}, nil

local function paint(button)
    local shown = not Saved.hides(button.group)
    button.mark:SetShown(shown)
    button.label:SetTextColor(Theme.rgb(shown and "body" or "off"))
    if button.dragon then button.dragon:SetAlpha(shown and 1 or .45) end
end

-- The check art is centred on its box and a little larger.
local function check(button, atlas, level)
    local texture = button:CreateTexture(nil, "ARTWORK", nil, level)
    texture:SetAtlas(atlas)
    texture:SetSize(20, 19)
    texture:SetPoint("CENTER", button, "LEFT", CHECK / 2, 0)
    return texture
end

local function create(parent, group, changed)
    local button = CreateFrame("Button", nil, parent)
    local width = CHECK + 4
    button.group = group
    check(button, "checkbox-minimal", 0)
    button.mark = check(button, "checkmark-minimal", 2)
    local light = check(button, "checkbox-minimal", 1)
    light:SetDrawLayer("HIGHLIGHT")
    light:SetBlendMode("ADD")
    light:SetAlpha(.35)
    if dragons[group] then
        button.dragon = MobSwitches.dragon(button, dragons[group])
        button.dragon:SetPoint("LEFT", width, 0)
        width = width + DRAGON + 4
    end
    button.label = Theme.label(button, 12, "body")
    button.label:SetPoint("LEFT", width, 0)
    button.label:SetText(Text[group])
    button:SetSize(width + button.label:GetStringWidth(), 26)
    button:SetScript("OnClick", function()
        Saved.toggle(group)
        paint(button)
        changed()
    end)
    Tip.attach(button, function()
        return Text[group .. "Tip"] .. "\n" .. Text.here:format(Format.number(MobFilter.size(item, group)), Format.number(#item.codes))
    end)
    return button
end

-- The dragon of the game's portraits: gold for elite and boss, silver for rare.
function MobSwitches.dragon(parent, metal)
    local dragon = parent:CreateTexture(nil, "ARTWORK")
    dragon:SetAtlas("nameplates-icon-elite-" .. metal)
    dragon:SetSize(DRAGON, DRAGON)
    return dragon
end

-- item: from Drops.item, never nil.
function MobSwitches.show(shown) item = shown end

-- changed() runs after a click.
function MobSwitches.create(parent, changed)
    local left = 0
    for _, group in ipairs(MobFilter.groups) do
        local button = create(parent, group, changed)
        button:SetPoint("LEFT", left, 0)
        left = left + button:GetWidth() + GAP
        buttons[#buttons + 1] = button
        paint(button)
    end
end
