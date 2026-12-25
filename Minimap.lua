-- ChatCat's orbiting launcher owns no controller bindings.
local name, app = ...
local L = app.L
local anchor = CreateFrame('Frame')
local icon, dragging, swallowClick
local function orbit()
    local settings, map = app.db, Minimap
    if not (icon and settings and map) then return end
    icon:SetShown(not settings.minimapHidden)
    if settings.minimapHidden then return end
    local mapScale = map:GetEffectiveScale()
    local scale = icon:GetEffectiveScale()
    if scale <= 0 or mapScale <= 0 then return end
    local diameter = math.max(map:GetWidth(), map:GetHeight())
    local offset = (diameter > 0 and diameter or 140) * mapScale / (2 * scale)
    local distance = offset + settings.minimapGap + icon:GetWidth()/2
    local theta = math.rad(settings.minimapAngle)
    icon:ClearAllPoints()
    icon:SetPoint('CENTER', map, 'CENTER', distance*math.cos(theta), distance*math.sin(theta))
end
app.RefreshMinimap = orbit
local function updateAngle()
    local cx, cy = Minimap:GetCenter()
    if not cx or not cy then return end
    local x, y = GetCursorPosition()
    local ratio = Minimap:GetEffectiveScale()
    local dx, dy = x - cx*ratio, y - cy*ratio
    if dx*dx + dy*dy < 1 then return end
    app.db.minimapAngle = math.deg(math.atan2(dy, dx)) % 360
    orbit()
end
local function stop()
    dragging = false
    icon:SetScript('OnUpdate', nil)
end
local function tooltip(self)
    if dragging or not GameTooltip then return end
    GameTooltip:SetOwner(self, 'ANCHOR_LEFT')
    GameTooltip:AddLine(name, 1, .8, .35)
    GameTooltip:AddLine(L.Tooltip, .92, .92, .92)
    GameTooltip:Show()
end
local function dismiss()
    if GameTooltip and (not GameTooltip.IsOwned or GameTooltip:IsOwned(icon)) then GameTooltip:Hide() end
end
function app.InitializeMinimap()
    if not app.db or not Minimap then return end
    if icon then orbit(); return end
    icon = CreateFrame('Button', name .. 'MapLauncher', UIParent)
    app.minimapButton = icon
    icon:SetFrameStrata('DIALOG')
    icon:SetFrameLevel(90)
    icon:SetSize(34,34)
    icon:EnableMouse(true)
    icon:RegisterForDrag('LeftButton')
    icon:RegisterForClicks('LeftButtonUp','RightButtonUp')
    for _,layer in ipairs({'ARTWORK','HIGHLIGHT'}) do
        local pic = icon:CreateTexture(nil,layer)
        pic:SetAllPoints(icon)
        pic:SetTexture(app.art .. 'chatcat_minimap.tga')
        if layer == 'ARTWORK' then icon.brandIcon = pic
        else pic:SetBlendMode('ADD'); pic:SetAlpha(.25) end
    end
    icon:SetScript('OnEnter', tooltip)
    icon:SetScript('OnLeave', dismiss)
    icon:SetScript('OnMouseDown', function() swallowClick = false end)
    icon:SetScript('OnDragStart', function()
        dragging, swallowClick = true, true
        dismiss()
        icon:SetScript('OnUpdate', updateAngle)
    end)
    icon:SetScript('OnDragStop', stop)
    icon:SetScript('OnHide', function() stop(); dismiss() end)
    icon:SetScript('OnClick', function()
        if not dragging and not swallowClick then app.ToggleVoiceWheelGUI() end
    end)
    orbit()
end
for _, event in ipairs({'PLAYER_LOGIN','PLAYER_ENTERING_WORLD','UI_SCALE_CHANGED','DISPLAY_SIZE_CHANGED'}) do
    anchor:RegisterEvent(event)
end
anchor:SetScript('OnEvent', function() app.InitializeMinimap() end)
