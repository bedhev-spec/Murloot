-- At login the saved choices are there, so the ways into the window can be made. The window itself waits for its first opening.
local _, ns = ...
local MinimapButton = ns.MinimapButton

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", MinimapButton.create)
