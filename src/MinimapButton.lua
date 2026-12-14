local _, ns = ...

-- The round button on the minimap edge (game code). A click opens the
-- settings window; dragging moves it around the minimap. Built plain, with
-- the game's own textures and no library. Where it sits is pure maths in
-- Core.lua. See PRD.md section 3.9.

local Core = ns.Core

local MinimapButton = {}
ns.MinimapButton = MinimapButton

local ICON = "Interface\\Icons\\INV_Thanksgiving_Turkey" -- Slow-Roasted Turkey
-- A global name, and one with "MinimapButton" in it, is how addons that
-- gather minimap buttons into a bar (MinimapButtonButton and the like) find
-- a button; they skip frames without a name.
local FRAME_NAME = "FeelingPeckishMinimapButton"
local EDGE_GAP = 5 -- how far outside the minimap's edge the button's centre sits

local button -- built the first time it is shown

local function place()
	local radius = Minimap:GetWidth() / 2 + EDGE_GAP
	local x, y = Core.minimapOffset(ns.getSettings().minimapAngle, radius)
	button:ClearAllPoints()
	button:SetPoint("CENTER", Minimap, "CENTER", x, y)
end

-- While dragging: keep the button on the minimap edge, towards the cursor.
local function followCursor()
	local centreX, centreY = Minimap:GetCenter()
	local scale = Minimap:GetEffectiveScale()
	local cursorX, cursorY = GetCursorPosition()
	local angle = Core.minimapAngle(cursorX / scale - centreX, cursorY / scale - centreY)
	ns.getSettings().minimapAngle = Core.snap(Core.NUMBER_SPECS.minimapAngle, angle)
	place()
end

local function showTooltip(self)
	GameTooltip:SetOwner(self, "ANCHOR_LEFT")
	GameTooltip:AddLine("FeelingPeckish")
	GameTooltip:AddLine("Click to open the settings.", 1, 1, 1)
	-- A button-bar addon that has taken the button (it re-parents it) also
	-- switches dragging off, so only offer it while on the minimap.
	if self:GetParent() == Minimap then
		GameTooltip:AddLine("Drag to move this button.", 1, 1, 1)
	end
	GameTooltip:Show()
end

local function build()
	button = CreateFrame("Button", FRAME_NAME, Minimap)
	button:SetSize(31, 31)
	button:SetFrameStrata("MEDIUM")
	button:SetFrameLevel(8)
	button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

	local background = button:CreateTexture(nil, "BACKGROUND")
	background:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
	background:SetSize(20, 20)
	background:SetPoint("TOPLEFT", 7, -5)

	local icon = button:CreateTexture(nil, "ARTWORK")
	icon:SetTexture(ICON)
	icon:SetTexCoord(0.07, 0.93, 0.07, 0.93) -- trim the icon's square border
	icon:SetSize(17, 17)
	icon:SetPoint("TOPLEFT", 7, -6)
	button.icon = icon -- where button-bar and skinning addons look for it

	local border = button:CreateTexture(nil, "OVERLAY")
	border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
	border:SetSize(53, 53)
	border:SetPoint("TOPLEFT")

	button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	button:SetScript("OnClick", function()
		if ns.Options then
			ns.Options.Toggle()
		end
	end)

	button:RegisterForDrag("LeftButton")
	button:SetScript("OnDragStart", function(self)
		GameTooltip:Hide()
		self:SetScript("OnUpdate", followCursor)
	end)
	button:SetScript("OnDragStop", function(self)
		self:SetScript("OnUpdate", nil)
	end)

	button:SetScript("OnEnter", showTooltip)
	button:SetScript("OnLeave", function()
		GameTooltip:Hide()
	end)
end

-- Show or hide the button to match the settings, and put it in its place.
-- Called at login and whenever the settings change.
function MinimapButton.Refresh()
	if not ns.getSettings().minimapButton then
		if button then
			button:Hide()
		end
		return
	end
	if not button then
		build()
	end
	place()
	button:Show()
end
