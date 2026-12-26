-- ChatCat | Settings. Each field owns its readback and user action.
local addonName, addon = ...
local L = addon.L
local window, refreshControls
-- Repaint static captions in place. Never rebuild the window or rewrite
-- user-entered text when changing languages.
local captions = {}
local function setCaption(item, key)
    if key == '' or key == addonName or key == 'X' then item:SetText(key); return end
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
    window:SetPoint('CENTER', UIParent, 'CENTER', s.guiX, s.guiY)
end
function addon.ShowVoiceWheelGUI()
    if window then position(); window:Show(); refreshControls() end
end
function addon.ToggleVoiceWheelGUI()
    if window and window:IsShown() then window:Hide() else addon.ShowVoiceWheelGUI() end
end
addon.OpenSettings = addon.ShowVoiceWheelGUI
function addon.RefreshOptions()
    if refreshControls then refreshControls() end
end

-- The spare sectors share one parchment icon. Edits stay local until
-- Save; closing this pane never discards an already saved binding.
local function makeFavoriteSettings(root, general)
    local Q = addon.Favorites
    local pane = CreateFrame('Frame', addonName .. 'FavoritesPane',root)
    pane:SetAllPoints(root)
    pane:Hide()
    local rows = {}
    local status = Line(pane,'',26,-502,'GameFontHighlightSmall')
    local recover, movedTopTo, confirmUntil
    local links = at(CreateFrame('CheckButton',addonName..'EnableChatLinks',pane,'UICheckButtonTemplate'),pane,255,-155)
    links:SetSize(28,28)
    Line(pane,'EnableChatLinks',289,-162,'GameFontHighlight')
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
        local y = -243
        for _,spec in ipairs(Q.slots) do
            local group = rows[spec[1]].group
            local visible = spec[1] ~= 1 or not enabled
            group:SetShown(visible)
            if visible then
                group:ClearAllPoints()
                at(group,pane,0,y)
                y = y - (enabled and 39 or 32)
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
    local function close()
        pane:Hide()
        general:Show()
        refreshControls()
    end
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
        refreshControls()
        status:SetText('|cff9ed898'..L.Saved..'|r')
        if preview then addon.PreviewFavorites() end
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
    Line(pane,'Customize',26,-161,'GameFontNormalLarge')
    Button(pane,482,-155,132,'BackToSettings',close)
    Line(pane,'FixedSlots',26,-194,'GameFontHighlightSmall')
    Line(pane,'Direction',27,-222)
    Line(pane,'Name',111,-222)
    Line(pane,'Content',228,-222)
    Line(pane,'DirectSend',468,-222)
    for _,spec in ipairs(Q.slots) do
        local slot = spec[1]
        local group = CreateFrame('Frame',nil,pane)
        group:SetSize(640,30)
        local icon = group:CreateTexture(nil,'ARTWORK')
        icon:SetTexture(addon.art..'commands_favorite.tga')
        icon:SetSize(30,30)
        at(icon,group,18,2)
        Line(group,spec[2],51,-7,'GameFontHighlightSmall')
        local row = { group=group, label=input(group,slot..'Name',115,92,Q.nameLimit),
                      text=input(group,slot..'Text',232,218,Q.byteLimit) }
        rows[slot] = row
        local direct = CreateFrame('CheckButton',addonName..'Favorite'..slot..'Direct',group,'UICheckButtonTemplate')
        row.direct = at(direct,group,481,1)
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
        Button(group,548,0,64,'Clear',function()
            row.label:SetText('');row.text:SetText('');row.sync();unfocus()
            status:SetText(L.EmptyOnSave)
        end)
    end
    Line(pane,'LinksCredit',26,-409,'GameFontDisableSmall')
    recover = Button(pane,328,-402,141,'RecoverTop',function()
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
                return
            end
        end
        status:SetText(L.RecoverFull)
    end)
    Button(pane,474,-402,140,'LinksClear',function()
        if not addon.Links then status:SetText(L.LinksRestart); return end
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
    Line(pane,'DirectHelp',26,-439,'GameFontHighlightSmall')
    Line(pane,'DraftHelp',26,-460,'GameFontHighlightSmall')
    Line(pane,'Example',26,-481,'GameFontDisableSmall')
    Button(pane,26,-537,176,'Save',function() save(false) end)
    Button(pane,220,-537,190,'SavePreview',function() save(true) end)
    Button(pane,428,-537,184,'Cancel',close)
    pane:SetScript('OnHide',unfocus)
    return function()
        local items = Q.List()
        links:SetChecked(addon.db.chatLinksEnabled)
        if addon.db.chatLinksEnabled then items[1] = Q.PreviousTop() end
        for slot, row in pairs(rows) do fill(row,items[slot]) end
        movedTopTo, confirmUntil = nil, nil
        layout()
        status:SetText('')
        general:Hide();pane:Show()
    end,close
end

local function makeGeneral(root)
    local db, fields, syncing = addon.db, {}, false
    local page = CreateFrame('Frame', nil, root)
    page:SetAllPoints(root)
    local openFavorites, closeFavorites = makeFavoriteSettings(root, page)
    function addon.OpenFavoriteSettings()
        addon.ShowVoiceWheelGUI()
        openFavorites()
    end
    local function readback(fn) fields[#fields+1] = fn end
    refreshControls = function()
        syncing = true
        for _, read in ipairs(fields) do read() end
        syncing = false
        root:SetAlpha(db.guiOpacity)
    end
    local function apply(fn)
        if syncing then return end
        if fn then fn() end
        refreshControls()
    end
    local function toggle(x, y, caption, key, invert, action)
        local box = at(CreateFrame('CheckButton', nil, page, 'UICheckButtonTemplate'), page, x, y)
        box:SetSize(28,28)
        Line(page, caption, x+34, y-7, 'GameFontHighlight')
        box:SetScript('OnClick', function()
            local flag = not not box:GetChecked()
            if invert then flag = not flag end
            if key == 'autoOpen' then addon.SetAutoOpen(flag) else db[key] = flag end
            apply(action)
        end)
        readback(function() box:SetChecked((not not db[key]) ~= (not not invert)) end)
    end
    local function range(key, label, x, y, low, high, step, manual)
        local px = key == 'minimapGap'
        local units = px and 1 or 100
        Line(page, label, x, y)
        local indicator = Line(page, '', x+210, y, 'GameFontHighlightSmall')
        local id = addonName .. 'Range_' .. key
        local slider = CreateFrame('Slider', id, page, 'OptionsSliderTemplate')
        at(slider, page, x+2, y-29)
        slider:SetSize(250,18)
        slider:SetMinMaxValues(low, high)
        slider:SetValueStep(step)
        if slider.SetObeyStepOnDrag then slider:SetObeyStepOnDrag(true) end
        for _, suffix in ipairs({'Text','Low','High'}) do
            local region = _G[id..suffix]
            if region and region.SetText then region:SetText('') end
        end
        local function round(v) return math.floor(v/step + .5)*step end
        slider:SetScript('OnValueChanged', function(_, v)
            if syncing or (manual and db.nativeLayout) then return end
            local value = math.max(low,math.min(high,round(v))) / units
            if value == db[key] then return end
            db[key] = value
            if key == 'guiOpacity' then apply()
            elseif px then apply(addon.RefreshMinimap)
            else apply(addon.RefreshWheel) end
        end)
        readback(function()
            local locked = manual and db.nativeLayout
            slider:SetEnabled(not locked)
            local n = math.floor(db[key]*units+.5)
            slider:SetValue(n)
            indicator:SetText(locked and L.Synced or n .. (px and L.Pixels or '%'))
        end)
    end
    local function cycle(key, x, y, names, choices)
        local function current()
            if not choices then return db[key] end
            for i, v in ipairs(choices) do if db[key] == v then return i end end
            return 1
        end
        local cycleButton = Button(page, x, y, 255, '', function()
            if db.nativeLayout then return end
            local nextIndex = current() % #names + 1
            db[key] = choices and choices[nextIndex] or nextIndex
            apply(addon.RefreshWheel)
        end)
        readback(function()
            cycleButton:SetEnabled(not db.nativeLayout)
            local synced = key=='theme' and names[1] or 'NativeWheel'
            cycleButton:SetText(L[db.nativeLayout and synced or names[current()]])
        end)
    end
    Line(page,'Settings',26,-163,'GameFontNormalLarge')
    local nextLanguage = {AUTO='enUS', enUS='zhCN', zhCN='AUTO'}
    local languageLabels = {AUTO='LanguageAuto', enUS='LanguageEnglish', zhCN='LanguageChinese'}
    local language = Button(page,132,-156,190,'',function()
        addon.SetLanguage(nextLanguage[db.language])
    end)
    readback(function() language:SetText(L[languageLabels[db.language]]) end)
    toggle(26,-202,'AutoOpen','autoOpen')
    toggle(342,-157,'MatchNative','nativeLayout',false,addon.RefreshWheel)
    local quick = Button(page,342,-193,255,'',openFavorites)
    readback(function()
        local _, count, capacity = addon.Favorites.List()
        quick:SetText(L.FavoriteCount:format(count,capacity))
    end)
    range('scale','WheelSize',26,-250,60,160,5,true)
    range('opacity','WheelOpacity',26,-323,35,100,5,true)
    Line(page,'Highlight',26,-396)
    cycle('theme',26,-420,{'Gold','Blue','Red','Green'})
    range('guiOpacity','SettingsOpacity',26,-465,45,100,5,false)
    Line(page,'Position',342,-237)
    cycle('placement',342,-259,{'Center','AboveChat','Custom'},{'CENTER','CHAT','CUSTOM'})
    local reset = Button(page,342,-294,255,'CenterWheel',function()
        db.x, db.y, db.placement = 0, 0, 'CENTER'
        apply(addon.RefreshWheel)
    end)
    readback(function() reset:SetEnabled(not db.nativeLayout) end)
    toggle(342,-341,'ShowMinimap','minimapHidden',true,addon.RefreshMinimap)
    range('minimapGap','MinimapGap',342,-394,0,20,1,false)
    Button(page,342,-461,255,'RestoreMinimap',function()
        db.minimapAngle, db.minimapGap, db.minimapHidden = 225, 6, false
        apply(addon.RefreshMinimap)
    end)
    Button(page,26,-532,255,'Preview',function()
        if addon.preview then addon.HideWheel() else addon.ShowWheel(nil,true) end
    end)
    Button(page,342,-532,255,'CenterSettings',function() position(0,0) end)
    Line(page,'Controls',26,-575,'GameFontHighlightSmall')
    return closeFavorites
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

function addon.InitializeOptions()
    if window then return end
    window = CreateFrame('Frame',addonName .. 'Settings',UIParent)
    addon.settingsWindow, addon.settingsPanel = window, window
    window:Hide()
    window:SetSize(640,600)
    window:SetClampedToScreen(true)
    window:SetFrameStrata('FULLSCREEN_DIALOG')
    window:SetFrameLevel(80)
    window:EnableMouse(true)
    local function band(x, y, width, height, r, g, b)
        local strip = window:CreateTexture(nil,'BACKGROUND')
        strip:SetSize(width,height)
        strip:SetColorTexture(r,g,b,1)
        at(strip,window,x,y)
    end
    band(0,0,640,600,.55,.37,.16)
    band(2,-2,636,596,.054,.070,.101)
    band(3,-3,634,133,.087,.111,.146)
    band(2,-135,636,1,.53,.38,.20)
    local mark = window:CreateTexture(nil,'ARTWORK')
    mark:SetTexture(addon.art .. 'chatcat_icon.tga')
    mark:SetSize(104,104)
    at(mark,window,54,-17)
    Line(window,addonName,194,-32,'GameFontNormalLarge')
    Line(window,'Subtitle',194,-63,'GameFontHighlight')
    Line(window,'VersionHint',194,-94,'GameFontDisableSmall')
    local title = at(CreateFrame('Frame',nil,window),window,0,0)
    title:SetSize(590,135)
    title:EnableMouse(true)
    local finish = addon.Drag(title,function() return window:IsShown() end,
        function() return addon.db.guiX, addon.db.guiY end,position)
    Button(window,598,-12,29,'X',function() window:Hide() end)
    local closePanes = makeGeneral(window)
    window:SetScript('OnHide',function()
        finish()
        closePanes()
        if addon.preview then addon.HideWheel() end
    end)
    position()
    launcher()
end
