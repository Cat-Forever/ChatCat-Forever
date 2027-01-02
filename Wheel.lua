-- Chat input session. Keep the legacy filename so an installed .64 client
-- can load this replacement with /reload, without refreshing its TOC cache.
local addonName, addon = ...
local B, L, skin = addon.Browse, addon.L, addon.Links
local listener, edit, elapsed, stickHeld, failedBox
local popup, inset, entries, index, speakerKey, speakerName, legend, legendAlpha
local rows = {}
local pad, confirm, bound, confirming, held, pending, waiting
local padName, confirmName = addonName..'BrowseDPad', addonName..'MenuConfirm'
local keys = {
    LeftButton='PADDLEFT', RightButton='PADDRIGHT', MiddleButton='PADDUP', Button4='PADDDOWN',
    Button5='PADRSTICK',
}
local function blocked(box)
    local frame = box and box.chatFrame
    return not box or not box:HasFocus() or InCombatLockdown() or not addon.db.autoOpen
        or B.MenuOpen() or skin.IsOpen() or (addon.settingsWindow and addon.settingsWindow:IsShown())
        or (frame and frame.IsGamepadMenuOpen and frame:IsGamepadMenuOpen())
        or (GamepadRadial and GamepadRadial:IsShown()) or (GameMenuFrame and GameMenuFrame:IsVisible())
        or (StaticPopup1 and StaticPopup1:IsVisible())
end
local function ready()
    local frame = B.Frame()
    local dock = frame and frame.isDocked and frame.dock
    return bound and frame and not blocked(edit) and addon.GetActiveEditBox() == edit
        and (not dock or dock.selected == frame) and not addon.db.diagnosticVisualOnly
end

-- The game still owns its footer, X/Y and both tab keys. Temporarily cover
-- only the misleading Send/Back legend while this menu owns A/B.
local function closeMenu()
    entries, index, speakerKey, speakerName, pending = nil, nil, nil, nil, nil
    if popup then popup:Hide() end
    if legend and legend:GetAlpha() == 0 then legend:SetAlpha(legendAlpha) end
    legend, legendAlpha = nil, nil
    if confirming and not InCombatLockdown() then
        ClearOverrideBindings(confirm)
        confirming = false
    end
end
local function selectRow(i)
    index = (i-1) % #entries + 1
    for n=1,#entries do rows[n].highlight:SetShown(n == index) end
    popup.cursor:ClearAllPoints()
    popup.cursor:SetPoint('RIGHT', rows[index], 'LEFT', skin.LIST_CURSOR_GAP, 0)
end
local function drawMenu(title)
    if not popup then
        popup, inset = skin.CreateSkinnedFrame('menu', addonName..'ChatMenu', UIParent)
        popup:Hide()
        popup:SetFrameStrata('FULLSCREEN_DIALOG')
        popup:SetFrameLevel(90)
        popup:SetClampedToScreen(true)
        popup:SetClampRectInsets(-28, -6, 6, -48)
        popup.title = popup:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
        popup.title:SetPoint('TOPLEFT', inset.left+4, -inset.top-3)
        popup.cursor = skin.CreateListCursor(popup)
        popup.footer = skin.CreatePromptBar(popup)
        popup.footer:SetPoint('TOP', popup, 'BOTTOM', 0, -4)
    end
    popup.title:SetText(title)
    local width = math.max(speakerKey and 144 or 78, popup.title:GetStringWidth()+10)
    local height = 24
    for n, item in ipairs(entries) do
        local row = rows[n]
        if not row then
            row = CreateFrame('Frame', nil, popup)
            row:SetPoint('TOPLEFT', inset.left, -inset.top-24-(n-1)*height)
            row:SetPoint('TOPRIGHT', -inset.right, -inset.top-24-(n-1)*height)
            row:SetHeight(height)
            row.highlight = row:CreateTexture(nil, 'BACKGROUND')
            row.highlight:SetAllPoints()
            skin.SkinHighlight(row.highlight)
            row.label = row:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
            row.label:SetPoint('LEFT', 4, 0)
            rows[n] = row
        end
        row.label:SetText(item.label)
        width = math.max(width, row.label:GetStringWidth()+10)
        row:Show()
    end
    for n=#entries+1,#rows do rows[n]:Hide() end
    popup:SetSize(width+inset.left+inset.right, inset.top+24+#entries*height+inset.bottom)
    B.PlaceMenu(popup)
    popup.footer:SetPrompts({{'PAD1', L.Activate}, {'PAD2', L.Back}})
    popup.footer:SetScale(speakerKey and 1 or math.max(.8, math.min(1, popup:GetWidth()/popup.footer:GetWidth())))
    selectRow(1)
    local footer = B.Frame().footer
    legend = footer and footer.inputLegend
    if legend then legendAlpha = legend:GetAlpha(); legend:SetAlpha(0) end
    popup:Show()
end

local function bindMenu()
    confirming = true -- also unwind a partially installed pair
    return SetOverrideBindingClick(confirm,true,'PAD1',confirmName,'LeftButton') ~= false
        and SetOverrideBindingClick(confirm,true,'PAD2',confirmName,'RightButton') ~= false
end
local function acquireMenu()
    local ok, installed = pcall(bindMenu)
    if ok and installed then return true end
    closeMenu()
    addon.Notify(L.ShortcutFailed)
end
local function openMenu(player)
    local list = {}
    local function add(label, run, slot, item)
        list[#list+1] = {label=label, run=run, slot=slot, item=item}
    end
    if player then
        speakerKey, speakerName = B.Speaker()
        if not speakerKey then addon.Notify(L.TargetUnavailable); return end
        add(L.Whisper, B.Whisper)
        add(L.Invite, B.Invite)
        add(L.Ignore, B.Block)
        add(L.Report, B.Report)
        add(L.Target, B.TargetMacro)
    else
        add(L.Reload, function() addon.ExecuteCommand('RELOAD') end)
        add(L.Roll, function() addon.ExecuteCommand('ROLL') end)
        add(L.Follow, function() addon.ExecuteCommand('FOLLOW') end)
        if addon.db.chatLinksEnabled then add(L.ChatLinks, skin.Open) end
        local favorites = addon.Favorites.List()
        for _, slot in ipairs(addon.Favorites.slots) do
            local item = favorites[slot]
            if item then add(item.label, nil, slot, item) end
        end
        add(L.SettingsHint, addon.OpenFavoriteSettings)
    end
    if not acquireMenu() then return end
    entries = list
    drawMenu(speakerName or L.Favorites)
end
local function sameSpeaker()
    if not speakerKey then return true end
    local key, name = B.Speaker()
    return key == speakerKey and name == speakerName
end

-- Commit on release so the press that closes the popup cannot also send
-- the draft. Only the exact-target action hands text to a secure click.
local function menuClick(self, button, down)
    if not entries or not ready() then pending = nil; return end
    if down then
        if not pending then pending = button end
        return
    end
    if pending ~= button then return end
    local choice = entries[index]
    local valid = sameSpeaker()
    closeMenu()
    if button ~= 'LeftButton' then return end
    if not valid then addon.Notify(L.SenderChanged); return end
    if choice.slot then
        addon.Favorites.Use(choice.slot, choice.item, edit)
    elseif choice.run == B.TargetMacro then
        self:SetAttribute('macrotext1', B.TargetMacro() or nil)
    else
        choice.run(edit)
    end
end
local function dispatch(key)
    if not ready() or pending then return end
    B.PauseStick()
    if stickHeld then stickHeld = 'blocked' end -- wait for neutral after a shortcut
    if entries then
        if key == 'PADDUP' then selectRow(index-1)
        elseif key == 'PADDDOWN' then selectRow(index+1) end
        return
    end
    if key == 'PADDUP' or key == 'PADDDOWN' then
        openMenu(key == 'PADDUP')
    elseif key == 'PADRSTICK' then
        B.Latest()
    else
        addon.CycleChannel(edit, key == 'PADDLEFT' and -1 or 1)
    end
end
local function padClick(_, button, down)
    local key = keys[button]
    if not key or not bound then return end
    if not down then held[key], waiting[key] = nil, nil; return end
    if held[key] or waiting[key] then return end
    local busy = next(held) ~= nil
    held[key] = true
    if busy then return end
    local ok = pcall(dispatch, key)
    if not ok then closeMenu(); addon.Notify(L.CommandUnavailable) end
end
local function guard(name, secure)
    local template = secure and 'SecureActionButtonTemplate,SecureHandlerStateTemplate' or 'SecureHandlerStateTemplate'
    local button = CreateFrame('Button', name, UIParent, template)
    button:EnableMouse(false)
    button:RegisterForClicks('AnyDown','AnyUp')
    button:SetAttribute('_onstate-combat', [[if newstate == 'combat' then self:ClearBindings() end]])
    RegisterStateDriver(button, 'combat', '[combat] combat; idle')
    return button
end
local function bindPad()
    if not (RegisterStateDriver and SetOverrideBindingClick and ClearOverrideBindings) then return false end
    if not pad then
        pad = guard(padName)
        pad:SetScript('OnClick', padClick)
        confirm = guard(confirmName, true)
        confirm:SetAttribute('type1', 'macro')
        confirm:SetAttribute('useOnKeyDown', false)
        confirm:SetScript('PreClick', function(...)
            if not pcall(menuClick, ...) then closeMenu(); addon.Notify(L.CommandUnavailable) end
        end)
        confirm:SetScript('PostClick', function(self)
            if not InCombatLockdown() then self:SetAttribute('macrotext1', nil) end
        end)
    end
    bound, held, waiting = true, {}, {}
    for button, key in pairs(keys) do
        waiting[key] = skin.IsKeyHeld(key) or nil
        if SetOverrideBindingClick(pad,true,key,padName,button) == false then return false end
    end
    return true
end
local function releasePad()
    if bound and not InCombatLockdown() then
        ClearOverrideBindings(pad)
        bound = false
    end
end
local function release()
    closeMenu()
    releasePad()
end
local function acquire()
    local ok, installed = pcall(bindPad)
    if not ok or not installed then
        release()
        addon.Notify(L.ShortcutFailed)
    end
end
function addon.StopChat(reason)
    if not edit then return end
    edit = nil
    listener:EnableGamePadStick(false)
    release()
    B.Stop(reason ~= 'pause')
end
local function failed()
    local box = edit
    addon.StopChat()
    if failedBox ~= box then addon.Notify(L.BrowseUnavailable) end
    failedBox = box
end

-- Native tab changes can replace the binding group and leave SmartNavigation
-- on the tab header. Restore the input cursor once, never set keyboard focus.
local function restoreTabCursor(frame, box)
    local nav = SmartNavigation
    if not nav or not nav.GetActiveFrame or not nav.GetCurrentButton or not nav.SetTargetButtonForFrame
        or nav.isCursorSuspended or nav:GetActiveFrame() ~= frame or nav:GetCurrentButton() == box
        or (box.IsVisible and not box:IsVisible()) then return end
    nav:SetTargetButtonForFrame(frame, box)
end
local lastDocked, group
function addon.StartChat(box)
    if blocked(box) then return end
    -- A camera gesture already in progress must never clear a new draft.
    local x, y = skin.RightStick()
    local deflected = x and y and x*x + y*y > .24*.24
    edit, elapsed, stickHeld = box, 0, deflected and 'blocked' or nil
    local ok, started = pcall(B.Start, box)
    if not ok or not started then failed(); return end
    local frame = B.Frame()
    failedBox = nil
    if frame.isDocked and frame.dock == GENERAL_CHAT_DOCK and frame.editBox == box then
        if lastDocked and lastDocked ~= frame then pcall(restoreTabCursor,frame,box) end
        lastDocked = frame
    end
    group = frame.footer and frame.footer.bindings
    listener:EnableGamePadStick(true)
    if not addon.db.diagnosticVisualOnly then acquire() end
end
function addon.UpdateChat(seconds)
    local frame = B.Frame()
    local dock = frame.isDocked and frame.dock
    local switching = dock and dock.selected ~= frame
    if blocked(edit) or addon.GetActiveEditBox() ~= edit or switching then
        -- A tab handoff or a menu borrowing focus isn't a chat exit.
        local pause = switching or edit:HasFocus() or B.MenuOpen()
            or (frame.IsGamepadMenuOpen and frame:IsGamepadMenuOpen())
        addon.StopChat(pause and 'pause' or 'exit')
        return
    end
    -- SmartNavigation may rebuild bindings a frame after the handoff. Do
    -- not restart browsing (which would lose the pinned row) or bind X/Y.
    local activeGroup = frame.footer and frame.footer.bindings
    if bound and group ~= activeGroup then
        group = activeGroup
        releasePad()
        acquire()
        if entries then
            ClearOverrideBindings(confirm)
            acquireMenu()
        end
    end
    if not pcall(B.PinViewport) then failed(); return end
    elapsed = elapsed + seconds
    if elapsed < .045 then return end
    -- A key pressed before chat opened may send its release to its former
    -- owner instead of us. Only poll those keys until they return to neutral.
    if bound then
        for key in pairs(waiting) do
            if skin.IsKeyHeld(key) == false then waiting[key] = nil end
        end
    end
    local ok, keep = pcall(B.Update, elapsed)
    elapsed = 0
    if not ok then failed(); return end
    if not keep then addon.StopChat(); return end
    if entries and not pending and not sameSpeaker() then closeMenu(); addon.Notify(L.SenderGone) end
end
local function editDraft(clear)
    if not ready() or not edit.GetText or not edit.SetText then return end
    local draft = edit:GetText()
    if (issecretvalue and issecretvalue(draft)) or type(draft) ~= 'string' or draft == '' then return end
    -- Remove one UTF-8 character, or one complete trailing chat link.
    local text = ''
    if not clear then
        local start = draft:match('^.*()|H[^|]+|h[^|]*|h$')
            or draft:match('^.*()|c%x%x%x%x%x%x%x%x|H[^|]+|h[^|]*|h|r$')
            or draft:match('^.*()|cn[%w_]+:|H[^|]+|h[^|]*|h|r$')
        text = start and draft:sub(1,start-1) or draft:gsub('[%z\1-\127\194-\244][\128-\191]*$', '')
    end
    edit:SetText(text)
    if edit.SetCursorPosition then edit:SetCursorPosition(#edit:GetText()) end
end
local function onStick(self, key, dx, dy, strength)
    if skin.PassStick(self, key, edit and not blocked(edit)) then return true end
    if type(dx)~='number' or type(dy)~='number' then return false end
    local length = type(strength)=='number' and strength or math.sqrt(dx*dx+dy*dy)
    if length <= .24 then
        stickHeld = nil
        B.PauseStick()
    elseif length >= .58 then
        if entries then
            if stickHeld then return false end
            stickHeld = 'menu'
            if not pending and math.abs(dy) > math.abs(dx)*1.15 then selectRow(index+(dy>0 and -1 or 1)) end
        elseif not stickHeld and math.abs(dx) > math.abs(dy)*1.6 then
            -- Only a deliberate horizontal flick edits. Repeats, duplicate
            -- Right/Camera events and turns during scrolling cannot re-fire.
            if math.abs(dx) >= .68 then
                stickHeld = 'blocked'
                if not pcall(editDraft, dx > 0) then addon.Notify(L.DraftUnreadable) end
            end
        elseif not stickHeld or stickHeld == 'browse' then
            stickHeld = 'browse'
            if not pcall(B.Stick, dx, dy) then failed() end
        end
    end
    return false
end
function addon.InitializeChat()
    listener = CreateFrame('Frame', nil, UIParent)
    listener:SetScript('OnGamePadStick', onStick)
    listener:EnableGamePadStick(false)
    listener:RegisterEvent('PLAYER_REGEN_DISABLED')
    listener:RegisterEvent('PLAYER_REGEN_ENABLED')
    listener:RegisterEvent('PLAYER_LEAVING_WORLD')
    listener:SetScript('OnEvent', function(_, event)
        if event == 'PLAYER_REGEN_ENABLED' then release(); B.RestoreScrolling()
        else addon.StopChat() end
    end)
end
