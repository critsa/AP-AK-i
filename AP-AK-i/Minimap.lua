--[[ The minimap button: left click opens the options, right click shows or hides the bar. Drag it round the map to move
it; "/apaki minimap" hides or shows it. A minimap button collector (ApakUI's, for one) may take it. --]]

local _, ns = ...

local ICON = [[Interface\AddOns\AP-AK-i\Media\Logo]]
local ANGLE = 170 -- degrees, until it is dragged

local button

local function Place()
	if button:GetParent() ~= Minimap then
		return -- (a collector has it)
	end
	local angle = math.rad(APAKiDB.minimap.buttonAngle or ANGLE)
	local radius = (Minimap:GetWidth() or 140) / 2 + 5
	button:ClearAllPoints()
	button:SetPoint('CENTER', Minimap, 'CENTER', math.cos(angle) * radius, math.sin(angle) * radius)
end

-- While it is dragged: it follows the cursor round the map.
local function Follow()
	local x, y = GetCursorPosition()
	local scale = Minimap:GetEffectiveScale()
	local cx, cy = Minimap:GetCenter()
	if cx and x then
		APAKiDB.minimap.buttonAngle = math.floor(math.deg(math.atan2(y / scale - cy, x / scale - cx)) + 0.5)
		Place()
	end
end

local function Build()
	button = CreateFrame('Button', 'APAKi_MinimapButton', Minimap)
	button:SetSize(31, 31)
	button:SetFrameStrata('MEDIUM')
	button:SetFrameLevel(Minimap:GetFrameLevel() + 6)
	button.icon = button:CreateTexture(nil, 'ARTWORK')
	button.icon:SetTexture(ICON)
	button.icon:SetSize(22, 22)
	button.icon:SetPoint('CENTER')
	button.light = button:CreateTexture(nil, 'HIGHLIGHT')
	button.light:SetTexture([[Interface\Minimap\UI-Minimap-ZoomButton-Highlight]])
	button.light:SetBlendMode('ADD')
	button.light:SetAllPoints()
	button:RegisterForClicks('LeftButtonUp', 'RightButtonUp')
	button:RegisterForDrag('LeftButton')
	button:SetScript('OnClick', function(_, mouse)
		SlashCmdList.APAKI(mouse == 'RightButton' and 'toggle' or '')
	end)
	button:SetScript('OnDragStart', function(self)
		if self:GetParent() == Minimap then
			self:SetScript('OnUpdate', Follow)
		end
	end)
	button:SetScript('OnDragStop', function(self)
		self:SetScript('OnUpdate', nil)
	end)
	button:SetScript('OnEnter', function(self)
		GameTooltip:SetOwner(self, 'ANCHOR_LEFT')
		GameTooltip:AddLine('AP-AK-i')
		GameTooltip:AddLine('Left click: options (/apaki)', 1, 1, 1)
		GameTooltip:AddLine('Right click: show / hide the bar', 1, 1, 1)
		GameTooltip:AddLine('Drag: move the button. /apaki minimap: hide it', 1, 1, 1)
		GameTooltip:Show()
	end)
	button:SetScript('OnLeave', function()
		GameTooltip:Hide()
	end)
end

local function Apply()
	if not (Minimap and APAKiDB) then
		return
	end
	APAKiDB.minimap = APAKiDB.minimap or {}
	if APAKiDB.minimap.hideButton then
		if button then
			button:Hide()
		end
		return
	end
	if not button then
		Build()
	end
	button:Show()
	Place()
end

function ns:SetMinimapButton(show)
	APAKiDB.minimap = APAKiDB.minimap or {}
	APAKiDB.minimap.hideButton = not show or nil
	Apply()
end

function ns:ToggleMinimapButton()
	self:SetMinimapButton(APAKiDB.minimap and APAKiDB.minimap.hideButton)
	self:RefreshOptions() -- the checkbox of the options page follows
	ns.Print(APAKiDB.minimap.hideButton and "minimap button hidden." or "minimap button shown.")
end

local loader = CreateFrame('Frame')
loader:RegisterEvent('PLAYER_LOGIN')
loader:SetScript('OnEvent', Apply)
