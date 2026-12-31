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
    updateCount()
    if nav then nav.Refresh() end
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
function addon.OpenFavoriteSettings()
    if InCombatLockdown() then addon.Notify(L.Combat); return end
    if not window then createEditor() end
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
    addon.HideWheel()
    Settings.OpenToCategory(category:GetID())
end

-- The settings window owns its cursor, not Blizzard's SmartNavigation focus.
-- Every stop is a real mouse control; confirmation uses the same click handler.
local pass = {PADFORWARD=true, PADSYSTEM=true, PADSOCIAL=true}
local vertical = {PADDUP=-1, PADDDOWN=1}
local horizontal = {PADDLEFT=-1, PADDRIGHT=1}

local function inputAvailable()
    return not InCombatLockdown() and not addon.Browse.MenuOpen()
        and not (GamepadRadial and GamepadRadial:IsShown())
        and not (GameMenuFrame and GameMenuFrame:IsVisible())
        and not (StaticPopup1 and StaticPopup1:IsVisible())
        and not skin.IsOpen()
end

local function available(cell)
    local f = cell.control
    return f:IsVisible() and (not f.IsEnabled or f:IsEnabled())
end

local function createNavigation(panel)
    local nav, rows, selected, editing = {}, {}, nil, nil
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
            hint('PAD2',addon.preview and 'Back' or 'LinksClose')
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
            if addon.preview then endPreview() else window:Hide() end
        elseif key == 'PADLTRIGGER' or key == 'PADRTRIGGER' then
            jump(key == 'PADRTRIGGER' and 1 or -1)
        elseif vertical[key] then
            move(vertical[key])
        elseif horizontal[key] then
            across(horizontal[key])
        elseif key == 'PAD1' and available(selected) then
            local wasPreview = addon.preview
            if selected.kind == 'EditField' then selected.control:SetFocus()
            else selected.control:Click() end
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
        return window:IsShown() and inputAvailable()
    end
    function nav.Start()
        nav.Refresh()
        take(ready())
    end
    function nav.Stop()
        if editing then editing:ClearFocus() end
        if previewCover:IsShown() then previewMode(false) end
        held, selected, scroll = nil, nil, 0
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
local function makeFavoriteSettings(root)
    local Q = addon.Favorites
    local pane = CreateFrame('Frame', addonName .. 'FavoritesPane',root)
    pane:SetAllPoints(root)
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
        nav.Row(2,{control=row.label,kind='EditField'}, {control=row.text,kind='EditField'},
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
    nav.Row(3,{control=recover},{control=history,help='ClearHistoryHelp'})
    Line(pane,'DirectHelp',20,-337,'GameFontHighlightSmall')
    Line(pane,'DraftHelp',20,-358,'GameFontHighlightSmall')
    Line(pane,'Example',20,-379,'GameFontDisableSmall')
    local saveButton = Button(pane,20,-438,182,'Save',function() save(false) end)
    local preview = Button(pane,230,-438,196,'SavePreview',function() save(true) end)
    local cancel = Button(pane,454,-438,182,'Cancel',function() window:Hide() end)
    nav.Row(4,{control=saveButton},{control=preview,help='PreviewHelp'},{control=cancel})
    pane:SetScript('OnHide',function()
        unfocus()
        if confirmUntil then status:SetText(''); confirmUntil = nil end
    end)
    return function()
        local items = Q.List()
        links:SetChecked(addon.db.chatLinksEnabled)
        if addon.db.chatLinksEnabled then items[1] = Q.PreviousTop() end
        for slot, row in pairs(rows) do fill(row,items[slot]) end
        movedTopTo, confirmUntil = nil, nil
        layout()
        updateCount()
        status:SetText('')
    end
end

-- A native menu preview is independent of the editor. Keep the drag target
-- unobstructed and give mouse, gamepad and Escape the same exit path.
local previewBack
local function previewWheel()
    if not previewBack then
        local back = CreateFrame('Button',addonName..'PreviewBack',UIParent,'UIPanelButtonTemplate')
        back:Hide()
        back:SetSize(148,30)
        back:SetPoint('BOTTOMRIGHT',UIParent,'BOTTOMRIGHT',-36,32)
        back:SetFrameStrata('FULLSCREEN_DIALOG')
        back:SetFrameLevel(80)
        back:SetScript('OnClick',addon.HideWheel)
        back:SetScript('OnGamePadButtonDown',function(self,key)
            if InCombatLockdown() then return end
            local skip = pass[key] or not inputAvailable()
            self:SetPropagateKeyboardInput(not not skip)
            if not skip and key=='PAD2' then addon.HideWheel() end
        end)
        back:EnableGamePadButton(false)
        back:SetScript('OnHide',function()
            if not InCombatLockdown() then back:EnableGamePadButton(false) end
            if addon.preview then addon.HideWheel() end
        end)
        addon.wheel:HookScript('OnHide',function() if back:IsShown() then back:Hide() end end)
        if UISpecialFrames then table.insert(UISpecialFrames,addonName..'PreviewBack') end
        previewBack = back
    end
    addon.ShowWheel(nil,true)
    if addon.preview then
        previewBack:SetText(skin.KeyGlyph('PAD2')..'  '..L.Back)
        previewBack:EnableGamePadButton(true)
        previewBack:Show()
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
    local db, parent = addon.db
    local function manual() return not db.nativeLayout end
    local function field(key,label,default,get,set,options,lockedByLayout)
        local kind = options and Settings.VarType.Number or Settings.VarType.Boolean
        local setting = Settings.RegisterProxySetting(category,'CHATCAT_'..key:upper(),kind,
            function() return L[label] end,default,get,set)
        if options then
            local row = Settings.CreateSlider(category,setting,options,lockedByLayout and L.NativeHelp or nil)
            if lockedByLayout and parent and row and row.SetParentInitializer then row:SetParentInitializer(parent,manual) end
        else
            local row = Settings.CreateCheckbox(category,setting,key=='nativeLayout' and L.NativeHelp or nil)
            if key=='nativeLayout' then parent=row end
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
    local function range(key,label,default,low,high,step,update,lockedByLayout)
        local pixels = key=='minimapGap'
        local units = pixels and 1 or 100
        local function get() return math.floor(db[key]*units+.5) end
        local function set(v)
            db[key] = math.max(low,math.min(high,math.floor(v+.5))) / units
            if update then update() end
        end
        local function format(v) return ('%.0f'):format(v)..(pixels and L.Pixels or '%') end
        return field(key,label,default,get,set,slider(low,high,step,format),lockedByLayout)
    end
    -- Stepped choices keep left/right on the native slider instead of opening a dropdown.
    local function choice(key,label,names,values)
        local language = key=='language'
        local function get()
            if not values then return db[key] end
            for i,v in ipairs(values) do if db[key]==v then return i end end
            return 1
        end
        local function set(i)
            if not names[i] then return end
            if language then addon.SetLanguage(values[i]); return end
            db[key] = values and values[i] or i
            addon.RefreshWheel()
        end
        local function format(i) return L[names[i]] or names[i] end
        return field(key,label,1,get,set,slider(1,#names,1,format),not language)
    end
    field('autoOpen','AutoOpen',true,function() return db.autoOpen end,addon.SetAutoOpen)
    field('nativeLayout','MatchNative',true,function() return db.nativeLayout end,
        function(on) db.nativeLayout=on; addon.RefreshWheel() end)
    range('scale','WheelSize',100,60,160,5,addon.RefreshWheel,true)
    range('opacity','WheelOpacity',62,35,100,1,addon.RefreshWheel,true)
    choice('theme','Highlight',{'Gold','Blue','Red','Green'})
    local placement = choice('placement','Position',{'Center','AboveChat','Custom'},{'CENTER','CHAT','CUSTOM'})
    local icon = field('minimapHidden','ShowMinimap',true,function() return not db.minimapHidden end,
        function(on) db.minimapHidden=not on; addon.RefreshMinimap() end)
    local gap = range('minimapGap','MinimapGap',6,0,20,1,addon.RefreshMinimap)
    range('guiOpacity','SettingsOpacity',100,45,100,5,function()
        if window then window:SetAlpha(db.guiOpacity) end
    end)
    choice('language','Language',{'Auto','English','中文'},{'AUTO','enUS','zhCN'})
    if layout and CreateSettingsButtonInitializer then
        local function action(key,run,tip)
            layout:AddInitializer(CreateSettingsButtonInitializer('',function() return L[key] end,run,tip,false))
        end
        action('Customize',leaveSettings(addon.OpenFavoriteSettings))
        action('PreviewLabel',leaveSettings(previewWheel),L.PreviewHelp)
        action('ResetWheelPosition',function()
            db.x, db.y, db.placement = 0, 0, 'CENTER'
            addon.RefreshWheel()
            placement:NotifyUpdate()
        end)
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
    -- Older clients without native rows get the editor and preview shortcuts only.
    local canvas = Settings and Settings.RegisterAddOnCategory and Settings.RegisterCanvasLayoutCategory
    if not (canvas or InterfaceOptions_AddCategory) then return end
    local pane = CreateFrame('Frame',addonName .. 'RecoveryLauncher',UIParent)
    pane.name = addonName
    pane:SetSize(620,350)
    pane:Hide()
    Line(pane,addonName,24,-24,'GameFontNormalLarge')
    Button(pane,24,-58,236,'Customize',leaveSettings(addon.OpenFavoriteSettings))
    Button(pane,24,-96,236,'PreviewLabel',leaveSettings(previewWheel))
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
        finish()
        nav.Stop()
        if addon.preview then addon.HideWheel() end
    end)
end
