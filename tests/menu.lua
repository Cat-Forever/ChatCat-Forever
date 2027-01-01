-- Drive the real option bindings through the same vertical list as MapCat.
local addon,host,widget=...
local rows,category,buttons={},{},{}
buttons.rows,buttons.opened=rows,0
function category:GetID()return 52 end
local function event(key,...)
    assert(host.events[key],key)
    host.scripts.OnEvent(host,key,...)
end
event('PLAYER_LOGIN')
assert(not addon.settingsCategory and host.events.ADDON_LOADED)
local layout={AddInitializer=function(_,button)buttons[#buttons+1]=button end}
MinimalSliderWithSteppersMixin={Label={Right=1}}
function CreateSettingsButtonInitializer(_,text,click,_,search)
    assert(search==false and type(text)=='string' and text~='')
    return {text=text,click=click}
end
Settings={
    VarType={Boolean='boolean',Number='number'},
    OpenToCategory=function(id) assert(id==52);buttons.opened=buttons.opened+1 end,
    RegisterCanvasLayoutCategory=function()error('expected a focusable list')end,
    RegisterVerticalLayoutCategory=function(name)assert(name=='ChatCat');return category,layout end,
    RegisterProxySetting=function(cat,id,kind,title,default,get,set)
        assert(cat==category and id:match('^CHATCAT_') and not rows[id])
        assert(type(title)=='string' and title~='', 'proxy names must never invoke addon code: '..id)
        assert(type(default)==kind and type(get())==kind)
        local row={name=title,get=get,set=set,default=default}
        function row:NotifyUpdate() self.display=get() end
        rows[id]=row
        return row
    end,
    CreateCheckbox=function(_,row) assert(type(row.get())=='boolean');row.checkbox=true;return row end,
    CreateSliderOptions=function(low,high,step) return {low=low,high=high,step=step,
        SetLabelFormatter=function(self,_,format)self.format=format end} end,
    CreateSlider=function(_,row,options)
        row.options=options
        function row:SetParentInitializer(parent,predicate) self.parent,self.enabled=parent,predicate end
        return row
    end,
    RegisterAddOnCategory=function(cat)assert(cat==category and not category.registered);cat.registered=true end,
}
event('ADDON_LOADED','OtherAddon');assert(not addon.settingsCategory)
event('ADDON_LOADED','Blizzard_Settings_Shared')
addon.RegisterSettings()
assert(addon.settingsCategory==category and category.registered and not host.events.ADDON_LOADED)
assert(not addon.settingsWindow and not ChatCatRange_scale and not ChatCatSettings)
assert(not rows.CHATCAT_LANGUAGE and not addon.SetLanguage)
assert(#buttons==5 and buttons[1].text=='自定义常用项' and buttons[2].text=='预览聊天轮盘')

function buttons.test()
    local db,window=addon.db,addon.settingsWindow
    SettingsPanel=widget()
    function SettingsPanel:Close(skipMenu) assert(skipMenu);if not self.pending then self:Hide() end end
    assert(not window:IsShown() and not window.buttons and addon.Browse.MenuOpen())
    local auto,layout,scale=rows.CHATCAT_AUTOOPEN,rows.CHATCAT_NATIVELAYOUT,rows.CHATCAT_SCALE
    assert(auto.checkbox and layout.checkbox and scale.parent==layout)
    auto.set(false);assert(not db.autoOpen);auto.set(true);assert(db.autoOpen and not addon.wheel:IsShown())
    layout.set(true);assert(not scale.enabled())
    layout.set(false);assert(scale.enabled())
    scale.set(125);assert(db.scale==1.25 and scale.options.format(scale.get())=='125%')
    local opacity=rows.CHATCAT_OPACITY
    opacity.set(opacity.default);assert(db.opacity==.62 and opacity.options.step==1)
    rows.CHATCAT_THEME.set(4);rows.CHATCAT_PLACEMENT.set(2)
    assert(db.theme==4 and db.placement=='CHAT')
    local icon=rows.CHATCAT_MINIMAPHIDDEN
    icon.set(false);assert(db.minimapHidden and not addon.minimapButton:IsShown())
    icon.set(true);rows.CHATCAT_MINIMAPGAP.set(14)
    assert(not db.minimapHidden and addon.minimapButton:IsShown() and db.minimapGap==14)
    rows.CHATCAT_GUIOPACITY.set(65);assert(db.guiOpacity==.65 and window.alpha==.65)
    assert(scale.name=='轮盘大小' and rows.CHATCAT_THEME.options.format(4)=='翡翠绿')
    assert(not window:IsShown() and not window.buttons,'ordinary settings stay in the right pane')
    db.guiX,db.guiY=105,200;buttons[5].click();assert(db.guiX==0 and db.guiY==0)
    db.x,db.y=99,35;buttons[3].click()
    assert(db.x==0 and db.y==0 and db.placement=='CENTER' and rows.CHATCAT_PLACEMENT.display==1)
    icon.set(false);buttons[4].click()
    assert(icon.display and addon.minimapButton:IsShown() and rows.CHATCAT_MINIMAPGAP.display==6)
    SettingsPanel.pending=true;buttons[1].click();assert(not window:IsShown())
    SettingsPanel.pending=false;buttons[1].click()
    assert(not SettingsPanel:IsShown() and ChatCatFavoritesPane:IsVisible() and window.buttons)
    SettingsPanel:Show();window.scripts.OnUpdate(window,.02);assert(not window.buttons)
    window:Hide();buttons[2].click()
    assert(not window:IsShown() and not SettingsPanel:IsShown() and addon.preview and ChatCatPreviewBack:IsVisible())
    assert(ChatCatPreviewBack.buttons and not window.buttons)
    ChatCatPreviewBack.scripts.OnGamePadButtonDown(ChatCatPreviewBack,'PAD2')
    assert(not addon.preview and not ChatCatPreviewBack:IsShown() and not ChatCatPreviewBack.buttons and not window:IsShown())
    buttons[2].click();ChatCatPreviewBack:Hide();assert(not addon.preview)
    buttons[2].click();addon.wheel.scripts.OnEvent(addon.wheel,'PLAYER_REGEN_DISABLED')
    assert(not addon.preview and not ChatCatPreviewBack:IsShown())
    print('PASS: static native titles, no language switch, preferences, lockouts, resets, editor handoff, standalone preview exit and combat cleanup')
end
return buttons
