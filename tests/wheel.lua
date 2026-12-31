-- Run with Lua 5.1 from the addon root. No network or client is needed.
local addonName='ChatCat'
local addon, frames, calls = {}, {}, {}
local methods = {}
local function widget(name)
    local f = setmetatable({scripts={}, events={}, shown=true, scale=1, textures={}}, {__index=methods})
    if name then _G[name]=f end
    return f
end
function CreateFrame(kind,name,parent,template)
    local f=widget(name); frames[#frames+1]=f
    f.type,f.parent,f.template=kind,parent,template
    if template=='PortraitFrameTemplate' then
        f.CloseButton=widget()
        function f:SetTitle(text) self.title=text end
        function f:SetPortraitToAsset(icon) self.portrait=icon end
    elseif template=='InputPromptOneIconWithTextTemplate' then
        f.parent=parent
        function f:SetPromptInputIconKey(i,k) assert(i==1);self.key=k end
        function f:SetPromptText(t) self.text=t;self:SetSize(24+4+#t*5,24) end
    end
    return f
end
function methods:SetScript(k,fn) self.scripts[k]=fn end
function methods:HookScript(k,fn)
    local old=self.scripts[k]
    self.scripts[k]=function(...) if old then old(...) end;fn(...) end
end
function methods:Click()
    if not self:IsEnabled() then return end
    if self.type=='CheckButton' then self:SetChecked(not self:GetChecked()) end
    if self.scripts.OnClick then self.scripts.OnClick(self,'LeftButton') end
end
function methods:RegisterEvent(e) self.events[e]=true end
function methods:UnregisterEvent(e) self.events[e]=nil end
function methods:UnregisterAllEvents() self.events={} end
function methods:CreateTexture(_,layer,template,level) local t=widget(); t.level=level; table.insert(self.textures,t); return t end
function methods:CreateMaskTexture() return widget() end
function methods:CreateFontString()
    local label=widget()
    self.labels=self.labels or {}
    table.insert(self.labels,label)
    return label
end
function methods:SetSize(w,h) self.width,self.height=w,h end
function methods:SetWidth(w) self.width=w end
function methods:GetSize() return self.width,self.height end
function methods:GetWidth() return self.width end
function methods:GetHeight() return self.height end
function methods:SetPoint(...) self.point={...} end
function methods:SetScale(v) self.scale=v end
function methods:GetScale() return self.scale end
function methods:GetEffectiveScale() return self.scale end
function methods:GetCenter() return self.cx,self.cy end
function methods:GetFrameLevel() return 1 end
function methods:SetTexture(path) self.texture=path; self.atlas=nil end
function methods:SetAtlas(a,resize)
    self.atlas=a; self.texture=nil
    if resize then local t=C_Texture.GetAtlasInfo(a); self:SetSize(t.width,t.height) end
end
function methods:SetText(t) self.text=t;self.writes=(self.writes or 0)+1 end
function methods:SetVertexColor(...) self.color={...} end
function methods:GetText() return self.text or '' end
function methods:GetStringWidth() return #self:GetText()*5 end
function methods:SetAutoFocus() end
function methods:SetMaxLetters() end
function methods:SetFocus()
    self.focus=true
    if self.scripts.OnEditFocusGained then self.scripts.OnEditFocusGained(self) end
end
function methods:ClearFocus()
    if not self.focus then return end
    self.focus=false
    if self.scripts.OnEditFocusLost then self.scripts.OnEditFocusLost(self) end
end
function methods:IsVisible() return self.shown and (not self.parent or not self.parent.IsVisible or self.parent:IsVisible()) end
function UnitGUID() return 'TestGUID' end
function GetLocale() return 'zhCN' end
LOOT_ITEM_SELF='You receive loot: %s.'
TRADESKILL_LOG_FIRSTPERSON='You create %s.'
function GetNormalizedRealmName() return '甲服' end
function RegionalUniqueNamesEnabled() return false end -- legacy compatibility fixtures
function methods:SetShown(v) self.shown=v end
function methods:IsShown() return self.shown end
function methods:Show() self.shown=true; if self.scripts.OnShow then self.scripts.OnShow(self) end end
function methods:Hide() self.shown=false; if self.scripts.OnHide then self.scripts.OnHide(self) end end
function methods:SetRotation(r) self.angle=r end
function methods:SetAlpha(a) self.alpha=a end
function methods:GetAlpha() return self.alpha or 1 end
function methods:SetTexCoord(...) self.uv={...} end
function methods:SetDesaturated(v) self.dim=v end
function methods:AddMaskTexture(t)
    self.masks=self.masks or {}
    table.insert(self.masks,t)
end
function methods:SetEnabled(v) self.enabled=v end
function methods:IsEnabled() return self.enabled~=false end
function methods:EnableGamePadButton(v) assert(not v or self==ChatCatSettings or self==ChatCatPreviewBack);self.buttons=v end
function methods:EnableGamePadStick(v)self.stickEnabled=v end
function methods:SetPropagateKeyboardInput(v)self.propagate=v end
function methods:GetPropagateKeyboardInput()return self.propagate end
function methods:SetIgnoreParentAlpha(v)self.ignoreParentAlpha=v end
function methods:CreateAnimationGroup()return widget()end
function methods:CreateAnimation()return widget()end
for name in ('SetClampRectInsets SetLooping SetOrder SetSmoothing Play SetTarget SetOffset SetDuration EnableMouseWheel SetNormalFontObject SetDisabledFontObject SetNormalTexture SetPushedTexture SetDisabledTexture SetHighlightTexture'):gmatch('%S+') do
    methods[name]=function() end
end
for name in ('SetColorTexture SetSnapToPixelGrid SetTexelSnappingBias SetAllPoints SetBlendMode SetFrameStrata SetFrameLevel SetMovable SetClampedToScreen EnableMouse SetDrawLayer SetShadowOffset SetShadowColor SetTextColor SetJustifyH SetJustifyV RegisterForDrag RegisterForClicks SetHeight ClearAllPoints SetWordWrap SetChecked SetMinMaxValues SetValueStep SetValue'):gmatch('%S+') do
    methods[name]=function() end
end
function methods:SetChecked(value) self.checked=not not value end
function methods:GetChecked()return self.checked==true end
local font={GetRGB=function() return 1,1,1 end}
NORMAL_FONT_COLOR,DISABLED_FONT_COLOR=font,font
C_Texture={GetAtlasInfo=function(a)
    if a=='gamepad-largecursor-white' then return {width=32,height=32} end
    if a=='gamepad-radial-menu-wheelbg' then return nil end -- exercise bundled fallback; native tested below
    return {width=180,height=200} -- also check non-square atlas regions
end}
UIParent=widget(); UIParent.cx,UIParent.cy,UIParent.scale=900,540,0.8
Minimap=widget(); Minimap:SetSize(140,140)
UIErrorsFrame={AddMessage=function(_,msg) calls.error=msg end}
LE_PARTY_CATEGORY_HOME,LE_PARTY_CATEGORY_INSTANCE=1,2
local party,instance,raid,guild,combat=true,false,true,true,false
function IsInGroup(category)
    if category==LE_PARTY_CATEGORY_HOME then return party end
    assert(category==LE_PARTY_CATEGORY_INSTANCE); return instance
end
function InCombatLockdown() return combat end
function IsInRaid() return raid end
function IsInGuild() return guild end
function ReloadUI() calls.reload=(calls.reload or 0)+1 end
function FollowUnit(unit) assert(unit=='target'); calls.follow=(calls.follow or 0)+1 end
function UnitExists() return true end
function UnitIsPlayer() return true end
-- Simulate the native R3 ping, an unrelated gamepad key, and combat lockdown.
local r3, guard, binding, combatState, pingCount = false, nil, nil, nil, 0
local binds, clears, blockedWrites = 0, 0, 0
local padGuard, padState, padBinds, failRight=nil,nil,{},false
local padMap={PADDLEFT='LeftButton',PADDRIGHT='RightButton',PADDUP='MiddleButton',PADDDOWN='Button4'}
local function padLive()for k,button in pairs(padMap)do if padBinds[k]~=button then return false end end;return true end
local shoulders={bindings={}}
local shortcuts={keys={}}
-- Real secure actions are performed by the client between PreClick and
-- PostClick. Here we only record what the physical key would have run.
local function shortcut(key, down)
    local guard=shortcuts.owner
    local button=assert(shortcuts.keys[key],key)
    guard.scripts.PreClick(guard,button,down)
    local macro=guard.macrotext1
    if macro then
        assert(down and guard.type1=='macro' and guard.useOnKeyDown and button=='LeftButton')
    end
    guard.scripts.PostClick(guard,button,down)
    assert(not guard.macrotext1)
    return macro
end
local function tapKey(key)
    local result=shortcut(key,true)
    if shortcuts.keys[key] then assert(not shortcut(key,false)) end
    return result
end
local function latestKey()tapKey('PAD3')end
C_GamePad={ButtonBindingToIndex=function(k) return ({PADRSTICK=0,PADLSHOULDER=1,PADRSHOULDER=2})[k] end,
    GetDeviceMappedState=function() return {buttons={r3,false,false}} end}
function methods:SetAttribute(key,value) self[key]=value end
function RegisterStateDriver(owner,state,values)
    assert(state=='combat' and values=='[combat] combat; idle')
    if owner==_G[addonName..'Shortcuts'] then
        assert(not shortcuts.owner and owner.template:find('SecureActionButtonTemplate'))
        shortcuts.owner=owner
        shortcuts.driver=assert(loadstring('return function(self,newstate) '..owner['_onstate-combat']..' end'))()
        return
    end
    if owner==_G[addonName..'TabBindings'] then
        assert(not shoulders.owner)
        shoulders.owner=owner
        shoulders.driver=assert(loadstring('return function(self,newstate) '..owner['_onstate-combat']..' end'))()
        return
    end
    if guard then
        assert(not padGuard and owner==_G[addonName..'BrowseDPad'])
        padGuard=owner;padState=assert(loadstring('return function(self, newstate) '..owner['_onstate-combat']..' end'))()
        return
    end
    guard=owner
    combatState=assert(loadstring('return function(self, newstate) '..owner['_onstate-combat']..' end'))()
end
function SetOverrideBindingClick(owner,priority,key,name,button)
    if combat then blockedWrites=blockedWrites+1; error('lockdown') end
    if owner==shortcuts.owner then
        assert(_G[name]==owner and priority and not shortcuts.keys[key] and not padBinds[key])
        assert(({PADDUP=true,PADDDOWN=true,PADDLEFT=true,PAD3=true,PAD4=true})[key])
        if shortcuts.fail and next(shortcuts.keys) then return false end
        shortcuts.keys[key]=button;return
    end
    if owner==shoulders.owner then
        assert(priority and (key=='PADLSHOULDER' or key=='PADRSHOULDER') and not shoulders.bindings[key])
        assert(_G[name]==owner and button=='LeftButton')
        shoulders.bindings[key]=button
        return
    end
    if owner==padGuard then
        assert(_G[name]==padGuard and priority and not padBinds[key] and not shortcuts.keys[key])
        assert(padMap[key]==button)
        if failRight and next(padBinds) then error('second binding failed') end
        padBinds[key]=button;return
    end
    assert(owner==guard and not binding and priority==true and key=='PADRSTICK')
    assert(_G[name]==guard and button=='LeftButton' and type(owner.scripts.OnClick)=='function')
    binding=owner; binds=binds+1
end
function ClearOverrideBindings(owner)
    if combat then blockedWrites=blockedWrites+1; error('lockdown') end
    if owner==shortcuts.owner then shortcuts.keys={};return end
    if owner==shoulders.owner then shoulders.bindings={};return end
    if owner==padGuard then padBinds={};return end
    assert(owner==guard); binding=nil; clears=clears+1
end
function methods:ClearBindings()
    if self==shortcuts.owner then assert(combat);shortcuts.keys={};return end
    if self==shoulders.owner then assert(combat);shoulders.bindings={};return end
    if self==padGuard then assert(combat);padBinds={};return end
    assert(self==guard and combat); binding=nil
end
local edit={text='组队来人',focused=true}
function edit:HasFocus() return self.focused end
function edit:ClearFocus()self.focused=false end
function edit:SetChatType(v) self.kind=v end
function edit:SetTellTarget(v) self.tell=v end
function edit:SetChannelTarget(v) self.target=v end
function edit:SetStickyType(v) self.sticky=v end
function edit:UpdateHeader() self.updated=(self.updated or 0)+1 end
function edit:GetText() return self.text end
function edit:SetText(t) self.text=t end
function edit:SetCursorPosition(p) self.cursor=p end
ACTIVE_CHAT_EDIT_BOX=edit
UISpecialFrames={}
C_XMLUtil={GetTemplateInfo=function(id) if id=='PortraitFrameTemplate' then return {} end end}
local channels={7,'综合 - 暴风城',false, 5,'交易 - 城市',false, 9,'大脚世界频道',false, 3,'寻求组队',false}
function GetChannelList() return unpack(channels) end
GamepadChatWheelDB={whispers={TestGUID={pins={'旧固定好友','伙伴#2468'},recent={}}},exclusiveR3=false,customPositionUiparentV071=true,scale=1.2,placement='CUSTOM',x=-100,y=110,opacity=.62}
GamepadChatWheelDB.favorites={[6]={label='集合',text='门口',direct=true},[5]={label='你好',text='嗨',direct=false},
    [4]={label='骰子',text='/roll'},[7]={label='招手',text='/wave'},[3]={label='谢谢',text='/thanks'}}
for line in io.lines(addonName..'.toc') do
    local file=line:match('^(%w+%.lua)')
    if file then assert(loadfile(file))(addonName,addon) end
end
for _,f in ipairs(frames) do
    if f.events.ADDON_LOADED then f.scripts.OnEvent(f,'ADDON_LOADED',addonName) end
end
local menu=assert(loadfile('tests/menu.lua'))(addon,frames[1],widget)
assert(addon.db.exclusiveR3==nil and addon.SetExclusiveR3==nil)
do
    local items,count=addon.Favorites.List()
    assert(count==4 and items[8].direct and items[8].text=='门口' and items[2].action=='ROLL')
    local previous=addon.Favorites.PreviousTop()
    assert(not items[1] and previous.text=='嗨' and not previous.direct and items[7].text=='/wave' and items[3].text=='/thanks')
    for slot=4,6 do assert(not addon.db.favorites[slot]) end
    assert(addon.Favorites.Save({}))
end
addon.OpenFavoriteSettings(); addon.settingsWindow:Hide()
do
    local prefix=('Interface/AddOns/'..addonName..'/Textures/'):gsub('/','\\')
    assert(addon.db==GamepadChatWheelDB)
    assert(addon.settingsCategory and not _G[addonName..'RecoveryLauncher'])
    assert(addon.minimapButton.brandIcon.texture==prefix..'chatcat_minimap.tga')
    local settings=addon.settingsWindow
    assert(settings.template=='PortraitFrameTemplate' and settings.title==addonName)
    assert(settings.portrait==prefix..'chatcat_icon.tga' and UISpecialFrames[1]=='ChatCatSettings')
    assert(not settings.buttons and not settings.stickEnabled)
end
local w=addon.wheel
assert(not w:IsShown() and w.width==400 and w.height==590)
assert(not binding and binds==0)
local function poll() frames[1].scripts.OnUpdate(frames[1],0.25) end
poll(); assert(w:IsShown() and w.point[4]==312 and w.point[5]==0 and w.scale==1)
assert(guard and binding==guard and binds==1)
local lights,dims,icons={},{},{}
local face
local function near(a,b) return math.abs(a-b)<1e-6 end
for _,t in ipairs(w.textures) do
    assert(not t.masks, 'composited mask seam')
    assert(t.atlas~='gamepad-radial-menu-wheelbg' and t.atlas~='gamepad-radial-menu-selected')
    if t.texture and t.texture:find('radial_eight.tga',1,true) then
        assert(not t.angle)
        if t.level==-5 then assert(not face); face=t
        elseif t.level==-4 then lights[#lights+1]=t
        else assert(t.level==-3 and t.dim); dims[#dims+1]=t end
    elseif t.point and t.point[2]==face and t.width==64 then
        icons[#icons+1]=t
    end
end
assert(#icons==8 and #lights==8 and #dims==8 and face)
assert(face.point[2]==w and face.point[4]==0 and face.point[5]==10)
-- Check the real TGA, not only the sprite metadata. Resolve samples through
-- the actual UV and anchor used by the renderer. TGA row zero is the bottom.
local function checkDial()
    local count,name=8,'radial_eight.tga'
    assert(face.shown and face.alpha==1 and face.texture:find(name,1,true))
    assert(face.width==512 and face.height==512)
    assert(face.uv[1]==0 and face.uv[2]==.5 and face.uv[3]==0 and face.uv[4]==.5)
    local step=360/count
    local file=assert(io.open('Textures/'..name,'rb'))
    local h=file:read(18)
    assert(h:byte(1)==0 and h:byte(3)==2 and h:byte(17)==32 and h:byte(18)==8)
    assert(h:byte(13)==0 and h:byte(14)==4 and h:byte(15)==0 and h:byte(16)==4)
    local function alpha(t,deg,radius)
        local dx,dy=radius*math.cos(math.rad(deg)),radius*math.sin(math.rad(deg))
        local x=math.floor(dx-t.point[4]+t.width/2)
        local y=math.floor(t.point[5]-dy+t.height/2)
        assert(x>=0 and x<t.width and y>=0 and y<t.height)
        x,y=x+1024*t.uv[1],y+1024*t.uv[3]
        file:seek('set',18+4*(1024*(1023-y)+x)+3)
        return file:read(1):byte()
    end
    for i=1,count do
        local t,dim=lights[i],dims[i]
        local a=-90+(5-i)*step
        local radius=i%2==0 and 112*math.sqrt(2)-28 or 122
        assert(near(icons[i].point[4],radius*math.cos(math.rad(a))))
        assert(near(icons[i].point[5],radius*math.sin(math.rad(a))))
        assert(t.texture==face.texture and dim.texture==face.texture)
        assert(t.point[2]==face and dim.point[2]==face and not t.angle and not dim.angle)
        for j=1,4 do assert(dim.uv[j]==t.uv[j]) end
        assert(dim.point[4]==t.point[4] and dim.point[5]==t.point[5])
        assert(t.width==256 and t.height==256 and dim.width==256 and dim.height==256)
        assert(t.uv[2]-t.uv[1]==.25 and t.uv[4]-t.uv[3]==.25)
        for r=95,210,5 do
            for _,offset in ipairs({3-step/2,0,step/2-3}) do
                assert(alpha(t,a+offset,r)>130 and alpha(face,a+offset,r)>230,'sector gap')
            end
            for _,offset in ipairs({-step/2-1,-step/2,step/2,step/2+1}) do
                assert(alpha(t,a+offset,r)<4,'highlight crossed divider')
                assert(alpha(face,a+offset,r)>230,'ring seam')
            end
        end
        for _,r in ipairs({72,82,221,232}) do assert(alpha(t,a,r)<4,'highlight crossed rim') end
    end
    file:close()
end
checkDial()
local function checkLights(index)
    for i,t in ipairs(lights) do assert(t.shown==(i==index)) end
end
-- Even clients with all Blizzard atlases must use the bundled wheel icons.
local function checkArtwork(expected)
    for i,t in ipairs(icons) do
        local name=expected[i]
        assert(t.shown==(name~=nil), 'wrong icon visibility in slot '..i)
        if name then
            local path='Textures/'..name..'.tga'
            assert(not t.atlas and t.texture==('Interface/AddOns/'..addonName..'/'..path):gsub('/','\\'), path)
            assert(t.scale==1 and t.width==64 and t.height==64)
            local file=assert(io.open(path,'rb')); local h=file:read(18); file:close()
            assert(h:byte(3)==2 and h:byte(13)==128 and h:byte(14)==0 and h:byte(15)==128 and h:byte(16)==0)
            assert(h:byte(17)==32 and h:byte(18)==8)
        end
    end
end
local channelIcons={
    'channels_say_icon','channels_party_icon','channels_raid_icon','channels_guild_icon',
    'channels_reply_icon','channels_trade_icon','channels_groupfinder_icon','channels_general_icon',
}
checkArtwork(channelIcons)
GamepadRadial=widget(); GamepadRadial.scale=1; GamepadRadial.cx, GamepadRadial.cy=976,456
addon.RefreshWheel(); assert(w.scale==1.25 and w.point[4]==256 and w.point[5]==24)
addon.db.nativeLayout=false; addon.RefreshWheel(); assert(w.scale==1.2 and math.abs(w.point[4]*1.2+100)<1e-6)
assert(face.shown and near(face.alpha,.62))
addon.db.nativeLayout=true; addon.RefreshWheel()
local function stick(deg,mag)
    local a=math.rad(deg); mag=mag or 1
    w.scripts.OnGamePadStick(w,'Camera',math.cos(a)*mag, math.sin(a)*mag,mag)
end
local function choose(deg) stick(deg); stick(0,0) end
local function page(key)
    local owner=shoulders.owner
    local mouse=assert(shoulders.bindings[key or 'PADRSHOULDER'])
    owner.scripts.OnClick(owner,mouse,true)
    owner.scripts.OnClick(owner,mouse,false)
end
local expected={'SAY','PARTY','RAID','GUILD',false,5,3,9}
for i, dest in ipairs(expected) do
    if dest then
        local angle=-90+(5-i)*45
        for _,diff in ipairs({-22,0,22}) do
            stick(angle+diff)
            checkLights(i)
            stick(0,0)
            if type(dest)=='number' then assert(edit.kind=='CHANNEL' and edit.target==dest)
            else assert(edit.kind==dest) end
            assert(edit.kind==edit.sticky and edit.text=='组队来人')
        end
    end
end
assert(edit.updated==21)
-- Whisper page: seven people plus the dedicated down/back sector.
local W=addon.Whispers
local function fire(event,...)
    for _,f in ipairs(frames) do
        if f.events[event] then f.scripts.OnEvent(f,event,...) end
    end
end
local function incoming(sender)
    fire('CHAT_MSG_WHISPER','never-save-message-body',sender)
end
local function label(text)
    for _,l in ipairs(w.labels) do
        if l.shown and l.text and l.text:find(text,1,true) then return true end
    end
end
local dots={}
for _,t in ipairs(w.textures) do
    if t.atlas and t.atlas:find('gamepad-radialgamemenu-cursorbg-',1,true) and t.width==15 then
        dots[#dots+1]=t
    end
end
assert(#dots==2)
local function checkPageDots(main)
    assert(face.shown and face.texture:find('radial_eight.tga',1,true))
    for i,t in ipairs(dots) do
        assert(t.shown==(main~=nil))
        if main then assert(t.atlas:find(i==main and 'neutral' or 'inactive',1,true)) end
    end
end
local function back()
    choose(-90);assert(label('聊天频道'));checkPageDots(1)
end
local function outgoing(contact)
    fire('CHAT_MSG_WHISPER_INFORM','never-save-message-body',contact)
end
local function whisperPage()
    checkPageDots(1);choose(-90)
    assert(label('密语') and not label('聊天频道'));checkPageDots(nil)
end
assert(not addon.ApplyChannel(5,edit) and not label('综合'))
local previous=edit.updated
whisperPage(); assert(label('暂无密语') and label('返回'))
page();checkPageDots(nil);page('PADLSHOULDER');checkPageDots(nil)
choose(70);assert(not edit.tell and edit.updated==previous)
choose(-90);assert(label('聊天频道') and edit.updated==previous)
fire('CHAT_MSG_WHISPER_INFORM','outgoing','')
fire('CHAT_MSG_SAY','public','Ignore')
function issecretvalue(s) return s=='Restricted' end
incoming('Restricted');incoming('');incoming('bad|name');assert(#W.Contacts()==0)
outgoing('发给甲');whisperPage();assert(edit.tell=='发给甲');checkLights(1)
incoming('来自乙');assert(edit.tell=='发给甲');checkLights(2)
choose(70);assert(edit.tell=='来自乙' and label('密语'));checkLights(1)
choose(30);assert(edit.tell=='发给甲' and label('密语'));checkLights(2)
choose(135);assert(edit.tell=='发给甲');checkLights(2) -- an empty slot
back();whisperPage();assert(edit.tell=='来自乙');back() -- manual selection isn't a send
outgoing('发给甲');whisperPage();assert(edit.tell=='发给甲');back()
assert(edit.text=='组队来人' and #W.Contacts()==2)
for i=1,10 do incoming('来信'..i..'-甲服') end
local list=W.Contacts()
assert(#list==7 and list[1].name=='来信10-甲服' and list[7].name=='来信4-甲服')
incoming('来信7-甲服'); list=W.Contacts()
assert(list[1].name=='来信7-甲服' and list[2].name=='来信10-甲服')
for i=1,7 do
    whisperPage();assert(edit.tell==list[1].name);checkLights(1)
    local slot=i<5 and i or i+1
    stick(-90+(5-slot)*45);checkLights(slot);stick(0,0)
    assert(label('密语') and not label('聊天频道') and edit.kind=='WHISPER' and edit.tell==list[i].name and edit.text=='组队来人')
    checkLights(slot);back()
end
whisperPage();incoming('新来信-乙服');stick(70);assert(label('新来信-乙服'))
incoming('插队-乙服');stick(0,0);assert(edit.tell=='新来信-乙服')
checkLights(2);back();whisperPage();assert(edit.tell=='插队-乙服');back()
local account={accountName='AccountName',battleTag='伙伴#2468',bnetAccountID=35,gameAccountInfo={isOnline=true}}
C_BattleNet={GetFriendAccountInfo=function(i) if i==1 then return account end end,
    GetAccountInfoByID=function(id) assert(id==35);return account end}
function BNGetNumFriends() return 1 end
function BNet_GetBNetIDAccount(n) if n==account.accountName then return 35 end end
assert(not W.Pin and not W.Unpin and not W.Pins and not W.Pinned and not W.Friends)
list=W.Contacts();assert(#list==7)
for i,entry in ipairs(list) do
    assert(not entry.pinned and entry.recentRank==i and entry.name==GamepadChatWheelDB.whispers.TestGUID.recent[i])
end
whisperPage();assert(edit.tell=='插队-乙服' and not label('固定'));checkLights(1)
local reply='channels_reply_icon'
checkArtwork({reply,reply,reply,reply,'commands_previous_wheel',reply,reply,reply})
back()
incoming('甲-甲服');incoming('甲-乙服');outgoing('甲');list=W.Contacts()
assert(#list==7 and list[1].name=='甲' and list[2].name=='甲-乙服' and list[3].name=='插队-乙服')
incoming('长名字测试超过五个字');whisperPage();assert(label('长名字测试超过五个字') and label('最近第1位'));back()
outgoing('甲')
fire('CHAT_MSG_BN_WHISPER','never-save-message-body','AccountName','','','','',0,0,'',0,1,'',35)
assert(W.Contacts()[1].name=='伙伴#2468')
assert(W.Contacts()[2].name=='甲')
whisperPage();assert(edit.tell=='AccountName' and edit.kind=='BN_WHISPER');back()
incoming('其他角色');whisperPage();assert(edit.tell=='其他角色');checkLights(1)
fire('CHAT_MSG_BN_WHISPER_INFORM','never-save-message-body','AccountName','','','','',0,0,'',0,1,'',35)
assert(edit.tell=='其他角色');back();whisperPage();checkLights(1)
assert(edit.tell=='AccountName' and edit.kind=='BN_WHISPER');back()
-- Identity validation and late Battle.net data (synthetic tokens, not account data).
do
    local tag,token = account.battleTag,'|Kq17|k'
    local originalID,originalByID = BNet_GetBNetIDAccount,C_BattleNet.GetAccountInfoByID
    account.accountName=token
    local before=edit.text
    whisperPage()
    assert(not label('固定'))
    stick(70);assert(label('最近第1位 · 战网'))
    stick(0,0);assert(edit.kind=='BN_WHISPER' and edit.tell==token and edit.text==before);back()
    local n=edit.updated
    BNet_GetBNetIDAccount=function() return 99 end
    assert(not W.Apply(tag,edit) and edit.updated==n and edit.text==before)
    BNet_GetBNetIDAccount=originalID
    local fresh={accountName='|Kq24|k',battleTag=tag,bnetAccountID=35}
    account.accountName=''
    BNet_GetBNetIDAccount=function(v) if v==fresh.accountName then return 35 end end
    C_BattleNet.GetAccountInfoByID=function() return fresh end
    assert(W.Apply(tag,edit) and edit.tell==fresh.accountName)
    fresh.battleTag='其他好友#123'
    assert(not W.Apply(tag,edit))
    account.accountName=token;BNet_GetBNetIDAccount=originalID
    local timers,ready={},{}
    C_Timer={After=function(delay,fn) assert(delay>0);timers[#timers+1]=fn end}
    local function tick() assert(table.remove(timers,1))() end
    local function mail(n)
        fire('CHAT_MSG_BN_WHISPER','never-save-message-body',token,'','','','',0,0,'',0,1,'',n)
    end
    C_BattleNet.GetAccountInfoByID=function(n) return ready[n] end
    incoming('后来者')
    assert(W.Contacts()[1].name=='后来者' and W.Contacts()[2].name==tag and W.Contacts()[2].recentRank==2)
    mail(35) -- by-ID cache empty, but same account is in friend list
    assert(W.Contacts()[1].recentRank==1 and #timers==0)
    incoming('后来者');mail(0) -- recover the ID using the live account name
    assert(W.Contacts()[1].recentRank==1 and #timers==0)
    local oldUpdates=edit.updated
    mail(42);assert(#timers==1);tick();assert(#timers==1)
    whisperPage();assert(edit.updated==oldUpdates);checkLights(nil);back()
    incoming('更晚收到');ready[42]={battleTag='延迟好友#4321',bnetAccountID=42};tick()
    local last=GamepadChatWheelDB.whispers.TestGUID.recent
    assert(last[1]=='更晚收到' and last[2]=='延迟好友#4321' and last[3]==tag)
    assert(W.Contacts()[3].name==tag and W.Contacts()[3].recentRank==3 and #W.Contacts()==7)
    mail(43);mail(43);ready[43]={battleTag='重发#345',bnetAccountID=43};tick();tick()
    assert(last[1]=='重发#345' and last[2]=='更晚收到' and #last==7)
    mail(44);fire('BN_DISCONNECTED');ready[44]={battleTag='旧登录#543',bnetAccountID=44};tick()
    assert(last[1]=='重发#345' and #timers==0)
    mail(45);tick();tick();tick();assert(#timers==0 and last[1]=='重发#345')
    local beforeTimeout=edit.updated
    whisperPage();checkLights(nil);assert(edit.updated==beforeTimeout);back()
    for _,s in ipairs(last) do assert(not s:find('|',1,true) and s~='never-save-message-body') end
    fire('CHAT_MSG_BN_WHISPER_INFORM','outgoing',token,'','','','',0,0,'',0,1,'',46)
    incoming('新角色');ready[46]={battleTag='晚解析#3456',bnetAccountID=46};tick()
    whisperPage();assert(edit.tell=='新角色' and last[2]=='晚解析#3456');back()
    for i=1,8 do incoming('换位'..i) end
    for i,entry in ipairs(W.Contacts()) do assert(entry.name=='换位'..(9-i) and entry.recentRank==i) end
    mail(35);assert(W.Contacts()[1].recentRank==1)
    C_BattleNet.GetAccountInfoByID=originalByID
    account.accountName='AccountName'
    print('PASS: live BN target, mismatched ID rejected, recency order and eviction, fallback, retry, disconnect, no token persistence')
end
-- Exercise the real friends-pane call contract, not just SetTellTarget.
do
    local tag, token = account.battleTag, '|Kq30|k'
    local short = tag:match('^([^#]+)')
    local lookupID,oldChat = BNet_GetBNetIDAccount,ChatFrameUtil
    local current,other = edit,{}
    local nativeCalls=0
    local draft=edit.text
    function edit:GetChatType() return self.kind end
    function edit:GetTellTarget() return self.tell end
    function edit:GetCursorPosition() return self.cursor end
    ChatFrameUtil={GetActiveWindow=function() return edit end,ChooseBoxForSend=function() return current end}
    local function friendAction(value)
        nativeCalls=nativeCalls+1
        assert(current==edit)
        edit:SetTellTarget(value);edit:SetChatType('BN_WHISPER');edit:UpdateHeader()
    end
    ChatFrameUtil.SendBNetTell=friendAction
    function BNet_GetTruncatedBattleTag(t) return t:match('^([^#]+)') end
    function BNet_GetBNetAccountName(f)
        return f.accountName=='' and BNet_GetTruncatedBattleTag(f.battleTag) or f.accountName
    end
    account.accountName=''
    BNet_GetBNetIDAccount=function(n) if n==short then return 35 end end
    whisperPage();back()
    assert(nativeCalls==1 and edit.kind=='BN_WHISPER' and edit.tell==short and edit.text==draft)
    account.accountName=token
    assert(W.Apply(tag,edit) and edit.tell==short and nativeCalls==2)
    -- Autocomplete is temporarily unavailable: use only the exact live roster token.
    BNet_GetBNetIDAccount=function() return nil end
    assert(W.Apply(tag,edit) and nativeCalls==3 and edit.tell==token and edit.text==draft)
    -- Unverified names cannot be used outside the native, focused edit box.
    current=other
    local ok,reason=W.Apply(tag,edit);assert(not ok and reason:find('A4') and nativeCalls==3)
    current=edit
    account.accountName=''
    ok,reason=W.Apply(tag,edit);assert(not ok and reason:find('A1') and nativeCalls==3)
    BNet_GetBNetIDAccount=function(n) if n==short then return 71 end end
    ok,reason=W.Apply(tag,edit);assert(not ok and reason:find('A2') and nativeCalls==3)
    account.accountName=token;BNet_GetBNetIDAccount=lookupID
    edit.cursor=3
    ChatFrameUtil.SendBNetTell=function(value)
        friendAction(value);edit:SetText('');edit:SetCursorPosition(0)
    end
    assert(W.Apply(tag,edit) and edit.text==draft and edit.cursor==3 and nativeCalls==4)
    current=other
    assert(W.Apply(tag,edit) and edit.tell==token and nativeCalls==4)
    current=edit
    ChatFrameUtil.SendBNetTell=function() error('native helper unavailable') end
    assert(W.Apply(tag,edit) and edit.tell==token and edit.text==draft)
    account.accountName='AccountName';ChatFrameUtil=oldChat
    BNet_GetTruncatedBattleTag=nil;BNet_GetBNetAccountName=nil
    print('PASS: native BN helper, empty/stale names, autocomplete miss, conflicting IDs, focused box, draft and cursor')
end
C_BattleNet.GetDefaultTitleWhisperTarget=function() return '角色-甲服' end
whisperPage();assert(edit.kind=='WHISPER' and edit.tell=='角色-甲服');back()
local saved=GamepadChatWheelDB.whispers['TestGUID']
assert(saved.pins[1]=='旧固定好友' and saved.pins[2]=='伙伴#2468' and saved.recent[1]=='伙伴#2468' and #saved.recent==7)
for _,v in ipairs(saved.recent) do assert(v~='never-save-message-body' and v~='AccountName') end
local function button(part)
    for _,f in ipairs(frames) do
        if type(f.text)=='string' and f.text:find(part,1,true) and f.scripts.OnClick then return f end
    end
    error('missing button '..part)
end
local function click(part) local b=button(part);assert(b.enabled~=false);b.scripts.OnClick(b) end
addon.OpenFavoriteSettings()
assert(not pcall(button,'密语好友') and not _G[addonName..'FriendFilter'])
assert(ChatCatFavoritesPane:IsVisible() and not pcall(button,'返回常规设置'))
poll();assert(not w.shown and not binding and not next(shoulders.bindings))
addon.settingsWindow:Hide()
poll();assert(w.shown and binding==guard and edit.text=='组队来人' and binds==2 and clears==1 and pingCount==0)
print('PASS: bidirectional recency, entry-only default, stay after selection, two dots, 8 sectors, stable selection, same-realm dedup, Battle.net, legacy pins ignored, contact picker removed')

-- IDs can change while highlighted. Disabled/absent channels must not mutate the draft.
stick(135); channels[7]=2; stick(0,0); assert(edit.target==2)
assert(label('大脚\n世界频道') and not label('综合'))
channels={7,'交易（服务）',false, 8,'大脚世界频道2',false, 9,'综合 - 铁炉堡',true}
fire('CHANNEL_UI_UPDATE');assert(label('综合') and not label('大脚') and dims[8].shown)
local old=edit.updated
for i=5,8 do assert(not addon.ApplyChannel(i,edit)) end
choose(135); assert(calls.error:find('综合') and edit.updated==old)
channels={}; assert(not addon.ChannelAvailable(6))
channels={6,'综合-奥格瑞玛',4,'交易',8,'寻求组队'}
fire('CHANNEL_UI_UPDATE');assert(label('综合') and not dims[8].shown);checkArtwork(channelIcons)
assert(not addon.ApplyChannel(5,edit))
assert(addon.ApplyChannel(6,edit) and edit.target==4)
choose(180);assert(edit.target==8);choose(135);assert(edit.target==6)
channels={3,'General - City',false,9,'大脚世界频道',true};fire('CHANNEL_UI_UPDATE')
choose(135);assert(edit.target==3 and label('综合'))
channels[6]=false;fire('CHANNEL_UI_UPDATE');choose(135)
assert(edit.target==9 and label('大脚') and not label('综合'));checkArtwork(channelIcons)
party,raid,guild=false,false,false
w.scripts.OnEvent(w,'GROUP_ROSTER_UPDATE')
for i=2,4 do
    assert(not addon.ChannelAvailable(i) and dims[i].shown and lights[i].dim and icons[i].dim)
end
old=edit.updated; choose(30); assert(edit.updated==old and calls.error:find('队伍'))
instance=true; assert(addon.ChannelAvailable(2)); instance=false
party,raid=true,true; assert(addon.ChannelAvailable(3) and not addon.ChannelAvailable(4))
raid,guild=false,true; assert(not addon.ChannelAvailable(3) and addon.ChannelAvailable(4))
w.scripts.OnEvent(w,'GROUP_ROSTER_UPDATE')
assert(not dims[2].shown and dims[3].shown and not dims[4].shown)
-- Both shoulders wrap between the two pages. Don't reinterpret a held
-- direction on the new page, even if it would now point at Reload.
stick(-90);page();stick(-90);stick(0,0);assert(not calls.reload)
checkLights(nil);checkPageDots(2)
local fixedIcons={[1]='commands_links',[4]='commands_roll',[5]='commands_reload',[6]='commands_follow'}
checkArtwork(fixedIcons)
assert(not label('上一页') and not label('重载界面'))
for i,t in ipairs(lights) do assert(not t.shown and not dims[i].shown) end
checkDial()
addon.db.nativeLayout=false;addon.RefreshWheel();assert(near(face.alpha,.62))
addon.db.nativeLayout=true;addon.RefreshWheel()
for i=1,8 do
    local a=90-(i-1)*45
    for _,off in ipairs({-22,0,22}) do
        stick(a+off);checkLights(fixedIcons[i] and i or nil)
    end
end
local function checkHome()
    assert(w:IsShown() and edit.focused and label('聊天频道') and not label('常用页') and not label('下一页'))
    checkPageDots(1);checkLights(nil);checkArtwork(channelIcons)
end
local function openFavorites()
    checkHome();page();checkPageDots(2);assert(label('常用页'))
end
choose(45);checkPageDots(2)
stick(-90);shoulders.owner.scripts.OnClick(shoulders.owner,'LeftButton',true)
stick(0,0);checkPageDots(2);assert(not calls.reload)
shoulders.owner.scripts.OnClick(shoulders.owner,'LeftButton',false);checkHome()
page('PADLSHOULDER');checkPageDots(2);stick(-135);checkLights(6);page('PADLSHOULDER')
stick(0,0);checkHome();assert(not calls.follow)
page('PADLSHOULDER');choose(-135);checkHome()
assert(calls.follow==1 and not calls.reload)
openFavorites();choose(-90);checkHome()
assert(calls.follow==1 and calls.reload==1 and edit.text=='组队来人')
checkDial(); choose(90); assert(edit.kind=='SAY')
local footerArt
for _,t in ipairs(w.textures) do
    if t.atlas=='gamepad-radial-menu-bottomtext' then footerArt=t end
end
local footer
for _,label in ipairs(w.labels) do
    if label.point and label.point[2]==footerArt then footer=label end
end
assert(footer and footer.text=='R3 浏览    ↑ 删除    ↓ 清空' and footer.shown and footerArt.shown)
assert(shortcuts.keys.PADDUP and shortcuts.keys.PADDDOWN and not shortcuts.keys.PADDLEFT)
local function pressR3()
    r3=false; addon.PollR3(.1); r3=true
    if not binding then pingCount=pingCount+1 end
    addon.PollR3(.1); addon.PollR3(.1) -- short press acts exactly once on release
    r3=false; addon.PollR3(.05)
end
do
    local beforeEdit=edit.updated
    addon.db.diagnosticVisualOnly=true;whisperPage();assert(edit.updated==beforeEdit);back()
    addon.db.diagnosticVisualOnly=false
    outgoing('手动测试');whisperPage();checkLights(1)
    incoming('新来的人');checkLights(2);assert(edit.tell=='手动测试')
    assert(not shortcuts.keys.PADDLEFT)
    tapKey('PADDUP');assert(edit.text=='组队来');checkLights(2)
    tapKey('PADDDOWN');assert(edit.text=='');checkLights(2);edit.text='组队来人'
    assert(edit.tell=='手动测试');back()
    whisperPage();assert(edit.tell=='新来的人');back();choose(70)
end
stick(90);shortcut('PADDUP',true);shortcut('PADDUP',true)
shortcut('PADDDOWN',true);shortcut('PADDDOWN',false);shortcut('PADDUP',false)
stick(0,0);assert(edit.text=='组队来') -- no repeats or simultaneous clear
edit.text='中文 Hello!  é🐾'
for _,expectedText in ipairs({'中文 Hello!  é','中文 Hello!  ','中文 Hello! ','中文 Hello!',
    '中文 Hello','中文 Hell','中文 Hel','中文 He','中文 H','中文 ','中文','中','',''}) do
    tapKey('PADDUP')
    assert(edit.text==expectedText and edit.cursor==#expectedText and edit.kind=='SAY')
end
edit.text='保留 text';tapKey('PADDDOWN');assert(edit.text=='' and edit.cursor==0)
choose(30);assert(edit.kind=='PARTY')
page();assert(footer.text=='R3 浏览    ↑ 删除    ↓ 清空    ← 设置' and shortcuts.keys.PADDLEFT)
edit.text='草稿';stick(-90);tapKey('PADDUP');stick(0,0);assert(edit.text=='草' and calls.reload==1)
tapKey('PADDDOWN');assert(edit.text=='' and label('常用页'))
edit.text='未发送的草稿'
stick(-90);tapKey('PADDLEFT');poll()
assert(not w.shown and not binding and not next(shortcuts.keys) and not next(shoulders.bindings) and not edit.focused)
assert(addon.settingsWindow.shown and ChatCatFavoritesPane.shown and edit.text=='未发送的草稿' and calls.reload==1)
addon.settingsWindow:Hide();edit.focused=true;poll();checkHome()
edit.text='test';tapKey('PADDUP');assert(edit.text=='tes' and calls.follow==1)
assert(binds==3 and clears==2 and pingCount==0)
-- Only the secure state driver may release bindings during combat.
combat=true; w.scripts.OnEvent(w,'PLAYER_REGEN_DISABLED'); combatState(guard,'combat');shortcuts.driver(shortcuts.owner,'combat');assert(not next(shortcuts.keys))
poll(); assert(not w:IsShown() and not binding and blockedWrites==0)
combat=false; combatState(guard,'idle'); w.scripts.OnEvent(w,'PLAYER_REGEN_ENABLED')
r3=false; poll(); assert(w:IsShown() and footerArt.shown and binding==guard)
edit.focused=false; frames[1].scripts.OnUpdate(frames[1],0.001)
assert(not binding and not w:IsShown()) -- release before next 100ms focus check
local changes=edit.updated
addon.ShowWheel(nil,true);whisperPage();choose(70);assert(edit.updated==changes);back()
addon.PreviewFavorites();choose(-90);assert(calls.reload==1 and not binding and not next(shoulders.bindings))
addon.HideWheel(); r3=true; edit.focused=true; poll()
assert(w:IsShown() and not binding) -- already held before focus
r3=false; poll(); assert(binding==guard)
assert(shortcuts.keys.PADDUP and footer.shown and pingCount==0)
r3=false; addon.SetAutoOpen(false); assert(not w:IsShown() and not binding)
addon.SetAutoOpen(true); assert(binding==guard); addon.ShowWheel(nil,true); assert(not binding)
addon.HideWheel(); poll(); assert(binding==guard)
w.scripts.OnEvent(w,'PLAYER_LEAVING_WORLD'); assert(not binding and not w:IsShown())
local gp=C_GamePad; C_GamePad=nil; poll(); assert(not binding and w:IsShown()); addon.HideWheel()
C_GamePad=gp; local reserve=SetOverrideBindingClick
SetOverrideBindingClick=function() error('client refused override') end
poll();assert(not binding and not next(shortcuts.keys));addon.HideWheel()
SetOverrideBindingClick=reserve;r3=false;shortcuts.fail=true;poll()
assert(binding==guard and not next(shortcuts.keys) and calls.error:find('快捷键'))
shortcuts.fail=false;addon.HideWheel();poll();assert(binding==guard and shortcuts.keys.PADDUP)
addon.HideWheel(); assert(not binding and blockedWrites==0)
print('PASS: scoped R3 capture, wheel editing, release, pre-held button, preview, retired switch, single-line footer, fallback & secure combat cleanup')
print('PASS: load/options, placement, shared 8-sector ring, aligned highlights/dims, empty command slots, local icons on all pages and page changes, 21 channel direction checks, channels, paging, commands, draft shortcuts, single-character UTF-8 edits, preview, combat & focus')

-- Phase 1: exercise the real stick and R3 handlers with the Forever history
-- convention: newest-first buffer, oldest-first GetMessageInfo, reused lines.
do
    local B=addon.Browse
    local oldChat,oldBN=ChatFrameUtil,C_BattleNet
    local locked=false
    C_ChatInfo={InChatMessagingLockdown=function()return locked end,
        IsChatLineCensored=function(id) return id==912 end,
        GetChatLineSenderName=function(id) if id==404 then return '小白-外服' end end}
    C_BattleNet={GetAccountInfoByID=function(id) if id==71 then return {bnetAccountID=71,battleTag='云朵#7711'} end end}
    function GetPlayerInfoByGUID(id)
        if id=='Player-2-55' then return 'Class','TAG','Race','TAG',2,'小白','乙服' end
    end
    local oldNav,oldHook=SmartNavigation,hooksecurefunc
    function hooksecurefunc(frame,method,callback)
        assert(method=='AddMessage' and not frame.afterAdd)
        frame.afterAdd=callback
    end
    local nav={}
    function nav:GetPanelInfo(frame,existingOnly)assert(existingOnly);return frame.navInfo end
    function nav:SetScrollFrameForFrame(frame,target)
        assert(not combat and (not target or target==frame))
        frame.navInfo.currentScrollFrame=target
        self.speed=0;self.accumulator=0
    end
    SmartNavigation=nav
    local function chat(capacity)
        local f=widget();f.entries={};f.offset=0;f.visibleLines={};f.capacity=capacity or 100
        f.width=390;f.scale=1.2;f.historyBuffer={}
        f.navInfo={currentScrollFrame=f};f.allowed=true
        function f:IsScrollAllowed()return self.allowed end
        function f:SetScrollAllowed(allowed)assert(not combat);self.allowed=allowed end
        function f:ScrollByAmount(step)
            if self.allowed then self:SetScrollOffset(math.min(#self.entries-1,self.offset+step)) end
        end
        function f:GetTop()return 160 end
        function f:GetBottom()return 100 end
        function f:GetLeft()return 45 end
        function f:GetScrollOffset()return self.offset end
        function f:GetNumMessages()return #self.entries end
        function f:SetScrollOffset(offset)
            assert(not combat and offset>=0 and offset<math.max(1,#self.entries))
            self.offset=offset;self.isDisplayDirty=true
        end
        function f:ScrollToBottom()self:SetScrollOffset(0) end
        function f:ResetAllFadeTimes()self.isDisplayDirty=true end
        function f.historyBuffer:GetEntryAtIndex(rank)return f.entries[rank] end
        function f:GetMessageInfo(i)
            local entry=self.entries[#self.entries-i+1];assert(entry)
            return entry.body,1,1,1,5,222,333,entry.event,entry.args
        end
        function f:AddMessage(sender,id,event,guid,account,rows)
            local e={body='do-not-save: |Hplayer:假人-假服:1|h[假人]|h',event=event or 'CHAT_MSG_CHANNEL',
                     args={[2]=sender,[11]=id,[12]=guid,[13]=account},height=(rows or 1)*20}
            table.insert(self.entries,1,e)
            if #self.entries>self.capacity then table.remove(self.entries) end
            if self.offset>0 then self:ScrollByAmount(1) end
            self.isDisplayDirty=true
        end
        function f:push(...)
            self:AddMessage(...)
            if self.afterAdd then self.afterAdd(self,...) end
        end
        function f:render()
            local y=100
            for i=1,5 do
                local row=self.visibleLines[i] or widget();self.visibleLines[i]=row
                row.messageInfo=self.entries[i+self.offset];row.scale=self.scale
                row.b=y;row.t=y+(row.messageInfo and row.messageInfo.height or 20);y=row.t
                function row:GetTop()return self.t end
                function row:GetBottom()return self.b end
                function row:GetNumLines()return (self.t-self.b)/20 end
            end
            self.isDisplayDirty=false
        end
        return f
    end
    local a=chat(40);local b=chat();local dock={selected=a}
    a.dock=dock;a.isDocked=true;b.dock=dock;b.isDocked=true;edit.chatFrame=a
    for i=1,38 do a:push('甲'..i,i) end
    a:push('小白',39,'CHAT_MSG_SAY','Player-2-55',nil,2)
    a:push('末尾',40);a:render()
    b:push('其他窗口',10);b:render()
    local function sample(sec) addon.PollR3(sec or .05) end
    local function tick(n)
        for i=1,n or 1 do dock.selected:render();sample() end
    end
    local function enterBrowse()
        assert(not B.Active() and not shortcuts.keys.PAD3)
        pressR3()
        assert(B.Active() and w.alpha==0 and w.shown and shortcuts.keys.PAD3 and shortcuts.keys.PAD4)
        assert(not shortcuts.keys.PADDUP and not shortcuts.keys.PADDDOWN and not shortcuts.keys.PADDLEFT)
    end
    local function exitBrowse()
        pressR3()
        assert(not B.Active() and w.alpha==1 and not next(padBinds) and not shortcuts.keys.PAD3)
        assert(shortcuts.keys.PADDUP and shortcuts.keys.PADDDOWN)
    end
    local beforeFollow,beforeReload=calls.follow,calls.reload
    edit.text='保留这个草稿';edit.cursor=6;edit.kind='WHISPER';edit.tell='原对象-甲服'
    local function draft()
        assert(edit.text=='保留这个草稿' and edit.cursor==6 and edit.kind=='WHISPER' and edit.tell=='原对象-甲服' and edit.focused)
        assert(beforeFollow==calls.follow and beforeReload==calls.reload)
    end
    a.footer={inputLegend=widget()};a.footer.inputLegend:SetAlpha(.77)
    r3=false;poll();local origBinds=binds;local oldFrames=#frames
    r3=true;sample();sample(.32);assert(not B.Active())
    local iconsChanged,oldIconManager=nil,InputDeviceIconSetManager
    InputDeviceIconSetManager={RegisterActiveInputDeviceIconSetUpdatedCallback=function(_,callback,owner)
        assert(not iconsChanged and owner==frames[oldFrames+2]);iconsChanged=callback
    end}
    sample(.9);assert(not B.Active() and w.alpha==1) -- no long-press action
    r3=false;sample();assert(B.Active() and w.alpha==0)
    local bottom=frames[oldFrames+4]
    assert(bottom.shown and bottom.point[2]==a.footer.inputLegend and a.footer.inputLegend:GetAlpha()==0)
    for i,text in ipairs({'X 回到最新','Y 附近目标','R3 退出浏览'}) do
        assert(frames[oldFrames+4+i].text.text==text)
    end
    InputDeviceIconSetManager=oldIconManager
    addon.SetLanguage('enUS')
    assert(frames[oldFrames+5].text.text=='X Latest' and frames[oldFrames+6].text.text=='Y Nearby target')
    assert(frames[oldFrames+7].text.text=='R3 Exit browse')
    addon.SetLanguage('AUTO')
    local mark,bar=frames[oldFrames+1],frames[oldFrames+2]
    local arrow=mark.textures[1]
    assert(#mark.textures==1 and arrow.atlas=='gamepad-largecursor-white' and arrow.color[1]==1)
    assert(arrow.color[2]>.7 and arrow.color[3]<.4 and not arrow.angle)
    assert(mark.width==24 and mark.height==24 and mark.point[1]=='RIGHT')
    assert(bar.textures[1].atlas=='gamepad-footer-slot-bg' and bar.textures[2].atlas=='gamepad-footer-slot-frameneutral')
    assert(bar.height==64 and bar.width==20+math.max(bar.caption:GetStringWidth(),bar.note:GetStringWidth()))
    assert(bar.caption.point[1]=='TOP' and bar.caption.point[4]==0 and bar.note.point[3]=='BOTTOM')
    assert(bar.note.point[4]==-bar.note:GetStringWidth()/2 and bar.note.point[5]==22)
    assert(bar.point[1]=='BOTTOM' and near(bar.point[4],360) and near(bar.point[5],272))
    local function status(text)
        local current=bar.labels[1].text
        assert(bar.shown and padLive() and current:find(text,1,true) and not current:find('距最新',1,true),current)
    end
    -- Assert selection by comparing the native message to the arrow's actual
    -- screen coordinates, rather than exposing a debug counter in the title.
    local function selected(rank)
        local f=dock.selected
        local row=assert(f.visibleLines[rank-f.offset]);assert(row.messageInfo==f.entries[rank])
        assert(mark.shown and near(mark.point[4],65) and near(mark.point[5],(row.t-10)*1.5))
    end
    local function arrowOnly(rank)
        assert(B.Active() and mark.shown and not bar.shown and bar.labels[1].text=='','expected only the browse arrow')
        assert(not next(padBinds) and binding==guard,'hidden speaker panel must release all four directions, not R3')
        if rank then selected(rank) end
    end
    local flips=0
    mark:SetScript('OnShow',function() flips=flips+1 end)
    mark:SetScript('OnHide',function() flips=flips+1 end)
    r3=false;sample();status('末尾-甲服');assert(binding==guard);selected(1)
    assert(bar.labels[1].text=='末尾-甲服')
    assert(not a.allowed and not a.navInfo.currentScrollFrame and b.allowed and b.navInfo.currentScrollFrame==b)
    a:ScrollByAmount(3);assert(a.offset==0,'native scroll reacted while browsing')
    choose(90);status('小白-乙服');selected(2);assert(near(mark.point[5],225))
    -- Simulate a competing direct SetScrollOffset that bypasses ScrollByAmount.
    a:SetScrollOffset(7);sample(.005);assert(a.offset==0);tick();selected(2)
    a:SetScrollOffset(1);sample(.005);assert(a.offset==0);tick();selected(2)
    choose(90);assert(a.offset==1 and mark.shown);sample();sample();assert(mark.shown)
    tick();status('甲38-甲服');selected(3)
    local prior=mark.point
    a.isLayoutDirty=true;sample();a.isLayoutDirty=false
    local savedInfo=a.visibleLines[2].messageInfo
    a.visibleLines[2].messageInfo=a.entries[1];sample();a.visibleLines[2].messageInfo=savedInfo
    assert(mark.shown and mark.point==prior)
    local writes=bar.labels[1].writes
    for i=41,43 do a:push('新来'..i,i) end
    tick(2);status('甲38-甲服');selected(6);assert(a.offset==4 and bar.labels[1].writes==writes)
    choose(-90);tick();status('小白-乙服')
    choose(180);choose(0);tick();selected(5);draft()
    latestKey();tick();assert(a.offset==0 and B.Active() and padLive());status('新来43-甲服')
    local keepY=mark.point[5]
    a:push('同名',44);a:push('同名',45);assert(a.offset==2);tick();status('新来43-甲服');selected(3)
    assert(mark.point[5]==keepY,'new messages moved viewport while browsing')
    latestKey();tick();choose(90);tick();a:push('同名',46);tick();selected(3)
    choose(45);tick();selected(3);draft() -- ignore diagonal
    latestKey();tick();stick(90);tick(5);selected(2);tick(3);selected(3)
    tick(50);assert(a.offset>13,'continuous scrolling must accelerate')
    stick(0,0);tick(3);local offset=a.offset;tick(8);assert(a.offset==offset)
    stick(90);tick(95);stick(0,0);tick();selected(40)
    assert(flips==0,'arrow blinked on a native redraw or scroll')
    stick(90);a:push('顶掉旧记录',47);assert(not next(padBinds));tick(25);assert(not bar.shown and not mark.shown);stick(0,0)
    latestKey();tick();status('顶掉旧记录');draft()
    local function latest(...)
        a:push(...);a:render();latestKey();tick()
    end
    latest('甲',404);status('小白-外服')
    latest('某个收件人',408,'CHAT_MSG_WHISPER_INFORM');arrowOnly(1)
    latest('私密姓名',410,'CHAT_MSG_BN_WHISPER',nil,71);status('云朵#7711')
    assert(not tapKey('PAD4') and bar.note.text:find('可识别角色'));draft()
    latest('私密姓名',411,'CHAT_MSG_BN_WHISPER',nil,72);arrowOnly(1)
    latest('伪装',412,'CHAT_MSG_SYSTEM');arrowOnly(1)
    assert(not tapKey('PAD4') and bottom.shown and calls.error:find('可识别角色'));draft()
    latest('Restricted',413);arrowOnly(1)
    latest('不可公开',912);arrowOnly(1)
    latest('正常',913);status('正常-甲服');locked=true;tick();arrowOnly(1);locked=false;tick();status('正常-甲服')
    local beforeMoves=flips
    choose(90);tick();arrowOnly(2)
    choose(-90);tick();selected(1);status('正常-甲服')
    assert(flips==beforeMoves and near(bar.point[5],272),'hiding the panel changed the arrow or the chat anchor')
    exitBrowse();draft();assert(not mark.shown and not bar.shown and bar.labels[1].text=='')
    assert(binds==origBinds and binding==guard and #frames==oldFrames+7 and not next(padBinds))
    assert(not bottom.shown and a.footer.inputLegend:GetAlpha()==.77)
    assert(a.allowed and a.navInfo.currentScrollFrame==a)
    a.allowed=false;local external={};a.navInfo.currentScrollFrame=external
    enterBrowse();exitBrowse();assert(not a.allowed and a.navInfo.currentScrollFrame==external)
    a.allowed=true;a.navInfo.currentScrollFrame=a
    enterBrowse();a.navInfo.currentScrollFrame=external;exitBrowse();assert(a.navInfo.currentScrollFrame==external)
    a.navInfo.currentScrollFrame=a
    -- Don't capture a button held before the new binding scope.
    do
        local saved=C_GamePad
        local pressed={false,true,false}
        C_GamePad={ButtonBindingToIndex=function(k)return ({PADRSTICK=0,PAD3=1,PADDUP=2})[k]end,
            GetDeviceMappedState=function()return {buttons=pressed}end}
        guard.scripts.OnClick(guard,'LeftButton',true);guard.scripts.OnClick(guard,'LeftButton',false)
        assert(B.Active() and not next(shortcuts.keys) and not bottom.shown)
        pressed[2]=false;sample();assert(shortcuts.keys.PAD3 and bottom.shown)
        pressed[3]=true;guard.scripts.OnClick(guard,'LeftButton',true);guard.scripts.OnClick(guard,'LeftButton',false)
        assert(not B.Active() and not next(shortcuts.keys) and not bottom.shown)
        pressed[3]=false;sample();assert(shortcuts.keys.PADDUP);C_GamePad=saved;draft()
    end
    -- No timer: both modes toggle once on release.
    r3=true;sample();sample(.35);r3=false;sample(.05);assert(B.Active())
    r3=true;sample();sample(.35);assert(B.Active());r3=false;sample(.05)
    assert(not B.Active() and w.shown and w.alpha==1 and binding==guard)
    assert(not mark.shown and not bar.shown and not next(padBinds) and a.allowed);draft()
    -- Do not execute an armed command when pressing R3 or releasing the stick.
    page();checkPageDots(2);stick(-90);enterBrowse();stick(0,0);tick();draft()
    stick(-90);exitBrowse();stick(-90);stick(0,0);draft();checkPageDots(2)
    page();checkPageDots(1)
    stick(-90);enterBrowse();stick(0,0);exitBrowse();draft()
    -- Short click is handled on release; movement while held cannot clear.
    r3=true;sample();stick(-90);sample(.12);r3=false;sample();stick(0,0);draft();assert(B.Active());pressR3()
    local oldWhisper=edit.tell;whisperPage();local recipient=edit.tell;enterBrowse();incoming('浏览时新密语');tick();exitBrowse()
    checkPageDots(nil);assert(edit.tell==recipient);back();edit.kind='WHISPER';edit.tell=oldWhisper;draft()
    a:SetScrollOffset(6);a:render();enterBrowse();selected(7);exitBrowse();assert(a.offset==6)
    -- With a shared input box, always use the selected dock tab.
    dock.selected=b;enterBrowse();status('其他窗口-甲服');choose(90);tick();selected(1);assert(a.offset==6)
    dock.selected=a;choose(180);tick();assert(a.offset==6 and not B.Active() and not mark.shown and w.alpha==1)
    b.entries={};b:render();dock.selected=b;enterBrowse();arrowOnly()
    latestKey();tick();arrowOnly();assert(not B.Whisper());draft()
    r3=true;sample();sample(.4);assert(B.Active() and mark.shown and not b.allowed)
    sample(.7);assert(B.Active());r3=false;sample();assert(not B.Active() and w.alpha==1 and b.allowed);draft();enterBrowse();arrowOnly()
    print('PASS: tap R3 to toggle on all wheel pages and empty tabs; no action while held')
    b:push('新记录',1);tick();status('新记录-甲服');selected(1)
    b.entries={};tick();arrowOnly();assert(not B.Whisper());draft();exitBrowse()
    b:push('新记录',1)
    print('PASS: unmatched rows and empty views keep only the arrow; a matched speaker restores the panel at its original anchor')
    local setOffset=b.SetScrollOffset
    b:SetScrollOffset(0);b:render();b:push('故障测试',2);b:render()
    b.SetScrollOffset=function()error('native scroll refused')end
    enterBrowse();choose(90);b.ScrollToBottom=function()error('native scroll refused')end
    b.offset=1;latestKey();assert(not B.Active() and not mark.shown and w.alpha==1 and not next(padBinds))
    b.SetScrollOffset=setOffset;b.ScrollToBottom=nil;b.offset=0;b.entries={};b:push('新记录',1)
    b.visibleLines=nil;b.historyBuffer=nil;b:push('后来的消息',2);enterBrowse();choose(90);sample();assert(b.offset==1);status('新记录-甲服')
    latestKey();sample();assert(b.offset==0);exitBrowse();dock.selected=a
    a:ScrollToBottom();a:render() -- exercise cleanup with a real speaker and all four overrides active
    enterBrowse();edit.focused=false;sample();assert(not w.shown and not B.Active() and not binding and not mark.shown)
    assert(not bottom.shown and not next(shortcuts.keys) and a.footer.inputLegend:GetAlpha()==.77)
    edit.focused=true;r3=false;poll();enterBrowse();addon.SetAutoOpen(false);assert(not B.Active() and not binding and not bar.shown)
    addon.SetAutoOpen(true);enterBrowse();addon.ShowWheel(nil,true);assert(not B.Active() and not binding and w.alpha==1)
    addon.HideWheel();poll();enterBrowse();assert(padLive());combat=true;w.scripts.OnEvent(w,'PLAYER_REGEN_DISABLED');combatState(guard,'combat');shortcuts.driver(shortcuts.owner,'combat');assert(not next(shortcuts.keys))
    padState(padGuard,'combat');assert(not next(padBinds))
    assert(not w.shown and not B.Active() and not binding and not bar.shown and blockedWrites==0)
    combat=false;combatState(guard,'idle');w.scripts.OnEvent(w,'PLAYER_REGEN_ENABLED')
    assert(a.allowed and a.navInfo.currentScrollFrame==a);poll();enterBrowse()
    C_GamePad=nil;sample();assert(not B.Active() and w.alpha==1 and not binding);C_GamePad=gp;sample()
    addon.db.diagnosticVisualOnly=true;r3=true;sample();sample(.50);r3=false;sample();assert(not B.Active())
    addon.db.diagnosticVisualOnly=false;edit.chatFrame=nil;r3=true;sample();sample(.50);r3=false;sample()
    assert(not B.Active() and w.alpha==1);draft()
    addon.HideWheel();assert(not binding and not bar.shown and blockedWrites==0)
    edit.chatFrame=a;dock.selected=a;poll();shortcuts.fail=true;pressR3();shortcuts.fail=false
    assert(not B.Active() and not bottom.shown and not next(padBinds) and not next(shortcuts.keys))
    assert(a.footer.inputLegend:GetAlpha()==.77 and calls.error:find('快捷键'));addon.HideWheel();draft()
    -- .30: social actions are scoped to D-pad click edges. Deliberately fail
    -- the second override once to verify that the first one is removed too.
    edit.chatFrame=a;dock.selected=a;r3=false;poll();failRight=true;r3=true;sample();sample(.45);r3=false;sample();failRight=false
    assert(not B.Active() and not next(padBinds) and binding==guard and a.allowed and w.alpha==1)
    assert(calls.error:find('十字键',1,true));addon.HideWheel();draft()
    do
        local savedParty,savedChat,savedBN=C_PartyInfo,ChatFrameUtil,C_BattleNet
        local oldIndex,oldProgram,oldProject,oldSelf,oldGroup,oldUnit=BNGetFriendIndex,BNET_CLIENT_WOW,WOW_PROJECT_ID,BNIsSelf,CanGroupWithAccount,UnitName
        local oldMenus={FriendsFrame_ShowDropdown,FriendsFrame_ShowBNDropdown,Menu}
        local invited,menus,pingsBefore={},0,pingCount
        local physical,can,full,group,otherMenu=false,true,false,false,false
        local f=chat(8);f.dock=dock;f.isDocked=true;edit.chatFrame=f;dock.selected=f
        local function menu()menus=menus+1 end
        FriendsFrame_ShowDropdown,FriendsFrame_ShowBNDropdown=menu,menu
        Menu={GetManager=function()return {IsAnyMenuOpen=function()return otherMenu end} end}
        function UnitName()return '自己' end
        local function dismissed()
            return not edit.focused and not w.shown and not binding and not next(padBinds) and f.allowed
                and not B.Active() and not bar.shown and not mark.shown and not w.stickEnabled
        end
        local function record(target)
            assert(physical=='PADDRIGHT' and dismissed() and not r3 and not combat and not locked)
            invited[#invited+1]=target
        end
        C_PartyInfo={InviteUnit=record,CanInvite=function()return can end,IsPartyFull=function()return full end,
            IsGUIDInGroup=function(guid) return group end}
        C_ChatInfo.IsValidChatLine=function(id)return id~=620 end
        C_ChatInfo.GetChatLineSenderGUID=function(id)if id==621 then return 'Player-99-99' end end
        local function edge(down)
            assert(binding==guard);r3=down;guard.scripts.OnClick(guard,'LeftButton',down)
        end
        local function key(k,down)
            assert(padLive() and binding==guard);physical=k
            padGuard.scripts.OnClick(padGuard,padBinds[k],down);physical=false
        end
        local function left()
            key('PADDLEFT',true)
            if padLive() then key('PADDLEFT',false) end
        end
        local function hint(txt)assert(bar.labels[2].text:find(txt,1,true),bar.labels[2].text)end
        local function start(...)
            if B.Active() then exitBrowse() end
            f.offset=0;f:push(...);f:render();r3=false;poll();draft()
            assert(w.shown and binding==guard)
            assert(not next(padBinds))
            local n=#invited;edge(true);edge(false) -- both edges between polls
            assert(B.Active() and w.alpha==0);sample();assert(#invited==n and B.Active())
            if not bar.shown then arrowOnly(1);return end
            hint('邀请');hint('密语');hint('屏蔽');hint('举报');selected(1)
            local labels=bar.labels[2].text:gsub('|c%x%x%x%x%x%x%x%x',''):gsub('|r',''):gsub('%s+',' ')
            assert(labels=='← 密语 → 邀请 ↑ 屏蔽 ↓ 举报',labels)
        end
        local function closed(button)
            assert(dismissed());poll();poll();assert(dismissed())
            -- Even an already-queued input or key-up cannot replay the action.
            padGuard.scripts.OnClick(padGuard,button,true);padGuard.scripts.OnClick(padGuard,button,false)
            assert(dismissed() and edit.text=='保留这个草稿' and edit.cursor==6)
        end
        local function reopen()
            -- The test player explicitly reopens chat for the next test.
            edit.focused=true;f:render();r3=false;poll();draft();enterBrowse();assert(padLive())
        end
        local function invite(expected)
            local n=#invited;key('PADDRIGHT',true)
            assert(#invited==n+1 and invited[#invited]==expected,tostring(invited[#invited])..' '..bar.labels[2].text)
            closed('RightButton');assert(#invited==n+1);reopen()
        end
        local function blocked()
            local n=#invited;key('PADDRIGHT',true);key('PADDRIGHT',false);sample();assert(#invited==n);draft()
        end
        local function noAction()
            if bar.shown then blocked() end
            if bar.shown then left();assert(padLive())
            else
                assert(not next(padBinds))
                -- An old queued click must also be inert after the overrides have gone.
                for _,button in pairs(padMap) do
                    padGuard.scripts.OnClick(padGuard,button,true);padGuard.scripts.OnClick(padGuard,button,false)
                end
            end
            assert(B.Active() and binding==guard);draft()
        end
        local function checkTell(name,kind)
            assert(not B.Active() and w.shown and w.alpha==1 and binding==guard and f.allowed and not next(padBinds))
            assert(edit.tell==name and edit.kind==(kind or 'WHISPER') and edit.text=='保留这个草稿' and edit.cursor==6 and edit.focused)
            assert(shortcuts.keys.PADDUP and not shortcuts.keys.PAD3);checkPageDots(1)
            edit.tell='原对象-甲服';edit.kind='WHISPER';draft()
        end
        start('小白',601,'CHAT_MSG_PARTY_LEADER','Player-2-55')
        do
            local oldIcons=InputIconTextureSetUtility
            local style,reads='Letters',0
            InputIconTextureSetUtility={GetNormalActiveInputIconButtonTexture=function(key)
                reads=reads+1
                if style=='Missing' and key=='PADDUP' then return nil end
                return style..'-'..key
            end}
            local function checkIcons()
                local expected=('|A:%s-PADDLEFT:24:24|a 密语    |A:%s-PADDRIGHT:24:24|a 邀请    '
                    ..'|A:%s-PADDUP:24:24|a 屏蔽    |A:%s-PADDDOWN:24:24|a 举报'):format(style,style,style,style)
                assert(bar.labels[2].text==expected,bar.labels[2].text)
                assert(padLive() and mark.shown and bar.shown)
            end
            iconsChanged();checkIcons();tick(3);assert(reads==4)
            style='Shapes';iconsChanged();checkIcons()
            full=true;blocked();full=false;hint('队伍已满')
            style='Reverse';iconsChanged();hint('队伍已满');tick(42);checkIcons()
            style='Missing';iconsChanged();hint('↑|r 屏蔽');hint('Missing-PADDDOWN:24:24|a 举报')
            InputIconTextureSetUtility=oldIcons;iconsChanged();hint('←|r 密语')
            print('PASS: native D-pad glyph order, 24px sizing, layout changes, feedback expiry and per-direction fallback')
        end
        do
            local oldPrompt,oldTexture=InputPromptMixin,InputIconTextureMixin
            InputPromptMixin,InputIconTextureMixin={},{}
            iconsChanged()
            local x=0
            for i,key in ipairs({'PADDLEFT','PADDRIGHT','PADDUP','PADDDOWN'})do
                local p=bar.prompts[i]
                assert(p.parent==bar and p.shown and p.key==key and p.text==({'密语','邀请','屏蔽','举报'})[i])
                assert(p.point[1]=='LEFT' and p.point[3]=='BOTTOM' and p.point[5]==22 and p.height==24)
                assert(p.point[4]==bar.prompts[1].point[4]+x)
                x=x+15+p.width
            end
            assert(bar.prompts[1].point[4]==-(x-15)/2 and bar.width==x-15+20 and bar.height==64 and not bar.note.shown)
            local first,n=bar.prompts[1],#frames
            addon.SetLanguage('enUS')
            for i,caption in ipairs({'Whisper','Invite','Ignore','Report'})do assert(bar.prompts[i].text==caption)end
            full=true;blocked();full=false;hint('Your group is full.')
            addon.SetLanguage('AUTO');assert(first.text=='密语' and padLive() and B.Active());draft()
            full=true;blocked();full=false;hint('队伍已满')
            for _,p in ipairs(bar.prompts)do assert(not p.shown)end
            tick(42);assert(not bar.note.shown and first.shown and #frames==n and padLive())
            InputPromptMixin,InputIconTextureMixin=oldPrompt,oldTexture;iconsChanged()
            print('PASS: native bag footer with centered name above actions, prompt reuse and temporary feedback')
        end
        -- A mapped-only press waits for release, even past the old threshold.
        r3=true;sample();sample(.65);assert(B.Active() and w.alpha==0 and not f.allowed)
        sample(.65);assert(B.Active());r3=false;sample();guard.scripts.OnClick(guard,'RightButton',true)
        assert(#invited==0 and not B.Active() and not next(padBinds));draft();enterBrowse()
        f:push('不同人-丙服',602);invite('小白-乙服');tick(2);selected(2)
        choose(180);choose(0);tick();selected(2);draft()
        latestKey();tick();selected(1)
        assert(B.Active() and f.offset==0 and not f.allowed)
        f:push('再来的人',603);tick();selected(2)
        do
            local oldTime,now,err=GetTime,100,calls.error
            GetTime=function()return now end
            edge(true);now=100.35;sample(.35);selected(2);assert(f.offset==1 and padLive())
            key('PADDRIGHT',true);key('PADDRIGHT',false);edge(true);stick(-90)
            now=100.4;edge(false) -- physical release before the next mapped sample
            assert(not B.Active() and not bar.shown and not mark.shown and not next(padBinds))
            assert(f.offset==1 and f.allowed and f.navInfo.currentScrollFrame==f and w.alpha==1)
            tick();stick(-90);stick(0,0);checkPageDots(1);draft()
            assert(calls.error==err and binding==guard and #invited==1)
            GetTime=oldTime
        end
        enterBrowse();tick();selected(2)
        edge(true);sample(.75);assert(B.Active() and f.offset==1)
        edge(true);sample(.75);edge(false);tick();assert(not B.Active());enterBrowse();tick();selected(2)
        assert(#invited==1 and B.Active() and w.alpha==0);draft()
        print('PASS: R3 guard and polling share one release, preserve scroll and draft, ignore repeats and disarm the stick')
        invite('不同人-丙服');assert(#invited==2 and invited[2]=='不同人-丙服')
        invite('不同人-丙服')
        latestKey();tick();selected(1);assert(#invited==3 and B.Active());draft()
        can=false;blocked();hint('权限');can=true;full=true;blocked();hint('队伍已满');full=false
        local orig=C_PartyInfo.InviteUnit;C_PartyInfo.InviteUnit=nil;blocked();hint('不支持');C_PartyInfo.InviteUnit=orig
        C_PartyInfo.InviteUnit=function()error('refused')end;key('PADDRIGHT',true);closed('RightButton');assert(calls.error:find('未能发起'));C_PartyInfo.InviteUnit=orig;reopen()
        addon.db.diagnosticNoCommands=true;blocked();addon.db.diagnosticNoCommands=false
        otherMenu=true;noAction();otherMenu=false
        start('小白',607,'CHAT_MSG_SAY','Player-2-55');group=true;blocked();hint('已在队伍');group=false
        stick(0);tick(10);draft();f:push('不能抢走目标',608);tick();draft();stick(0,0);left();checkTell('小白-乙服')
        start('同服角色',609,'CHAT_MSG_WHISPER');invite('同服角色');left();checkTell('同服角色')
        start('交叉手势',644);stick(0);invite('交叉手势');stick(0,0);assert(B.Active());draft()
        start('临时目标',645);stick(0);f.entries[1].args[2]='被替换';stick(0,0);noAction();hint('发言人已变化')
        start('过期',646);stick(0);for i=1,f.capacity do f:push('顶掉',700+i)end;tick();stick(0,0);noAction()
        start('重排中',647);f.isDisplayDirty=true;stick(90);stick(0,0);blocked();hint('箭头')
        start('窗口切换',648);dock.selected=a;blocked();dock.selected=f
        start('元数据变化',649);f.entries[1].args[11]=888;noAction()
        start('元数据变化',650,'CHAT_MSG_CHANNEL','Player-12-9');f.entries[1].args[12]='Player-12-8';noAction()
        start('锁定',651);locked=true;noAction();arrowOnly(1);locked=false;tick();status('锁定-甲服')
        for _,row in ipairs({{'系统内容',610,'CHAT_MSG_SYSTEM'},{'发出的密语',611,'CHAT_MSG_WHISPER_INFORM'},
          {'没有该账号',612,'CHAT_MSG_BN_WHISPER',nil,72},{'假人',613,'CHAT_MSG_SAY','Creature-2-8'},
          {'受限',912},{'Restricted',614},{'旧记录',620},{'自己-甲服',630},{'冲突',621,'CHAT_MSG_CHANNEL','Player-1-11'}})do
            start(unpack(row,1,5));noAction()
        end
        local account={bnetAccountID=71,battleTag='云朵#7711',accountName='|Kq88|k'}
        local games={{gameAccountID=993,playerGuid='Player-3-5',clientProgram='WoW',wowProjectID=101,isOnline=true,hasRealmInfo=true,isInCurrentRegion=true}}
        local roster=account
        BNET_CLIENT_WOW,WOW_PROJECT_ID='WoW',101
        BNGetFriendIndex=function(uid)if uid==71 then return 1 end end
        CanGroupWithAccount=function(uid)return uid==71 end
        BNIsSelf=function(uid)return uid==77 end
        C_BattleNet={GetAccountInfoByID=function(uid) if uid==71 then return account end end,
            GetFriendAccountInfo=function(i)if i==1 then return roster end end,
            GetFriendNumGameAccounts=function(i)return #games end,GetFriendGameAccountInfo=function(i,j)return games[j]end,
            InviteFriend=record}
        ChatFrameUtil={GetActiveWindow=function()return edit end,ChooseBoxForSend=function()return edit end,
            SendBNetTell=function(n) edit:SetTellTarget(n);edit:SetChatType('BN_WHISPER');edit:SetText('');edit:SetCursorPosition(0) end}
        start('原生战网标识',654,'CHAT_MSG_BN_WHISPER',nil,71);invite(993)
        games[2]=games[1];blocked();hint('多个');games[2]=nil
        games[1].isOnline=false;blocked();games[1].isOnline=true
        games[1].wowProjectID=999;blocked();games[1].wowProjectID=101
        roster={bnetAccountID=99,battleTag=account.battleTag};noAction();roster=account
        left();checkTell(account.accountName,'BN_WHISPER')
        start('原生战网标识',655,'CHAT_MSG_BN_WHISPER',nil,71);stick(0);f.entries[1].args[13]=77;stick(0,0);noAction()
        start('战斗开始',656);combat=true;key('PADDRIGHT',true);key('PADDRIGHT',false);left();combat=false;draft()
        assert(menus==0 and #invited==6)
        assert(table.concat(invited,',')=='小白-乙服,不同人-丙服,不同人-丙服,同服角色,交叉手势,993')
        start('失去焦点',657);edit.focused=false;key('PADDRIGHT',true);key('PADDRIGHT',false);left();sample(.001)
        assert(not B.Active() and not binding and #invited==6 and f.allowed);edit.focused=true;poll();draft()
        start('只读模式',658);addon.db.diagnosticVisualOnly=true;noAction();addon.db.diagnosticVisualOnly=false
        start('另一目标',659);choose(90);tick();status('只读模式');invite('只读模式')
        tick(39);hint('屏蔽');choose(90);tick();left();checkTell('只读模式')
        assert(menus==0 and #invited==7 and pingCount==pingsBefore)
        start('自己-甲服',661);noAction();arrowOnly(1)
        start('自己-其他服',662);status('自己-其他服')
        start('系统',662,'CHAT_MSG_SYSTEM');noAction();arrowOnly(1)
        start('小白-乙 服',663,'CHAT_MSG_SAY','Player-2-55');invite('小白-乙服');left();checkTell('小白-乙服')
        start('小白-其他服',664,'CHAT_MSG_SAY','Player-2-55');noAction();hint('服务器不一致')
        start('小白',620,'CHAT_MSG_CHANNEL','Player-2-55');invite('小白-乙服');left();checkTell('小白-乙服')
        start('无编号',0,'CHAT_MSG_CHANNEL','Player-12-10');invite('无编号');left();checkTell('无编号')
        start('无身份',0);noAction();hint('已过期')
        start('短按测试',665);choose(90);tick();latestKey();tick();selected(1);assert(B.Active())
        choose(180);choose(0);tick();selected(1);assert(#invited==10);draft()
        -- Hold a stick while whispering: bringing it back must not select
        -- another channel or execute a command from the revealed wheel.
        stick(0);left();checkTell('短按测试');stick(90);stick(0,0);draft()
        padGuard.scripts.OnClick(padGuard,'RightButton',true);assert(#invited==10 and not next(padBinds))
        -- Forever's native surname is separated by one literal space. The
        -- header and both actions must use the same unmodified full name.
        do
            local region,util,constants=RegionalUniqueNamesEnabled,NameUtil,Constants
            local oldLine,fromGuid,oldRealm=C_ChatInfo.GetChatLineSenderName,UnitNameFromGUID,GetNormalizedRealmName
            local realmCalls=0
            GetNormalizedRealmName=function()realmCalls=realmCalls+1;return '不应追加' end
            RegionalUniqueNamesEnabled=function()return true end
            Constants={CharacterNameSeparatorConsts={CHARACTERNAME_SURNAME_SEPARATOR=' '}}
            NameUtil={SplitPlayerNameIntoParts=function(s)return s:match('^([^-]+) (.*)')end,
                GetUnmodifiedUnitFullName=function(unit)return '青山 自己' end,
                IsPlayerMe=function(first,last)return first=='青山' and last=='自己' end}
            C_ChatInfo.GetChatLineSenderName=function(id)
                if id==835 then return '青山 另一个' end
                if id==836 then return '青山 夜雨' end
                if id==837 then return '青山' end
            end
            local who='青山 夜雨'
            start(who,833,'CHAT_MSG_CHANNEL','Player-91-55');assert(bar.labels[1].text==who)
            f:push('青山 秋雨',834,'CHAT_MSG_CHANNEL','Player-91-56');tick(2);selected(2)
            assert(shortcut('PAD4',true)=='/targetexact '..who)
            assert(not shortcut('PAD4',true) and not shortcut('PAD4',false));selected(2);draft()
            local oldIcons=InputDeviceIconSetManager
            InputDeviceIconSetManager={GetActiveInputDeviceIconSet=function()return 'Reverse' end}
            tick();assert(tapKey('PAD3')=='/targetexact '..who);selected(2)
            tapKey('PAD4');tick();selected(1);assert(tapKey('PAD3')=='/targetexact 青山 秋雨')
            InputDeviceIconSetManager=oldIcons;tick();choose(90);tick();selected(2)
            addon.db.diagnosticNoCommands=true;assert(not tapKey('PAD4'));addon.db.diagnosticNoCommands=false
            local raw=f.entries[2].args[2];f.entries[2].args[2]='青山 他人'
            assert(not tapKey('PAD4'));f.entries[2].args[2]=raw;draft()
            invite(who);choose(90);tick();left();checkTell(who)
            start(who,835,'CHAT_MSG_CHANNEL','Player-91-55');noAction();arrowOnly(1)
            start('青山',836,'CHAT_MSG_CHANNEL','Player-91-55');assert(bar.labels[1].text==who);invite(who);left();checkTell(who)
            start(who,837,'CHAT_MSG_CHANNEL','Player-91-55');invite(who);left();checkTell(who)
            start('青山 自己',838);noAction();arrowOnly(1);assert(not tapKey('PAD4'))
            choose(90);status(who);selected(2)
            latestKey();arrowOnly(1);draft()
            -- A direction already held on the self row belongs to the game.
            -- Wait for release before capturing any direction on the next player.
            do
                local savedPad=C_GamePad
                local indices={PADRSTICK=0,PADDLEFT=1,PADDRIGHT=2,PADDUP=3,PADDDOWN=4}
                local buttons={}
                C_GamePad={ButtonBindingToIndex=function(k)return indices[k] end,
                    GetDeviceMappedState=function()return {buttons=buttons} end}
                for base=0,1 do
                    buttons={[base]=false}
                    for k,button in pairs(padMap) do
                        local index=base+indices[k]
                        buttons[index]=true;choose(90);tick(2)
                        assert(bar.shown and not next(padBinds) and binding==guard);selected(2)
                        padGuard.scripts.OnClick(padGuard,button,true)
                        buttons[index]=false;tick();status(who);draft()
                        padGuard.scripts.OnClick(padGuard,button,false)
                        choose(-90);arrowOnly(1)
                    end
                end
                C_GamePad=savedPad
                failRight=true;choose(90);failRight=false
                assert(not B.Active() and not next(padBinds) and not bar.shown and w.alpha==1 and binding==guard)
                assert(calls.error:find('十字键',1,true));draft()
                print('PASS: all held directions defer D-pad capture until release, zero/one-based input, rollback on re-acquisition failure')
            end
            start('[player] 青山',856);assert(not tapKey('PAD4'))
            start('青山; 夜雨',857);assert(not tapKey('PAD4'))
            print('PASS: Y exact-target secure attributes, pinned sender, repeats, stale or unsafe names, self, BN, X/Y layout and draft preservation')
            local savedGUID=UnitGUID
            UnitGUID=function(unit)assert(unit=='player');return 'Player-91-90' end
            start('名称 不同',847,'CHAT_MSG_CHANNEL','Player-91-90');arrowOnly(1);noAction()
            UnitGUID=savedGUID
            local savedName=NameUtil.GetUnmodifiedUnitFullName
            NameUtil.GetUnmodifiedUnitFullName=nil
            start('青山 自己',848);arrowOnly(1)
            NameUtil.GetUnmodifiedUnitFullName=savedName
            local savedSelf=BNIsSelf
            BNIsSelf=function(uid)return uid==71 end
            start('战网本人',849,'CHAT_MSG_BN_WHISPER',nil,71);arrowOnly(1);noAction()
            BNIsSelf=savedSelf
            print('PASS: own full name, GUID and Battle.net identity keep only the arrow; a different surname or realm re-enables the D-pad')
            start('青山',839);noAction();arrowOnly(1)
            start('青山  夜雨',840);noAction()
            start('青山 夜雨',841);f.entries[1].args[2]='青山 秋雨';noAction();hint('发言人已变化')
            UnitNameFromGUID=function(guid)if guid=='Player-91-55' then return who,'不是姓名的一部分' end end
            start('青山',842,'CHAT_MSG_CHANNEL','Player-91-55');assert(bar.labels[1].text==who);invite(who);left();checkTell(who)
            start('青山 秋雨',843);choose(90);tick();latestKey();tick();assert(bar.labels[1].text=='青山 秋雨');left();checkTell('青山 秋雨')
            start('原生战网标识',844,'CHAT_MSG_BN_WHISPER',nil,71);invite(993);left();checkTell(account.accountName,'BN_WHISPER')
            Constants.CharacterNameSeparatorConsts.CHARACTERNAME_SURNAME_SEPARATOR='·'
            RegionalUniqueNamesEnabled=function()return false end
            start(who,846,'CHAT_MSG_SAY','Player-2-55');assert(bar.labels[1].text==who);invite(who);left();checkTell(who)
            NameUtil,Constants,RegionalUniqueNamesEnabled=nil,nil,nil
            start(who,845);assert(bar.labels[1].text==who);invite(who);left();checkTell(who)
            incoming('甲乙 丙');incoming('甲 乙丙')
            local keys={}; for _,item in ipairs(W.Contacts()) do keys[item.name]=item.key end
            assert(keys['甲乙 丙'] and keys['甲 乙丙'] and keys['甲乙 丙']~=keys['甲 乙丙'])
            assert(realmCalls==0 and menus==0)
            C_ChatInfo.GetChatLineSenderName,UnitNameFromGUID,GetNormalizedRealmName=oldLine,fromGuid,oldRealm
            RegionalUniqueNamesEnabled,NameUtil,Constants=region,util,constants
            print('PASS: .32 native two-part names retained in HUD, D-pad invites, whispers and recents; same first name / changed surname / self / missing surname guarded')
        end
        -- .32: D-pad actions leave chat before native UI calls. No access to
        -- live players or a real report service is used in this test suite.
        do
            local friend,dialog,confirmation=C_FriendList,StaticPopup_Show,BLOCK_FRIEND_CONFIRMATION
            local enum,location,service,reportInfo,form=Enum,PlayerLocation,C_ReportSystem,ReportInfo,ReportFrame
            local ignored,reports,confirmations={},{},{}
            local sent,unblocks,already,deny=0,0,false,false
            C_FriendList={IsIgnoredByGuid=function()return already end,IsOnIgnoredList=function()return false end,
                AddOrDelIgnore=function()unblocks=unblocks+1 end,
                AddIgnore=function(n)
                    if physical=='PADDUP' and dismissed() then ignored[#ignored+1]=n end
                    return true
                end}
            StaticPopup_Show=function(id,text,_,accountID)
                if physical=='PADDUP' and dismissed() and id=='CONFIRM_BLOCK_FRIEND' then
                    confirmations[#confirmations+1]={text,accountID}
                end
                return {}
            end
            BLOCK_FRIEND_CONFIRMATION='屏蔽 %s？'
            Enum={ReportType={Chat=0}}
            PlayerLocation={CreateFromChatLineID=function(self,id)
                return {line=id,IsValid=function()return id~=914 end,IsChatLineID=function()return id~=915 end}
            end}
            C_ReportSystem={CanReportPlayer=function(loc)return not deny end,
                SendReport=function()sent=sent+1 end}
            ReportInfo={CreateReportInfoFromType=function(self,t)return {reportType=t} end}
            ReportFrame={IsShown=function()return false end,InitiateReport=function(self,info,who,loc,bn)
                if physical=='PADDDOWN' and dismissed() and info.reportType==Enum.ReportType.Chat then
                    reports[#reports+1]={name=who,id=loc.line,bnet=bn}
                end
            end}
            start('青山 夜雨',901,'CHAT_MSG_CHANNEL','Player-91-55')
            -- If one direction is already held, another cannot fire over it.
            full=true;key('PADDRIGHT',true);key('PADDUP',true);key('PADDUP',false)
            key('PADDDOWN',true);key('PADDDOWN',false);key('PADDRIGHT',false);full=false
            assert(#ignored==0 and #reports==0 and padLive() and B.Active())
            key('PADDUP',true);closed('MiddleButton');assert(#ignored==1 and ignored[1]=='青山 夜雨')
            reopen();already=true;key('PADDUP',true);closed('MiddleButton');already=false
            assert(#ignored==1 and unblocks==0);reopen()
            f:push('青山 秋雨',902,'CHAT_MSG_CHANNEL','Player-91-66');tick(2);selected(2)
            key('PADDDOWN',true);closed('Button4')
            assert(#reports==1 and reports[1].id==901 and reports[1].name=='青山 夜雨' and reports[1].bnet==false);reopen()
            start('战网账号',903,'CHAT_MSG_BN_WHISPER',nil,71);key('PADDUP',true);closed('MiddleButton')
            assert(#confirmations==1 and confirmations[1][1]=='屏蔽 云朵#7711？' and confirmations[1][2]==71 and #ignored==1);reopen()
            key('PADDDOWN',true);closed('Button4')
            assert(#reports==2 and reports[2].id==903 and reports[2].bnet and reports[2].name=='云朵#7711');reopen()
            local function reject(k)
                key(k,true);key(k,false);assert(B.Active() and padLive() and edit.focused);draft()
            end
            start('未通过',620,'CHAT_MSG_CHANNEL','Player-12-11');reject('PADDDOWN');hint('过期')
            start('未通过',914);reject('PADDDOWN');hint('不允许')
            start('未通过',915);reject('PADDDOWN');hint('不允许')
            start('测试玩家',916);deny=true;reject('PADDDOWN');deny=false
            local previous=ReportFrame;ReportFrame=nil;reject('PADDDOWN');ReportFrame=previous
            addon.db.diagnosticNoCommands=true;reject('PADDDOWN');reject('PADDUP');addon.db.diagnosticNoCommands=false
            start('自己-甲服',917);arrowOnly(1);noAction()
            start('系统提示',918,'CHAT_MSG_SYSTEM');arrowOnly(1);noAction()
            start('被替换',919);f.entries[1].args[2]='其他玩家';reject('PADDUP');reject('PADDDOWN')
            start('失焦失败',920);local clear=edit.ClearFocus;edit.ClearFocus=function()end
            key('PADDUP',true);assert(not B.Active() and not binding and edit.focused and calls.error:find('已取消'));draft()
            edit.ClearFocus=clear;poll();assert(w.shown and binding==guard and not next(padBinds))
            assert(#ignored==1 and #confirmations==1 and #reports==2 and unblocks==0 and sent==0 and menus==0)
            C_FriendList,StaticPopup_Show,BLOCK_FRIEND_CONFIRMATION=friend,dialog,confirmation
            Enum,PlayerLocation,C_ReportSystem,ReportInfo,ReportFrame=enum,location,service,reportInfo,form
            print('PASS: .32 D-pad block/report, no unblock, exact chat-line report form only, BN confirmation, no submit, unfocus and restore inputs')
        end
        addon.HideWheel();edit.chatFrame=nil;dock.selected=a
        C_PartyInfo,ChatFrameUtil,C_BattleNet=savedParty,savedChat,savedBN
        BNGetFriendIndex,BNET_CLIENT_WOW,WOW_PROJECT_ID,BNIsSelf,CanGroupWithAccount,UnitName=oldIndex,oldProgram,oldProject,oldSelf,oldGroup,oldUnit
        FriendsFrame_ShowDropdown,FriendsFrame_ShowBNDropdown,Menu=unpack(oldMenus,1,3)
        C_ChatInfo.IsValidChatLine=nil;C_ChatInfo.GetChatLineSenderGUID=nil
        print('PASS: X for latest, vertical-only stick, scoped D-pad, no repeat, rollback of partial bindings, actor checks, BN, player and preserved draft')
    end
    -- Exercise the independent, non-animated fallback if neither atlas is available.
    do
        local old=C_Texture.GetAtlasInfo
        C_Texture.GetAtlasInfo=function() return nil end
        local isolated={L=addon.L};assert(loadfile('Browse.lua'))(addonName,isolated)
        edit.chatFrame=a;a:render();local first=#frames+1
        assert(isolated.Browse.Start(edit))
        local fallback=frames[first].textures[1]
        assert(fallback.texture:find('browse_hud.tga',1,true) and fallback.uv[1]==832/1024 and not fallback.atlas)
        isolated.Browse.Stop();C_Texture.GetAtlasInfo=old;edit.chatFrame=nil
    end
    -- Panels without the optional gamepad APIs use the offset-only fallback.
    SmartNavigation,hooksecurefunc=nil,nil
    local simple=chat(4);simple.IsScrollAllowed=nil;simple.SetScrollAllowed=nil;simple:push('第一条',1);simple:render()
    edit.chatFrame=simple;dock.selected=simple;r3=false;poll();enterBrowse()
    simple:push('第二条',2);tick(2);assert(simple.offset==1);selected(2)
    simple:SetScrollOffset(0);sample(.01);assert(simple.offset==1);tick();selected(2)
    exitBrowse();addon.HideWheel();edit.chatFrame=nil;draft()
    SmartNavigation,hooksecurefunc=oldNav,oldHook
    C_BattleNet=oldBN;ChatFrameUtil=oldChat
    print('PASS: native scroll lock, pinned viewport through chat bursts, per-frame drift correction, release and direct chat actions')
    print('PASS: static native arrow + fallback, zero scroll flickers, no counter, tap R3, anchored wrapped messages, full-buffer selection, repeat, latest, metadata, draft, tab/focus/preview/combat cleanup')
end

-- The page override owns both shoulders, independent of native tab count.
-- Keep chords, held keys and stale callbacks from leaking across modes.
do
    local oldDock,oldEdit,oldPad=GENERAL_CHAT_DOCK,ACTIVE_CHAT_EDIT_BOX,C_GamePad
    local oldSet,oldClear,oldSecure=SetOverrideBindingClick,ClearOverrideBindings,methods.ClearBindings
    local left,right,other,menu,zero=false,false,false,false,false
    local bindings,driver,owner,writes,failed={},shoulders.driver,shoulders.owner,0,false
    local dock={DOCKED_CHAT_FRAMES={}}
    local lb,rb='PADLSHOULDER','PADRSHOULDER'
    local t={dock=dock,isDocked=true}
    t.editBox=setmetatable({chatFrame=t,focused=true,text='草稿',kind='WHISPER',tell='对象'},{__index=edit})
    function t:HasGamepadFocus()return self.editBox:HasFocus()end
    function t:IsGamepadMenuOpen()return menu end
    dock.selected=t;dock.DOCKED_CHAT_FRAMES[1]=t
    function SetOverrideBindingClick(f,priority,key,target,button)
        if f~=owner then return oldSet(f,priority,key,target,button)end
        if combat then blockedWrites=blockedWrites+1;error('lockdown')end
        assert(priority and (key==lb or key==rb) and not bindings[key])
        assert(_G[target]==owner and button=='LeftButton')
        if failed and key==rb then error('second binding refused') end
        bindings[key]=button;writes=writes+1
    end
    function ClearOverrideBindings(f)
        if f~=owner then return oldClear(f)end
        if combat then blockedWrites=blockedWrites+1;error('lockdown')end
        bindings={};writes=writes+1
    end
    function methods:ClearBindings()
        if self~=owner then return oldSecure(self) end
        assert(combat);bindings={}
    end
    GENERAL_CHAT_DOCK=dock;ACTIVE_CHAT_EDIT_BOX=t.editBox
    C_GamePad={ButtonBindingToIndex=function(k)return ({PADRSTICK=0,PADLSHOULDER=1,PADRSHOULDER=2})[k]end,
        GetDeviceMappedState=function()return {buttons=zero and {[0]=r3,left,right,other} or {r3,left,right,other}}end}
    local function frame()frames[1].scripts.OnUpdate(frames[1],.016)end
    local function expect(on)
        assert(not not bindings[lb]==on and not not bindings[rb]==on)
        assert(w.shown and binding==guard)
    end
    local function tap(key)
        left=key==lb;right=key==rb;frame()
        left=false;right=false
        if bindings[key] then owner.scripts.OnClick(owner,bindings[key],false) end
        frame();assert(dock.selected==t)
    end
    r3=false;poll();expect(true);local idle=writes
    for i=1,12 do frame()end;assert(writes==idle)
    for i=1,8 do tap(rb);checkPageDots(2);tap(lb);checkPageDots(1)end
    right=true;for i=1,20 do frame()end;checkPageDots(1);expect(true)
    other=true;frame();expect(false);other=false;frame();expect(false)
    right=false;frame();expect(true);left=true;right=true;frame();expect(false);left=false;right=false;frame()
    menu=true;frame();expect(false);menu=false;frame();expect(true)
    local oldMenu=Menu;Menu={GetManager=function()return {IsAnyMenuOpen=function()return true end}end}
    frame();expect(false);Menu=oldMenu;frame();expect(true)
    t.editBox.focused=false;frame();assert(not next(bindings) and not w.shown)
    zero=true;right=true;t.editBox.focused=true;poll();expect(false);right=false;frame();expect(true)
    tap(rb);checkPageDots(2);tap(rb);checkPageDots(1)
    addon.ShowWheel(nil,true);assert(not next(bindings));addon.HideWheel();poll();expect(true)
    combat=true;w.scripts.OnEvent(w,'PLAYER_REGEN_DISABLED');driver(owner,'combat');combatState(guard,'combat');shortcuts.driver(shortcuts.owner,'combat');assert(not next(shortcuts.keys))
    assert(not next(bindings) and not w.shown and not binding and blockedWrites==0)
    combat=false;driver(owner,'idle');combatState(guard,'idle');w.scripts.OnEvent(w,'PLAYER_REGEN_ENABLED');poll();expect(true)
    addon.HideWheel();failed=true;poll();expect(false);local stop=writes;frame();assert(stop==writes)
    failed=false;addon.HideWheel();poll();expect(true)
    addon.SetAutoOpen(false);assert(not next(bindings) and not binding);addon.SetAutoOpen(true);expect(true)
    w.scripts.OnEvent(w,'PLAYER_LEAVING_WORLD');assert(not next(bindings) and not binding)
    assert(t.editBox.text=='草稿' and t.editBox.tell=='对象' and blockedWrites==0)
    GENERAL_CHAT_DOCK,ACTIVE_CHAT_EDIT_BOX,C_GamePad=oldDock,oldEdit,oldPad
    SetOverrideBindingClick,ClearOverrideBindings,methods.ClearBindings=oldSet,oldClear,oldSecure
    print('PASS: shoulder paging, rapid taps, chords, held buttons, menus, draft isolation, rollback, combat and cleanup')
end

-- Keep launcher, custom anchor, preferences and command dispatch testable
-- independently from the actual game network or the device's key mappings.
do
    local savedCursor = GetCursorPosition
    local mx,my=160,160
    function GetCursorPosition()return mx,my end
    local mini=addon.minimapButton
    local pane=addon.settingsWindow
    local prefs=addon.db
    assert(not pane.shown and prefs==GamepadChatWheelDB)
    mini.scripts.OnMouseDown(mini,'LeftButton');mini.scripts.OnClick(mini,'LeftButton')
    assert(menu.opened==1 and not pane.shown)
    Minimap.cx,Minimap.cy=120,160
    mini.scripts.OnDragStart(mini);mini.scripts.OnUpdate(mini);mini.scripts.OnDragStop(mini)
    mini.scripts.OnClick(mini,'LeftButton')
    assert(menu.opened==1 and not pane.shown and not mini.scripts.OnUpdate and near(prefs.minimapAngle,0))
    assert(near(mini.point[4],93) and near(mini.point[5],0))
    menu[4].click();assert(prefs.minimapAngle==225)
    local scale=menu.rows.CHATCAT_SCALE
    menu.rows.CHATCAT_NATIVELAYOUT.set(true);assert(not scale.enabled())
    menu.rows.CHATCAT_NATIVELAYOUT.set(false);scale.set(130);assert(prefs.scale==1.3)
    menu[2].click();assert(addon.preview and not binding and w.shown and not pane.shown)
    w.cx,w.cy=UIParent.cx*UIParent.scale/w.scale,UIParent.cy*UIParent.scale/w.scale
    local handle=w.dragHub
    handle.scripts.OnDragStart(handle);mx,my=240,120;handle.scripts.OnUpdate(handle);handle.scripts.OnDragStop(handle)
    assert(prefs.placement=='CUSTOM' and near(prefs.x,100) and near(prefs.y,-50))
    assert(not handle.scripts.OnUpdate and near(w.point[4]*w.scale,100))
    local follows,loads=calls.follow,calls.reload
    assert(not addon.ExecuteCommand('FOLLOW') and not addon.ExecuteCommand('RELOAD'))
    ChatCatPreviewBack:Click();assert(not addon.preview and not w.shown and not ChatCatPreviewBack.shown)
    assert(not addon.ExecuteCommand('INVALID'))
    prefs.diagnosticNoCommands=true;assert(not addon.ExecuteCommand('RELOAD'));prefs.diagnosticNoCommands=false
    combat=true;assert(not addon.ExecuteCommand('FOLLOW'));combat=false
    assert(calls.follow==follows and calls.reload==loads and blockedWrites==0)
    GetCursorPosition=savedCursor
    print('PASS: minimap native shortcut, drag, reset, settings synchronization, preview position/closure and command restrictions')
end


-- Game-driven /roll and the five user-configured directions.
local function clearRow(slot)
    local group = _G[addonName..'Favorite'..slot..'Name'].point[2]
    for _,f in ipairs(frames) do
        if f.text=='清除' and f.point[2]==group then f.scripts.OnClick(f);return end
    end
    error('missing clear button')
end
do
    local rolls, sent = {}, 0
    local oldRoll, oldSend = RandomRoll, SendChatMessage
    function RandomRoll(a,b) rolls[#rolls+1]={a,b} end
    function SendChatMessage() sent=sent+1;error('a favorite sent chat') end
    local Q=assert(addon.Favorites)
    local function count() local _,n=Q.List();return n end
    local function row(slot,label,content)
        _G[addonName..'Favorite'..slot..'Name']:SetText(label)
        _G[addonName..'Favorite'..slot..'Text']:SetText(content)
    end
    local function save()click('保存常用项')end
    local function checkRoll(n,a,b) assert(#rolls==n and rolls[n][1]==a and rolls[n][2]==b)end
    assert(count()==0)
    addon.OpenFavoriteSettings();row(8,'集合','我在门口');row(2,'骰子','/roll 1 20');row(7,'表情','/wave')
    row(3,'三','正右');save()
    assert(count()==4 and GamepadChatWheelDB.favorites[8].text=='我在门口')
    row(7,'','只填内容');row(2,'改名','/roll');save();assert(Q.List()[2].label=='骰子')
    row(7,'不通过','/roll 100 1');save();assert(Q.List()[7].text=='/wave')
    row(7,'禁止','包含|cffff0000颜色');save();assert(Q.List()[7].text=='/wave')
    assert(not Q.Save({[8]={label='一个超长名称',text='不应保存'}}))
    assert(not Q.Save({[2]={label='长度',text=string.rep('你',86)}}))
    click('取消并关闭');assert(not addon.settingsWindow.shown);addon.OpenFavoriteSettings()
    assert(_G[addonName..'Favorite2Text']:GetText()=='/roll 1 20')
    click('保存并预览常用页');assert(addon.preview and label('常用页') and not label('常用命令'))
    checkArtwork({'commands_links','commands_favorite','commands_favorite','commands_roll','commands_reload','commands_follow','commands_favorite','commands_favorite'})
    choose(90);assert(addon.preview and not addon.Links.IsOpen())
    local draft=edit.text;choose(-45);choose(45);choose(135);assert(#rolls==0 and edit.text==draft);checkPageDots(2)
    addon.settingsWindow:Hide();edit.focused=true;r3=false;edit.text='';poll();openFavorites()
    choose(0);assert(edit.text=='正右');checkHome()
    edit.text='草稿：';openFavorites()
    assert(label('常用页'));stick(-45);checkLights(4);assert(label('1 – 100'));stick(-45);assert(#rolls==0)
    local kind, recipient, writes = edit.kind, edit.tell, edit.updated
    stick(0,0);stick(0,0);checkRoll(1,1,100);assert(edit.text=='草稿：');checkHome()
    assert(not label('1 – 100') and edit.kind==kind and edit.tell==recipient and edit.updated==writes)
    openFavorites();choose(45);checkRoll(2,1,20);assert(edit.text=='草稿：');checkHome()
    openFavorites();choose(135);assert(edit.text=='草稿：我在门口' and edit.cursor==#edit.text);checkHome()
    openFavorites();choose(180);assert(edit.text=='草稿：我在门口' and calls.error:find('草稿'));checkPageDots(2)
    edit.text='';choose(180);assert(edit.text=='/wave' and sent==0);checkHome()
    openFavorites();choose(135);assert(edit.text=='/wave');checkPageDots(2)
    edit.text=string.rep('a',250);choose(135);assert(#edit.text==250);checkPageDots(2)
    stick(135);assert(Q.Save({[8]={label='换掉',text='/roll 20'}}));stick(0,0);assert(#rolls==2)
    choose(135);checkRoll(3,1,20);checkHome();openFavorites();choose(45);checkLights(nil);assert(#rolls==3);checkPageDots(2)
    addon.db.diagnosticVisualOnly=true;choose(-45);choose(135);addon.db.diagnosticVisualOnly=false;assert(#rolls==3)
    RandomRoll=nil;choose(-45);assert(calls.error:find('掷骰子'));checkPageDots(2)
    RandomRoll=function()rolls[#rolls+1]={1,100};error('refused')end;choose(-45);assert(#rolls==4)
    combat=true;assert(not addon.ExecuteCommand('ROLL'));combat=false;assert(#rolls==4);checkPageDots(2)
    addon.OpenFavoriteSettings();addon.PreviewFavorites();clearRow(8);save();assert(count()==0)
    checkArtwork(fixedIcons)
    assert(sent==0);addon.settingsWindow:Hide();addon.HideWheel();RandomRoll,SendChatMessage=oldRoll,oldSend
    print('PASS: .37 favorites page, physical directions, roll ranges, no repeat/auto-send, safe draft handling, settings persistence and validation, live refresh, cancellation, preview, combat')
end

-- .38: a failed follow or failed draft edit leaves the current slot available for retry.
do
    local follow, exists, setter = FollowUnit, UnitExists, edit.SetText
    local hits, writes, draft = calls.follow, edit.updated, '原草稿'
    edit.focused=true;edit.kind='WHISPER';edit.tell='青枫 归舟';edit.text=draft
    r3=false;poll();openFavorites()
    UnitExists=function()return false end
    choose(-135);checkPageDots(2);assert(calls.follow==hits and calls.error:find('跟随'))
    UnitExists=exists;FollowUnit=function()return false end
    choose(-135);checkPageDots(2);assert(calls.follow==hits)
    FollowUnit=follow;choose(-135);checkHome();stick(0,0);assert(calls.follow==hits+1)
    assert(addon.Favorites.Save({[2]={label='跟上',text='/follow'},[7]={label='集合',text='到啦'}}))
    openFavorites();choose(45);checkHome();assert(calls.follow==hits+2)
    openFavorites();edit.SetText=function()error('not editable')end
    choose(180);checkPageDots(2);assert(edit.text==draft and calls.error:find('无法填入'))
    edit.SetText=setter;choose(180);checkHome();assert(edit.text==draft..'到啦')
    assert(edit.kind=='WHISPER' and edit.tell=='青枫 归舟' and edit.updated==writes)
    assert(addon.Favorites.Save({}));addon.HideWheel()
    print('PASS: .38 successful built-in and custom actions return home, failed actions stay for retry, recipient and draft preserved')
end

-- .39: one explicit, persistent opt-in per favorite. Simulate UI input and
-- record outgoing requests; these tests never contact a game or a player.
do
    local Q=addon.Favorites
    local prevChat,prevBN,prevLookup,prevRoll,prevSecure=C_ChatInfo,C_BattleNet,BNet_GetBNetIDAccount,RandomRoll,IsSecureCmd
    local messages,whispers,commands,rolls={},{},{},0
    local locked,reject,fail=false,false,false
    local function record(text,kind,language,target)
        messages[#messages+1]={text=text,kind=kind,target=target,language=language}
        if fail then error('refused') end
        return not reject
    end
    C_ChatInfo={SendChatMessage=record,InChatMessagingLockdown=function()return locked end}
    C_BattleNet={SendWhisper=function(id,text)whispers[#whispers+1]={id,text};return not reject end}
    BNet_GetBNetIDAccount=function(n)if n=='Friend' then return 77 end end
    RandomRoll=function()rolls=rolls+1 end
    IsSecureCmd=function(cmd)return cmd=='/CAST' end
    function edit:GetStickyType()return self.sticky end
    function edit:GetChannelTarget()return self.target end
    local function ui(slot,key)return assert(_G[addonName..'Favorite'..slot..key])end
    local function input(slot,text)
        local field=ui(slot,'Text');field:SetText(text);field.scripts.OnTextChanged(field,true)
    end
    local function check(slot)return ui(slot,'Direct')end
    local function set(slot,enabled)assert(check(slot).enabled);check(slot):SetChecked(enabled)end
    local function saved(slot)return Q.List()[slot]end
    local function configured(value,send)
        return {[8]={label='通知',text=value,direct=send}}
    end
    addon.db.favorites={ [1]=addon.db.favorites[1],[8]={label='集合',text='来门口'},[2]={label='骰子',text='/roll'},[7]={label='招手',text='/wave'} }
    assert(not saved(8).direct and not saved(7).direct and saved(2).action=='ROLL')
    addon.OpenFavoriteSettings()
    assert(not check(8):GetChecked() and not check(7):GetChecked())
    assert(check(2):GetChecked() and not check(2).enabled)
    input(2,'改为普通文字');assert(not check(2):GetChecked() and check(2).enabled)
    for _,action in ipairs({'/random 20','/roll 1 10','/follow','/reload','/reloadui'}) do
        input(2,action);assert(check(2):GetChecked() and not check(2).enabled)
    end
    input(2,'/roll');set(8,true);click('取消并关闭');addon.OpenFavoriteSettings();assert(not check(8):GetChecked())
    set(8,true);click('保存常用项');assert(saved(8).direct and not saved(7).direct and not saved(2).direct)
    addon.settingsWindow:Hide();addon.OpenFavoriteSettings();assert(check(8):GetChecked() and not check(7):GetChecked())
    clearRow(8);assert(not check(8):GetChecked());click('取消并关闭');addon.OpenFavoriteSettings()
    assert(check(8):GetChecked());set(7,true);click('保存并预览常用页')
    choose(135);choose(45);choose(180);assert(#messages==0 and #commands==0 and rolls==0)
    addon.settingsWindow:Hide();r3=false;edit.focused=true;edit.kind='PARTY';edit.languageID=7
    edit.text='未发送的草稿';edit.cursor=3;poll();openFavorites();stick(135);stick(135)
    assert(label('回中直接发送') and #messages==0);stick(0,0);stick(0,0);checkHome()
    assert(#messages==1 and messages[1].text=='来门口' and messages[1].kind=='PARTY' and messages[1].language==7)
    local function same()assert(edit.text=='未发送的草稿' and edit.cursor==3 and edit.focused)end
    same();openFavorites();choose(45);checkHome();assert(rolls==1 and #messages==1);same()
    print('PASS: .39 opt-in UI, old saved rows, automatic commands, edit/clear/cancel/reopen, preview, release once, separate draft')
    edit.kind='WHISPER';edit.tell='青枫 归舟';openFavorites();choose(135);checkHome();same()
    assert(#messages==2 and messages[2].target=='青枫 归舟' and messages[2].kind=='WHISPER')
    edit.tell='';openFavorites();choose(135);checkPageDots(2);assert(#messages==2)
    edit.kind='CHANNEL';edit.target=0;choose(135);checkPageDots(2);assert(#messages==2)
    edit.target=8;choose(135);checkHome();assert(#messages==3 and messages[3].target==8);same()
    edit.kind='BN_WHISPER';edit.tell='missing';openFavorites();choose(135);checkPageDots(2)
    assert(#whispers==0 and #messages==3);edit.tell='Friend';choose(135);checkHome()
    assert(#whispers==1 and whispers[1][1]==77 and whispers[1][2]=='来门口');same()
    openFavorites();reject=true;choose(135);checkPageDots(2);assert(#whispers==2);same()
    edit.kind='GUILD';choose(135);checkPageDots(2);assert(#messages==4);same();reject=false
    fail=true;choose(135);stick(0,0);assert(#messages==5);same();checkPageDots(2);fail=false
    locked=true;choose(135);locked=false;assert(#messages==5);checkPageDots(2)
    addon.db.diagnosticNoCommands=true;choose(135);addon.db.diagnosticNoCommands=false
    assert(#messages==5);local row=saved(8);combat=true;Q.Use(8,row,edit);combat=false;assert(#messages==5)
    edit.focused=false;Q.Use(8,row,edit);edit.focused=true;assert(#messages==5)
    assert(Q.Save(configured('来门口',false)));local previous=saved(8)
    assert(Q.Save(configured('来门口',true)));Q.Use(8,previous,edit);assert(#messages==5)
    assert(Q.Save(configured('来门口','true')));assert(not saved(8).direct)
    assert(Q.Save(configured('来门口',false)));choose(135);checkHome();assert(#messages==5 and edit.text=='未发送的草稿来门口')
    print('PASS: .39 channel/character and Battle.net delivery, no default recipient, rollback, disabled and stale flags, failure without retry')
    edit.text='未发送的草稿';edit.cursor=3;edit.kind='WHISPER';edit.sticky='WHISPER';edit.tell='青枫 归舟';edit.target=8
    local setter=edit.SetText
    function edit:SetText(text)
        if text=='/p 集合' then self.kind='PARTY';self.text='集合' else self.text=text end
    end
    function edit:SendText(history)
        assert(history==false);commands[#commands+1]={self.text,self.kind}
        self.text='';self.cursor=0;self.tell='';self.target=0;self.sticky='SAY';self.kind='SAY'
        if fail then error('blocked') end
    end
    local function intact()
        same();assert(edit.kind=='WHISPER' and edit.sticky=='WHISPER' and edit.tell=='青枫 归舟' and edit.target==8)
    end
    assert(Q.Save(configured('/wave',true)));openFavorites();choose(135);checkHome();intact()
    assert(#commands==1 and commands[1][1]=='/wave' and #messages==5)
    assert(Q.Save(configured('/p 集合',true)));openFavorites();choose(135);checkHome();intact()
    assert(#commands==2 and commands[2][1]=='集合' and commands[2][2]=='PARTY')
    assert(Q.Save(configured('/wave',true)));fail=true;openFavorites();choose(135);stick(0,0);fail=false
    assert(#commands==3);checkPageDots(2);intact()
    local oldAlias=SLASH_SCRIPT1;SLASH_SCRIPT1='/脚本'
    for _,blocked in ipairs({'/cast example','/script example','/run example','/脚本 example'}) do
        assert(Q.Save(configured(blocked,true)));choose(135);assert(#commands==3);intact();checkPageDots(2)
    end
    SLASH_SCRIPT1=oldAlias
    assert(Q.Save(configured('/wave',false)));edit.text='';choose(135);checkHome()
    assert(edit.text=='/wave' and #commands==3 and #messages==5)
    edit.SetText=setter;edit.SendText=nil;addon.HideWheel();Q.Save({})
    C_ChatInfo,C_BattleNet,BNet_GetBNetIDAccount,RandomRoll,IsSecureCmd=prevChat,prevBN,prevLookup,prevRoll,prevSecure
    print('PASS: .39 checked slash requests routed once to native SendText, unchecked and protected paths, channel/draft and cursor recovery')
end
-- Change the live UI, never user text, channel routing or drafts.
do
    local previous,oldTooltip,oldChannels=GetLocale,GameTooltip,channels
    local labels={}
    GameTooltip={SetOwner=function()end,AddLine=function(_,s)labels[#labels+1]=s end,Show=function()end}
    assert(addon.db.language=='AUTO' and addon.locale=='zhCN')
    channels={9,'大脚世界频道',false,7,'综合 - 铁炉堡',false,5,'交易 - 城市',false,3,'寻求组队',false}
    menu[2].click();assert(label('聊天频道'))
    menu.rows.CHATCAT_LANGUAGE.set(2)
    assert(addon.db.language=='enUS' and addon.locale=='enUS' and GamepadChatWheelDB.language=='enUS')
    assert(menu[2].text()=='Preview chat wheel' and menu.rows.CHATCAT_THEME.options.format(1)=='Default gold')
    for _,name in ipairs({'Chat Channels','Say','Party','Raid','Guild','Whisper','Trade','LFG','BigFoot\nWorld','R3 Browse'}) do
        assert(label(name),name)
    end
    assert(not label('聊天频道') and label('LB') and label('RB'))
    assert(label('↑ Delete') and label('↓ Clear'))
    local target={SetChatType=edit.SetChatType,SetChannelTarget=edit.SetChannelTarget}
    for i,id in ipairs({5,3,9})do assert(addon.ApplyChannel(i+5,target) and target.target==id)end
    channels[3]=true;fire('CHANNEL_UI_UPDATE')
    assert(label('General') and not label('BigFoot') and addon.ApplyChannel(8,target) and target.target==7)
    channels[6]=true;fire('CHANNEL_UI_UPDATE')
    local ok,err=addon.ApplyChannel(8,target);assert(not ok and err=='General is unavailable right now.')
    addon.Notify(err);assert(calls.error=='ChatCat: '..err)
    addon.minimapButton.scripts.OnEnter(addon.minimapButton);assert(labels[2]:find('Click to open ChatCat'))
    choose(-90);assert(label('Whispers') and label('Back') and not label('LB') and not label('RB'))
    stick(90);assert(label('Recent #1'));stick(0,0);choose(-90)
    addon.OpenFavoriteSettings();assert(ChatCatFavoritesPane:IsVisible() and not ChatCatPreviewBack.shown)
    local valid,why=addon.Favorites.Save({[8]={label='TooLong',text='message'}})
    assert(not valid and why=='Upper left: Names can have up to 5 characters.')
    ChatCatFavorite8Name:SetText('Party');ChatCatFavorite8Text:SetText('集合')
    click('Save and Preview');assert(label('Favorites') and label('Reload') and label('Follow') and label('Roll'))
    assert(label('← Settings'));stick(135);assert(label('Append to draft') and label('集合'));stick(0,0)
    menu.rows.CHATCAT_LANGUAGE.set(3)
    assert(addon.db.language=='zhCN' and label('常用页') and label('Party') and label('跟随'))
    assert(addon.Favorites.List()[8].text=='集合' and button('保存常用项'))
    GetLocale=function()return 'enUS' end
    channels={6,'General - Stormwind City',false,4,'Trade - City',false,8,'Looking For Group',false}
    addon.ShowWheel(nil,true);assert(label('聊天频道') and label('综合'))
    for i,id in ipairs({4,8,6})do assert(addon.ApplyChannel(i+5,target) and target.target==id)end
    menu.rows.CHATCAT_LANGUAGE.set(1);assert(addon.db.language=='AUTO' and label('Chat Channels') and button('Save Favorites'))
    GetLocale,GameTooltip,channels=previous,oldTooltip,oldChannels
    addon.SetLanguage('AUTO');assert(label('聊天频道'));addon.settingsWindow:Hide();addon.Favorites.Save({})
    print('PASS: instant UI language switch, translated wheel, shortcuts, errors, options and tooltip, bilingual channel resolution and unchanged favorite text')
end

-- Browse custom tabs & stay in browse mode across LB/RB tab switches.
do
    local B=addon.Browse
    local oldDock,oldEdit,oldChat,oldPad=GENERAL_CHAT_DOCK,ACTIVE_CHAT_EDIT_BOX,ChatFrameUtil,C_GamePad
    local oldSet,oldClear,oldSecure=SetOverrideBindingClick,ClearOverrideBindings,methods.ClearBindings
    local oldNav,oldHook,oldSecret=SmartNavigation,hooksecurefunc,issecretvalue
    local owner=_G[addonName..'TabBindings']
    assert(owner and owner['_onstate-combat'])
    local driver=assert(loadstring('return function(self,newstate) '..owner['_onstate-combat']..' end'))()
    local left,right,other,menu,shared,zero=false,false,false,false,false,false
    local bindings,direct,clicks={},0,{}
    local lb,rb='PADLSHOULDER','PADRSHOULDER'
    local function forbidden()direct=direct+1;error('add-on must not initiate native tab clicks or focus')end
    -- Native typing focus and the gamepad's A/Send context are independent.
    local nav={moves=0}
    function nav:GetActiveFrame()return self.active end
    function nav:GetCurrentButton()return self.button end
    function nav:SetTargetButtonForFrame(frame,button)
        self.moves=self.moves+1
        assert(not combat and not menu and frame==self.active and button==frame.editBox and button:HasFocus())
        self.button=button
    end
    function nav:GetPanelInfo(frame,existingOnly)assert(existingOnly);return frame.navInfo end
    function nav:SetScrollFrameForFrame(frame,target)
        assert(not combat and (not target or target==frame))
        frame.navInfo.currentScrollFrame=target
    end
    SmartNavigation=nav
    function hooksecurefunc(frame,method,callback)
        assert(method=='AddMessage')
        frame.afterAdd=callback
    end
    local secretTag={}
    function issecretvalue(v)return v==secretTag end
    local function makeChat(id,opts)
        opts=opts or {}
        local f=widget();f.id=id;f.entries={};f.offset=0;f.visibleLines={};f.historyBuffer={}
        f.width=390;f.scale=1.2;f.allowed=true;f.navInfo={currentScrollFrame=f}
        f.GetID=function()return id end
        f.HasGamepadFocus=function(self)return self.editBox:HasFocus()end
        f.IsGamepadMenuOpen=function()return menu end
        f.IsScrollAllowed=function(self)return self.allowed end
        f.SetScrollAllowed=function(self,allowed)assert(not combat);self.allowed=allowed end
        f.GetScrollOffset=function(self)return self.offset end
        f.GetNumMessages=function(self)return #self.entries end
        f.SetScrollOffset=function(self,offset)
            assert(not combat and offset>=0 and offset<math.max(1,#self.entries))
            self.offset=offset;self.isDisplayDirty=true
        end
        f.ScrollToBottom=function(self)self:SetScrollOffset(0) end
        f.ResetAllFadeTimes=function(self)self.isDisplayDirty=true end
        f.GetFont=function()return 'Fonts\\ARHei.ttf',18,'' end
        function f.historyBuffer:GetEntryAtIndex(rank)return f.entries[rank] end
        function f:GetMessageInfo(i)
            local entry=self.entries[#self.entries-i+1];assert(entry)
            return entry.body,1,1,1,5,222,333,entry.event,entry.args
        end
        function f:AddMessage(sender,lineId,event,guid,account,rows)
            local e={body='msg',event=event or 'CHAT_MSG_CHANNEL',
                     args={[2]=sender,[11]=lineId,[12]=guid,[13]=account},height=(rows or 1)*20}
            table.insert(self.entries,1,e)
            if self.offset>0 then self:SetScrollOffset(self.offset+1) end
            self.isDisplayDirty=true
        end
        function f:push(...)
            self:AddMessage(...)
            if self.afterAdd then self.afterAdd(self,...) end
        end
        if not opts.noFrameRect then
            function f:GetTop()return opts.top or 160 end
            function f:GetBottom()return opts.bottom or 100 end
            function f:GetLeft()return opts.left or 45 end
        else
            f.width=nil
            function f:GetTop()return nil end
            function f:GetBottom()return nil end
            function f:GetLeft()return nil end
            function f:GetWidth()return nil end
        end
        function f:render()
            local y=opts.bottom or 100
            if opts.noVisibleLines then
                self.visibleLines={}
                self.isDisplayDirty=false
                return
            end
            for i=1,5 do
                local row=self.visibleLines[i] or widget();self.visibleLines[i]=row
                row.messageInfo=self.entries[i+self.offset];row.scale=self.scale
                row.b=y;row.t=y+(row.messageInfo and row.messageInfo.height or 20);y=row.t
                function row:GetTop()
                    if opts.secretRow and opts.secretRow(self,i) then return secretTag end
                    return self.t
                end
                function row:GetBottom()
                    if opts.secretRow and opts.secretRow(self,i) then return secretTag end
                    return self.b
                end
                function row:GetNumLines()
                    if opts.secretRow and opts.secretRow(self,i) then return secretTag end
                    return (self.t-self.b)/20
                end
                function row:GetLineHeight()return 20 end
            end
            self.isDisplayDirty=false
        end
        return f
    end
    local dock={DOCKED_CHAT_FRAMES={}}
    dock.SelectNextWindow,dock.SelectPrevWindow=forbidden,forbidden
    -- Tab 1: primary ChatFrame1 (hidden when another docked tab is selected).
    -- Tab 2: user-created ChatFrame4 whose own GetTop/GetLeft return nil while anchored to hidden primary.
    -- Tab 3: user-created ChatFrame5 with empty visibleLines (regions in FontStringContainer).
    -- Tab 4: user-created ChatFrame6 with secret-anchored rows (falls back to leading edge & clears secret below).
    -- Tab 5: empty user-created ChatFrame7 (0 messages).
    local t1=makeChat(1)
    local t4=makeChat(4,{noFrameRect=true})
    local t5=makeChat(5,{noVisibleLines=true})
    local secretFirst=true
    local t6=makeChat(6,{secretRow=function(row,i)return secretFirst and row.messageInfo==t6.entries[1] or (secretFirst and t6.offset==0 and i>=1) end})
    local t7=makeChat(7,{top=135}) -- shorter viewport below the combat log filters
    local tabs={t1,t4,t5,t6,t7}
    dock.primary=t1
    local function tabName(i)return 'ChatFrame'..tabs[i]:GetID()..'Tab' end
    for i,t in ipairs(tabs) do
        t.dock=dock;t.isDocked=true
        t.editBox=setmetatable({chatFrame=t,focused=false,text='草稿'..i,kind='WHISPER',tell='对象'..i},{__index=edit})
        local tab=widget(tabName(i));tab.GetID=t.GetID;tab.Click=forbidden
        function tab:IsEnabled()return not self.disabled end
        dock.DOCKED_CHAT_FRAMES[i]=t
    end
    -- Give ChatFrame5 a FontStringContainer carrying its rendered FontStrings for container fallback.
    t5.FontStringContainer=widget()
    local t5Regions={}
    function t5.FontStringContainer:GetRegions()return unpack(t5Regions)end
    t5.FontStringContainer.GetTop=function()return 160 end
    t5.FontStringContainer.GetBottom=function()return 100 end
    t5.FontStringContainer.GetLeft=function()return 45 end
    t5.FontStringContainer.GetWidth=function()return 390 end
    t5.FontStringContainer.scale=1.2
    local oldT5Render=t5.render
    function t5:render()
        oldT5Render(self)
        local y=100
        for i=1,3 do
            local r=t5Regions[i] or widget();t5Regions[i]=r
            r.messageInfo=self.entries[i+self.offset];r.scale=1.2
            r.b=y;r.t=y+20;y=r.t
            r.GetTop=function(self)return self.t end
            r.GetBottom=function(self)return self.b end
            r.GetNumLines=function()return 1 end
        end
    end
    t1:push('综合甲',101);t1:push('综合乙',102);t1:render()
    t4:push('自建甲',201);t4:push('自建乙',202);t4:push('自建丙',203);t4:render()
    t5:push('容器甲',301);t5:push('容器乙',302);t5:render()
    t6:push('受限旧',401);t6:push('受限新',402);t6:render()
    t7:render()

    local markFrame,barFrame
    for _,f in ipairs(frames) do
        if f.parent==UIParent and f.textures[1] and f.textures[1].atlas=='gamepad-largecursor-white' then markFrame=f end
        if not barFrame and f.textures[1] and f.textures[1].atlas=='gamepad-footer-slot-bg' and f.labels then barFrame=f end
    end
    assert(markFrame and barFrame)

    local oldScroll=GamepadScrollBarHint
    GamepadScrollBarHint=widget()
    function GamepadScrollBarHint:GetParent()return self.parent end
    dock.LeftTabHint,dock.RightTabHint=widget(),widget()
    dock.LeftTabHint:SetAlpha(.75);dock.RightTabHint:Hide()
    for _,t in ipairs(tabs)do t.ScrollBar={Track={Thumb=widget()}};t.footer={inputLegend=widget()} end
    local function hints(on)
        assert(dock.LeftTabHint:GetAlpha()==(on and .75 or 0) and dock.RightTabHint:GetAlpha()==(on and 1 or 0))
        assert(GamepadScrollBarHint:GetAlpha()==(on and 1 or 0) and not dock.RightTabHint.shown)
    end
    -- A native footer activation can supersede our priority clicks without
    -- clearing the overrides recorded on the add-on's own binding owner.
    local faceRoutes,faceWrites={},0
    local sharedGroup={}
    local function nativeFooter()
        dock.selected.footer.bindings=shared and sharedGroup or {}
        faceRoutes={PAD3='chat channels',PAD4='tab settings'}
    end
    local function expectFaces()
        assert(shortcuts.keys.PAD3==faceRoutes.PAD3 and shortcuts.keys.PAD4==faceRoutes.PAD4
            and faceRoutes.PAD3=='RightButton' and faceRoutes.PAD4=='LeftButton',
            'chat footer stole X/Y on ChatFrame'..dock.selected:GetID())
        assert(dock.selected.footer.inputLegend:GetAlpha()==0)
    end
    local function selectTab(n,dirty)
        dock.selected=tabs[n]
        nativeFooter()
        GamepadScrollBarHint.parent=dock.selected.ScrollBar.Track.Thumb
        -- The new chat panel can be selected before its edit box becomes visible.
        nav.active,nav.button=dock.selected,dock.selected
        for i,t in ipairs(tabs) do
            t.shown=(i==n)
            t.editBox.focused=(i==(shared and 1 or n))
            if i==n and dirty then t.isDisplayDirty=true end
        end
        ACTIVE_CHAT_EDIT_BOX=tabs[1].editBox -- stale during handoff
    end
    function SetOverrideBindingClick(f,priority,key,target,button)
        if f==shortcuts.owner and (key=='PAD3' or key=='PAD4') then
            faceRoutes[key]=button;faceWrites=faceWrites+1
        end
        if f~=owner then return oldSet(f,priority,key,target,button)end
        if combat then blockedWrites=blockedWrites+1;error('lockdown')end
        assert(priority and (key==lb or key==rb) and not bindings[key])
        assert(_G[target] and button=='LeftButton')
        if B.Active() then assert(target:match('^ChatFrame%d+Tab$')) else assert(_G[target]==owner) end
        bindings[key],clicks[key]=target,button
    end
    function ClearOverrideBindings(f)
        if f~=owner then return oldClear(f)end
        if combat then blockedWrites=blockedWrites+1;error('lockdown')end
        bindings={}
    end
    function methods:ClearBindings()
        if self~=owner then return oldSecure(self) end
        assert(combat);bindings={}
    end
    GENERAL_CHAT_DOCK=dock;ChatFrameUtil=nil
    C_GamePad={ButtonBindingToIndex=function(k)return ({PADRSTICK=0,PADLSHOULDER=1,PADRSHOULDER=2})[k]end,
        GetDeviceMappedState=function()return {buttons=zero and {[0]=r3,left,right,other} or {r3,left,right,other}}end}
    local function frame(dt)frames[1].scripts.OnUpdate(frames[1],dt or .016)end
    local function renderFrame(dt)dock.selected:render();frame(dt)end
    local function expectTabs(a,b)
        assert(bindings[lb]==(a and tabName(a)) and bindings[rb]==(b and tabName(b)))
        assert(w.shown and binding==guard and direct==0)
    end
    local function expectPages()
        assert(not B.Active() and _G[bindings[lb]]==owner and _G[bindings[rb]]==owner)
        assert(w.shown and binding==guard and direct==0)
    end
    local function enterBrowse()
        r3=true;frame(.05);assert(not B.Active() and w.alpha==1)
        r3=false;frame(.05);assert(B.Active() and padLive())
    end
    local function tap(key,dirty)
        local old=dock.selected;left=key==lb;right=key==rb;frame()
        assert(dock.selected==old and direct==0)
        left=false;right=false
        if _G[bindings[key]]==owner then owner.scripts.OnClick(owner,clicks[key],false) end
        for i=1,#tabs do if tabName(i)==bindings[key] then selectTab(i,dirty);break end end
        frame()
        if B.Active() then expectFaces() end
    end

    r3=false;selectTab(1);poll();expectPages();hints(false)
    tap(rb);checkPageDots(2);expectPages();hints(false)
    tap(lb);checkPageDots(1);assert(nav.moves==0 and dock.selected==t1)
    tap(lb);checkPageDots(2);tap(rb);checkPageDots(1)
    local thumb=GamepadScrollBarHint.parent
    GamepadScrollBarHint.parent=widget();frame();assert(GamepadScrollBarHint:GetAlpha()==1)
    GamepadScrollBarHint.parent=thumb;frame();hints(false)
    addon.HideWheel();hints(true);poll();hints(false)
    selectTab(2);frame();expectPages();tap(lb);checkPageDots(2);assert(dock.selected==t4)
    assert(t4.editBox:HasFocus() and nav.button==t4.editBox and nav.moves==1,'restore native A/Send, not just typing focus')
    nav.button=t4;frame();frame();assert(nav.button==t4 and nav.moves==1,'do not fight manual navigation')
    selectTab(1);frame();expectPages();assert(nav.button==t1.editBox and nav.moves==2)
    selectTab(2);nav.active=widget();frame();assert(nav.moves==2,'do not steal another panel')
    selectTab(1);nav.button=t1.editBox;frame();assert(nav.moves==2,'already selected')

    -- Enter browse mode on ChatFrame1, then RB through custom tabs: stay in browse mode & show arrow on every custom tab!
    enterBrowse();hints(true);expectTabs(nil,2);assert(markFrame.shown and barFrame.labels[1].text=='综合乙-甲服')
    _G[tabName(2)].disabled=true;frame();expectTabs(nil,nil);_G[tabName(2)].disabled=false;frame();expectTabs(nil,2)
    assert(not t1.allowed and not t1.navInfo.currentScrollFrame)

    -- RB -> ChatFrame4 (custom tab whose own rect returns nil when primary ChatFrame1 is hidden; inherits dock.primary rect!)
    -- Also simulate Blizzard ResetAllFadeTimes setting isDisplayDirty=true during tab switch.
    tap(rb,true)
    assert(B.Active() and w.shown and w.alpha==0 and padLive(),'LB/RB in browse mode must stay in browse mode')
    assert(t1.allowed and t1.navInfo.currentScrollFrame==t1,'old tab scroll lock must be restored')
    assert(t1.footer.inputLegend:GetAlpha()==1 and t4.footer.inputLegend:GetAlpha()==0)
    assert(not t4.allowed and not t4.navInfo.currentScrollFrame,'new tab must lock scroll')
    expectTabs(1,3)
    assert(barFrame.labels[1].text=='自建丙-甲服')
    -- Next frame after OnPostUpdate clears isDisplayDirty: arrow appears immediately via PinViewport (16ms frame, no 45ms wait)!
    renderFrame(.016)
    assert(markFrame.shown and near(markFrame.point[4],65) and near(markFrame.point[5],165))
    -- A delayed SmartNavigation focus change rebuilds the same tab's footer.
    local writes=faceWrites
    nativeFooter();frame(.05);expectFaces();assert(faceWrites==writes+2)
    for i=1,10 do frame(.05) end
    assert(faceWrites==writes+2,'idle browse must not continually rewrite bindings')
    -- Right-stick browse on custom tab ChatFrame4 moves arrow to each message.
    choose(90);renderFrame(.016);assert(barFrame.labels[1].text=='自建乙-甲服' and markFrame.shown and near(markFrame.point[5],195))
    choose(90);renderFrame(.016);assert(barFrame.labels[1].text=='自建甲-甲服' and markFrame.shown and near(markFrame.point[5],225))
    assert(tapKey('PAD4')=='/targetexact 自建甲' and B.Active())
    -- X latest still works immediately on custom tab after LB/RB switch.
    latestKey();renderFrame(.05);assert(barFrame.labels[1].text=='自建丙-甲服' and t4.offset==0 and markFrame.shown and B.Active())
    -- Leaving browse keeps this same tab and re-arms both shoulders only on release.
    r3=true;frame(.05);frame(.42);expectTabs(nil,nil);assert(B.Active());r3=false;frame(.05)
    assert(not B.Active() and t4.allowed and not markFrame.shown and not next(padBinds) and w.alpha==1)
    expectPages();hints(false);assert(dock.selected==t4 and t4.footer.inputLegend:GetAlpha()==1)
    enterBrowse();expectTabs(1,3)
    -- D-pad Left (Whisper) works on user-created tab after LB/RB switch (proving marker + markedKey are live) and returns to wheel on t4.
    local oldTell,oldText=t4.editBox.tell,t4.editBox.text
    padGuard.scripts.OnClick(padGuard,'LeftButton',true);padGuard.scripts.OnClick(padGuard,'LeftButton',false)
    assert(not B.Active() and w.alpha==1 and t4.editBox.kind=='WHISPER' and t4.editBox.tell=='自建丙')
    assert(t4.editBox.text==oldText and nav.button==t4.editBox,'browse reply must retain the native send context')
    t4.editBox:SetText('打完字按A');frame();expectPages();hints(false)
    assert(nav:GetCurrentButton()==nav:GetActiveFrame().editBox and nav.button.tell=='自建丙' and nav.button.text=='打完字按A')
    t4.editBox.tell,t4.editBox.text=oldTell,oldText
    print('PASS: LB/RB restores native A/Send once for the focused chat edit box, including a browse whisper after typing')
    -- Re-enter browse on custom tab ChatFrame4 directly: arrow shows immediately.
    enterBrowse();assert(B.Active() and markFrame.shown and barFrame.labels[1].text=='自建丙-甲服' and near(markFrame.point[5],165))

    -- RB -> ChatFrame5 (custom tab with empty visibleLines; finds FontString in FontStringContainer!)
    tap(rb)
    assert(B.Active() and w.alpha==0 and padLive());expectTabs(2,4)
    assert(t4.allowed and t4.navInfo.currentScrollFrame==t4 and not t5.allowed)
    assert(markFrame.shown and barFrame.labels[1].text=='容器乙-甲服' and near(markFrame.point[5],165))
    choose(90);renderFrame(.05);assert(markFrame.shown and barFrame.labels[1].text=='容器甲-甲服' and near(markFrame.point[5],195))

    -- Test custom tab with NEITHER visibleLines NOR FontStringContainer regions (leading-edge arrow fallback).
    local savedContainer=t5.FontStringContainer
    t5.FontStringContainer=nil
    choose(-90);renderFrame(.05);assert(markFrame.shown and barFrame.labels[1].text=='容器乙-甲服' and t5.offset==0)
    choose(90);renderFrame(.05);assert(markFrame.shown and barFrame.labels[1].text=='容器甲-甲服' and t5.offset==1)
    t5.FontStringContainer=savedContainer

    -- RB -> ChatFrame6 (custom tab with secret-anchored rows: leading-edge arrow on rank 1, scrolling rank 2 clears secret below!)
    tap(rb)
    assert(B.Active() and w.alpha==0 and padLive());expectTabs(3,5)
    assert(barFrame.labels[1].text=='受限新-甲服' and markFrame.shown)
    choose(90);renderFrame(.05);renderFrame(.05)
    assert(barFrame.labels[1].text=='受限旧-甲服' and t6.offset==1 and markFrame.shown and near(markFrame.point[5],165))

    -- An empty tab or a combat log row must not put a placeholder over its tab strip.
    tap(rb)
    assert(B.Active() and w.alpha==0 and not next(padBinds));expectTabs(4,nil)
    assert(not barFrame.shown and markFrame.shown and near(markFrame.point[5],163.75))
    t7:push(nil,nil,'COMBAT_LOG_EVENT_UNFILTERED');renderFrame(.05)
    assert(not barFrame.shown and markFrame.shown and not next(padBinds) and near(markFrame.point[5],165))
    padGuard.scripts.OnClick(padGuard,'LeftButton',true);padGuard.scripts.OnClick(padGuard,'LeftButton',false)
    assert(B.Active() and not barFrame.shown and markFrame.shown and t7.editBox.tell=='对象5')
    -- Boundary RB at rightmost tab stays in browse mode.
    tap(rb);assert(B.Active() and w.alpha==0 and dock.selected==t7);expectTabs(4,nil)

    -- LB back to ChatFrame6 -> ChatFrame5 -> ChatFrame4 -> ChatFrame1: stays in browse mode the whole way!
    tap(lb);assert(B.Active() and w.alpha==0 and dock.selected==t6);expectTabs(3,5)
    assert(barFrame.shown and markFrame.shown and padLive() and barFrame.labels[1].text=='受限旧-甲服' and near(barFrame.point[5],272))
    tap(lb);assert(B.Active() and w.alpha==0 and dock.selected==t5);expectTabs(2,4)
    tap(lb);assert(B.Active() and w.alpha==0 and dock.selected==t4);expectTabs(1,3)
    tap(lb);assert(B.Active() and w.alpha==0 and dock.selected==t1);expectTabs(nil,2)
    assert(markFrame.shown and barFrame.labels[1].text=='综合乙-甲服')

    assert(tapKey('PAD4')=='/targetexact 综合乙');choose(90);renderFrame(.05)
    latestKey();renderFrame(.05);assert(barFrame.labels[1].text=='综合乙-甲服')
    print('PASS: X/Y recover after native LB/RB tab and delayed footer refresh, with no idle binding writes')

    -- Held RB during tab switch in browse mode: stays in browse mode, does NOT bind next tab until RB released!
    right=true;selectTab(2);frame()
    assert(B.Active() and w.alpha==0 and padLive() and dock.selected==t4)
    expectTabs(nil,nil)
    right=false;frame();expectTabs(1,3)

    -- Stick event arriving before PollR3 on a tab-switch frame must hand off cleanly instead of exiting browse mode!
    selectTab(1);stick(90);assert(B.Active() and w.alpha==0 and padLive() and B.Frame()==t1)
    stick(0,0);frame();expectTabs(nil,2)

    -- Shared editBox (classic chatStyle) LB/RB switching in browse mode!
    shared=true;zero=true;selectTab(1);frame();expectTabs(nil,2)
    tap(rb);assert(B.Active() and w.alpha==0 and padLive() and B.Frame()==t4);expectTabs(1,3)
    assert(markFrame.shown and barFrame.labels[1].text=='自建丙-甲服')
    tap(lb);assert(B.Active() and w.alpha==0 and padLive() and B.Frame()==t1);expectTabs(nil,2)
    shared=false;zero=false

    -- Undocked user-created custom tab (not in GENERAL_CHAT_DOCK, own coordinates): shows arrow & browses properly!
    local undocked=makeChat(8,{left=600,top=400,bottom=260})
    undocked.editBox=setmetatable({chatFrame=undocked,focused=true,text='浮窗草稿',kind='SAY',tell=''},{__index=edit})
    undocked:push('浮窗甲',501);undocked:push('浮窗乙',502);undocked:render()
    t1.editBox.focused=false;frame();assert(not w.shown and not B.Active() and not next(padBinds) and not next(bindings))
    ACTIVE_CHAT_EDIT_BOX=undocked.editBox;poll();expectPages();hints(true)
    enterBrowse();assert(B.Active() and markFrame.shown and barFrame.labels[1].text=='浮窗乙-甲服')
    assert(near(markFrame.point[4],897.5) and near(markFrame.point[5],405))
    choose(90);undocked:render();frame(.05);assert(markFrame.shown and barFrame.labels[1].text=='浮窗甲-甲服')
    undocked.editBox.focused=false;frame();assert(not w.shown and not B.Active() and undocked.allowed and undocked.navInfo.currentScrollFrame==undocked)

    -- Real focus loss and combat while browsing docked tabs still clean up completely.
    selectTab(2);poll();enterBrowse();expectTabs(1,3)
    combat=true;w.scripts.OnEvent(w,'PLAYER_REGEN_DISABLED');driver(owner,'combat');combatState(guard,'combat');shortcuts.driver(shortcuts.owner,'combat');assert(not next(shortcuts.keys));padState(padGuard,'combat')
    assert(not w.shown and not B.Active() and not next(bindings) and not next(padBinds) and not binding and blockedWrites==0)
    combat=false;driver(owner,'idle');combatState(guard,'idle');w.scripts.OnEvent(w,'PLAYER_REGEN_ENABLED')
    assert(t4.allowed and t4.navInfo.currentScrollFrame==t4)
    hints(true);GamepadScrollBarHint=oldScroll
    for i,t in ipairs(tabs)do assert(t.editBox.text=='草稿'..i and t.editBox.tell=='对象'..i);_G[tabName(i)]=nil end
    assert(direct==0 and blockedWrites==0)
    GENERAL_CHAT_DOCK,ACTIVE_CHAT_EDIT_BOX,ChatFrameUtil,C_GamePad=oldDock,oldEdit,oldChat,oldPad
    SetOverrideBindingClick,ClearOverrideBindings,methods.ClearBindings=oldSet,oldClear,oldSecure
    SmartNavigation,hooksecurefunc,issecretvalue=oldNav,oldHook,oldSecret
    print('PASS: custom tabs (docked primary-rect fallback, FontStringContainer, no visibleLines, secret rows, undocked) show browse arrow; LB/RB tab switching stays in browse mode')
end

-- Group Finder uses tree nodes, not the recycled visible row or a hover target.
do
    local savedParent,savedBrowse,savedAPI=LFGParentFrame,LFGBrowseFrame,C_LFGList
    local oldHook,oldChat,oldTab=hooksecurefunc,C_ChatInfo,LFGPARENT_BROWSING_TAB_INDEX
    local parent,browser=widget(),widget()
    local lookups,locked,selected=0,false,{}
    local bindingsBefore,clearsBefore=binds,clears
    local results={
        [81]={searchResultID=81,leaderName='青枫 归舟',numMembers=1,name='招募标题'},
        [28]={searchResultID=28,leaderName='云深 远山',numMembers=4,name='不是玩家名'},
    }
    C_LFGList={GetSearchResultInfo=function(id)
        lookups=lookups+1
        if id==404 then error('expired') end
        return results[id]
    end}
    C_ChatInfo={InChatMessagingLockdown=function()return locked end}
    browser.selectionBehavior={GetSelectedElementData=function()return selected end}
    function browser:HookScript(key,fn) assert(not self.scripts[key]);self:SetScript(key,fn) end
    function browser:UpdateButtonState() self.updates=(self.updates or 0)+1 end
    function hooksecurefunc(obj,key,post)
        assert(obj==browser and key=='UpdateButtonState')
        local original=obj[key]
        obj[key]=function(...) original(...);post(...) end
    end
    local function selectRow(id)
        selected=id and {{data={index=1,resultID=id,category=2}}} or {}
        browser:UpdateButtonState()
    end
    -- Exercise load-on-demand and a Finder already loaded before ChatCat.
    local initial=#frames
    assert(loadfile('Browse.lua'))(addonName,{L=addon.L})
    local listener=frames[initial+1]
    assert(listener.events.ADDON_LOADED and #frames==initial+1)
    LFGParentFrame,LFGBrowseFrame,LFGPARENT_BROWSING_TAB_INDEX=parent,browser,2
    parent.selectedTab=1;browser.shown=false
    listener.scripts.OnEvent(listener,'ADDON_LOADED','Unrelated')
    assert(#frames==initial+1)
    listener.scripts.OnEvent(listener,'ADDON_LOADED','Blizzard_GroupFinder_VanillaStyle')
    assert(not listener.events.ADDON_LOADED and listener.events.LFG_LIST_SEARCH_RESULT_UPDATED)
    local plate=frames[initial+2]
    assert(#frames==initial+2 and not plate.shown and not listener.scripts.OnUpdate)
    assert(plate.point[1]=='TOP' and plate.point[2]==parent and plate.point[3]=='BOTTOM' and plate.point[4]==0 and plate.point[5]<0)
    assert(plate.textures[1].atlas=='gamepad-footer-slot-bg' and plate.textures[2].atlas=='gamepad-footer-slot-frameneutral')
    local label=plate.labels[1]
    local function hidden()assert(not plate.shown and label:GetText()=='')end
    local function visible(s)
        assert(plate.shown and label:GetText()==s,label:GetText())
        assert(plate.caption.point[1]=='TOP' and plate.note.point[3]=='BOTTOM')
        assert(plate.width==math.max(label:GetStringWidth(),plate.note:GetStringWidth())+20)
    end
    local function event(e,id)assert(listener.events[e]);listener.scripts.OnEvent(listener,e,id)end
    selectRow(81);hidden();assert(lookups==0)
    selected={};parent.selectedTab=2;browser:Show();hidden()
    selected={{data={dividerType=1}}};browser:UpdateButtonState();hidden()
    selectRow(81);visible('青枫 归舟')
    local writes=label.writes;local reads=lookups
    event('LFG_LIST_SEARCH_RESULT_UPDATED',28);assert(lookups==reads and label.writes==writes)
    selectRow(28);visible('云深 远山')
    results[28].leaderName='秋水 长天';event('LFG_LIST_SEARCH_RESULT_UPDATED',28);visible('秋水 长天')
    selectRow(nil);hidden()
    results[28].leaderName=nil;selectRow(28);hidden()
    results[28].leaderName='星河 入梦';event('LFG_LIST_SEARCH_RESULT_UPDATED',28);visible('星河 入梦')
    for _,key in ipairs({'isDelisted','hasSelf','censored'})do
        results[28][key]=true;event('LFG_LIST_SEARCH_RESULT_UPDATED',28);hidden();results[28][key]=nil
    end
    for _,s in ipairs({'','  ','Restricted','|Hplayer:伪装|h','无效\n换行'})do
        results[28].leaderName=s;selectRow(28);hidden()
    end
    selectRow(404);hidden();selectRow(99);hidden()
    results[99]={leaderName='不匹配',searchResultID=777};selectRow(99);hidden()
    selectRow(81);visible('青枫 归舟')
    locked=true;event('PLAYER_REGEN_DISABLED');hidden()
    locked=false;event('PLAYER_REGEN_ENABLED');visible('青枫 归舟')
    browser.searching=true;browser:UpdateButtonState();hidden();browser.searching=false
    parent.selectedTab=3;browser:UpdateButtonState();hidden();browser:Hide();hidden()
    parent.selectedTab=2;browser:Show();visible('青枫 归舟')
    parent.shown=false;browser:Hide();hidden();event('LFG_LIST_SEARCH_RESULT_UPDATED',81);hidden()
    parent.shown=true;browser:Show();visible('青枫 归舟')
    browser.scripts={};local n=#frames
    assert(loadfile('Browse.lua'))(addonName,{L=addon.L})
    assert(#frames==n+2 and frames[n+2].shown and frames[n+2].labels[1].text=='青枫 归舟')
    assert(binds==bindingsBefore and clears==clearsBefore and not next(padBinds) and not addon.Browse.Active())
    LFGParentFrame,LFGBrowseFrame,C_LFGList=savedParent,savedBrowse,savedAPI
    hooksecurefunc,C_ChatInfo,LFGPARENT_BROWSING_TAB_INDEX=oldHook,oldChat,oldTab
    print('PASS: Group Browser nameplate follows selected solo/leader, tab and window visibility, delayed names, delisting and protected data without input bindings')
end

-- .43: the native finder button opens chat. Even when the finder is
-- adjacent, leave Back and window switching entirely to the game.
do
    local parent,browser=widget(),widget()
    local oldParent,oldBrowser,oldApi=LFGParentFrame,LFGBrowseFrame,C_LFGList
    local oldHook,oldChat,oldParty,oldGP=hooksecurefunc,ChatFrameUtil,C_PartyInfo,C_GamePad
    local oldSet,oldClear,oldDriver=SetOverrideBindingClick,ClearOverrideBindings,RegisterStateDriver
    local oldIcons,oldUtil=InputDeviceIconSetManager,InputIconTextureSetUtility
    local oldFocus,oldMenu=GetCurrentKeyBoardFocus,Menu
    local oldMode,oldShared=GamepadMode,GamepadSharedUtility
    local owner,driver,chosen,plate,listener
    local mapped,held,invites,tells={},{},{},{}
    local writes,clears,refreshes=0,0,0
    local style,base,focus,menu,fail,full,can='Letters',1,false,false,false,false,true
    local results={
        [10]={searchResultID=10,leaderName='雾凇 山月',numMembers=1},
        [21]={searchResultID=21,leaderName='晚风 白露',numMembers=3},
    }
    local function button(key)
        local btn=widget('LFGBrowseFrame'..key);browser[key]=btn
        function btn:GetName()return 'LFGBrowseFrame'..key end
        function btn:IsEnabled()return not self.disabled end
        return btn
    end
    local refreshButton=button('RefreshButton');local send=button('SendMessageButton');button('GroupInviteButton')
    function send:HookScript(event,fn)assert(event=='OnClick');self.after=fn end
    local chat,box=widget(),widget()
    box.chatFrame=chat
    function box:GetChatType()return 'WHISPER' end
    function box:GetTellTarget()return self.tell end
    local function getEdit()return focus and box end
    local manager={isUIFocused=true,shownFrames={parent,chat},gamepadBindings={name='FrameControlsManagerBindings_7'}}
    function manager:GetActiveFrame()return focus and chat or parent end
    GamepadMode={FrameControlsManager=manager}
    local active={}
    GamepadSharedUtility={InputBindingManager={activeBindings=active}}
    local function paging(key)
        local id='InputFunctionBindingButton_'..key
        local b=widget(id);b.key=key
        function b:GetName()return id end
        active[key]={isActive=true,set={name=manager.gamepadBindings.name}}
    end
    paging('PADLTRIGGER');paging('PADRTRIGGER')
    local unsafe=0
    local function forbidden()unsafe=unsafe+1;error('addon must not open/close/focus native UI from Lua')end
    send.Click,box.ClearFocus,box.SetFocus,manager.FocusFrame,chat.ClearGamepadFocus=forbidden,forbidden,forbidden,forbidden,forbidden
    parent.selectedTab=2;LFGParentFrame,LFGBrowseFrame=parent,browser
    C_LFGList={GetSearchResultInfo=function(id)return results[id] end,
        Search=function()error('addon must bind the native refresh button instead of calling Search')end}
    function browser:HookScript(key,fn) self:SetScript(key,fn) end
    function browser:UpdateButtonState() end
    function hooksecurefunc(obj,key,fn)assert(obj==browser);obj[key]=fn end
    browser.selectionBehavior={GetSelectedElementData=function()return chosen and {{data={resultID=chosen}}} or {} end}
    local function selectID(id)chosen=id;browser:UpdateButtonState()end
    local function event(e,arg)assert(listener.events[e]);listener.scripts.OnEvent(listener,e,arg)end
    local function tick()if listener.scripts.OnUpdate then listener.scripts.OnUpdate(listener,.1) end end
    local function disabled()assert(not next(mapped) and not plate.shown)end
    local function key(k,down)
        local binding=assert(mapped[k],k)
        held[base+({PAD3=2,PAD4=3})[k]]=down
        if binding==owner then owner.scripts.OnClick(owner,'LeftButton',down)
        elseif binding==send then
            if not down and send:IsEnabled() then
                box.tell=results[chosen].leaderName;focus=true;tells[#tells+1]=box.tell
                send.after(send,'LeftButton')
                disabled() -- X/Y released immediately, before the next update
            end
        elseif not down then
            assert(binding==refreshButton)
            if refreshButton:IsEnabled() then refreshes=refreshes+1;browser.searching=true;selectID(nil) end
        end
    end
    local function click(k)
        local old=mapped[k];key(k,true)
        if mapped[k]==old then key(k,false) else held[base+({PAD3=2,PAD4=3})[k]]=false end
        tick()
    end
    C_GamePad={ButtonBindingToIndex=function(k)return ({PAD3=2,PAD4=3})[k]end,
        GetDeviceMappedState=function()return {labelStyle=style,buttons=held}end}
    InputDeviceIconSetManager={GetActiveInputDeviceIconSet=function()return style end}
    InputIconTextureSetUtility={GetNormalActiveInputIconButtonTexture=function(k)return style..'-'..k end}
    function RegisterStateDriver(f,state,values)
        assert(not owner and f==_G.ChatCatGroupBrowserPad and state=='combat' and values=='[combat] combat; idle')
        owner=f;driver=assert(loadstring('return function(self,newstate) '..f['_onstate-combat']..' end'))()
        function f:ClearBindings()assert(combat);mapped={} end
    end
    function SetOverrideBindingClick(f,priority,k,target,mouse)
        if k~='PAD3' and k~='PAD4' then unsafe=unsafe+1;error('unexpected finder binding: '..k) end
        assert(not combat and f==owner and priority and not mapped[k] and mouse=='LeftButton')
        assert(_G[target]==owner or _G[target]==send or _G[target]==refreshButton)
        if fail and next(mapped) then error('Y unavailable') end
        mapped[k]=_G[target];writes=writes+1
    end
    function ClearOverrideBindings(f)assert(not combat and f==owner);mapped={};clears=clears+1 end
    function GetCurrentKeyBoardFocus()return focus and {} or nil end
    Menu={GetManager=function()return {IsAnyMenuOpen=function()return menu end}end}
    ChatFrameUtil={SendTell=forbidden,OpenChat=forbidden,DeactivateChat=forbidden}
    C_PartyInfo={InviteUnit=function(who)invites[#invites+1]=who end,CanInvite=function()return can end,
        IsPartyFull=function()return full end}
    local first=#frames+1
    local finder={db={},GetActiveEditBox=getEdit}
    assert(loadfile('Locale.lua'))(addonName,finder)
    assert(loadfile('Browse.lua'))(addonName,finder)
    listener,plate=frames[first],frames[first+1]
    local hint=plate.labels[2]
    local function searchOnly(y)
        assert(plate.shown and plate.caption:GetText()=='' and plate.height==44)
        assert(next(mapped)==y and not next(mapped,y) and mapped[y]==refreshButton)
        assert(hint:GetText()=='|A:'..style..'-'..y..':24:24|a 重新搜索',hint:GetText())
    end
    local function expect(x,y,action)
        assert(plate.shown and mapped[x]==(results[chosen].numMembers==1 and owner or send) and mapped[y]==refreshButton and not mapped.PAD2)
        local text=hint:GetText()
        assert(text:find(style..'-'..x..':24:24|a '..action,1,true) and text:find(style..'-'..y..':24:24|a 重新搜索',1,true),text)
    end
    searchOnly('PAD4');click('PAD4');disabled();assert(refreshes==1)
    browser.searching=false;browser:UpdateButtonState();searchOnly('PAD4') -- empty results
    browser.searchFailed=true;selectID(10);searchOnly('PAD4') -- ignore stale selection on failure
    click('PAD4');disabled();assert(refreshes==2 and #invites==0 and #tells==0)
    browser.searching=false;browser.searchFailed=false;browser:UpdateButtonState()
    refreshButton.disabled=true;tick();disabled();refreshButton.disabled=false;tick();searchOnly('PAD4')
    focus=true;tick();disabled();focus=false;tick();searchOnly('PAD4')
    menu=true;tick();disabled();menu=false;tick();searchOnly('PAD4')
    combat=true;driver(owner,'combat');event('PLAYER_REGEN_DISABLED');disabled()
    combat=false;event('PLAYER_REGEN_ENABLED');searchOnly('PAD4')
    parent.selectedTab=1;browser:UpdateButtonState();disabled()
    parent.selectedTab=2;browser:UpdateButtonState();searchOnly('PAD4')
    local oldPrompt,oldTexture=InputPromptMixin,InputIconTextureMixin
    InputPromptMixin,InputIconTextureMixin={},{}
    selectID(21);assert(plate.prompts[1].key=='PAD3' and plate.prompts[2].shown)
    selectID(nil);assert(plate.prompts[1].key=='PAD4' and plate.prompts[1].text=='重新搜索' and not plate.prompts[2].shown)
    InputPromptMixin,InputIconTextureMixin=oldPrompt,oldTexture
    browser:Hide();disabled();browser:Show();searchOnly('PAD4')
    print('PASS: finder Y refreshes without a selection, including empty and failed results, only while the browser is ready')
    for _,b in ipairs({0,1})do
        base=b;held={[base]=false,[base+2]=true};selectID(10);disabled()
        held[base+2]=false;tick();expect('PAD3','PAD4','邀请玩家');selectID(nil);searchOnly('PAD4')
    end
    selectID(10);expect('PAD3','PAD4','邀请玩家')
    local before=writes;tick();tick();assert(writes==before)
    finder.SetLanguage('enUS');tick()
    assert(hint:GetText():find('Invite player') and hint:GetText():find('Search again') and writes==before)
    finder.SetLanguage('AUTO');tick();expect('PAD3','PAD4','邀请玩家')
    key('PAD3',true);key('PAD3',true);assert(#invites==1 and invites[1]=='雾凇 山月')
    selectID(21);disabled();assert(#tells==0);held[base+2]=false;tick()
    expect('PAD3','PAD4','密语队长');click('PAD3')
    disabled();assert(focus and #tells==1 and tells[1]=='晚风 白露' and #invites==1)
    focus=false;tick() -- native window switch
    assert(parent.shown and browser.shown and chosen==21 and unsafe==0)
    expect('PAD3','PAD4','密语队长')
    manager.shownFrames={chat,parent};click('PAD3');disabled();assert(focus and unsafe==0)
    box.tell='无关 玩家';tick();disabled();focus=false;tick()
    focus=true;box.tell=results[21].leaderName;tick();disabled();focus=false;tick() -- unrelated chat
    click('PAD3');menu=true;tick();disabled();menu=false;focus=false;tick()
    click('PAD3');combat=true;driver(owner,'combat');event('PLAYER_REGEN_DISABLED');disabled()
    focus=false;combat=false;event('PLAYER_REGEN_ENABLED');expect('PAD3','PAD4','密语队长')
    click('PAD3');browser:Hide();disabled();focus=false;browser:Show();expect('PAD3','PAD4','密语队长')
    assert(unsafe==0);print('PASS: native whisper releases X/Y and leaves B and LT/RT untouched for either finder position')
    style='Shapes';event('GAME_PAD_ACTIVE_CHANGED',true);expect('PAD3','PAD4','密语队长')
    click('PAD4');disabled();assert(refreshes==3 and not listener.scripts.OnUpdate)
    browser.searching=false;selectID(10);style='Reverse';event('GAME_PAD_CONFIGS_CHANGED')
    expect('PAD4','PAD3','邀请玩家');click('PAD4');assert(#invites==2)
    selectID(nil);searchOnly('PAD3');click('PAD3');disabled();assert(refreshes==4)
    print('PASS: finder X invokes solo invite or opens one leader whisper, Y routes to native search; Letters, Shapes, Reverse and held buttons')

    browser.searching=false;style='Letters';selectID(10)
    local numTells=#tells
    chosen=21;click('PAD3');assert(#invites==2 and #tells==numTells);expect('PAD3','PAD4','密语队长')
    results[21].numMembers=1;event('LFG_LIST_SEARCH_RESULT_UPDATED',21);assert(#invites==2 and #tells==numTells);expect('PAD3','PAD4','邀请玩家')
    results[21].leaderName='不同 玩家';click('PAD3');assert(#invites==2 and plate.labels[1].text=='不同 玩家')
    can=false;click('PAD3');can=true;full=true;click('PAD3');full=false
    browser.GroupInviteButton.disabled=true;click('PAD3');browser.GroupInviteButton.disabled=false
    assert(#invites==2 and #tells==numTells and unsafe==0)
    results[21].isDelisted=true;click('PAD3');searchOnly('PAD4');assert(#invites==2)
    selectID(10);menu=true;tick();disabled();menu=false;tick();expect('PAD3','PAD4','邀请玩家')
    parent.selectedTab=1;browser:Hide();disabled();owner.scripts.OnClick(owner,'LeftButton',true);assert(#invites==2)
    parent.selectedTab=2;browser:Show();expect('PAD3','PAD4','邀请玩家')
    combat=true;driver(owner,'combat');event('PLAYER_REGEN_DISABLED');disabled()
    combat=false;event('PLAYER_REGEN_ENABLED');expect('PAD3','PAD4','邀请玩家')
    selectID(nil);searchOnly('PAD4');fail=true;selectID(10);assert(not next(mapped) and not hint:GetText():find('邀请玩家'))
    before=writes;tick();tick();assert(writes==before)
    fail=false;selectID(nil);selectID(10);expect('PAD3','PAD4','邀请玩家')
    event('PLAYER_LEAVING_WORLD');disabled();assert(not next(padBinds) and not binding and clears>0 and unsafe==0)
    LFGParentFrame,LFGBrowseFrame,C_LFGList=oldParent,oldBrowser,oldApi
    hooksecurefunc,ChatFrameUtil,C_PartyInfo,C_GamePad=oldHook,oldChat,oldParty,oldGP
    SetOverrideBindingClick,ClearOverrideBindings,RegisterStateDriver=oldSet,oldClear,oldDriver
    InputDeviceIconSetManager,InputIconTextureSetUtility=oldIcons,oldUtil
    GetCurrentKeyBoardFocus,Menu=oldFocus,oldMenu
    GamepadMode,GamepadSharedUtility=oldMode,oldShared
    print('PASS: finder stale identity/type, native permissions, combat, menus, tab switches, rollback and queued-input cleanup')
end

assert(loadfile('tests/locale.lua'))(addonName,widget)
assert(loadfile('tests/friends.lua'))(addonName,widget,frames)
assert(loadfile('tests/radial.lua'))(addonName,addon)
assert(loadfile('tests/links.lua'))(addon,methods,frames,edit,choose,poll,page,click,widget,calls,
    function() return binding or next(shoulders.bindings) or next(shortcuts.keys) end,button,stick,label,clearRow)
assert(loadfile('tests/settings.lua'))(addon,frames,edit,poll,button,stick,widget)
menu.test()
