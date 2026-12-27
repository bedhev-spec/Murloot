-- What the player chose, kept by the game between sessions and shared by all characters.
local _, ns = ...
local Saved = {}
ns.Saved = Saved

-- One table of MurlootDB, made new when it is missing or damaged. Read when needed: at login it is not loaded yet.
local function part(name)
    if type(MurlootDB) ~= "table" then MurlootDB = {} end
    if type(MurlootDB[name]) ~= "table" then MurlootDB[name] = {} end
    return MurlootDB[name]
end

-- Whether a group of mobs is switched off. Only those are saved, so a new group starts shown.
function Saved.hides(group) return part("hidden")[group] == true end
function Saved.toggle(group) part("hidden")[group] = not Saved.hides(group) or nil end

-- The middle of the window, from the middle of the screen.
function Saved.position()
    local x, y = part("position").x, part("position").y
    if type(x) ~= "number" or type(y) ~= "number" then return 0, 0 end
    return x, y
end
function Saved.setPosition(x, y) part("position").x, part("position").y = x, y end

-- Where the button stands around the minimap, in degrees from the right. The start leaves room for WhoWho (225) and Murgold (200).
function Saved.angle()
    local angle = part("minimap").angle
    return type(angle) == "number" and angle or 175
end
function Saved.setAngle(angle) part("minimap").angle = angle end
