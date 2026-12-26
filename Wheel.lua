-- ChatCat | Three wheel pages sharing one dial, edit centre and input session.
local addonName, addon = ...
local L = addon.L
local root, Browse = addon.art, addon.Browse
local wheel, background, header, footer, footerBackground, editHub, centerHint
local slots, indicators, pageKeys = {}, {}, {}
local activeEditBox, selected, editChoice, editMode, currentPage, renderedPage
local stickCentered, stickArmed = true, false
local r3Gesture, r3Started, r3Held, r3Elapsed = nil, nil, 0, 0
local r3WaitForRelease, r3Resolved, r3Index = true, false, nil
local R3_HOLD, R3_POLL_INTERVAL = .4, .045
local R3_KEY = GAMEPAD_STICK_RIGHT_PRESS or 'PADRSTICK'
local sin, cos, rad = math.sin, math.cos, math.rad
local LB, RB = 'PADLSHOULDER', 'PADRSHOULDER'
local titles = {CHANNELS='Channels', COMMANDS='Favorites', WHISPERS='Whispers'}
local paints = {{1,1,1},{.5,.77,1},{1,.64,.50},{.58,1,.75}}
local function command(textKey, art, action)
    return {textKey=textKey, icon='commands_'..art, command=action}
end
local chatLinks = command('ChatLinks','links','LINKS')
local pages = {
    CHANNELS = {},
    COMMANDS = {
        [6]=command('Follow','follow','FOLLOW'), [5]=command('Reload','reload','RELOAD'),
        [4]=command('Roll','roll','ROLL'),
    },
    WHISPERS = {},
}
for id, spec in ipairs(addon.channels) do
    pages.CHANNELS[id] = {chatIndex=id, textKey=spec.key, type=spec.type, icon='channels_'..spec.icon..'_icon'}
end
local function loadFavorites()
    local items = addon.Favorites.List()
    for _, spec in ipairs(addon.Favorites.slots) do
        local slot = spec[1]
        local entry = items[slot]
        pages.COMMANDS[slot] = entry and {label=entry.label, icon='commands_favorite', favorite=entry} or nil
    end
    if addon.db.chatLinksEnabled ~= false then pages.COMMANDS[1] = chatLinks end
end
local function Degrees(index)
    return 90 - (index-1)*45
end
local function Text(style, width, height, owner)
    local f = (owner or wheel):CreateFontString(nil,'OVERLAY',style)
    f:SetSize(width,height)
    f:SetShadowOffset(1,-1)
    f:SetJustifyH('CENTER')
    f:SetJustifyV('MIDDLE')
    return f
end

local W = addon.Whispers
local needsContacts = false
-- Stick hover uses a slot. A confirmed recipient uses identity, so a change in
-- recency or same-realm spelling cannot retarget the user's draft.
local whisperKey
local function ConfirmedSlot()
    if currentPage ~= 'WHISPERS' or not whisperKey then return end
    for i=1,8 do
        local item=pages.WHISPERS[i]
        if item and item.key==whisperKey then return i end
    end
end
local function ShortContact(name)
    local value = name:match('^([^#%-]+)') or name
    local n=0
    for pos in value:gmatch('()[%z\1-\127\194-\244]') do
        n=n+1
        if n>5 then return value:sub(1,pos-1)..'…' end
    end
    return value
end
local function BuildWhisperPage()
    local entries = W.Contacts()
    local page = { [5]={type='PAGE_SWITCH', icon='commands_previous_wheel', textKey='Back'} }
    for i, entry in ipairs(entries) do
        local slot = i<5 and i or i+1
        page[slot] = {type='CONTACT', name=entry.name, key=entry.key, recentRank=entry.recentRank,
            icon='channels_reply_icon', label=ShortContact(entry.name)}
    end
    pages.WHISPERS = page
    needsContacts = false
    return page[1] and 1 or nil
end
local function RefreshCenterHint()
    if currentPage=='COMMANDS' and not editMode then
        local entry = pages.COMMANDS[selected]
        local hint
        if entry and entry.favorite then hint = addon.Favorites.Hint(entry.favorite)
        elseif entry and entry.command=='LINKS' then hint = L.LinksHint
        elseif entry and entry.command=='ROLL' then hint = '|cffffd477'..L.Roll..'|r\n1 – 100' end
        centerHint:SetShown(hint~=nil)
        if hint then centerHint:SetText(hint) end
        return
    end
    local show = currentPage=='WHISPERS' and not editMode
    centerHint:SetShown(show)
    if not show then return end
    local item = pages.WHISPERS[selected]
    if item and item.name then
        local from = L.RecentRank:format(item.recentRank)
        if item.name:find('#',1,true) then from=from..' · '..L.BattleNet end
        centerHint:SetText('|cffffd477'..from..'|r\n'..item.name)
    elseif not pages.WHISPERS[1] then
        centerHint:SetText(L.NoWhispers)
    else
        centerHint:SetText(L.ChooseContact)
    end
end

-- Compatibility art for clients without the gamepad atlases.
-- The 2x2 corner of each sheet holds the ring, the other cells its sectors.
local dialSheet = root .. "radial_eight.tga"
local sectorCells = { 2, 3, 6, 7, 8, 9, 10, 11 }
local function DialLayer(level, size, owner)
    local layer = (owner or wheel):CreateTexture(nil, "OVERLAY", nil, level)
    layer:SetSize(size, size)
    layer:SetSnapToPixelGrid(false)
    layer:SetTexelSnappingBias(0)
    layer:Hide()
    return layer
end

local function SetSector(layer, sheet, cell, x, y)
    local u, v = cell % 4, math.floor(cell / 4)
    layer:SetTexture(sheet)
    layer:SetTexCoord(u / 4, (u + 1) / 4, v / 4, (v + 1) / 4)
    layer:ClearAllPoints()
    layer:SetPoint("CENTER", background, "CENTER", x, y)
end

-- Use the client's own GamepadRadial artwork, not a second instance of
-- GamepadRadial (which would register bindings and take over UI focus).
local ringName = "gamepad-radial-menu-wheelbg"
local lightName = "gamepad-radial-menu-selected"
local dimName = "gamepad-radial-menu-disabled"
local overlayRadius = 150

local function NativeLayer(t, atlas, angle)
    t:SetAtlas(atlas, true)
    t:SetPoint("CENTER", background, "CENTER", overlayRadius*cos(angle), overlayRadius*sin(angle))
    t:SetRotation(angle + math.pi/2) -- Blizzard's unrotated wedge faces down.
end

-- A strip's outer edge is straight. Where a ray changes from hitting the
-- bottom of an overlay atlas to hitting its side, include the actual corner:
-- otherwise the chord between those two hits cuts off a triangle of artwork.
local function SectorCuts(steps, info)
    local cuts = {}
    for i=0,steps do cuts[#cuts+1] = 22.5 - i*45/steps end
    if info then
        local angle = math.deg(math.atan2((info.width-1)/2, overlayRadius + (info.height-1)/2))
        if angle > 0 and angle < 22.5 then
            cuts[#cuts+1] = angle
            cuts[#cuts+1] = -angle
        end
    end
    table.sort(cuts, function(a,b) return a > b end)
    for i=#cuts,2,-1 do
        if cuts[i-1]-cuts[i] < 1e-6 then table.remove(cuts, i) end
    end
    return cuts
end

-- Only the editor needs a mesh: stretch a native 45-degree sector to a half circle.
local function RadialStrip(level, info, arc, first, last, overlay)
    local w, h = info.width, info.height
    local offset = overlay and overlayRadius or 0
    local size = math.max(w, h + 2*offset) * arc.scale
    local t = DialLayer(level, size, arc.owner)
    t:SetPoint("CENTER", arc.anchor, "CENTER", 0, 0)
    local file = info.file and info.file ~= 0 and info.file or info.filename
    if not file or t:SetTexture(file) == false then error("Missing radial atlas texture") end
    local uv = {}
    local function edge(index, angle, cornerX)
        local a = rad((overlay and -90 or arc.source) + angle)
        local b = rad(arc.target + angle*arc.span/45)
        local sx, sy = cos(a), sin(a)
        local dx, dy = cos(b), sin(b)
        local inner, outer = 0, (math.min(w,h)-1)/2
        if offset > 0 then
            -- Selected art is centred 150 units below the origin.
            -- Stay half a texel inside its atlas.
            inner = math.max(0, (offset - (h-1)/2) / -sy)
            outer = math.min((offset + (h-1)/2) / -sy, (w-1)/2 / math.max(math.abs(sx), 1e-6))
            if inner >= outer then error("Invalid radial overlay bounds") end
        end
        local function vertex(i, r, cornerY)
            local u, v = .5 + r*sx/w, .5 - (offset + r*sy)/h
            uv[2*i-1] = info.leftTexCoord + (info.rightTexCoord-info.leftTexCoord)*u
            uv[2*i] = info.topTexCoord + (info.bottomTexCoord-info.topTexCoord)*v
            t:SetVertexOffset(i, r*arc.scale*dx - cornerX, r*arc.scale*dy - cornerY)
        end
        vertex(index, outer, size/2)
        vertex(index+1, inner, -size/2)
    end
    -- WoW vertex order: upper left, lower left, upper right, lower right.
    edge(1, first, -size/2)
    edge(3, last, size/2)
    t:SetTexCoord(unpack(uv))
    return t
end

local function BuildSector(arc, faces, ring, light, baseCuts, overlayCuts)
    for j=1,#baseCuts-1 do
        faces[#faces+1] = RadialStrip(-5, ring, arc, baseCuts[j], baseCuts[j+1], false)
    end
    local parts = {}
    for j=1,#overlayCuts-1 do
        local first, last = overlayCuts[j], overlayCuts[j+1]
        parts[j] = {light=RadialStrip(-4, light, arc, first, last, true)}
    end
    return parts
end

-- All three pages use the same unmodified native ring and eight overlays.
local function BuildNativeDial()
    for _,atlas in ipairs({ringName, lightName, dimName}) do
        local info = C_Texture.GetAtlasInfo(atlas)
        if not info or info.width <= 1 or info.height <= 1 then return false end
    end
    background:SetAtlas(ringName, true)
    for i,slot in ipairs(slots) do
        local angle = rad(Degrees(i))
        NativeLayer(slot.light, lightName, angle)
        NativeLayer(slot.disabled, dimName, angle)
    end
    return true
end

local function BuildDial()
    for i=1,8 do
        local icon = wheel:CreateTexture(nil, "OVERLAY", nil, -1)
        icon:SetSize(64, 64)
        slots[i] = {icon=icon, label=Text("GameFontNormal", 80, 40),
            light=DialLayer(-4, 256), disabled=DialLayer(-3, 256)}
    end
    local ok, native = pcall(BuildNativeDial)
    if not ok or not native then
        background:SetSize(512,512)
        background:SetTexture(dialSheet)
        background:SetTexCoord(0, .5, 0, .5)
        for i,slot in ipairs(slots) do
            local angle = rad(Degrees(i))
            local x, y = math.floor(150*cos(angle)+.5), math.floor(150*sin(angle)+.5)
            for _,layer in ipairs({slot.light, slot.disabled}) do
                if not ok then
                    layer:SetSize(256,256)
                    if layer.SetRotation then layer:SetRotation(0) end
                end
                SetSector(layer, dialSheet, sectorCells[i], x, y)
            end
            slot.disabled:SetDesaturated(true)
            slot.disabled:SetVertexColor(.06, .07, .10, .84)
        end
    end
    background:Show()
end

local function PlaceItem(slot, item, angle)
    local icon, label = slot.icon, slot.label
    local dx, dy = cos(angle), sin(angle)
    local diagonal = math.abs(dx) > 0.1 and math.abs(dy) > 0.1
    local radius = (diagonal and 112 * math.sqrt(2) or 150) - 28
    icon:SetTexture(root .. item.icon .. ".tga")
    icon:ClearAllPoints()
    icon:SetPoint("CENTER", background, "CENTER", dx * radius, dy * radius)
    label:ClearAllPoints()
    local lx, ly = dx * 60, dy * 60
    if diagonal then
        lx, ly = (dx > 0 and 30 or -30), (dy > 0 and 45 or -45)
    end
    label:SetPoint("CENTER", icon, "CENTER", lx, ly)
    icon:Show()
    label:Show()
end

local function RefreshAvailability()
    for i, slot in ipairs(slots) do
        local item = pages[currentPage][i]
        local unavailable = false
        if item then
            local textKey = item.textKey
            if item.chatIndex then
                local allowed, _, key = addon.ChannelAvailable(item.chatIndex)
                unavailable, textKey = not allowed, key or textKey
            end
            slot.label:SetText(textKey and L[textKey] or item.label)
        end
        slot.disabled:SetShown(unavailable)
        slot.light:SetDesaturated(unavailable)
        slot.icon:SetDesaturated(unavailable)
        slot.label:SetTextColor((unavailable and DISABLED_FONT_COLOR or NORMAL_FONT_COLOR):GetRGB())
    end
end

local function selectionPaint()
    local idx = addon.db.nativeLayout and 1 or addon.db.theme
    return unpack(paints[idx] or paints[1])
end

-- The editor is a small two-way wheel, not a second input session. Widen
-- the north and south sectors to meet at the horizontal diameter. Keep the
-- text at normal UI scale and leave the original R3 gesture code alone.
local function NativeEditor(disc)
    if not background.SetVertexOffset then return end
    local ring = C_Texture.GetAtlasInfo(ringName)
    local light = C_Texture.GetAtlasInfo(lightName)
    if not ring or not light or math.min(ring.width, ring.height) <= 1 then return end
    local scale = 154 / math.min(ring.width, ring.height)
    local faces, baseCuts, overlayCuts = {}, SectorCuts(16), SectorCuts(16, light)
    local function half(angle)
        local arc = {owner=disc, anchor=disc, source=angle, target=angle, span=180, scale=scale}
        return BuildSector(arc, faces, ring, light, baseCuts, overlayCuts)
    end
    local upper, lower = half(90), half(-90)
    for _,t in ipairs(faces) do t:Show() end
    return upper, lower, overlayRadius*scale
end

local function makeEditor()
    local disc = CreateFrame('Frame',nil,wheel)
    disc:Hide()
    disc:SetSize(160,160)
    disc:SetPoint('CENTER',background,'CENTER',0,0)
    disc:EnableMouse(false)
    local function insert(file, layer)
        local t = disc:CreateTexture(nil, layer)
        t:SetTexture(root .. 'edit_' .. file .. '.tga')
        t:SetSnapToPixelGrid(false)
        t:SetTexelSnappingBias(0)
        t:SetAllPoints(disc)
        return t
    end
    local function caption(text, y, style)
        local f = Text(style or 'GameFontNormalLarge', 110, 21, disc)
        f:SetPoint('CENTER',disc,'CENTER',0,y)
        f:SetText(text)
        return f
    end
    local ok, upper, lower, radius = pcall(NativeEditor, disc)
    if ok and upper then
        disc.deleteGlow, disc.clearGlow = upper, lower
        disc.deleteLabel = caption('', radius, 'GameFontNormal')
        disc.clearLabel = caption('', -radius, 'GameFontNormal')
    else
        -- Clients without the native mesh API retain a complete fallback.
        disc.plate = insert('plate','BACKGROUND')
        disc.deleteGlow = {{light=insert('erase','ARTWORK')}}
        disc.clearGlow = {{light=insert('clear','ARTWORK')}}
        disc.deleteLabel = caption('',36)
        disc.clearLabel = caption('',-36)
    end
    if InputIconTextureMixin and InputDeviceIconSetManager then
        local icon = CreateFrame('Frame',nil,disc,'InputIconTextureFrameTemplate')
        icon:SetSize(20,20)
        icon:SetPoint('CENTER',disc,'CENTER',0,0)
        icon:SetInputKey(R3_KEY)
    else
        caption('R3',0,'GameFontNormalSmall')
    end
    return disc
end
local function RefreshPageKeys()
    local show = not editMode and currentPage ~= 'WHISPERS'
    for _, key in ipairs(pageKeys) do key:SetShown(show) end
end
local function RefreshEditHUD()
    local function highlight(parts, text, action)
        local lit = editMode and editChoice == action
        for _,part in ipairs(parts) do
            if lit then part.light:SetVertexColor(selectionPaint()) end
            part.light:SetShown(not not lit)
        end
        if lit then text:SetTextColor(1,1,1) else text:SetTextColor(NORMAL_FONT_COLOR:GetRGB()) end
    end
    highlight(editHub.deleteGlow, editHub.deleteLabel, 'CHAR')
    highlight(editHub.clearGlow, editHub.clearLabel, 'CLEAR')
    editHub:SetShown(not not editMode)
    footer:SetShown(not editMode)
    footerBackground:SetShown(not editMode)
    RefreshPageKeys()
end
local pageDot = 'gamepad-radialgamemenu-cursorbg-'
local function repaintPage()
    local prefs = addon.db
    if currentPage == 'COMMANDS' then loadFavorites() end
    background:SetAlpha(prefs.nativeLayout and 1 or prefs.opacity)
    header:SetText(L[titles[currentPage]])
    editHub.deleteLabel:SetText((editHub.plate and '↑ ' or '')..L.Delete)
    editHub.clearLabel:SetText((editHub.plate and '↓ ' or '')..L.ClearDraft)
    RefreshPageKeys()
    local hint = currentPage == 'COMMANDS' and L.SettingsHint or L.EditHint
    if footer.SetPromptText then footer:SetPromptText(hint) else footer:SetText('R3 '..hint) end
    for i, marker in ipairs(indicators) do
        local active = i == (currentPage=='CHANNELS' and 1 or 2)
        marker:SetAtlas(pageDot .. (active and 'neutral' or 'inactive'))
        marker:SetShown(currentPage ~= 'WHISPERS')
    end
    for i,cell in ipairs(slots) do
        local entry = pages[currentPage][i]
        if not entry then
            cell.label:Hide()
            cell.icon:Hide()
        else
            PlaceItem(cell,entry,rad(Degrees(i)))
        end
    end
    renderedPage = currentPage
    RefreshAvailability()
end
local function RefreshVisuals()
    if currentPage ~= renderedPage then repaintPage() end
    RefreshCenterHint()
    for i,cell in ipairs(slots) do
        local enabled = not editMode and i == selected and pages[currentPage][i] ~= nil
        if enabled then cell.light:SetVertexColor(selectionPaint()) end
        cell.light:SetShown(enabled)
    end
end
local function canCommit()
    return not addon.preview and not addon.db.diagnosticVisualOnly and activeEditBox
        and activeEditBox:HasFocus() and not Browse.MenuOpen() and not (InCombatLockdown and InCombatLockdown())
end
local function setContact(index)
    local entry = pages.WHISPERS[index]
    if entry and entry.name and canCommit() then
        local ok, switched, why = pcall(W.Apply,entry.name,activeEditBox)
        if ok and switched then whisperKey = entry.key
        else addon.Notify((ok and why) or L.WhisperUnavailable) end
    end
    selected = ConfirmedSlot()
end
local function SwitchPage(page)
    currentPage, renderedPage, whisperKey = page, nil, nil
    selected, needsContacts = nil, false
    -- Paging with a held stick must not arm a command on the new page.
    stickArmed = false
    if page == 'WHISPERS' then
        local recent = BuildWhisperPage()
        if recent and W.LatestReady() then setContact(recent) end
    end
    RefreshVisuals()
end
function addon.RefreshFavorites()
    if currentPage ~= 'COMMANDS' or not wheel:IsShown() then return end
    -- Never execute a replacement item on an already-armed gesture.
    stickArmed, selected, renderedPage = false, nil, nil
    RefreshVisuals()
end
function addon.RefreshWhisperPage()
    if currentPage ~= 'WHISPERS' or not wheel:IsShown() then return end
    -- Don't move a contact while it is under the stick.
    if stickArmed then needsContacts = true; return end
    BuildWhisperPage()
    renderedPage, selected = nil, ConfirmedSlot()
    RefreshVisuals()
end
local function ToggleEditMode()
    if not canCommit() then return end
    editMode, editChoice, stickArmed = not editMode, nil, false
    selected = (not editMode) and ConfirmedSlot() or nil
    RefreshEditHUD()
    RefreshVisuals()
end

-- ChatCat's existing browse, R3 and native shoulder binding controllers.
local function ButtonIndex(gp, key)
    local ok, index = pcall(gp.ButtonBindingToIndex, key)
    if ok and type(index) == "number" and index >= 0 then return index end
end

-- ButtonBindingToIndex is ordinarily zero-based while Lua mapped-state
-- arrays are one-based; also allow clients exposing index zero explicitly.
local function ReadButtons(gp)
    if not gp or type(gp.GetDeviceMappedState) ~= "function" or type(gp.ButtonBindingToIndex) ~= "function" then return end
    if not r3Resolved then
        r3Resolved = true
        r3Index = ButtonIndex(gp, R3_KEY)
    end
    local ok, state = pcall(gp.GetDeviceMappedState)
    if ok and type(state) == "table" and type(state.buttons) == "table" then return state.buttons end
end

-- D-pad overrides have their own owner. Clearing them must not also clear
-- the ordinary chat wheel's R3 override. Never modify saved game bindings.
local padGuard, padBound, padHeld = nil, false, {}
local padName = addonName .. "BrowseDPad"
local function ReleasePad()
    padHeld = {}
    if not padBound or (InCombatLockdown and InCombatLockdown()) then return end
    local ok, result = pcall(ClearOverrideBindings, padGuard)
    if ok and result ~= false then padBound = false end
end

-- Both shoulders change owners together. Never keep a native tab bound
-- after an immediate browse exit (e.g. D-pad whisper) or vice versa.
local tabWindow, leftIndex, rightIndex, tabGuard, tabFailed
local boundLeft, boundRight
local function ReleaseTabs()
    if not boundLeft and not boundRight then return true end
    if InCombatLockdown and InCombatLockdown() then return false end
    local ok, result = pcall(ClearOverrideBindings, tabGuard)
    if not ok or result == false then return false end
    boundLeft, boundRight = nil, nil
    return true
end
local function ResetTabs()
    tabWindow, leftIndex, rightIndex, tabFailed = nil, nil, nil, false
    ReleaseTabs()
end

-- Leave layout, visibility and native bindings alone. The scroll glyph is
-- shared with other panels: only mask it while it belongs to this chat.
local masked = {}
local function MaskHint(frame)
    if frame and frame.GetAlpha and frame.SetAlpha and not masked[frame] then
        masked[frame] = frame:GetAlpha()
        frame:SetAlpha(0)
    end
end
local function SyncChatHints(chat, dock)
    local track = chat and chat.ScrollBar and chat.ScrollBar.Track
    local scroll = GamepadScrollBarHint
    if not (track and track.Thumb and scroll and scroll.GetParent and scroll:GetParent() == track.Thumb) then
        scroll = nil
    end
    local left, right = dock and dock.LeftTabHint, dock and dock.RightTabHint
    for frame, alpha in pairs(masked) do
        if frame ~= left and frame ~= right and frame ~= scroll then
            if frame:GetAlpha() == 0 then frame:SetAlpha(alpha) end
            masked[frame] = nil
        end
    end
    MaskHint(left); MaskHint(right); MaskHint(scroll)
end

local function StopBrowsing()
    ReleaseTabs()
    stickArmed = false
    Browse.Stop()
    wheel:SetAlpha(1)
end

local function BrowseFailed()
    StopBrowsing()
    if UIErrorsFrame then UIErrorsFrame:AddMessage(L.WheelPrefix .. L.BrowseUnavailable, 1, .72, .35) end
end

-- The button strings are identifiers for gamepad override clicks, not
-- mouse bindings. The guard never accepts physical mouse input.
local padActions = {
    LeftButton   = {key="PADDLEFT",  run=Browse.Whisper, error='WhisperFailed'},
    RightButton  = {key="PADDRIGHT", run=Browse.Invite,  error='InviteFailed'},
    MiddleButton = {key="PADDUP",    run=Browse.Block,   error='IgnoreFailed'},
    Button4      = {key="PADDDOWN",  run=Browse.Report,  error='ReportFailed'},
}
local function PadClick(_, button, down)
    local action = padActions[button]
    if not action then return end
    if not down then padHeld[button] = nil; return end
    if not padBound or not Browse.Active() or not wheel:IsShown() or addon.preview then return end
    if padHeld[button] then return end
    local busy = next(padHeld) ~= nil
    padHeld[button] = true
    if busy or r3Gesture or r3WaitForRelease or (InCombatLockdown and InCombatLockdown()) then return end
    stickArmed = false
    local ok, applied = pcall(action.run)
    if not ok then
        if UIErrorsFrame then UIErrorsFrame:AddMessage(L.WheelPrefix .. L[action.error],1,.72,.35) end
    elseif button == "LeftButton" and applied then
        -- A held stick must go neutral before it can operate the wheel.
        StopBrowsing()
        SwitchPage("CHANNELS")
    end
end

local function CreatePadGuard()
    local guard = CreateFrame("Button", padName, UIParent, "SecureHandlerStateTemplate")
    guard:EnableMouse(false)
    guard:RegisterForClicks("AnyDown", "AnyUp")
    guard:SetScript("OnClick", PadClick)
    guard:SetAttribute("_onstate-combat", [[
        if newstate == "combat" then self:ClearBindings() end
    ]])
    RegisterStateDriver(guard, "combat", "[combat] combat; idle")
    return guard
end
local function ReservePad()
    if (InCombatLockdown and InCombatLockdown()) or not SetOverrideBindingClick
        or not ClearOverrideBindings or not RegisterStateDriver then return false end
    if not padGuard then padGuard = CreatePadGuard() end
    -- Mark ownership before the first call so partial failures unwind too.
    padBound = true
    for button, action in pairs(padActions) do
        if SetOverrideBindingClick(padGuard, true, action.key, padName, button) == false then return false end
    end
    return true
end
-- Give all four directions back to the game whenever the panel is hidden.
-- Don't capture a press that began on a different row or a native control.
local function SyncPad(shown)
    if not shown then
        if padBound then ReleasePad() end
        return
    end
    if padBound or (InCombatLockdown and InCombatLockdown()) then return end
    local gp = _G.C_GamePad
    local buttons = ReadButtons(gp)
    if buttons then
        local base = buttons[0] ~= nil and 0 or 1
        for _, action in pairs(padActions) do
            local index = ButtonIndex(gp, action.key)
            if index and buttons[index + base] then return end
        end
    end
    local bound, installed = pcall(ReservePad)
    if not bound or not installed then
        StopBrowsing()
        if UIErrorsFrame then UIErrorsFrame:AddMessage(L.WheelPrefix .. L.DPadFailed,1,.72,.35) end
    end
end
local function OpenBrowse()
    local ok, started = pcall(Browse.Start, activeEditBox, SyncPad)
    if not ok or not started then BrowseFailed(); return false end
    return Browse.Active() -- a failed partial binding stops the session
end
local function StartBrowsing()
    if addon.db.diagnosticVisualOnly then return end
    if not OpenBrowse() then return end
    ReleaseTabs()
    SyncChatHints()
    editMode, editChoice, stickArmed = false, nil, false
    selected = ConfirmedSlot()
    wheel:SetAlpha(0)
    RefreshVisuals()
    RefreshEditHUD()
end

-- Remember where the press began. A hold changes modes only once, and its
-- release must not trigger the short action of the newly visible mode.
local function BeginR3()
    r3Started, r3Held, stickArmed = GetTime and GetTime(), 0, false
    if Browse.Active() then
        r3Gesture = 'browse'
        return
    end
    r3Gesture, editChoice = 'wheel', nil
    selected = not editMode and ConfirmedSlot() or nil
    if needsContacts then addon.RefreshWhisperPage() else RefreshVisuals() end
    RefreshEditHUD()
end

local function ResolveR3(pressed, dt)
    if not r3Gesture or r3Gesture == 'consumed' then return end
    -- Include the release sample even when the threshold falls between polls.
    r3Held = r3Started and GetTime() - r3Started or r3Held + dt
    local held = r3Held + .00001 >= R3_HOLD
    if pressed and not held then return end
    local browsing = r3Gesture == 'browse'
    r3Gesture = 'consumed'
    if browsing ~= Browse.Active() then return end
    if held then
        if browsing then StopBrowsing() else StartBrowsing() end
    elseif browsing then
        if not pcall(Browse.Latest) then BrowseFailed() end
    elseif currentPage == 'COMMANDS' then
        if canCommit() and addon.LeaveChat(activeEditBox) then addon.OpenFavoriteSettings() end
    else
        ToggleEditMode()
    end
end

-- R3 is normally also a ping. Capture just its unmodified binding while the
-- native chat edit box is focused. Outside browse the guard remains inert.
-- Capture browse taps shorter than a poll. The poll also handles controllers
-- that only report mapped state, and rearms R3 once it observes release.
-- Keep the secure owner separate so the wheel itself can hide in combat.
local r3Guard, r3Bound
local guardName = addonName .. "R3Guard"
local function CreateR3Guard()
    local guard = CreateFrame("Button", guardName, UIParent, "SecureHandlerStateTemplate")
    guard:EnableMouse(false)
    guard:RegisterForClicks("AnyDown", "AnyUp")
    guard:SetScript("OnClick", function(self, button, down)
        if button ~= "LeftButton" or not r3Bound or r3WaitForRelease or not Browse.Active()
            or not wheel:IsShown() or addon.preview or (InCombatLockdown and InCombatLockdown()) then return end
        if down and not r3Gesture then BeginR3()
        elseif down == false then ResolveR3(false, r3Elapsed) end
    end)
    guard:SetAttribute("_onstate-combat", [[
        if newstate == "combat" then self:ClearBindings() end
    ]])
    RegisterStateDriver(guard, "combat", "[combat] combat; idle")
    return guard
end

local function ReleaseR3()
    -- In combat the secure state driver clears the binding. Reconcile our
    -- bookkeeping on PLAYER_REGEN_ENABLED, even if the wheel is already hidden.
    if not r3Bound or (InCombatLockdown and InCombatLockdown()) then return end
    if pcall(ClearOverrideBindings, r3Guard) then r3Bound = false end
end

local function ReserveR3()
    if r3Bound or not addon.db.autoOpen then return end
    if InCombatLockdown and InCombatLockdown() then return end
    if not r3Guard then
        if type(RegisterStateDriver) ~= "function" or type(SetOverrideBindingClick) ~= "function"
            or type(ClearOverrideBindings) ~= "function" then return end
        local ok, guard = pcall(CreateR3Guard)
        if not ok then return end
        r3Guard = guard
    end
    local ok, result = pcall(SetOverrideBindingClick, r3Guard, true, R3_KEY, guardName, "LeftButton")
    r3Bound = ok and result ~= false
end

local function DockTarget(box)
    if not box or not box.HasFocus or not box:HasFocus() then return end
    local chat = box.chatFrame
    local dock = chat and chat.isDocked and chat.dock
    if not dock or dock ~= GENERAL_CHAT_DOCK or not dock.selected or addon.db.diagnosticVisualOnly
        or not chat.HasGamepadFocus or not chat:HasGamepadFocus() then return end
    return box, dock
end

local function ChatDock()
    local _, dock = DockTarget(activeEditBox)
    return dock
end

-- Keyboard focus alone doesn't enable the native A/Send binding. The panel
-- can pick a different navigation target before its edit box is visible.
-- Use the same public SmartNavigation setter as the chat panel, once per
-- handoff. Never reopen chat, change keyboard focus or bind A ourselves.
local function RestoreTabCursor(frame, box)
    local nav = SmartNavigation
    if not nav or not nav.GetActiveFrame or not nav.GetCurrentButton or not nav.SetTargetButtonForFrame
        or nav.isCursorSuspended or nav:GetActiveFrame() ~= frame or nav:GetCurrentButton() == box
        or (box.IsVisible and not box:IsVisible()) then return end
    nav:SetTargetButtonForFrame(frame, box)
end

-- Only browse continues in place. The ordinary wheel restarts on the new box.
local function HandleTabHandoff()
    if (InCombatLockdown and InCombatLockdown()) or Browse.MenuOpen() then return false end
    local oldChat = activeEditBox and activeEditBox.chatFrame
    if not oldChat or not oldChat.isDocked or oldChat.dock ~= GENERAL_CHAT_DOCK then return false end
    local box, dock = DockTarget(activeEditBox)
    if not box then box, dock = DockTarget(addon.GetActiveEditBox()) end
    if not box or not dock then return false end
    local chat = box.chatFrame
    if chat.IsGamepadMenuOpen and chat:IsGamepadMenuOpen() then return false end
    local target = dock.selected
    if not target or (target.IsVisible and not target:IsVisible()) then return false end
    if tabWindow and tabWindow ~= target and target.editBox == box then
        pcall(RestoreTabCursor, target, box)
    end
    if not Browse.Active() or (target == Browse.Frame() and box == activeEditBox) then return false end
    ResetTabs()
    stickArmed = false
    Browse.Stop()
    activeEditBox = box
    if not OpenBrowse() then
        SwitchPage("CHANNELS")
        RefreshEditHUD()
        return true
    end
    wheel:SetAlpha(0)
    return true
end

local function NativeTab(frame, dock)
    if not frame or not frame.isDocked or frame.dock ~= dock or not frame.GetID then return end
    local id = frame:GetID()
    if type(id) ~= "number" or id < 1 then return end
    local name = "ChatFrame" .. id .. "Tab"
    local tab = _G[name]
    if tab and not (tab.IsForbidden and tab:IsForbidden()) and tab:GetID() == id
        and tab:IsShown() and tab:IsEnabled() then return name end
end
local function Neighbors(dock)
    local frames = dock.DOCKED_CHAT_FRAMES
    if not frames then return end
    for i, frame in ipairs(frames) do
        if frame == dock.selected then
            return NativeTab(frames[i-1], dock), NativeTab(frames[i+1], dock)
        end
    end
end

-- The native wheel wraps, so previous and next both toggle the two pages.
-- Keep both keys off the chat tabs when editing or picking a whisper.
local pageTarget = addonName .. 'TabBindings'
local function PageClick(_, button, down)
    if button ~= 'LeftButton' or boundLeft ~= pageTarget or boundRight ~= pageTarget or not wheel:IsShown()
        or Browse.Active() or r3Gesture or editMode or currentPage == 'WHISPERS' or not canCommit() then return end
    local chat = activeEditBox.chatFrame
    if chat and chat.IsGamepadMenuOpen and chat:IsGamepadMenuOpen() then return end
    -- Cancel the pending action even if the stick returns before key-up.
    if down then
        stickArmed, selected = false, nil
        RefreshVisuals()
        return
    end
    SwitchPage(currentPage == 'CHANNELS' and 'COMMANDS' or 'CHANNELS')
end

local function BindTabs(left, right)
    if not tabGuard then
        local owner = CreateFrame("Button", pageTarget, UIParent, "SecureHandlerStateTemplate")
        owner:EnableMouse(false)
        owner:RegisterForClicks('AnyDown', 'AnyUp')
        owner:SetScript('OnClick', PageClick)
        owner:SetAttribute("_onstate-combat", [[
            if newstate == "combat" then self:ClearBindings() end
        ]])
        RegisterStateDriver(owner, "combat", "[combat] combat; idle")
        tabGuard = owner
    end
    -- Mark ownership before either call, so even a partial failure unwinds.
    boundLeft, boundRight = left, right
    if left and SetOverrideBindingClick(tabGuard, true, LB, left, "LeftButton") == false then return false end
    if right and SetOverrideBindingClick(tabGuard, true, RB, right, "LeftButton") == false then return false end
    return true
end

local function PollTabs(dock, gp, buttons, base)
    local chat = activeEditBox.chatFrame
    if not buttons or addon.db.diagnosticVisualOnly or (not dock and Browse.Active())
        or (chat and chat.HasGamepadFocus and not chat:HasGamepadFocus()) then
        ResetTabs()
        return
    end
    if not tabWindow then
        tabWindow = dock and dock.selected or activeEditBox
        leftIndex = ButtonIndex(gp, LB)
        rightIndex = ButtonIndex(gp, RB)
    end
    if tabFailed or not leftIndex or not rightIndex or leftIndex == rightIndex
        or not SetOverrideBindingClick or not ClearOverrideBindings or not RegisterStateDriver
        or (InCombatLockdown and InCombatLockdown()) then return end
    local l, r = leftIndex + base, rightIndex + base
    local lb, rb = buttons[l], buttons[r]
    if type(lb) ~= "boolean" or type(rb) ~= "boolean" or (lb and rb) or r3Gesture
        or (chat and chat.IsGamepadMenuOpen and chat:IsGamepadMenuOpen()) or Browse.MenuOpen() then
        ReleaseTabs()
        return
    end
    -- In particular LB may be a Shift modifier. Leave chords to the game.
    for index, down in pairs(buttons) do
        if down and index ~= l and index ~= r then ReleaseTabs(); return end
    end
    -- Only physical clicks may activate Blizzard tabs. Never call the dock
    -- or focus handlers from Lua; doing so taints the gamepad action bar.
    local left, right = pageTarget, pageTarget
    if Browse.Active() then left, right = Neighbors(dock) end
    if left == boundLeft and right == boundRight then return end
    -- The native tabs accept LeftButtonUp. Don't retarget an in-flight press.
    if not ReleaseTabs() or lb or rb or not (left or right) then return end
    local ok, applied = pcall(BindTabs, left, right)
    if not ok or not applied then
        tabFailed = true
        ReleaseTabs()
    end
end

function addon.PollR3(elapsed)
    if not wheel or not wheel:IsShown() or addon.preview then return end
    if not activeEditBox or not activeEditBox.HasFocus or not activeEditBox:HasFocus() then
        if not HandleTabHandoff() then
            addon.HideWheel() -- do not wait for the slower chat focus poll to release R3
            return
        end
    end
    local dock = ChatDock()
    if Browse.Active() and dock and ((tabWindow and tabWindow ~= dock.selected) or Browse.Frame() ~= dock.selected) then
        HandleTabHandoff()
        dock = ChatDock()
    end
    if Browse.Active() and not pcall(Browse.PinViewport) then BrowseFailed(); return end
    r3Elapsed = r3Elapsed + (elapsed or 0)
    if not dock and r3Elapsed < R3_POLL_INTERVAL then return end
    local gp = _G.C_GamePad
    local buttons = ReadButtons(gp)
    local base = buttons and buttons[0] ~= nil and 0 or 1
    if dock and tabWindow and tabWindow ~= dock.selected then
        -- Outside browse, switching tabs resets the wheel and disarms pending actions.
        if not HandleTabHandoff() then
            addon.HideWheel()
            return
        end
        dock = ChatDock()
    end
    PollTabs(dock, gp, buttons, base)
    if Browse.Active() or addon.db.diagnosticVisualOnly then
        SyncChatHints()
    else
        SyncChatHints(dock and dock.selected or activeEditBox.chatFrame, dock)
    end
    if r3Elapsed < R3_POLL_INTERVAL then return end
    local dt = r3Elapsed
    r3Elapsed = 0
    local pressed = buttons and r3Index and buttons[r3Index + base]
    if type(pressed) ~= "boolean" then
        if Browse.Active() then StopBrowsing() end
        r3Gesture, r3WaitForRelease = nil, true
        ReleaseR3()
        return
    end
    ResolveR3(pressed, dt)
    if not wheel:IsShown() then return end -- short R3 opened the settings pane
    if pressed then
        if not r3WaitForRelease and not r3Gesture then BeginR3() end
        return
    end
    -- Do not reserve a ping which was already pressed before opening chat.
    if r3WaitForRelease then ReserveR3() end
    local r3Released = r3Gesture ~= nil
    r3Gesture, r3WaitForRelease = nil, false
    if r3Released and activeEditBox:HasFocus() then PollTabs(dock, gp, buttons, base) end
    if Browse.Active() then
        local ok, keep = pcall(Browse.Update, dt)
        if not ok then BrowseFailed() elseif not keep then StopBrowsing() end
    end
end

-- A stick excursion is a gesture: acquire once, update the selection during
-- the sweep and commit only when it returns to the smaller neutral zone.
local function updateDraft(action)
    local box = activeEditBox
    if not (action and canCommit() and box.GetText and box.SetText) then return end
    local draft = box:GetText()
    if (issecretvalue and issecretvalue(draft)) or type(draft) ~= 'string' or draft == '' then return end
    -- Remove one UTF-8 code point at the tail, never a single byte of a Han character.
    local text = action == 'CLEAR' and '' or draft:gsub('[%z\1-\127\194-\244][\128-\191]*$', '')
    box:SetText(text)
    if box.SetCursorPosition then box:SetCursorPosition(#text) end
end
local function commit()
    if editMode then
        local pending = editChoice
        editChoice = nil
        RefreshEditHUD()
        updateDraft(pending)
        return
    end
    local entry = pages[currentPage][selected]
    if entry and entry.type == 'PAGE_SWITCH' then
        SwitchPage('CHANNELS')
    elseif currentPage == 'WHISPERS' then
        setContact(selected)
        RefreshVisuals()
    elseif entry and entry.type == 'WHISPER_PAGE' then
        SwitchPage('WHISPERS')
    elseif entry and canCommit() then
        if currentPage == 'COMMANDS' then
            local applied
            if entry.favorite then
                applied = addon.Favorites.Use(selected,entry.favorite,activeEditBox)
            elseif entry.command == 'LINKS' then
                if not addon.Links or not addon.Links.BuildMenu or not addon.Links.CreateWindow then
                    addon.Notify(L.LinksRestart)
                    return
                end
                addon.Links.Open(activeEditBox)
                return
            elseif entry.command then
                applied = addon.ExecuteCommand(entry.command)
            end
            -- Only change the visible page. Keep the native box, draft and recipient.
            if applied and wheel:IsShown() then SwitchPage('CHANNELS') end
        elseif entry.chatIndex then
            local ok, changed, why = pcall(addon.ApplyChannel,entry.chatIndex,activeEditBox)
            if not (ok and changed) then addon.Notify((ok and why) or L.SwitchFailed:format(L[entry.textKey])) end
        end
    end
end
local sticks = {RightStick=true, Camera=true, Right=true, Look=true}
local function onStick(_, key, dx, dy, strength)
    if not sticks[key] or type(dx)~='number' or type(dy)~='number' then return end
    if not wheel:IsShown() then return end
    local length = type(strength)=='number' and strength or math.sqrt(dx*dx+dy*dy)
    local neutral = length <= .24
    if r3Gesture then stickCentered = neutral; return end
    if not addon.preview then
        if InCombatLockdown and InCombatLockdown() then addon.HideWheel(); return end
        local focusLost = not activeEditBox or not activeEditBox:HasFocus()
        local dockChanged = Browse.Active() and GENERAL_CHAT_DOCK and GENERAL_CHAT_DOCK.selected
            and Browse.Frame() ~= GENERAL_CHAT_DOCK.selected
            and activeEditBox and activeEditBox.chatFrame and activeEditBox.chatFrame.dock == GENERAL_CHAT_DOCK
        if focusLost or dockChanged then
            if HandleTabHandoff() then
                stickCentered, stickArmed = neutral, false
                return
            end
            if focusLost then addon.HideWheel(); return end
        end
    end
    if not neutral and not (stickCentered or stickArmed) then return end
    if Browse.Active() then
        stickCentered, stickArmed = neutral, not neutral
        if neutral or length >= .58 then
            local ok = pcall(Browse.Stick, dx, dy, neutral)
            if not ok then BrowseFailed() end
        end
        return
    end
    if neutral then
        local valid = stickArmed
        stickArmed, stickCentered = false, true
        if valid then commit() end
        if needsContacts then addon.RefreshWhisperPage() end
    elseif length >= .58 then
        stickArmed, stickCentered = true, false
        if editMode then
            local option
            if math.abs(dy) > math.abs(dx) and math.abs(dy) >= .58 then
                option = dy > 0 and 'CHAR' or 'CLEAR'
            end
            if option ~= editChoice then editChoice = option; RefreshEditHUD() end
        else
            local axis = math.deg(math.atan2(dy,dx))
            local pos = math.floor((90-axis)/45 + .5) % 8 + 1
            if selected ~= pos then selected = pos; RefreshVisuals() end
        end
    end
end

-- Positions are stored in UIParent space. Read the native menu but never
-- parent this dial to it or call any of its focus or binding handlers.
local function nativeAnchor()
    local ref = GamepadRadial
    if ref then
        local x,y = ref:GetCenter()
        local u,v = UIParent:GetCenter()
        local ratio = ref:GetEffectiveScale() / UIParent:GetEffectiveScale()
        if x and y and u and v and ratio > 0 then return ratio, x-u/ratio, y-v/ratio end
    end
    return 1,312,0
end
local function canDrag() return addon.preview and not addon.db.nativeLayout end
local function place()
    local prefs = addon.db
    local scale, x, y = prefs.scale, 0, 0
    if prefs.nativeLayout then
        local ok, ratio, a, b = pcall(nativeAnchor)
        if ok then scale,x,y = ratio,a,b else scale,x,y = 1,312,0 end
    elseif prefs.placement == 'CUSTOM' then
        x,y = prefs.x/scale,prefs.y/scale
    end
    wheel:SetScale(scale)
    wheel:ClearAllPoints()
    if not prefs.nativeLayout and prefs.placement=='CHAT' and ChatFrame1 then
        wheel:SetPoint('BOTTOM',ChatFrame1,'TOP',0,22)
    else
        wheel:SetPoint('CENTER',UIParent,'CENTER',x,y)
    end
    wheel.dragHub:EnableMouse(canDrag() == true)
end
local function resetGesture()
    r3Index, r3Resolved, r3Elapsed = nil, false, 0
    r3Gesture, r3WaitForRelease = nil, true
    editMode, editChoice, stickArmed, stickCentered = false, nil, false, true
    whisperKey, needsContacts, selected = nil, false, nil
end
local function detach(self)
    self:EnableGamePadStick(false)
    self.dragHub:EnableMouse(false)
    self.stopDrag()
    SyncChatHints()
    ResetTabs()
    ReleaseR3()
    StopBrowsing()
    activeEditBox, addon.preview = nil, false
    resetGesture()
    RefreshEditHUD()
end
function addon.HideWheel()
    if wheel and wheel:IsShown() then wheel:Hide() end
end
function addon.ShowWheel(box, preview)
    if not wheel or (InCombatLockdown and InCombatLockdown()) then return end
    if addon.Links and addon.Links.IsOpen() then return end
    if not preview and (not box or not box:HasFocus() or Browse.MenuOpen()) then return end
    addon.HideWheel()
    resetGesture()
    addon.preview = preview == true
    activeEditBox = box
    place()
    SwitchPage('CHANNELS')
    RefreshEditHUD()
    wheel:EnableGamePadStick(true)
    wheel:Show()
    if not preview then addon.PollR3(R3_POLL_INTERVAL) end
end
function addon.PreviewFavorites()
    if InCombatLockdown and InCombatLockdown() then return end
    addon.ShowWheel(nil, true)
    if addon.preview then SwitchPage('COMMANDS') end
end
function addon.RefreshWheel()
    if not wheel or not wheel:IsShown() then return end
    place()
    renderedPage = nil
    RefreshVisuals()
end
local function events(self, event)
    if event == 'PLAYER_REGEN_ENABLED' then
        Browse.RestoreScrolling()
        ResetTabs()
        ReleaseR3()
        ReleasePad()
        r3WaitForRelease = true
    elseif event == 'PLAYER_REGEN_DISABLED' or event == 'PLAYER_LEAVING_WORLD' then
        addon.HideWheel()
    elseif self:IsShown() then
        if event == 'DISPLAY_SIZE_CHANGED' or event == 'UI_SCALE_CHANGED' then place()
        elseif currentPage == 'CHANNELS' then RefreshAvailability() end
    end
end
local function banner(asset, level)
    local region = wheel:CreateTexture(nil,'OVERLAY',nil,level)
    region:SetAtlas(asset,true)
    return region
end
local function makePreviewHandle()
    local grip = CreateFrame('Button',nil,wheel)
    grip:EnableMouse(false)
    grip:SetSize(148,148)
    grip:SetPoint('CENTER',background,'CENTER',0,0)
    wheel.dragHub = grip
    wheel.stopDrag = addon.Drag(grip, canDrag, function()
        local x,y = wheel:GetCenter()
        local cx,cy = UIParent:GetCenter()
        if not (x and y and cx and cy) then return end
        local ratio = wheel:GetEffectiveScale()/UIParent:GetEffectiveScale()
        return x*ratio-cx, y*ratio-cy
    end, function(x,y)
        local db = addon.db
        db.placement, db.x, db.y = 'CUSTOM', x, y
        place()
        addon.RefreshOptions()
    end)
end
function addon.InitializeWheel()
    if wheel then return end
    wheel = CreateFrame('Frame',addonName .. 'Dial',UIParent)
    addon.wheel = wheel
    wheel:Hide()
    wheel:SetFrameStrata('FULLSCREEN_DIALOG')
    wheel:SetFrameLevel(25)
    wheel:SetSize(400,590)
    wheel:EnableMouse(false)
    wheel:EnableGamePadButton(false)
    wheel:EnableGamePadStick(false)
    background = DialLayer(-5,512)
    background:SetPoint('CENTER',wheel,'CENTER',0,10)
    BuildDial()
    header = Text('GameFontNormalLarge',204,26)
    header:SetTextColor(1,1,1)
    header:SetPoint('BOTTOM',wheel,'TOP',0,25)
    banner('gamepad-radial-menu-toptext',-2):SetPoint('TOP',header,'BOTTOM',0,4)
    for i=1,2 do
        local dot = banner(pageDot..'neutral',-1)
        dot:SetSize(15,15)
        dot:SetPoint('TOP',header,'BOTTOM',i==1 and -10 or 10,-24)
        indicators[i] = dot
        local key
        if InputIconTextureMixin and InputDeviceIconSetManager then
            key = CreateFrame('Frame',nil,wheel,'InputIconTextureFrameTemplate')
            key:SetSize(26,26)
            key:SetInputKey(i==1 and LB or RB)
        else
            key = Text('GameFontNormalSmall',26,20)
            key:SetText(i==1 and 'LB' or 'RB')
        end
        key:SetPoint('CENTER',dot,'CENTER',i==1 and -24 or 24,-2)
        pageKeys[i] = key
    end
    centerHint = Text('GameFontHighlight',154,108)
    centerHint:SetPoint('CENTER',background,'CENTER',0,0)
    footerBackground = banner('gamepad-radial-menu-bottomtext',-2)
    footerBackground:SetPoint('CENTER',wheel,'BOTTOM',0,-5)
    if InputPromptMixin and InputIconTextureMixin and InputDeviceIconSetManager then
        footer = CreateFrame('Frame',nil,wheel,'InputPromptOneIconWithTextTemplate')
        footer:SetPromptInputIconKey(1,R3_KEY)
    else
        footer = Text('GameFontNormal',260,28)
    end
    footer:SetPoint('CENTER',footerBackground,'CENTER',0,0)
    editHub = makeEditor()
    makePreviewHandle()
    for _, key in ipairs({'CHANNEL_UI_UPDATE','GROUP_ROSTER_UPDATE','PLAYER_GUILD_UPDATE',
        'PLAYER_REGEN_DISABLED','PLAYER_REGEN_ENABLED','DISPLAY_SIZE_CHANGED','UI_SCALE_CHANGED','PLAYER_LEAVING_WORLD'}) do
        wheel:RegisterEvent(key)
    end
    wheel:SetScript('OnEvent',events)
    wheel:SetScript('OnHide',detach)
    wheel:SetScript('OnGamePadStick',onStick)
end
