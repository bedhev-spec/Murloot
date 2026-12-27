-- Fake frames for the specs: only the functions the addon may call, with places and sizes computed as the client does.
-- A name that starts with a capital and is not a function here is an error.
local frames = {}
local region, frame, texture, fontString, button, editBox, scrollFrame, scrollBox = {}, {}, {}, {}, {}, {}, {}, {}
local parents = { [frame] = region, [texture] = region, [fontString] = region, [button] = frame, [editBox] = frame,
    [scrollFrame] = frame, [scrollBox] = frame }
local session

local function lookup(class, name)
    while class do
        if class[name] ~= nil then return class[name] end
        class = parents[class]
    end
end
local function make(class, parent, kind)
    local object = { kind = kind, parent = parent, shown = true, points = {}, children = {}, alpha = 1 }
    setmetatable(object, { __index = function(_, name)
        local found = lookup(class, name)
        if found == nil and name:find("^%u") and name ~= "LockHighlight" then error("no function " .. name .. " on " .. kind, 2) end
        return found
    end })
    if parent then parent.children[#parent.children + 1] = object end
    return object
end

-- Places -------------------------------------------------------------------------------------------------------------
local sides = { TOPLEFT = { 0, 1 }, TOP = { .5, 1 }, TOPRIGHT = { 1, 1 }, LEFT = { 0, .5 }, CENTER = { .5, .5 }, RIGHT = { 1, .5 },
    BOTTOMLEFT = { 0, 0 }, BOTTOM = { .5, 0 }, BOTTOMRIGHT = { 1, 0 } }

function region:SetPoint(point, a, b, c, d)
    local target, targetPoint, x, y = self.parent, point, 0, 0
    if type(a) == "table" then
        target = a
        if type(b) == "string" then targetPoint, x, y = b, c or 0, d or 0 else x, y = b or 0, c or 0 end
    elseif a then
        x, y = a, b
    end
    assert(sides[point] and sides[targetPoint] and type(x) == "number" and type(y) == "number", "wrong SetPoint")
    self.points[point] = { target = target, side = sides[targetPoint], x = x, y = y }
end
function region:ClearAllPoints() self.points, self.center = {}, nil end
function region:SetAllPoints(target)
    self.points = {}
    self:SetPoint("TOPLEFT", target or self.parent, "TOPLEFT")
    self:SetPoint("BOTTOMRIGHT", target or self.parent, "BOTTOMRIGHT")
end

-- The two ends along one axis, from the points and the size. Two points on one side must agree.
local function ends(self, axis, size)
    local found = {}
    for point, place in pairs(self.points) do
        local low, high = place.target:span(axis)
        local at = low + (high - low) * place.side[axis] + (axis == 1 and place.x or place.y)
        local mine = sides[point][axis]
        assert(not found[mine] or math.abs(found[mine] - at) < .01, "two points of a frame do not agree")
        found[mine] = at
    end
    if found[0] and found[1] then return found[0], found[1] end
    assert(size, "a " .. self.kind .. " has no size")
    local low = found[0] or found[1] and found[1] - size or found[.5] and found[.5] - size / 2
    assert(low, "a " .. self.kind .. " has no place")
    assert(not found[.5] or math.abs(low + size / 2 - found[.5]) < .01, "two points of a frame do not agree")
    return low, low + size
end
-- axis 1: from the left, 2: from the bottom. In the units of the window; the scale only matters to the window itself.
function region:span(axis) return ends(self, axis, self:size(axis)) end
function region:size(axis) return axis == 1 and self.width or axis == 2 and self.height or nil end
function region:SetWidth(width) self.width = assert(width >= 0 and width) end
function region:SetHeight(height) self.height = assert(height >= 0 and height) end
function region:SetSize(width, height)
    self:SetWidth(width)
    self:SetHeight(height)
end
-- Two opposite sides decide a size; without them it is the one that was set.
local function extent(self, axis)
    local both = {}
    for point in pairs(self.points) do both[sides[point][axis]] = true end
    if self:size(axis) and not (both[0] and both[1]) then return self:size(axis) end
    local low, high = self:span(axis)
    return high - low
end
function region:GetWidth() return extent(self, 1) end
function region:GetHeight() return extent(self, 2) end

-- Shown and hidden ---------------------------------------------------------------------------------------------------
function region:IsShown() return self.shown end
function region:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
local function tell(self, script)
    if self.scripts and self.scripts[script] then self.scripts[script](self) end
    if script == "OnHide" then
        if self.focused then self:ClearFocus() end
        if self.hovered then self:leave() end
    end
    for _, child in ipairs(self.children) do
        if child.shown then tell(child, script) end
    end
end
function region:SetShown(shown)
    assert(type(shown) == "boolean", "SetShown takes true or false")
    if self.shown == shown then return end
    local before = self:IsVisible()
    self.shown = shown
    if self:IsVisible() ~= before then tell(self, shown and "OnShow" or "OnHide") end
end
function region:Show() self:SetShown(true) end
function region:Hide() self:SetShown(false) end
function region:SetAlpha(alpha)
    assert(alpha >= 0 and alpha <= 1)
    self.alpha = alpha
end

-- Textures and texts -------------------------------------------------------------------------------------------------
function texture:SetTexture(file) self.file = file end
function texture:SetAtlas(atlas)
    assert(frames.atlases[atlas], "unknown atlas " .. tostring(atlas))
    self.atlas = atlas
end
function texture:SetColorTexture(r, g, b, a)
    assert(r and g and b)
    self.color = { r, g, b, a or 1 }
end
for _, name in ipairs({ "SetTexCoord", "SetTextureSliceMargins", "SetHorizTile", "SetVertTile", "SetBlendMode", "SetVertexColor",
    "SetDrawLayer" }) do
    texture[name] = function(self, value) self[name:lower()] = value end
end

local function letters(text) return select(2, text:gsub("[^\128-\191]", "")) end
local function plain(text) return (text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|H.-|h(.-)|h", "%1")) end
function fontString:SetFont(file, size, flags)
    assert(file and size and flags)
    self.fontSize = size
end
function fontString:SetTextColor(r, g, b) self.color = { assert(r), assert(g), assert(b) } end
function fontString:SetText(text)
    assert(self.fontSize, "text without a font")
    self.text = tostring(text or "")
end
function fontString:GetText() return self.text end
function fontString:SetWordWrap(wrap) self.wrap = wrap end
function fontString:SetSpacing(spacing) self.spacing = spacing end
function fontString:SetJustifyH(side) self.side = side end
function fontString:SetShadowColor() end
function fontString:SetShadowOffset() end
function fontString:GetUnboundedStringWidth() return letters(plain(self.text or "")) * self.fontSize * .5 end
function fontString:GetStringWidth()
    local width = self:GetUnboundedStringWidth()
    return self.width and math.min(width, self.width) or width
end
function fontString:GetStringHeight()
    local count = 0
    for line in ((self.text or "") .. "\n"):gmatch("(.-)\n") do
        local width = letters(plain(line)) * self.fontSize * .5
        count = count + (self.wrap and self.width and math.max(1, math.ceil(width / self.width)) or 1)
    end
    return count * self.fontSize + (count - 1) * (self.spacing or 0)
end
function fontString:IsTruncated() return not self.wrap and self.width ~= nil and self:GetUnboundedStringWidth() > self.width end
function fontString:size(axis)
    if axis == 1 then return self.width or self:GetUnboundedStringWidth() end
    return self.height or self:GetStringHeight()
end

-- Frames -------------------------------------------------------------------------------------------------------------
function frame:CreateTexture(name, layer, template, level)
    assert(name == nil and template == nil)
    local made = make(texture, self, "Texture")
    made.layer, made.level = layer or "ARTWORK", level or 0
    return made
end
function frame:CreateFontString(name, layer, font)
    assert(name == nil and (font == nil or frames.fonts[font]), "unknown font")
    local made = make(fontString, self, "FontString")
    made.fontSize = frames.fonts[font]
    made.layer, made.level = layer or "ARTWORK", 0
    return made
end
function frame:SetScript(name, run)
    local kind = frames.scripts[name]
    assert(kind == "any" or kind == self.kind, "no script " .. name .. " on a " .. self.kind)
    self.scripts[name] = run
end
function frame:RegisterEvent(name)
    assert(frames.events[name], "unknown event " .. name)
    self.events[name] = true
end
function frame:UnregisterEvent(name) self.events[name] = nil end
-- Runs after the client's own script, which has nothing to do here.
function frame:HookScript(name, run)
    assert(not self.scripts[name], "hooked twice")
    self:SetScript(name, run)
end
function frame:SetFrameLevel(level) self.frameLevel = level end
function frame:GetFrameLevel() return self.frameLevel or 1 end
function frame:SetScale(scale) self.scale = scale end
function frame:GetScale() return self.scale or 1 end
function frame:GetEffectiveScale() return self:GetScale() * (self.parent and self.parent:GetEffectiveScale() or 1) end
function frame:GetCenter()
    if self.center then return self.center[1], self.center[2] end
    local left, right = self:span(1)
    local bottom, top = self:span(2)
    return (left + right) / 2, (bottom + top) / 2
end
for _, name in ipairs({ "SetFrameStrata", "SetToplevel", "SetMovable", "SetClampedToScreen", "EnableMouse", "RegisterForDrag",
    "SetUserPlaced", "Raise", "SetMouseClickEnabled", "SetMouseMotionEnabled", "EnableMouseWheel" }) do
    frame[name] = function(self, value) self[name:lower()] = value == nil or value end
end
function frame:StartMoving()
    assert(self.setmovable, "the frame cannot move")
    self.moves, self.setuserplaced = true, true -- the game also takes the place for its own file
end
function frame:StopMovingOrSizing() self.moves = false end
function frame:IsMouseOver()
    local under = session.mouse
    while under and under ~= self do under = under.parent end
    return under ~= nil
end
-- What the player does with the mouse. Moving gives the frame another anchor.
function frame:drag(x, y)
    assert(self.enablemouse and self.registerfordrag == "LeftButton", "the frame cannot be dragged")
    self.scripts.OnDragStart(self)
    assert(self.moves)
    self:ClearAllPoints()
    self:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x - self.width / 2, y + self.height / 2)
    self.center = { x, y }
end
local function press(on)
    session.mouse = on
    session.event("GLOBAL_MOUSE_DOWN", "LeftButton")
end
function frame:enter()
    assert(self:IsVisible())
    assert(self.kind == "Button" or self.enablemouse or self.setmousemotionenabled, "the mouse goes through this frame")
    self.hovered = true
    if self.scripts.OnEnter then self.scripts.OnEnter(self) end
end
function frame:leave()
    self.hovered = nil
    if self.scripts.OnLeave then self.scripts.OnLeave(self) end
end
function button:click()
    assert(self:IsVisible(), "click on a hidden button")
    press(self)
    self.scripts.OnClick(self)
end
for _, name in ipairs({ "SetNormalAtlas", "SetPushedAtlas", "SetHighlightAtlas" }) do
    button[name] = function(self, atlas)
        assert(frames.atlases[atlas], "unknown atlas " .. tostring(atlas))
        self[name:lower()] = atlas
    end
end
function button:SetText(text) self.text = text end
function button:GetTextWidth() return letters(self.text) * 6 end
function button:SetNormalTexture(file) self.normal = file end
function button:SetHighlightTexture(file, blend)
    assert(blend == "ADD")
    self.light = self.light or make(texture, self, "Texture")
    self.light:SetTexture(file)
end
function button:GetHighlightTexture() return self.light end
function button:LockHighlight() self.locked = true end
function button:UnlockHighlight() self.locked = nil end

for name, value in pairs(fontString) do
    if name:find("^SetFont") or name:find("^SetShadow") or name == "SetTextColor" then editBox[name] = value end
end
function editBox:SetAutoFocus(on) self.autoFocus = on end
function editBox:GetText() return self.text or "" end
local function changed(self, typed)
    local function run() if self.scripts.OnTextChanged then self.scripts.OnTextChanged(self, typed) end end
    if session.options.lateText then C_Timer.After(0, run) else run() end -- the client may tell it on the next frame
end
function editBox:SetText(text)
    self.highlighted = nil
    if self.text == text then return end
    self.text = text
    changed(self, false)
end
function editBox:HighlightText(from, to) self.highlighted = from == nil or from ~= to end
function editBox:SetFocus()
    assert(self:IsVisible(), "focus on a hidden field")
    self.focused = true
    if self.scripts.OnEditFocusGained then self.scripts.OnEditFocusGained(self) end
end
function editBox:ClearFocus()
    if not self.focused then return end
    self.focused = nil
    if self.scripts.OnEditFocusLost then self.scripts.OnEditFocusLost(self) end
end
function editBox:typed(text) -- the player types
    assert(self.focused, "typing in a field without focus")
    self.text = text
    changed(self, true)
end
function editBox:press(key) self.scripts["On" .. key .. "Pressed"](self) end

function scrollFrame:SetScrollChild(child)
    self.child, self.offset = child, 0
    child:SetPoint("TOPLEFT", self, "TOPLEFT")
end
function scrollFrame:SetVerticalScroll(offset) self.offset = offset end
function scrollFrame:GetVerticalScrollRange() -- everything that has a place in the child counts, even an empty text
    local low, top = self.child:span(2)
    for _, part in ipairs(self.child.children) do
        if part.shown and next(part.points) then low = math.min(low, (part:span(2))) end
    end
    return math.max(0, top - low - self:GetHeight())
end
function frame:SetHideIfUnscrollable(hide)
    assert(self.template == "MinimalScrollBar")
    self.hides = hide
end

-- The game's scrolling list: rows come from a pool. Every row on screen starts again when the first or the last line on
-- screen changes, and at each new provider. A list can also follow its size while it is hidden.
local function arrange(box, again)
    local view, wanted = box.view, {}
    if not box.count then return end -- no lines yet
    local first = box.first or 1
    local last = math.min(box.count or 0, first - 1 + math.ceil(box:GetHeight() / view.extent))
    again = again or first ~= box.from or last ~= box.to
    box.from, box.to = first, last
    for index, row in pairs(box.rows) do
        if index < first or index > last then
            box.rows[index] = nil
            row:Hide()
            row:ClearAllPoints()
            box.pool[#box.pool + 1] = row
        end
    end
    for index = first, last do
        local row = box.rows[index] or table.remove(box.pool) or CreateFrame(view.kind, nil, box)
        box.rows[index] = row
        row:SetPoint("TOPLEFT", 0, -(index - first) * view.extent)
        row:SetPoint("TOPRIGHT", 0, -(index - first) * view.extent)
        row:SetHeight(view.extent)
        row:Show()
    end
    box.busy = true
    for index = first, again and last or 0 do view.start(box.rows[index], index) end
    box.busy = false
end
-- The game draws the new lines at the old place, and only then goes to the top.
function scrollBox:SetDataProvider(provider)
    assert(not self.busy, "the list changes while its rows are drawn")
    local screen = math.floor(self:GetHeight() / self.view.extent)
    self.count, self.first = provider.count, math.max(1, math.min(self.first or 1, provider.count + 1 - screen))
    arrange(self, true)
    self.first = 1
    arrange(self)
end
function scrollBox:FlushDataProvider()
    assert(not self.busy, "the list changes while its rows are drawn")
    self.count, self.first = 0, 1
    arrange(self)
end
function scrollBox:SetShown(shown)
    region.SetShown(self, shown)
    arrange(self)
end
function scrollBox:ForEachFrame(run)
    local shown = {}
    for index in pairs(self.rows) do shown[#shown + 1] = index end
    table.sort(shown)
    for _, index in ipairs(shown) do
        if run(self.rows[index], index) then return end
    end
end
function scrollBox:scrollTo(first)
    self.first = first
    arrange(self)
end

-- The client ---------------------------------------------------------------------------------------------------------
frames.events = { PLAYER_LOGIN = true, INPUT_DEVICE_INTERFACE_TRANSITION = true, ITEM_DATA_LOAD_RESULT = true, TOOLTIP_DATA_UPDATE = true, GLOBAL_MOUSE_DOWN = true }
frames.scripts, frames.atlases = { OnClick = "Button" }, {} -- the only kind of frame that has the script, or "any"
for name in ("OnShow OnHide OnEnter OnLeave OnEvent OnDragStart OnDragStop OnUpdate OnSizeChanged"):gmatch("%S+") do frames.scripts[name] = "any" end
for name in ("OnTextChanged OnEnterPressed OnEscapePressed OnEditFocusGained OnEditFocusLost"):gmatch("%S+") do
    frames.scripts[name] = "EditBox"
end
frames.fonts = { GameFontNormalHuge = 20, GameFontHighlightMedium = 14, GameFontHighlight = 12, GameFontDisable = 12 }
-- Seen in the client, or used by its own search fields.
for name in ([[common-search-border-left common-search-border-middle common-search-border-right common-search-magnifyingglass
    common-search-clearbutton RedButton-Exit RedButton-exit-pressed RedButton-Highlight Legacy-Tree-Frame-divider-Vertical
    Legacy-Challenge-Left-Sub-Tab Legacy-Challenge-Left-Sub-Tab-selected checkbox-minimal checkmark-minimal
    nameplates-icon-elite-gold nameplates-icon-elite-silver]]):gmatch("%S+") do frames.atlases[name] = true end

local kinds = { Frame = frame, EventFrame = frame, Button = button, EditBox = editBox, ScrollFrame = scrollFrame }
local templates = { WowScrollBoxList = "Frame", MinimalScrollBar = "EventFrame", UIPanelButtonTemplate = "Button" }

-- Puts the functions of the client that make and join frames in _G. new: the session of support.lua.
function frames.install(new)
    session = new
    session.frames, session.timers, session.now = {}, {}, 0
    local function set(name, value) rawset(_G, name, value) end
    set("CreateFrame", function(kind, name, parent, template)
        assert(kinds[kind], "unknown frame type " .. tostring(kind))
        assert(template == nil or templates[template] == kind, "unknown template " .. tostring(template))
        local made = make(template == "WowScrollBoxList" and scrollBox or kinds[kind], parent, kind)
        made.scripts, made.events, made.template, made.rows, made.pool = {}, {}, template, {}, {}
        if template == "MinimalScrollBar" then made.width = 8 end
        if name then
            assert(name == "MurlootWindow", "new global " .. name)
            set(name, made)
        end
        session.frames[#session.frames + 1] = made
        return made
    end)
    set("MurlootWindow", nil)
    set("UIParent", CreateFrame("Frame"))
    UIParent:SetSize(table.unpack(session.options.screen or { 1365, 768 }))
    function UIParent:span(axis) return 0, self:size(axis) end
    set("Minimap", CreateFrame("Frame", nil, UIParent))
    Minimap:SetSize(200, 200)
    Minimap:SetPoint("CENTER", UIParent, "BOTTOMLEFT", 1200, 600)
    Minimap:SetScale(session.options.mapScale or 1)
    set("GetCursorPosition", function() return session.cursor[1], session.cursor[2] end)
    set("UISpecialFrames", {})
    set("GameFontNormal", { GetFont = function() return "Fonts\\FRIZQT__.TTF", 12, "" end })
    set("NineSliceUtil", { ApplyLayoutByName = function(made, layout)
        assert(layout == "PortraitFrameTemplate")
        made.border = layout
    end })
    set("C_Texture", { GetAtlasInfo = function(atlas) return frames.atlases[atlas] and { width = 1, height = 1 } or nil end })
    set("C_Timer", {
        NewTimer = function(delay, run)
            local timer = { at = session.now + delay, run = run }
            function timer.Cancel(self) self.run = nil end
            session.timers[#session.timers + 1] = timer
            return timer
        end,
        After = function(delay, run) C_Timer.NewTimer(delay, run) end,
    })
    set("CreateScrollBoxListLinearView", function()
        local view = {}
        function view:SetElementExtent(extent) self.extent = extent end
        function view:SetElementInitializer(kind, start) self.kind, self.start = kind, start end
        return view
    end)
    set("CreateIndexRangeDataProvider", function(count) return { count = count } end)
    set("ScrollUtil", {
        InitScrollBoxListWithScrollBar = function(box, bar, view)
            assert(bar.template == "MinimalScrollBar")
            box.view = view
        end,
        InitScrollFrameWithScrollBar = function(scroll, bar)
            assert(scroll.kind == "ScrollFrame" and bar.template == "MinimalScrollBar")
        end,
    })
    -- The game's options. session.option: the page of the addon.
    set("Settings", {
        RegisterCanvasLayoutCategory = function(page, name) return { page = page, name = name } end,
        RegisterAddOnCategory = function(category)
            assert(not session.option, "two pages")
            session.option = category
        end,
    })
    set("SettingsPanel", CreateFrame("Frame", nil, UIParent))
    SettingsPanel:Hide()
    function session.openOptions()
        local page = session.option.page
        page.parent, page.shown = SettingsPanel, true
        page:SetSize(640, 560)
        page:SetPoint("CENTER", UIParent, "CENTER")
        SettingsPanel.children[1] = page
        SettingsPanel:Show()
    end
    set("Enum", { InputDeviceInterfaceType = { Mkb = 0, Gamepad = 1 } })
    set("C_InputInterfaceStyle", { GetCurrentStyle = function() return session.gamepad and 1 or 0 end })
    local tip = { text = nil }
    function tip:SetOwner(owner, side) self.owner, self.side, self.text = owner, side, nil end
    function tip:SetText(text, r, g, b, a, wrap)
        assert(r and g and b and a and wrap ~= nil)
        self.text = text
    end
    function tip:Show() end
    function tip:Hide() self.owner, self.text = nil, nil end
    function tip:IsOwned(owner) return self.owner == owner end
    function tip:IsVisible() return self.owner ~= nil end
    set("GameTooltip", tip)
    set("ItemRefTooltip", CreateFrame("Frame", nil, UIParent)) -- stays open after a click on a chat link
    ItemRefTooltip:Hide()
    -- item = { name, id } or "refused" on a tooltip: what the game shows there.
    set("TooltipUtil", { GetDisplayedItem = function(shown)
        assert(rawget(shown, "item") ~= "refused", "attempt to compare a secret value")
        local item = rawget(shown, "item")
        if item then return item[1], "link", item[2] end
    end })

    -- Lets time pass: each due timer runs at its own time, then the lists follow their new sizes.
    function session.wait(seconds)
        local stop, runs = session.now + (seconds or 0), 0
        while true do
            local next
            for index, timer in ipairs(session.timers) do
                if timer.at <= stop + 1e-9 and (not next or timer.at < session.timers[next].at) then next = index end
            end
            if not next then break end
            runs = runs + 1
            assert(runs < 100, "the timers never end")
            local timer = table.remove(session.timers, next)
            session.now = math.max(session.now, timer.at)
            if timer.run then timer.run() end
        end
        session.now = math.max(session.now, stop)
        for _, made in ipairs(session.frames) do
            if made.template == "WowScrollBoxList" then arrange(made) end
        end
    end
    -- One picture on the screen: every visible frame that wants to know is told.
    function session.draw()
        for _, made in ipairs(session.frames) do
            if made.scripts.OnUpdate and made:IsVisible() then made.scripts.OnUpdate(made, .02) end
        end
    end
    session.press = press -- the mouse on a frame, or on the game world
    function session.event(name, ...)
        for _, made in ipairs(session.frames) do
            if made.events[name] then made.scripts.OnEvent(made, name, ...) end
        end
    end
end

return frames
