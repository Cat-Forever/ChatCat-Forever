-- ChatCat | Native preferences and the single-page favorites editor.
local addonName, addon = ...
local L, skin = addon.L, addon.Links
local WIDTH, HEIGHT = 657, 484
local window, nav, countLabel, createEditor

local function updateCount()
    if not countLabel then return end
    local _, count, capacity = addon.Favorites.List()
    countLabel:SetText(L.FavoriteCount:format(count,capacity))
end

local function setCaption(item, key)
    if key == '' or key == addonName then item:SetText(key); return end
    item:SetText(key == 'VersionHint' and L[key]:format(addon.VERSION) or L[key])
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
    if not window then return end
    window:ClearAllPoints()
    local scale = window:GetScale()
    window:SetPoint('CENTER', UIParent, 'CENTER', s.guiX/scale, s.guiY/scale)
end
-- Overlay the editor like Chat Links. Never force chat to lose focus on
-- entry: that tears down the native gamepad bindings and refreshes the HUD.
-- Only an actual text field can borrow focus and need a return address.
local origin
local function captureChat(box)
    local frame = addon.Browse.Frame()
    if not frame or addon.GetActiveEditBox() ~= box then return end
    local draft = box:GetText()
    if (issecretvalue and issecretvalue(draft)) or type(draft) ~= 'string' then
        addon.Notify(L.DraftUnreadable)
        return
    end
    local kind = box:GetChatType()
    local state = {box=box, frame=frame, owner=box.chatFrame, draft=draft, kind=kind,
        cursor=box.GetCursorPosition and box:GetCursorPosition()}
    if kind == 'WHISPER' or kind == 'BN_WHISPER' then state.tell = box:GetTellTarget() end
    if kind == 'CHANNEL' then state.channel = box:GetChannelTarget() end
    return state
end
function addon.OpenFavoriteSettings(box)
    if InCombatLockdown() then addon.Notify(L.Combat); return end
    if not window then createEditor() end
    if not window:IsShown() then
        if box then
            origin = captureChat(box)
            if not origin then return end
        end
        if skin.IsOpen() then skin.menu:Hide() end
        addon.StopChat('pause')
        -- Reserve room for the external button bar on small displays.
        local w,h = UIParent:GetWidth(), UIParent:GetHeight()
        if w and h and w > 0 and h > 0 then
            window:SetScale(math.min(1,w/(window:GetWidth()+48),h/(window:GetHeight()+96)))
        end
        position()
        window:Show()
    end
end

function addon.OpenSettings()
    if InCombatLockdown() then addon.Notify(L.Combat); return end
    if window and window:IsShown() then window:Hide(); return end
    local category = addon.settingsCategory
    if not (category and category.GetID and Settings and Settings.OpenToCategory) then
        addon.OpenFavoriteSettings()
        return
    end
    if skin.IsOpen() then skin.menu:Hide() end
    addon.StopChat('pause')
    Settings.OpenToCategory(category:GetID())
end

-- The settings window owns its cursor, not Blizzard's SmartNavigation focus.
-- Every stop is a real mouse control; confirmation uses the same click handler.
local pass = {PADFORWARD=true, PADSYSTEM=true, PADSOCIAL=true, PADLSTICK=true}
local vertical = {PADDUP=-1, PADDDOWN=1}
local horizontal = {PADDLEFT=-1, PADDRIGHT=1}

local function inputAvailable()
    return not InCombatLockdown() and not addon.Browse.MenuOpen()
        and not (GamepadRadial and GamepadRadial:IsShown())
        and not (GameMenuFrame and GameMenuFrame:IsVisible())
        and not (StaticPopup1 and StaticPopup1:IsVisible())
        and not skin.IsOpen()
end

local function resumeChat(state)
    if not state.borrowed or not inputAvailable() or not addon.db.autoOpen or addon.GetActiveEditBox()
        or (GetCurrentKeyBoardFocus and GetCurrentKeyBoardFocus()) then return end
    local frame, box = state.frame, state.box
    local dock = frame.isDocked and frame.dock
    if box.chatFrame ~= state.owner or (dock and dock.selected ~= frame)
        or (frame.IsVisible and not frame:IsVisible()) then return end
    local draft = box:GetText()
    if (issecretvalue and issecretvalue(draft)) or (draft ~= '' and draft ~= state.draft) then return end
    -- Only after typing in an editor field: let the original edit box's
    -- OnEditFocusGained handle activation. Don't call the chat controller,
    -- choose a different box, or rewrite unchanged native attributes.
    if not box.SetFocus then return end
    if box.IsShown and not box:IsShown() then box:Show() end
    box:SetFocus()
    if addon.GetActiveEditBox() ~= box then return end
    if draft ~= state.draft then box:SetText(state.draft) end
    local changed = false
    if state.tell and state.tell ~= box:GetTellTarget() then box:SetTellTarget(state.tell); changed = true end
    if state.channel and state.channel ~= box:GetChannelTarget() then box:SetChannelTarget(state.channel); changed = true end
    if state.kind and state.kind ~= box:GetChatType() then box:SetChatType(state.kind); changed = true end
    if changed and box.UpdateHeader then box:UpdateHeader() end
    if state.cursor and box.SetCursorPosition then box:SetCursorPosition(state.cursor) end
end

local function available(cell)
    local f = cell.control
    return f:IsVisible() and (not f.IsEnabled or f:IsEnabled())
end

local function createNavigation(panel)
    local nav, rows, selected, editing = {}, {}, nil, nil
    local held, repeatIn, scroll, downs = nil, 0, 0, {}
    local active = false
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

    local function draw()
        if not selected then return end
        local anchor = selected.control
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
            if #rows[selected.row] > 1 then hint('DPAD_LEFTRIGHT','SelectField') end
            hint('PAD1',selected.kind or 'Activate')
            if rows[selected.row].section < rows[#rows].section then hint('PADRTRIGGER','NextSection')
            else hint('PADLTRIGGER','PreviousSection') end
            hint('PAD2',origin and 'Back' or 'LinksClose')
        end
        footer:SetPrompts(prompts)
        help:SetText(L[editing and 'EditingHelp' or selected.help or 'FavoritesHelp'])
    end

    local function selectCell(cell)
        if editing and editing ~= cell.control then editing:ClearFocus() end
        selected = cell
        draw()
    end

    -- Query visibility and enabled state at move time: a row may have just
    -- disappeared, or a /roll may have locked its Direct checkbox.
    function nav.Row(section, ...)
        local row = {section=section, ...}
        rows[#rows+1] = row
        for col,cell in ipairs(row) do
            cell.row,cell.col = #rows,col
            local function follow()
                if cell ~= selected and available(cell) then selectCell(cell) end
            end
            local function hover()
                if not editing then follow() end
            end
            cell.control:HookScript('OnEnter',hover)
            cell.control:HookScript('OnMouseDown',follow)
            if cell.kind == 'EditField' then
                cell.control:HookScript('OnEditFocusGained',function(self)
                    if origin then origin.borrowed = true end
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
        while rows[index] do
            local nearest
            for col,cell in ipairs(rows[index]) do
                if available(cell) and (not nearest or math.abs(col-column) < math.abs(nearest.col-column)) then
                    nearest = cell
                end
            end
            if nearest then selectCell(nearest); return end
            index = index + dir
        end
    end
    function nav.Refresh()
        if not window:IsShown() then return end
        if selected and available(selected) then draw() else findRow(1,1,1) end
    end
    local function move(dir)
        findRow(selected.row + dir, dir, selected.col)
    end
    local function jump(dir)
        local target = math.max(1,rows[selected.row].section + dir)
        for index,row in ipairs(rows) do
            if row.section == target then findRow(index,1,1); return end
        end
    end
    local function across(dir)
        local row = rows[selected.row]
        for col = selected.col + dir, dir == 1 and #row or 1, dir do
            if available(row[col]) then selectCell(row[col]); return end
        end
    end
    local function press(key)
        if editing then
            if key == 'PAD1' or key == 'PAD2' then editing:ClearFocus() end
        elseif key == 'PAD2' then
            window:Hide()
        elseif key == 'PADLTRIGGER' or key == 'PADRTRIGGER' then
            jump(key == 'PADRTRIGGER' and 1 or -1)
        elseif vertical[key] then
            move(vertical[key])
        elseif horizontal[key] then
            across(horizontal[key])
        elseif key == 'PAD1' and available(selected) then
            if selected.kind == 'EditField' then selected.control:SetFocus()
            else selected.control:Click() end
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
            window:EnableGamePadStick(on)
            footer:SetShown(on)
            cursor:SetShown(on)
        end
    end
    local function ready()
        return window:IsShown() and inputAvailable()
    end
    function nav.Start()
        nav.Refresh()
        take(ready())
    end
    function nav.Stop()
        if editing then editing:ClearFocus() end
        held, selected, scroll = nil, nil, 0
        take(false)
    end

    window:SetScript('OnGamePadButtonDown',function(_, key)
        local skip = not active or not ready() or pass[key] or not selected
        propagate(not not skip)
        if skip or downs[key] then return end
        held = nil
        -- Keep Back/Cancel (including release) off the chat box underneath.
        if origin and not editing and (key == 'PAD2' or (key == 'PAD1' and selected.cancel)) then
            downs[key] = 'close'
            return
        end
        downs[key] = true
        if not editing and (vertical[key] or horizontal[key]) then held,repeatIn = key,.4 end
        press(key)
    end)
    window:SetScript('OnGamePadButtonUp',function(_, key)
        if key == held then held = nil end
        propagate(not downs[key]) -- don't eat the release of the key that opened us
        local close = downs[key] == 'close'
        downs[key] = nil
        if close and ready() then window:Hide() end
    end)
    window:SetScript('OnGamePadStick',function(self, stick)
        return skin.PassStick(self, stick, active and ready())
    end)
    window:SetScript('OnUpdate',function(_, elapsed)
        take(ready())
        if not active or not selected or editing then return end
        if held then
            if skin.IsKeyHeld(held) == false then downs[held] = nil; held = nil; return end
            repeatIn = repeatIn - elapsed
            if repeatIn <= 0 then repeatIn = .11; press(held) end
        else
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
        elseif window:IsShown() then
            origin = nil -- combat and world transitions cancel the return
            window:Hide()
        end
    end)
    -- Installing gamepad scripts enables input on a frame, even before Show.
    window:EnableGamePadButton(false)
    window:EnableGamePadStick(false)
    return nav
end

-- Keep edits local until the user explicitly saves.
local function makeFavoriteSettings(root)
    local Q = addon.Favorites
    local pane = CreateFrame('Frame', addonName .. 'FavoritesPane',root)
    pane:SetAllPoints(root)
    local rows = {}
    local status = Line(pane,'',20,-403,'GameFontHighlightSmall')
    status:SetWidth(WIDTH-40)
    status:SetJustifyH('LEFT')
    local confirmUntil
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
    links:SetScript('OnClick',function()
        unfocus()
        confirmUntil = nil
        local enabled = not not links:GetChecked()
        status:SetText(enabled == addon.db.chatLinksEnabled and '' or (enabled and L.LinksOnPending or L.LinksOffPending))
    end)
    local function save()
        unfocus()
        local values = {}
        for slot, row in pairs(rows) do
            values[slot] = {label=row.label:GetText(), text=row.text:GetText(),
                            direct=not row.forced and not not row.direct:GetChecked()}
        end
        local ok, err = Q.Save(values,not not links:GetChecked())
        if not ok then status:SetText('|cffff9678'..err..'|r'); return end
        status:SetText('|cff9ed898'..L.Saved..'|r')
        updateCount()
        nav.Refresh()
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
    Line(pane,'Customize',58,-20,'GameFontNormalLarge')
    countLabel = Line(pane,'',510,-21,'GameFontHighlight')
    nav.Row(1,{control=links,kind='Toggle'})
    Line(pane,'FixedSlots',20,-51,'GameFontHighlightSmall')
    Line(pane,'Direction',20,-79)
    Line(pane,'Name',126,-79)
    Line(pane,'Content',253,-79)
    Line(pane,'DirectSend',478,-79)
    for index,slot in ipairs(Q.slots) do
        local group = CreateFrame('Frame',nil,pane)
        group:SetSize(WIDTH,30)
        at(group,pane,0,-103-(index-1)*37)
        local icon = group:CreateTexture(nil,'ARTWORK')
        icon:SetTexture(addon.art..'commands_favorite.tga')
        icon:SetSize(30,30)
        at(icon,group,18,2)
        Line(group,'',56,-7,'GameFontHighlight'):SetText(tostring(index))
        local row = { label=input(group,slot..'Name',130,96,Q.nameLimit),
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
        nav.Row(2,{control=row.label,kind='EditField'}, {control=row.text,kind='EditField'},
            {control=direct,kind='Toggle',help='DirectHelp'}, {control=clear,help='EmptyOnSave'})
    end
    Line(pane,'LinksCredit',20,-301,'GameFontDisableSmall')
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
    nav.Row(3,{control=history,help='ClearHistoryHelp'})
    Line(pane,'DirectHelp',20,-337,'GameFontHighlightSmall')
    Line(pane,'DraftHelp',20,-358,'GameFontHighlightSmall')
    Line(pane,'Example',20,-379,'GameFontDisableSmall')
    local saveButton = Button(pane,20,-438,182,'Save',save)
    local cancel = Button(pane,454,-438,182,'Cancel',function() window:Hide() end)
    nav.Row(4,{control=saveButton},{control=cancel,cancel=true})
    pane:SetScript('OnHide',function()
        unfocus()
        if confirmUntil then status:SetText(''); confirmUntil = nil end
    end)
    return function()
        local items = Q.List()
        links:SetChecked(addon.db.chatLinksEnabled)
        for slot, row in pairs(rows) do fill(row,items[slot]) end
        confirmUntil = nil
        updateCount()
        status:SetText('')
    end
end

-- Never draw a second window over Blizzard's confirmation for pending settings.
local function leaveSettings(run)
    return function()
        if InCombatLockdown() then addon.Notify(L.Combat); return end
        if SettingsPanel and SettingsPanel.Close and SettingsPanel:IsShown() then
            SettingsPanel:Close(true)
            if SettingsPanel:IsShown() then return end
        end
        run()
    end
end

local function nativeSettings()
    local category, layout = Settings.RegisterVerticalLayoutCategory(addonName)
    addon.settingsCategory = category
    local db = addon.db
    local function field(key,label,default,get,set,options)
        local kind = options and Settings.VarType.Number or Settings.VarType.Boolean
        -- Forever evaluates name callbacks during registration. Keep the setting
        -- name plain: the native action bar also reads this registry before casting.
        local setting = Settings.RegisterProxySetting(category,'CHATCAT_'..key:upper(),kind,
            L[label],default,get,set)
        if options then
            Settings.CreateSlider(category,setting,options)
        else
            Settings.CreateCheckbox(category,setting)
        end
        return setting
    end
    local function slider(low,high,step,format)
        local options = Settings.CreateSliderOptions(low,high,step)
        if options.SetLabelFormatter and MinimalSliderWithSteppersMixin and MinimalSliderWithSteppersMixin.Label then
            options:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right,format)
        end
        return options
    end
    local function range(key,label,default,low,high,step,update)
        local pixels = key=='minimapGap'
        local units = pixels and 1 or 100
        local function get() return math.floor(db[key]*units+.5) end
        local function set(v)
            db[key] = math.max(low,math.min(high,math.floor(v+.5))) / units
            if update then update() end
        end
        local function format(v) return ('%.0f'):format(v)..(pixels and L.Pixels or '%') end
        return field(key,label,default,get,set,slider(low,high,step,format))
    end
    field('autoOpen','AutoOpen',true,function() return db.autoOpen end,addon.SetAutoOpen)
    local icon = field('minimapHidden','ShowMinimap',true,function() return not db.minimapHidden end,
        function(on) db.minimapHidden=not on; addon.RefreshMinimap() end)
    local gap = range('minimapGap','MinimapGap',6,0,20,1,addon.RefreshMinimap)
    range('guiOpacity','SettingsOpacity',100,45,100,5,function()
        if window then window:SetAlpha(db.guiOpacity) end
    end)
    if layout and CreateSettingsButtonInitializer then
        local function action(key,run)
            layout:AddInitializer(CreateSettingsButtonInitializer('',L[key],run,nil,false))
        end
        action('Customize',leaveSettings(addon.OpenFavoriteSettings))
        action('RestoreMinimap',function()
            db.minimapAngle, db.minimapGap, db.minimapHidden = 225, 6, false
            addon.RefreshMinimap()
            gap:NotifyUpdate()
            icon:NotifyUpdate()
        end)
        action('ResetSettings',function() position(0,0) end)
    end
    Settings.RegisterAddOnCategory(category)
end

function addon.RegisterSettings()
    if addon.settingsCategory then return end
    if Settings and Settings.RegisterVerticalLayoutCategory and Settings.RegisterAddOnCategory
        and Settings.RegisterProxySetting and Settings.VarType and Settings.CreateCheckbox
        and Settings.CreateSliderOptions and Settings.CreateSlider then
        nativeSettings()
        return
    end
    -- Older clients without native rows get the editor shortcut only.
    local canvas = Settings and Settings.RegisterAddOnCategory and Settings.RegisterCanvasLayoutCategory
    if not (canvas or InterfaceOptions_AddCategory) then return end
    local pane = CreateFrame('Frame',addonName .. 'RecoveryLauncher',UIParent)
    pane.name = addonName
    pane:SetSize(620,350)
    pane:Hide()
    Line(pane,addonName,24,-24,'GameFontNormalLarge')
    Button(pane,24,-58,236,'Customize',leaveSettings(addon.OpenFavoriteSettings))
    if canvas then
        addon.settingsCategory = canvas(pane,addonName)
        Settings.RegisterAddOnCategory(addon.settingsCategory)
    else
        InterfaceOptions_AddCategory(pane)
        addon.settingsCategory = pane
    end
end

-- No custom frames are needed to view or change general preferences.
createEditor = function()
    local inset
    local icon = addon.art..'chatcat_icon.tga'
    window, inset = skin.CreateWindow(addonName..'Settings',UIParent,addonName,icon)
    addon.settingsWindow, addon.settingsPanel = window, window
    window:Hide()
    window:SetSize(inset.left+WIDTH+inset.right,inset.top+10+HEIGHT+48+inset.bottom)
    window:SetClampedToScreen(true)
    window:SetClampRectInsets(-22,0,8,-44)
    window:SetFrameStrata('FULLSCREEN_DIALOG')
    window:SetFrameLevel(80)
    window:EnableMouse(true)
    -- The client's global left-click handler also clears keyboard focus.
    -- Treat clicks inside our overlay like clicks on chat autocomplete;
    -- outside clicks and actual EditBox focus transfers remain native.
    if EventRegistry and EventRegistry.RegisterCallback then
        EventRegistry:RegisterCallback('UI.QueryStickyFocusFrames',function(owner,request)
            if origin and owner:IsVisible() and origin.box:HasFocus() and owner:IsMouseOver() then
                request:AddFrame(owner)
            end
        end,window)
    end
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

    local panel = at(skin.CreateQuestPanel(window),window,inset.left,-inset.top-10)
    panel:SetSize(WIDTH,HEIGHT)
    Line(window,'VersionHint',inset.left+6,-inset.top-10-HEIGHT-29,'GameFontDisableSmall')
    nav = createNavigation(panel)
    local loadFavorites = makeFavoriteSettings(panel)
    window:SetScript('OnShow',function()
        window:SetAlpha(addon.db.guiOpacity)
        loadFavorites()
        nav.Start()
    end)
    window:SetScript('OnHide',function()
        local state = origin
        origin = nil
        finish()
        nav.Stop()
        if state then resumeChat(state) end
    end)
end
