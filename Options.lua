-- ChatCat | Settings. Each field owns its readback and user action.
local addonName, addon = ...
local L, skin = addon.L, addon.Links
local WIDTH, HEIGHT = 657, 484
local window, nav, refreshControls, switchPage
-- Repaint static captions in place. Never rebuild the window or rewrite
-- user-entered text when changing languages.
local captions = {}
local function setCaption(item, key)
    if key == '' or key == addonName then item:SetText(key); return end
    captions[item] = key
    item:SetText(key == 'VersionHint' and L[key]:format(addon.VERSION) or L[key])
end
function addon.RefreshOptionText()
    for item, key in pairs(captions) do setCaption(item, key) end
    if refreshControls then refreshControls() end
end
local function at(widget, parent, x, y)
    widget:SetPoint('TOPLEFT', parent, 'TOPLEFT', x, y)
    return widget
end
local function Line(host, key, x, y, style)
    local item = host:CreateFontString(nil, 'OVERLAY', style or 'GameFontNormal')
    setCaption(item, key)
    return at(item, host, x, y)
end
local function Button(host, x, y, width, key, click)
    local item = CreateFrame('Button', nil, host, 'UIPanelButtonTemplate')
    setCaption(item, key)
    item:SetSize(width, 27)
    item:SetScript('OnClick', click)
    return at(item, host, x, y)
end
local function position(dx, dy)
    local s = addon.db
    if dx then s.guiX, s.guiY = dx, dy end
    window:ClearAllPoints()
    local scale = window:GetScale()
    window:SetPoint('CENTER', UIParent, 'CENTER', s.guiX/scale, s.guiY/scale)
end
function addon.ShowVoiceWheelGUI()
    if InCombatLockdown() then addon.Notify(L.Combat); return end
    if not window then return end
    if not window:IsShown() then
        if skin.IsOpen() then skin.menu:Hide() end
        addon.HideWheel()
        -- Reserve room for the external button bar on small displays.
        local w,h = UIParent:GetWidth(), UIParent:GetHeight()
        if w and h and w > 0 and h > 0 then
            window:SetScale(math.min(1,w/(window:GetWidth()+48),h/(window:GetHeight()+96)))
        end
        position()
        window:Show()
    end
    refreshControls()
    return true
end
function addon.OpenFavoriteSettings()
    if addon.ShowVoiceWheelGUI() then switchPage(true) end
end
function addon.ToggleVoiceWheelGUI()
    if window and window:IsShown() then window:Hide() else addon.ShowVoiceWheelGUI() end
end
addon.OpenSettings = addon.ShowVoiceWheelGUI
function addon.RefreshOptions()
    if refreshControls then refreshControls() end
end

-- The settings window owns its cursor, not Blizzard's SmartNavigation focus.
-- Every stop is a real mouse control; confirmation uses the same click handler.
local pass = {PADFORWARD=true, PADSYSTEM=true, PADSOCIAL=true}
local vertical = {PADDUP=-1, PADDDOWN=1}
local horizontal = {PADDLEFT=-1, PADDRIGHT=1}

local function available(cell)
    local f = cell.control
    return f:IsVisible() and (not f.IsEnabled or f:IsEnabled())
end

local function createNavigation(panel)
    local nav, page, selected, editing = {}, nil, nil, nil
    local held, repeatIn, scroll, downs = nil, 0, 0, {}
    local active, stickEnabled = false, false
    local highlight = panel:CreateTexture(nil,'ARTWORK')
    skin.SkinHighlight(highlight)
    local cursor = skin.CreateListCursor(panel)
    local footer = skin.CreatePromptBar(window)
    cursor:Hide()
    footer:Hide()
    footer:SetPoint('TOPRIGHT',window,'BOTTOMRIGHT')
    local help = window:CreateFontString(nil,'OVERLAY','GameFontHighlightSmall')
    help:SetPoint('TOPLEFT',panel,'BOTTOMLEFT',6,-10)
    help:SetWidth(panel:GetWidth()-12)
    help:SetJustifyH('LEFT')

    -- A centered wheel can be completely behind the opaque settings panel.
    -- For pad previews, show only the wheel and Back prompt. Block clicks
    -- on invisible settings. Mouse previews keep the normal drag workflow.
    local previewCover = CreateFrame('Button',nil,window)
    previewCover:SetAllPoints(window)
    previewCover:SetFrameLevel(window:GetFrameLevel()+620)
    previewCover:Hide()
    local function previewMode(on)
        previewCover:SetShown(on)
        window:SetAlpha(on and 0 or addon.db.guiOpacity)
        footer:SetIgnoreParentAlpha(on)
    end

    local function draw()
        if not selected then return end
        if previewCover:IsShown() then
            footer:SetPrompts({{'PAD2',L.Back}})
            return
        end
        local anchor = selected.anchor or selected.control
        highlight:ClearAllPoints()
        highlight:SetAllPoints(anchor)
        cursor:ClearAllPoints()
        cursor:SetPoint('RIGHT',anchor,'LEFT',skin.LIST_CURSOR_GAP,0)
        local prompts = {}
        local function hint(key, label) prompts[#prompts+1] = {key,L[label]} end
        if editing then
            hint('PAD1','FinishEditing')
            hint('PAD2','Back')
        else
            hint('DPAD_UPDOWN','LinksSelect')
            if selected.step then hint('DPAD_LEFTRIGHT','Adjust')
            elseif #page[selected.row] > 1 then hint('DPAD_LEFTRIGHT','SelectField') end
            if selected.kind ~= 'range' then hint('PAD1',selected.kind or 'Activate') end
            if page[selected.row].section < page[#page].section then hint('PADRTRIGGER','NextSection')
            else hint('PADLTRIGGER','PreviousSection') end
            hint('PAD2',(page.favorites or addon.preview) and 'Back' or 'LinksClose')
        end
        footer:SetPrompts(prompts)
        help:SetText(L[editing and 'EditingHelp' or selected.help or (page.favorites and 'FavoritesHelp' or 'SettingsHelp')])
    end

    local function selectCell(cell)
        if editing and editing ~= cell.control then editing:ClearFocus() end
        selected = cell
        draw()
    end

    -- A general setting gets a whole row; favorite fields share one row.
    -- Query visibility and enabled state at move time: a row may have just
    -- disappeared, or a /roll may have locked its Direct checkbox.
    function nav.Row(rows, section, ...)
        local row = {section=section, ...}
        rows[#rows+1] = row
        for col,cell in ipairs(row) do
            cell.row,cell.col = #rows,col
            local function follow()
                if rows == page and cell ~= selected and available(cell) then selectCell(cell) end
            end
            local function hover()
                if not editing then follow() end
            end
            cell.control:HookScript('OnEnter',hover)
            cell.control:HookScript('OnMouseDown',follow)
            if cell.anchor then cell.anchor:HookScript('OnEnter',hover) end
            if cell.kind == 'EditField' then
                cell.control:HookScript('OnEditFocusGained',function(self)
                    held, editing = nil, self
                    selectCell(cell)
                end)
                cell.control:HookScript('OnEditFocusLost',function(self)
                    if editing == self then editing = nil; draw() end
                end)
            end
        end
    end

    local function findRow(index, dir, column)
        while page[index] do
            local nearest
            for col,cell in ipairs(page[index]) do
                if available(cell) and (not nearest or math.abs(col-column) < math.abs(nearest.col-column)) then
                    nearest = cell
                end
            end
            if nearest then selectCell(nearest); return end
            index = index + dir
        end
    end
    function nav.Refresh()
        if not page or not window:IsShown() then return end
        if selected and available(selected) then draw() else findRow(1,1,1) end
    end
    function nav.Page(rows)
        held, scroll, selected, page = nil, 0, nil, rows
        nav.Refresh()
    end
    local function move(dir)
        findRow(selected.row + dir, dir, selected.col)
    end
    local function jump(dir)
        local target = math.max(1,page[selected.row].section + dir)
        for index,row in ipairs(page) do
            if row.section == target then findRow(index,1,1); return end
        end
    end
    local function across(dir)
        if selected.step then selected.step(dir); return end
        local row = page[selected.row]
        for col = selected.col + dir, dir == 1 and #row or 1, dir do
            if available(row[col]) then selectCell(row[col]); return end
        end
    end
    local function endPreview()
        addon.HideWheel()
        previewMode(false)
        nav.Refresh()
    end
    previewCover:SetScript('OnClick',endPreview)
    local function press(key)
        if previewCover:IsShown() then
            if key == 'PAD2' or key == 'PAD1' then endPreview() end
        elseif editing then
            if key == 'PAD1' or key == 'PAD2' then editing:ClearFocus() end
        elseif key == 'PAD2' then
            if addon.preview then endPreview()
            elseif page.favorites then switchPage(false)
            else window:Hide() end
        elseif key == 'PADLSHOULDER' or key == 'PADRSHOULDER' then
            switchPage(key == 'PADRSHOULDER')
        elseif key == 'PADLTRIGGER' or key == 'PADRTRIGGER' then
            jump(key == 'PADRTRIGGER' and 1 or -1)
        elseif vertical[key] then
            move(vertical[key])
        elseif horizontal[key] then
            across(horizontal[key])
        elseif key == 'PAD1' and available(selected) then
            local wasPreview = addon.preview
            if selected.kind == 'EditField' then selected.control:SetFocus()
            elseif selected.kind ~= 'range' then selected.control:Click() end
            if not wasPreview and addon.preview then previewMode(true) end
            nav.Refresh()
        end
    end

    local function propagate(value)
        if not InCombatLockdown() and window:GetPropagateKeyboardInput() ~= value then
            window:SetPropagateKeyboardInput(value)
        end
    end
    local function take(on)
        if InCombatLockdown() then return end
        if active ~= on then
            active, held, scroll, downs = on, nil, 0, {}
            propagate(false)
            window:EnableGamePadButton(on)
            footer:SetShown(on)
            cursor:SetShown(on)
        end
        -- The preview continues to take the right stick even though the
        -- settings window still owns the buttons, including Back.
        local stick = on and not addon.preview
        if stickEnabled ~= stick then
            stickEnabled = stick
            window:EnableGamePadStick(stick)
        end
    end
    local function ready()
        return window:IsShown() and not InCombatLockdown() and not addon.Browse.MenuOpen()
            and not (GamepadRadial and GamepadRadial:IsShown())
            and not (GameMenuFrame and GameMenuFrame:IsVisible())
            and not (StaticPopup1 and StaticPopup1:IsVisible())
            and not skin.IsOpen()
    end
    function nav.Start() take(ready()) end
    function nav.Stop()
        if editing then editing:ClearFocus() end
        if previewCover:IsShown() then previewMode(false) end
        held, selected, page = nil, nil, nil
        take(false)
    end

    window:SetScript('OnGamePadButtonDown',function(_, key)
        local skip = not active or not ready() or pass[key] or not selected
        propagate(not not skip)
        if skip or downs[key] then return end
        downs[key] = true
        held = nil
        if not editing and (vertical[key] or horizontal[key]) then held,repeatIn = key,.4 end
        press(key)
    end)
    window:SetScript('OnGamePadButtonUp',function(_, key)
        if key == held then held = nil end
        propagate(not downs[key]) -- don't eat the release of the key that opened us
        downs[key] = nil
    end)
    window:SetScript('OnGamePadStick',function() propagate(false) end)
    window:SetScript('OnUpdate',function(_, elapsed)
        take(ready())
        if not active or not selected or editing then return end
        if held then
            if skin.IsKeyHeld(held) == false then downs[held] = nil; held = nil; return end
            repeatIn = repeatIn - elapsed
            if repeatIn <= 0 then repeatIn = .11; press(held) end
        elseif stickEnabled then
            local _,y = skin.RightStick()
            if not y or math.abs(y) < .35 then scroll = 0; return end
            scroll = scroll + elapsed * math.abs(y) * 12
            if scroll >= 1 then scroll = scroll % 1; move(y > 0 and -1 or 1) end
        end
    end)
    panel:EnableMouseWheel(true)
    panel:SetScript('OnMouseWheel',function(_, delta)
        if selected and not editing then move(delta > 0 and -1 or 1) end
    end)
    window:RegisterEvent('PLAYER_REGEN_DISABLED')
    window:RegisterEvent('PLAYER_REGEN_ENABLED')
    window:RegisterEvent('PLAYER_LEAVING_WORLD')
    window:SetScript('OnEvent',function(_, event)
        if event == 'PLAYER_REGEN_ENABLED' then take(ready())
        elseif window:IsShown() then window:Hide() end
    end)
    -- Installing gamepad scripts enables input on a frame, even before Show.
    window:EnableGamePadButton(false)
    window:EnableGamePadStick(false)
    return nav
end

-- The spare sectors share one parchment icon. Edits stay local until
-- Save; closing this pane never discards an already saved binding.
local function makeFavoriteSettings(root, stops)
    local Q = addon.Favorites
    local pane = CreateFrame('Frame', addonName .. 'FavoritesPane',root)
    pane:SetAllPoints(root)
    pane:Hide()
    local rows = {}
    local status = Line(pane,'',20,-403,'GameFontHighlightSmall')
    status:SetWidth(WIDTH-40)
    status:SetJustifyH('LEFT')
    local recover, movedTopTo, confirmUntil
    local links = at(CreateFrame('CheckButton',addonName..'EnableChatLinks',pane,'UICheckButtonTemplate'),pane,245,-14)
    links:SetSize(28,28)
    Line(pane,'EnableChatLinks',278,-21,'GameFontHighlight')
    local function fill(row, item)
        row.label:SetText(item and item.label or '')
        row.text:SetText(item and item.text or '')
        row.sync()
        row.direct:SetChecked(row.forced or (item and item.direct) or false)
        if row.text.SetCursorPosition then row.text:SetCursorPosition(0) end
    end
    local function unfocus()
        for _, row in pairs(rows) do row.label:ClearFocus(); row.text:ClearFocus() end
    end
    -- Keep all five rows alive while toggling, including unsaved text.
    local function layout()
        local enabled = not not links:GetChecked()
        local y = -103
        for _,spec in ipairs(Q.slots) do
            local group = rows[spec[1]].group
            local visible = spec[1] ~= 1 or not enabled
            group:SetShown(visible)
            if visible then
                group:ClearAllPoints()
                at(group,pane,0,y)
                y = y - (enabled and 47 or 37)
            end
        end
        recover:SetShown(enabled and not movedTopTo and Q.PreviousTop() ~= nil)
    end
    links:SetScript('OnClick',function()
        unfocus()
        layout()
        confirmUntil = nil
        local enabled = not not links:GetChecked()
        status:SetText(enabled == addon.db.chatLinksEnabled and '' or (enabled and L.LinksOnPending or L.LinksOffPending))
    end)
    local function save(preview)
        unfocus()
        local values = {}
        for slot, row in pairs(rows) do
            values[slot] = {label=row.label:GetText(), text=row.text:GetText(),
                            direct=not row.forced and not not row.direct:GetChecked()}
        end
        local ok, err = Q.Save(values,not not links:GetChecked(),movedTopTo)
        if not ok then status:SetText('|cffff9678'..err..'|r'); return end
        movedTopTo = nil
        if links:GetChecked() then fill(rows[1],Q.PreviousTop()) end
        layout()
        status:SetText('|cff9ed898'..L.Saved..'|r')
        if preview then addon.PreviewFavorites() end
        refreshControls()
    end
    local function input(parent,id,x,width,limit)
        local f = at(CreateFrame('EditBox',addonName..'Favorite'..id,parent,'InputBoxTemplate'),parent,x,0)
        f:SetSize(width,27)
        f:SetAutoFocus(false)
        f:SetMaxLetters(limit)
        f:SetScript('OnEscapePressed',function(self) self:ClearFocus() end)
        f:SetScript('OnEnterPressed',function(self) self:ClearFocus() end)
        return f
    end
    Line(pane,'Customize',20,-20,'GameFontNormalLarge')
    local back = Button(pane,478,-14,158,'BackToSettings',function() switchPage(false) end)
    nav.Row(stops,1,{control=links,kind='Toggle'},{control=back})
    Line(pane,'FixedSlots',20,-51,'GameFontHighlightSmall')
    Line(pane,'Direction',20,-79)
    Line(pane,'Name',126,-79)
    Line(pane,'Content',253,-79)
    Line(pane,'DirectSend',478,-79)
    for _,spec in ipairs(Q.slots) do
        local slot = spec[1]
        local group = CreateFrame('Frame',nil,pane)
        group:SetSize(WIDTH,30)
        local icon = group:CreateTexture(nil,'ARTWORK')
        icon:SetTexture(addon.art..'commands_favorite.tga')
        icon:SetSize(30,30)
        at(icon,group,18,2)
        Line(group,spec[2],51,-7,'GameFontHighlightSmall')
        local row = { group=group, label=input(group,slot..'Name',130,96,Q.nameLimit),
                      text=input(group,slot..'Text',257,207,Q.byteLimit) }
        rows[slot] = row
        local direct = CreateFrame('CheckButton',addonName..'Favorite'..slot..'Direct',group,'UICheckButtonTemplate')
        row.direct = at(direct,group,502,1)
        direct:SetSize(29,29)
        -- A fixed action is always checked. Never carry that automatic check
        -- over to a normal phrase when the user replaces the command.
        row.sync = function()
            local forced = Q.AlwaysDirect(row.text:GetText())
            if forced then direct:SetChecked(true)
            elseif row.forced or row.text:GetText()=='' then direct:SetChecked(false) end
            row.forced = forced
            direct:SetEnabled(not forced)
        end
        row.text:SetScript('OnTextChanged',row.sync)
        local clear = Button(group,563,0,73,'Clear',function()
            row.label:SetText('');row.text:SetText('');row.sync();unfocus()
            status:SetText(L.EmptyOnSave)
        end)
        nav.Row(stops,2,{control=row.label,kind='EditField'}, {control=row.text,kind='EditField'},
            {control=direct,kind='Toggle',help='DirectHelp'}, {control=clear,help='EmptyOnSave'})
    end
    Line(pane,'LinksCredit',20,-301,'GameFontDisableSmall')
    recover = Button(pane,304,-294,148,'RecoverTop',function()
        local old = Q.PreviousTop()
        if not old then return end
        for _,spec in ipairs(Q.slots) do
            local row = rows[spec[1]]
            if spec[1]~=1 and row.label:GetText()=='' and row.text:GetText()=='' then
                fill(row,old)
                fill(rows[1],nil)
                movedTopTo = spec[1]
                recover:Hide()
                status:SetText(L.RecoverDone)
                nav.Refresh()
                return
            end
        end
        status:SetText(L.RecoverFull)
    end)
    local history = Button(pane,480,-294,156,'LinksClear',function()
        local now = GetTime()
        if not confirmUntil or now > confirmUntil or status:GetText() ~= L.LinksConfirm then
            confirmUntil = now + 4
            status:SetText(L.LinksConfirm)
            return
        end
        confirmUntil = nil
        addon.Links.ClearLinks()
        status:SetText(L.LinksCleared)
    end)
    nav.Row(stops,3,{control=recover},{control=history,help='ClearHistoryHelp'})
    Line(pane,'DirectHelp',20,-337,'GameFontHighlightSmall')
    Line(pane,'DraftHelp',20,-358,'GameFontHighlightSmall')
    Line(pane,'Example',20,-379,'GameFontDisableSmall')
    local saveButton = Button(pane,20,-438,182,'Save',function() save(false) end)
    local preview = Button(pane,230,-438,196,'SavePreview',function() save(true) end)
    local cancel = Button(pane,454,-438,182,'Cancel',function() switchPage(false,true) end)
    nav.Row(stops,4,{control=saveButton},{control=preview,help='PreviewHelp'},{control=cancel})
    pane:SetScript('OnHide',function()
        unfocus()
        if confirmUntil then status:SetText(''); confirmUntil = nil end
    end)
    return pane,function()
        local items = Q.List()
        links:SetChecked(addon.db.chatLinksEnabled)
        if addon.db.chatLinksEnabled then items[1] = Q.PreviousTop() end
        for slot, row in pairs(rows) do fill(row,items[slot]) end
        movedTopTo, confirmUntil = nil, nil
        layout()
        status:SetText('')
    end
end

-- General settings fit on one screen. Locked wheel overrides remain readable
-- but neither pointer clicks nor controller movement can change them.
local function makeGeneral(page, stops)
    local db, fields, syncing = addon.db, {}, false
    local y, section = -8, 1
    local function readback(fn) fields[#fields+1] = fn end
    local function apply(fn)
        if fn then fn() end
        refreshControls()
    end
    local function header(key)
        section = section + 1
        Line(page,key,18,y-4,'GameFontNormalLarge')
        local rule = at(page:CreateTexture(nil,'ARTWORK'),page,16,y-22)
        rule:SetSize(WIDTH-32,1)
        rule:SetColorTexture(1,.82,0,.35)
        y = y - 24
    end
    local function row(caption, manual)
        local host = at(CreateFrame('Button',nil,page),page,9,y)
        host:SetSize(WIDTH-18,28)
        y = y - 28
        local label = Line(host,caption,10,-7,'GameFontHighlight')
        if manual then
            readback(function()
                host:SetEnabled(not db.nativeLayout)
                if db.nativeLayout then label:SetTextColor(DISABLED_FONT_COLOR:GetRGB())
                else label:SetTextColor(1,1,1) end
            end)
        end
        return host
    end
    local function register(host, control, kind, step, help)
        nav.Row(stops,section,{anchor=host,control=control,kind=kind,step=step,help=help})
        host:SetScript('OnClick',function()
            if not control:IsEnabled() then return end
            if kind == 'range' then step(1) else control:Click() end
        end)
    end
    local function action(caption, key, click, manual, help)
        local host = row(caption,manual)
        local button = Button(host,373,-1,255,key,click)
        button:SetHeight(26)
        if manual then readback(function() button:SetEnabled(not db.nativeLayout) end) end
        register(host,button,nil,nil,help)
        return button
    end
    local function toggle(caption, key, invert, update)
        local host = row(caption)
        local box = at(CreateFrame('CheckButton',nil,host,'UICheckButtonTemplate'),host,486,0)
        box:SetSize(28,28)
        box:SetScript('OnClick', function()
            local flag = not not box:GetChecked()
            if invert then flag = not flag end
            if key == 'autoOpen' then addon.SetAutoOpen(flag) else db[key] = flag end
            apply(update)
        end)
        readback(function() box:SetChecked((not not db[key]) ~= (not not invert)) end)
        register(host,box,'Toggle',nil,key=='nativeLayout' and 'NativeHelp' or nil)
    end
    local function range(key, label, low, high, step, manual)
        local host = row(label,manual)
        local px = key == 'minimapGap'
        local units = px and 1 or 100
        local indicator = Line(host,'',570,-7,'GameFontHighlightSmall')
        local id = addonName .. 'Range_' .. key
        local slider = CreateFrame('Slider', id, host, 'OptionsSliderTemplate')
        at(slider,host,376,-5)
        slider:SetSize(180,18)
        slider:SetMinMaxValues(low, high)
        slider:SetValueStep(step)
        if slider.SetObeyStepOnDrag then slider:SetObeyStepOnDrag(true) end
        for _, suffix in ipairs({'Text','Low','High'}) do
            local region = _G[id..suffix]
            if region and region.SetText then region:SetText('') end
        end
        local function change(_,v)
            if syncing or (manual and db.nativeLayout) then return end
            local value = math.max(low,math.min(high,math.floor(v/step+.5)*step)) / units
            if value == db[key] then return end
            db[key] = value
            if key == 'guiOpacity' then apply()
            elseif px then apply(addon.RefreshMinimap)
            else apply(addon.RefreshWheel) end
        end
        slider:SetScript('OnValueChanged',change)
        register(host,slider,'range',function(dir) change(slider,db[key]*units+dir*step) end)
        readback(function()
            local locked = manual and db.nativeLayout
            slider:SetEnabled(not locked)
            local n = math.floor(db[key]*units+.5)
            slider:SetValue(n)
            indicator:SetText(locked and L.Synced or n .. (px and L.Pixels or '%'))
        end)
    end
    local function choice(key, label, names, choices)
        local manual = key ~= 'language'
        local host = row(label,manual)
        local function current()
            if not choices then return db[key] end
            for i, v in ipairs(choices) do if db[key] == v then return i end end
            return 1
        end
        local function step(dir, wrap)
            if manual and db.nativeLayout then return end
            local index = current() + dir
            if wrap then index = (index-1) % #names + 1 end
            if not names[index] then return end
            if not manual then addon.SetLanguage(choices[index]); return end
            db[key] = choices and choices[index] or index
            apply(addon.RefreshWheel)
        end
        local function arrow(x,dir,texture)
            local item = at(CreateFrame('Button',nil,host),host,x,-2)
            item:SetSize(24,24)
            local base = 'Interface\\Buttons\\UI-SpellbookIcon-'..texture..'Page-'
            item:SetNormalTexture(base..'Up')
            item:SetPushedTexture(base..'Down')
            item:SetDisabledTexture(base..'Disabled')
            item:SetHighlightTexture('Interface\\Buttons\\UI-Common-MouseHilight','ADD')
            item:SetScript('OnClick',function() step(dir) end)
            return item
        end
        local prev, nextButton = arrow(373,-1,'Prev'),arrow(604,1,'Next')
        local value = at(CreateFrame('Button',nil,host),host,397,0)
        value:SetSize(207,28)
        value:SetNormalFontObject('GameFontNormal')
        value:SetDisabledFontObject('GameFontDisable')
        value:SetScript('OnClick',function() step(1,true) end)
        register(host,value,'Cycle',step)
        readback(function()
            local locked = manual and db.nativeLayout
            local index = current()
            prev:SetEnabled(not locked and index > 1)
            nextButton:SetEnabled(not locked and index < #names)
            value:SetEnabled(not locked)
            local synced = key=='theme' and names[1] or 'NativeWheel'
            value:SetText(L[locked and synced or names[index]])
        end)
    end
    choice('language','Subtitle',{'LanguageAuto','LanguageEnglish','LanguageChinese'},{'AUTO','enUS','zhCN'})
    toggle('AutoOpen','autoOpen')
    local quick = action('Customize','',function() switchPage(true) end,false,'Controls')
    readback(function()
        local _, count, capacity = addon.Favorites.List()
        quick:SetText(L.FavoriteCount:format(count,capacity))
    end)
    header('WheelSection')
    toggle('MatchNative','nativeLayout',false,addon.RefreshWheel)
    range('scale','WheelSize',60,160,5,true)
    range('opacity','WheelOpacity',35,100,5,true)
    choice('theme','Highlight',{'Gold','Blue','Red','Green'})
    choice('placement','Position',{'Center','AboveChat','Custom'},{'CENTER','CHAT','CUSTOM'})
    action('ResetWheelPosition','CenterWheel',function()
        db.x, db.y, db.placement = 0, 0, 'CENTER'
        apply(addon.RefreshWheel)
    end,true)
    action('PreviewLabel','Preview',function()
        if addon.preview then addon.HideWheel() else addon.ShowWheel(nil,true) end
        nav.Refresh()
    end,false,'PreviewHelp')
    header('DisplaySection')
    toggle('ShowMinimap','minimapHidden',true,addon.RefreshMinimap)
    range('minimapGap','MinimapGap',0,20,1,false)
    action('MinimapDefaults','RestoreMinimap',function()
        db.minimapAngle, db.minimapGap, db.minimapHidden = 225, 6, false
        apply(addon.RefreshMinimap)
    end)
    range('guiOpacity','SettingsOpacity',45,100,5,false)
    action('WindowPosition','CenterSettings',function() position(0,0) end)
    return function()
        syncing = true
        for _, read in ipairs(fields) do read() end
        syncing = false
        window:SetAlpha(db.guiOpacity)
    end
end

local function launcher()
    local pane = CreateFrame('Frame',addonName .. 'RecoveryLauncher',UIParent)
    pane.name = addonName
    pane:SetSize(620,350)
    pane:Hide()
    Line(pane,addonName,24,-24,'GameFontNormalLarge')
    Line(pane,'SettingsDescription',24,-58,'GameFontHighlight')
    Button(pane,24,-94,236,'OpenSettings',addon.ShowVoiceWheelGUI)
    Button(pane,24,-132,236,'ResetSettings',function() position(0,0); addon.ShowVoiceWheelGUI() end)
    if Settings and Settings.RegisterAddOnCategory and Settings.RegisterCanvasLayoutCategory then
        addon.settingsCategory = Settings.RegisterCanvasLayoutCategory(pane, addonName)
        Settings.RegisterAddOnCategory(addon.settingsCategory)
    elseif InterfaceOptions_AddCategory then
        InterfaceOptions_AddCategory(pane)
        addon.settingsCategory = pane
    end
end

local function makeTabs(panel)
    local function tab(x, key, favorites)
        local button = CreateFrame('Button',nil,window)
        button:SetPoint('BOTTOM',panel,'TOP',x,9)
        button:SetSize(118,22)
        local text = button:CreateFontString(nil,'OVERLAY','GameFontNormal')
        text:SetPoint('CENTER',-2,0)
        setCaption(text,key)
        local pill = skin.CreatePill(button)
        local hint = button:CreateFontString(nil,'OVERLAY','GameFontHighlight')
        if favorites then hint:SetPoint('LEFT',button,'RIGHT',6,0)
        else hint:SetPoint('RIGHT',button,'LEFT',-10,0) end
        button:SetScript('OnClick',function() switchPage(favorites) end)
        return function(active)
            for _,piece in ipairs(pill) do piece:SetShown(active) end
            if active then text:SetTextColor(1,.82,0) else text:SetTextColor(.7,.7,.7) end
            hint:SetText(skin.KeyGlyph(favorites and 'PADRSHOULDER' or 'PADLSHOULDER'))
            hint:SetAlpha(active and .35 or 1)
        end
    end
    local left, right = tab(-60,'Settings',false), tab(66,'Favorites',true)
    return function(favorites) left(not favorites); right(favorites) end
end

function addon.InitializeOptions()
    if window then return end
    local inset
    local icon = addon.art..'chatcat_icon.tga'
    window, inset = skin.CreateWindow(addonName..'Settings',UIParent,addonName,icon)
    addon.settingsWindow, addon.settingsPanel = window, window
    window:Hide()
    window:SetSize(inset.left+WIDTH+inset.right,inset.top+36+HEIGHT+48+inset.bottom)
    window:SetClampedToScreen(true)
    window:SetClampRectInsets(-22,0,8,-44)
    window:SetFrameStrata('FULLSCREEN_DIALOG')
    window:SetFrameLevel(80)
    window:EnableMouse(true)
    if UISpecialFrames then table.insert(UISpecialFrames,addonName..'Settings') end
    if window.linksTitle then -- dialog fallback if PortraitFrameTemplate is absent
        local mark = at(window:CreateTexture(nil,'ARTWORK'),window,18,-9)
        mark:SetTexture(icon)
        mark:SetSize(50,50)
    end
    local close = window.CloseButton or at(CreateFrame('Button',nil,window,'UIPanelCloseButton'),window,WIDTH-10,-5)
    close:SetScript('OnClick',function() window:Hide() end)
    local title = at(CreateFrame('Frame',nil,window),window,62,0)
    title:SetSize(WIDTH-84,inset.top)
    title:EnableMouse(true)
    local finish = addon.Drag(title,function() return window:IsShown() end,
        function() return addon.db.guiX, addon.db.guiY end,position)

    local panel = at(skin.CreateQuestPanel(window),window,inset.left,-inset.top-36)
    panel:SetSize(WIDTH,HEIGHT)
    Line(window,'VersionHint',inset.left+6,-inset.top-36-HEIGHT-29,'GameFontDisableSmall')
    local tabs = makeTabs(panel)
    nav = createNavigation(panel)
    local general = CreateFrame('Frame',nil,panel)
    general:SetAllPoints(panel)
    local generalRows, favoriteRows = {}, {favorites=true}
    local readGeneral = makeGeneral(general,generalRows)
    local favorites, loadFavorites = makeFavoriteSettings(panel,favoriteRows)
    local current, loaded
    refreshControls = function()
        readGeneral()
        tabs(current)
        nav.Refresh()
    end
    -- Tab changes keep a draft for this session. Only explicit Cancel or
    -- closing the whole window throws it away. Never commit on Back.
    switchPage = function(showFavorites, cancel)
        if current == showFavorites then return end
        if cancel then loaded = false end
        if showFavorites and not loaded then loadFavorites(); loaded = true end
        current = showFavorites
        general:SetShown(not current)
        favorites:SetShown(current)
        tabs(current)
        nav.Page(current and favoriteRows or generalRows)
    end
    window:SetScript('OnShow',function()
        switchPage(false)
        nav.Start()
    end)
    window:SetScript('OnHide',function()
        finish()
        nav.Stop()
        current, loaded = nil, nil
        if addon.preview then addon.HideWheel() end
    end)
    position()
    launcher()
end
