-- ChatCat | Settings. Each field owns its readback and user action.
local addonName, addon = ...
local window, refreshControls
local function at(widget, parent, x, y)
    widget:SetPoint('TOPLEFT', parent, 'TOPLEFT', x, y)
    return widget
end
local function Line(host, text, x, y, style)
    local item = host:CreateFontString(nil, 'OVERLAY', style or 'GameFontNormal')
    item:SetText(text)
    return at(item, host, x, y)
end
local function Button(host, x, y, width, text, click)
    local item = CreateFrame('Button', nil, host, 'UIPanelButtonTemplate')
    item:SetText(text)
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

-- ChatCat's contact picker shares the general window but no chat controls.
-- A separate pane keeps the native chat edit box and the main controls untouched.
local function MakeWhisperSettings(parent, generalPane)
    local W = addon.Whispers
    local pane = CreateFrame('Frame',nil,parent)
    pane:SetAllPoints(parent)
    pane:Hide()
    local page, perPage, redraw = 1, 7
    local pinnedRows, friendRows = {}, {}
    local title = Line(pane,'',26,-163,'GameFontNormalLarge')
    local slots = Line(pane,'',26,-193,'GameFontHighlightSmall')
    local function close()
        pane:Hide()
        generalPane:Show()
        refreshControls()
    end
    Button(pane,480,-157,132,'返回常规设置',close)
    Line(pane,'已固定 · 点击取消',26,-237)
    Line(pane,'好友列表 · 点击固定',320,-237)
    local filter=CreateFrame('EditBox',addonName..'FriendFilter',pane,'InputBoxTemplate')
    filter:SetSize(130,25)
    filter:SetPoint('TOPLEFT',pane,'TOPLEFT',480,-230)
    filter:SetAutoFocus(false)
    filter:SetMaxLetters(40)
    filter:SetScript('OnEscapePressed',function(self) self:ClearFocus() end)
    filter:SetScript('OnEnterPressed',function(self) self:ClearFocus() end)
    Line(pane,'搜索名字或战网昵称',477,-207,'GameFontDisableSmall')
    for i=1,W.maxPins do
        pinnedRows[i]=Button(pane,26,-266-(i-1)*39,252,'',function(self)
            if self.contact then W.Unpin(self.contact); redraw() end
        end)
    end
    for i=1,perPage do
        friendRows[i]=Button(pane,319,-266-(i-1)*35,294,'',function(self)
            if self.contact then W.Pin(self.contact); redraw() end
        end)
    end
    Line(pane,'固定好友排在最前，剩余位置由最近\n收发的密语补齐，同一联系人只占一格。',26,-476,'GameFontHighlightSmall')
    Line(pane,'只切换密语对象，不自动发送。',26,-540,'GameFontDisableSmall')
    local empty = Line(pane,'未找到好友，请检查好友列表或搜索词。',322,-275,'GameFontDisableSmall')
    local prev = Button(pane,319,-521,86,'上一页',function() page=page-1;redraw() end)
    local nextButton = Button(pane,527,-521,86,'下一页',function() page=page+1;redraw() end)
    local count = Line(pane,'',438,-528,'GameFontHighlightSmall')
    redraw = function()
        local pins = W.Pins()
        title:SetText('密语轮盘  ·  已固定 '..#pins..' / '..W.maxPins)
        slots:SetText('固定好友 '..#pins..' 人  +  最近密语最多 '..(W.limit-#pins)..' 人')
        for i,button in ipairs(pinnedRows) do
            button.contact = pins[i]
            button:SetText(i..'    '..(pins[i] or '未固定'))
            button:SetEnabled(pins[i]~=nil)
        end
        local q = (filter:GetText() or ''):lower()
        local available = {}
        for _,row in ipairs(W.Friends()) do
            if q=='' or row.name:lower():find(q,1,true) then available[#available+1]=row end
        end
        local total=math.max(1,math.ceil(#available/perPage))
        page=math.max(1,math.min(page,total))
        for i,button in ipairs(friendRows) do
            local row=available[(page-1)*perPage+i]
            button.contact=row and row.name
            button:SetShown(row~=nil)
            if row then
                local fixed = W.Pinned(row.name)
                local prefix = fixed and '已固定' or (row.bn and '战网' or '角色')
                button:SetText(prefix..'   '..row.name)
                button:SetEnabled(not fixed and #pins<W.maxPins)
            end
        end
        empty:SetShown(#available==0)
        count:SetText(page..' / '..total)
        prev:SetEnabled(page>1)
        nextButton:SetEnabled(page<total)
    end
    filter:SetScript('OnTextChanged',function() page=1; redraw() end)
    pane:SetScript('OnHide',function() filter:ClearFocus() end)
    for _,event in ipairs({'FRIENDLIST_UPDATE','BN_FRIEND_LIST_SIZE_CHANGED','BN_FRIEND_INFO_CHANGED','BN_CONNECTED','BN_DISCONNECTED'}) do
        pcall(pane.RegisterEvent,pane,event)
    end
    pane:SetScript('OnEvent',function(self) if self:IsVisible() then redraw() end end)
    return function()
        page=1
        filter:SetText('')
        generalPane:Hide()
        pane:Show()
        redraw()
    end,close
end


-- The three spare sectors share one parchment icon. Edits stay local until
-- Save; closing this pane never discards an already saved binding.
local function makeFavoriteSettings(root, general)
    local Q = addon.Favorites
    local pane = CreateFrame('Frame', addonName .. 'FavoritesPane',root)
    pane:SetAllPoints(root)
    pane:Hide()
    local rows = {}
    local status = Line(pane,'',26,-502,'GameFontHighlightSmall')
    local function unfocus()
        for _, row in pairs(rows) do row.label:ClearFocus(); row.text:ClearFocus() end
    end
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
        local ok, err = Q.Save(values)
        if not ok then status:SetText('|cffff9678'..err..'|r'); return end
        refreshControls()
        status:SetText('|cff9ed898常用项已保存。|r')
        if preview then addon.PreviewFavorites() end
    end
    local function input(id,x,y,width,limit)
        local f = at(CreateFrame('EditBox',addonName..'Favorite'..id,pane,'InputBoxTemplate'),pane,x,y)
        f:SetSize(width,27)
        f:SetAutoFocus(false)
        f:SetMaxLetters(limit)
        f:SetScript('OnEscapePressed',function(self) self:ClearFocus() end)
        f:SetScript('OnEnterPressed',function(self) self:ClearFocus() end)
        return f
    end
    Line(pane,'常用页  ·  自定义常用项',26,-161,'GameFontNormalLarge')
    Button(pane,482,-155,132,'返回常规设置',close)
    Line(pane,'正右固定为 Roll 点（1–100）。以下三个位置可独立设置，留空则隐藏。',26,-199,'GameFontHighlightSmall')
    Line(pane,'方向',27,-238)
    Line(pane,'名称（限 5 字）',111,-238)
    Line(pane,'常用语或 /命令',228,-238)
    Line(pane,'直接发送',468,-238)
    for i,spec in ipairs(Q.slots) do
        local y, slot = -266-(i-1)*51, spec[1]
        local icon = pane:CreateTexture(nil,'ARTWORK')
        icon:SetTexture(addon.art..'commands_favorite.tga')
        icon:SetSize(35,35)
        at(icon,pane,23,y+4)
        Line(pane,spec[2],65,y-7,'GameFontHighlight')
        local row = { label=input(slot..'Name',115,y,92,Q.nameLimit),
                      text=input(slot..'Text',232,y,218,Q.byteLimit) }
        rows[slot] = row
        local direct = CreateFrame('CheckButton',addonName..'Favorite'..slot..'Direct',pane,'UICheckButtonTemplate')
        row.direct = at(direct,pane,481,y+1)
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
        Button(pane,548,y,64,'清除',function()
            row.label:SetText('');row.text:SetText('');row.sync();unfocus()
            status:SetText('保存后，该位置将留空。')
        end)
    end
    Line(pane,'勾选后，摇杆回中只发送该项内容，不会连同已有草稿一起发出。',26,-427,'GameFontHighlightSmall')
    Line(pane,'不勾选则填入聊天框，等你确认。预览时不会发送。',26,-452,'GameFontHighlightSmall')
    Line(pane,'内容最多 255 字节。示例：名称填「集合」，内容填「我到门口了，等你们。」',26,-477,'GameFontDisableSmall')
    Button(pane,26,-537,176,'保存常用项',function() save(false) end)
    Button(pane,220,-537,190,'保存并预览常用页',function() save(true) end)
    Button(pane,428,-537,184,'取消并返回',close)
    pane:SetScript('OnHide',unfocus)
    return function()
        local items = Q.List()
        for slot, row in pairs(rows) do
            local item = items[slot]
            row.label:SetText(item and item.label or '')
            row.text:SetText(item and item.text or '')
            row.sync()
            row.direct:SetChecked(row.forced or (item and item.direct) or false)
            if row.text.SetCursorPosition then row.text:SetCursorPosition(0) end
        end
        status:SetText('')
        general:Hide();pane:Show()
    end,close
end

local function makeGeneral(root)
    local db, fields, syncing = addon.db, {}, false
    local page = CreateFrame('Frame', nil, root)
    page:SetAllPoints(root)
    local openPicker, closePicker = MakeWhisperSettings(root, page)
    local openFavorites, closeFavorites = makeFavoriteSettings(root, page)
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
            indicator:SetText(locked and '同步' or n .. (px and ' 像素' or '%'))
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
            local synced = key=='theme' and names[1] or '原生主轮盘'
            cycleButton:SetText(db.nativeLayout and synced or names[current()])
        end)
    end
    Line(page,'常规设置',26,-163,'GameFontNormalLarge')
    toggle(26,-202,'在聊天框输入时自动打开轮盘','autoOpen')
    toggle(342,-157,'跟随原生主轮盘的位置、大小和配色','nativeLayout',false,addon.RefreshWheel)
    local pins = Button(page,342,-193,124,'',openPicker)
    local quick = Button(page,473,-193,124,'',openFavorites)
    readback(function()
        local book = addon.Whispers
        pins:SetText(('密语好友  %d/%d'):format(#book.Pins(),book.maxPins))
        local _, count = addon.Favorites.List()
        quick:SetText(('常用项  %d/%d'):format(count,#addon.Favorites.slots))
    end)
    range('scale','轮盘大小',26,-250,60,160,5,true)
    range('opacity','轮盘不透明度',26,-323,35,100,5,true)
    Line(page,'选中区域颜色',26,-396)
    cycle('theme',26,-420,{'原生金色','冰蓝','赤红','翡翠绿'})
    range('guiOpacity','设置窗口不透明度',26,-465,45,100,5,false)
    Line(page,'轮盘位置',342,-237)
    cycle('placement',342,-259,{'屏幕中央','聊天框上方','自定义位置'},{'CENTER','CHAT','CUSTOM'})
    local reset = Button(page,342,-294,255,'重置为屏幕中央',function()
        db.x, db.y, db.placement = 0, 0, 'CENTER'
        apply(addon.RefreshWheel)
    end)
    readback(function() reset:SetEnabled(not db.nativeLayout) end)
    toggle(342,-341,'显示小地图图标','minimapHidden',true,addon.RefreshMinimap)
    range('minimapGap','小地图图标间距',342,-394,0,20,1,false)
    Button(page,342,-461,255,'恢复小地图图标',function()
        db.minimapAngle, db.minimapGap, db.minimapHidden = 225, 6, false
        apply(addon.RefreshMinimap)
    end)
    Button(page,26,-532,255,'显示 / 隐藏轮盘预览',function()
        if addon.preview then addon.HideWheel() else addon.ShowWheel(nil,true) end
    end)
    Button(page,342,-532,255,'将设置窗口移回中央',function() position(0,0) end)
    Line(page,'右摇杆回中确认，向下翻页。短按 R3 编辑，长按浏览。关闭同步后可拖动预览轮盘。',26,-575,'GameFontHighlightSmall')
    return function() closePicker(); closeFavorites() end
end

local function launcher()
    local pane = CreateFrame('Frame',addonName .. 'RecoveryLauncher',UIParent)
    pane.name = addonName
    pane:SetSize(620,350)
    pane:Hide()
    Line(pane,addonName,24,-24,'GameFontNormalLarge')
    Line(pane,'调整聊天轮盘、密语好友和小地图入口。',24,-58,'GameFontHighlight')
    Button(pane,24,-94,236,'打开轮盘设置',addon.ShowVoiceWheelGUI)
    Button(pane,24,-132,236,'重置设置窗口位置',function() position(0,0); addon.ShowVoiceWheelGUI() end)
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
    Line(window,'魔兽世界：无限  ·  手柄聊天轮盘',194,-63,'GameFontHighlight')
    Line(window,'v'..addon.VERSION..'    ·    拖动标题栏移动窗口',194,-94,'GameFontDisableSmall')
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
