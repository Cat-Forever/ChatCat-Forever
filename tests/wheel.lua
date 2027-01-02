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
function methods:SetMaxLetters(n) self.maxLetters=n end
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
function methods:EnableGamePadButton(v) assert(not v or self==ChatCatSettings);self.buttons=v end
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
-- Only D-pad and stick presses belong to chat; A/B are popup-only.
local padBinds, binds, clears, pressed, failKey = {}, 0, 0, {}, nil
local keys={'PADDUP','PADDDOWN','PADDLEFT','PADDRIGHT','PADRSTICK','PAD1','PAD2'}
C_GamePad={GetDeviceMappedState=function()return {buttons=pressed} end,
    ButtonBindingToIndex=function(k) for i,v in ipairs(keys)do if k==v then return i-1 end end end}
function methods:SetAttribute(key,value) self[key]=value end
function RegisterStateDriver(owner,state,values)
    assert(state=='combat' and values=='[combat] combat; idle')
    owner.driver=assert(loadstring('return function(self,newstate) '..owner['_onstate-combat']..' end'))()
end
function SetOverrideBindingClick(owner,priority,key,name,button)
    assert(not combat and priority and _G[name]==owner and not padBinds[key])
    local i=assert(C_GamePad.ButtonBindingToIndex(key),'unexpected override '..key)
    assert(owner==(i>=5 and ChatCatMenuConfirm or ChatCatBrowseDPad))
    if key==failKey then return false end
    padBinds[key]={owner,button};binds=binds+1
end
function methods:ClearBindings()
    for k,b in pairs(padBinds)do if b[1]==self then padBinds[k]=nil end end
end
function ClearOverrideBindings(owner)
    assert(not combat);clears=clears+1;owner:ClearBindings()
end
local function padLive()
    for i=1,5 do if not padBinds[keys[i]] then return false end end
    return true
end
local function edge(key,down)
    local binding=assert(padBinds[key],key)
    local owner,button=unpack(binding)
    local s=owner.scripts
    if s.OnClick then s.OnClick(owner,button,down);return end
    s.PreClick(owner,button,down)
    local text=owner.macrotext1
    if text then assert(button=='LeftButton' and not down and owner.type1=='macro' and owner.useOnKeyDown==false) end
    s.PostClick(owner,button,down);assert(not owner.macrotext1)
    return text
end
local function tap(key) edge(key,true);return edge(key,false) end
local function latestKey() tap('PADRSTICK') end
local function pick(key,n)
    tap(key)
    if not padBinds.PAD1 then return end
    for i=2,n do tap('PADDDOWN') end
    return tap('PAD1')
end
local function player(n) return pick('PADDUP',n) end
local function favorite(n) return pick('PADDDOWN',n) end
local function labels()
    local list={}
    for _,row in ipairs(frames) do
        if row.parent==ChatCatChatMenu and row.label and row:IsVisible() then list[#list+1]=row.label:GetText() end
    end
    return table.concat(list,',')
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
    assert(count==5 and items[8].direct and items[8].text=='门口' and items[2].action=='ROLL')
    assert(items[1].text=='嗨' and not items[1].direct and items[7].text=='/wave' and items[3].text=='/thanks')
    for slot=4,6 do assert(not addon.db.favorites[slot]) end
    assert(addon.Favorites.Save({}))
end
local stickyQuery
EventRegistry={RegisterCallback=function(_,event,fn,owner)
    assert(event=='UI.QueryStickyFocusFrames')
    stickyQuery=function(over)
        local frame
        owner.IsMouseOver=function()return over end
        fn(owner,{AddFrame=function(_,value)frame=value end})
        return frame
    end
end}
addon.OpenFavoriteSettings();assert(not stickyQuery(true));addon.settingsWindow:Hide()
EventRegistry=nil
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
local w
for _,f in ipairs(frames) do if f.scripts.OnGamePadStick and f.parent==UIParent and f~=addon.settingsWindow then w=f end end
assert(w and not w.stickEnabled and not addon.wheel)
GamepadRadial=widget();GamepadRadial:Hide()
function edit:GetChatType()return self.kind end
function edit:GetChannelTarget()return self.target end
function edit:GetTellTarget()return self.tell end
local function poll(dt) frames[1].scripts.OnUpdate(frames[1],dt or .25) end
local function near(a,b) return math.abs(a-b)<1e-6 end
local function stick(deg,mag)
    local a=math.rad(deg); mag=mag or 1
    w.scripts.OnGamePadStick(w,'Camera',math.cos(a)*mag, math.sin(a)*mag,mag)
end
local function choose(deg) stick(deg); stick(0,0) end
do
    -- If both backgrounds exist, prefer the native menu style's insets.
    MenuStyle1Mixin={GetInset=function()return {left=8} end}
    local sample,inset=addon.Links.CreateSkinnedFrame('menu',nil,UIParent)
    assert(sample.textures[1].atlas=='common-dropdown-bg' and inset.left==8 and inset.bottom==15)
    sample:Hide();MenuStyle1Mixin=nil
end
local W=addon.Whispers
local function fire(event,...)
    for _,f in ipairs(frames) do
        if f.events[event] then f.scripts.OnEvent(f,event,...) end
    end
end
local function incoming(sender)
    fire('CHAT_MSG_WHISPER','never-save-message-body',sender)
end
local function outgoing(contact)
    fire('CHAT_MSG_WHISPER_INFORM','never-save-message-body',contact)
end
function issecretvalue(s) return s=='Restricted' end
incoming('Restricted');incoming('');incoming('bad|name');assert(#W.Contacts()==0)
for i=1,10 do incoming('来信'..i..'-甲服') end
local list=W.Contacts()
assert(#list==7 and list[1].name=='来信10-甲服' and list[7].name=='来信4-甲服')
incoming('来信7-甲服'); list=W.Contacts()
assert(list[1].name=='来信7-甲服' and list[2].name=='来信10-甲服')
local account={accountName='AccountName',battleTag='伙伴#2468',bnetAccountID=35,gameAccountInfo={isOnline=true}}
C_BattleNet={GetFriendAccountInfo=function(i) if i==1 then return account end end,
    GetAccountInfoByID=function(id) assert(id==35);return account end}
function BNGetNumFriends() return 1 end
function BNet_GetBNetIDAccount(n) if n==account.accountName then return 35 end end
outgoing('甲')
fire('CHAT_MSG_BN_WHISPER','never-save-message-body','AccountName','','','','',0,0,'',0,1,'',35)
assert(W.Contacts()[1].name=='伙伴#2468')
assert(W.Contacts()[2].name=='甲')
-- Identity validation and late Battle.net data (synthetic tokens, not account data).
do
    local tag,token = account.battleTag,'|Kq17|k'
    local originalID,originalByID = BNet_GetBNetIDAccount,C_BattleNet.GetAccountInfoByID
    account.accountName=token
    local before=edit.text
    assert(W.Apply(tag,edit) and edit.kind=='BN_WHISPER' and edit.tell==token and edit.text==before)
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
    assert(not W.LatestReady() and edit.updated==oldUpdates)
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
    assert(not W.LatestReady() and edit.updated==beforeTimeout)
    for _,s in ipairs(last) do assert(not s:find('|',1,true) and s~='never-save-message-body') end
    fire('CHAT_MSG_BN_WHISPER_INFORM','outgoing',token,'','','','',0,0,'',0,1,'',46)
    incoming('新角色');ready[46]={battleTag='晚解析#3456',bnetAccountID=46};tick()
    assert(W.LatestReady() and last[1]=='新角色' and last[2]=='晚解析#3456')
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
    assert(W.Apply(tag,edit))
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
local function button(part)
    for _,f in ipairs(frames) do
        if type(f.text)=='string' and f.text:find(part,1,true) and f.scripts.OnClick then return f end
    end
    error('missing button '..part)
end
local function click(part) local b=button(part);assert(b.enabled~=false);b.scripts.OnClick(b) end
local function clearRow(slot)
    local group = _G[addonName..'Favorite'..slot..'Name'].point[2]
    for _,f in ipairs(frames) do
        if f.text=='清除' and f.point[2]==group then f.scripts.OnClick(f);return end
    end
    error('missing clear button')
end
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
    GENERAL_CHAT_DOCK=dock
    a.editBox,b.editBox=edit,edit
    local function sample(sec) poll(sec or .05) end
    local function tick(n)
        for i=1,n or 1 do dock.selected:render();sample() end
    end
    local beforeFollow,beforeReload=calls.follow,calls.reload
    edit.text='保留这个草稿';edit.cursor=6;edit.kind='WHISPER';edit.tell='原对象-甲服'
    local function draft()
        assert(edit.text=='保留这个草稿' and edit.cursor==6 and edit.kind=='WHISPER' and edit.tell=='原对象-甲服' and edit.focused)
        assert(beforeFollow==calls.follow and beforeReload==calls.reload)
    end
    a.footer={inputLegend=widget()};a.footer.inputLegend:SetAlpha(.77)
    local oldFrames=#frames
    pressed[5]=true;poll();assert(B.Active() and w.stickEnabled and padLive() and not padBinds.PAD1)
    edge('PADRSTICK',true);draft();pressed[5]=false;edge('PADRSTICK',false)
    assert(a.footer.inputLegend:GetAlpha()==.77)
    local mark,bar=frames[oldFrames+1],frames[oldFrames+2]
    local function live()
        local frame=dock.selected
        assert(B.Active() and padLive() and not mark.shown and not B.Speaker() and bar.caption:GetText()=='')
        assert(frame.allowed and frame.navInfo.currentScrollFrame==frame)
    end
    local getMessage=a.GetMessageInfo
    local reads=0
    function a:GetMessageInfo(i) reads=reads+1;return getMessage(self,i) end
    live();assert(bar.shown and bar.note.text:find('常用') and not bar.note.text:find('玩家'))
    choose(-90);choose(45);stick(90,.5);stick(0,0);tick();live()
    tap('PADDUP');assert(not padBinds.PAD1);tap('PADDDOWN');choose(90);tap('PAD2');live()
    tap('PADDRIGHT');assert(edit.kind=='CHANNEL');edit.kind='WHISPER'
    edit.text='保留这个草稿字';choose(180);edit.cursor=6;draft();live()
    a:ScrollByAmount(3);tick();assert(a.offset==3);live()
    latestKey();tick();assert(a.offset==0 and reads==0 and not a.afterAdd);live()
    choose(90);assert(reads>0 and a.afterAdd)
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
        assert(B.Active() and mark.shown and not B.Speaker() and padLive())
        if rank then selected(rank) end
    end
    local flips=0
    mark:SetScript('OnShow',function() flips=flips+1 end)
    mark:SetScript('OnHide',function() flips=flips+1 end)
    sample();status('末尾-甲服');selected(1)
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
    assert(not bar.note.text:find('编辑') and not bar.note.text:find('RS ←→') and bar.note.text:find('最新') and not bar.note.text:find('回到最新'))
    edit.text='组队A招募！';stick(180);stick(180);stick(0);tick(12)
    assert(edit.text=='组队A招募' and edit.cursor==#edit.text)
    stick(0,0);choose(180);assert(edit.text=='组队A招');choose(180);assert(edit.text=='组队A')
    choose(180);assert(edit.text=='组队')
    edit.text='发|cffa335ee|Hitem:10|h[测试物品]|h|r';choose(180);assert(edit.text=='发')
    edit.text='发|cnIQ2:|Hitem:14|h[草药]|h|r';choose(180);assert(edit.text=='发')
    choose(0);assert(edit.text=='' and edit.cursor==0)
    edit.text='保留这个草稿';edit.cursor=6;tick();selected(5);draft()
    stick(90);stick(0);stick(0,0);tick();draft()
    choose(-90);tick();draft()
    print('PASS: no edit prompt, UTF-8 and links, clear, one edit per flick, no edits during scrolling')
    assert(flips==0,'arrow blinked while browsing')
    latestKey();tick();assert(a.offset==0);live()
    local previousReads=reads
    a:push('实时',441);tick(2);live();assert(a.offset==0 and reads==previousReads)
    choose(90);tick();status('实时');selected(1)
    choose(90);tick();status('新来43-甲服');selected(2)
    choose(-90);tick();status('实时');selected(1)
    local keepY=mark.point[5]
    a:push('同名',44);a:push('同名',45);assert(a.offset==2);tick();status('实时');selected(3)
    assert(mark.point[5]==keepY,'new messages moved viewport while browsing')
    latestKey();tick();choose(90);choose(90);tick();a:push('同名',46);tick();selected(3)
    choose(45);tick();selected(3);draft() -- ignore diagonal
    latestKey();tick();live();stick(90);flips=0;tick(5);selected(1);tick(3);selected(2)
    tick(50);assert(a.offset>13,'continuous scrolling must accelerate')
    stick(0,0);tick(3);local offset=a.offset;tick(8);assert(a.offset==offset)
    stick(90);tick(95);stick(0,0);tick();selected(40)
    assert(flips==0,'arrow blinked on a native redraw or scroll')
    stick(90);a:push('顶掉旧记录',47);tick(25);assert(not mark.shown and not B.Speaker());stick(0,0)
    latestKey();tick();live();choose(90);status('顶掉旧记录');draft()
    local function latest(...)
        a:push(...);a:render();latestKey();tick();live();choose(90)
    end
    latest('甲',404);status('小白-外服')
    latest('某个收件人',408,'CHAT_MSG_WHISPER_INFORM');arrowOnly(1)
    latest('私密姓名',410,'CHAT_MSG_BN_WHISPER',nil,71);status('云朵#7711')
    assert(not player(5) and bar.note.text:find('可识别角色'));draft()
    latest('私密姓名',411,'CHAT_MSG_BN_WHISPER',nil,72);arrowOnly(1)
    latest('伪装',412,'CHAT_MSG_SYSTEM');arrowOnly(1)
    assert(not player(5) and calls.error:find('可识别角色'));draft()
    latest('Restricted',413);arrowOnly(1)
    latest('不可公开',912);arrowOnly(1)
    latest('正常',913);status('正常-甲服');locked=true;tick();arrowOnly(1);locked=false;tick();status('正常-甲服')
    local beforeMoves=flips
    choose(90);tick();arrowOnly(2)
    choose(-90);tick();selected(1);status('正常-甲服')
    assert(flips==beforeMoves and near(bar.point[5],272),'hiding the panel changed the arrow or the chat anchor')
    print('PASS: live without sender reads, upward-only lock, pinned messages, repeat, R3 unlock and re-entry')
    latestKey();tick();live()
    a:ScrollByAmount(4);tick();live()
    choose(90);tick();assert(a.offset==4);selected(5)
    choose(90);tick();selected(6)
    edit.focused=false;sample(.01)
    assert(a.offset==0 and a.allowed and a.navInfo.currentScrollFrame==a)
    assert(not B.Active() and not B.Speaker() and not mark.shown and not bar.shown and not next(padBinds))
    a:push('正常',914);a:render();assert(a.offset==0)
    edit.focused=true;poll();live();draft();choose(90);selected(1)
    print('PASS: first flick selects bottom at nonzero offset; exit resets scroll and releases selection')
    edit.kind='SAY';party=false;raid=false
    tap('PADDRIGHT');assert(edit.kind=='GUILD')
    tap('PADDLEFT');assert(edit.kind=='SAY')
    tap('PADDLEFT');assert(edit.kind=='CHANNEL' and edit.target==9)
    tap('PADDRIGHT');assert(edit.kind=='SAY')
    party=true;raid=true;tap('PADDRIGHT');assert(edit.kind=='PARTY')
    incoming('最近 玩家');edit.kind='GUILD';tap('PADDRIGHT');assert(edit.kind=='WHISPER' and edit.tell=='最近 玩家')
    edit.tell='原对象-甲服';draft()
    local function movement()
        assert(not padBinds.PADLSTICK and not bar.note.text:find('清空草稿'))
        for _,axis in ipairs({'Left','Movement','LeftStick'})do
            assert(w.scripts.OnGamePadStick(w,'Camera',0,0,0)==false and not w.propagate)
            assert(w.scripts.OnGamePadStick(w,axis,0,1,1)==true and w.propagate)
        end
        selected(1);draft()
    end
    movement()
    tap('PADDUP');assert(labels()=='密语,邀请,屏蔽,举报,设为目标')
    movement();assert(ChatCatChatMenu.cursor.point[2].label.text=='密语')
    local playerWidth=ChatCatChatMenu:GetWidth()
    assert(ChatCatChatMenu.textures[1].atlas=='common-dropdown-classic-bg')
    assert(ChatCatChatMenu.cursor.point[2].highlight.texture:find('UI-QuestTitleHighlight',1,true))
    assert(ChatCatChatMenu.point[2]==UIParent and near(ChatCatChatMenu.point[4],688.5))
    assert(a.footer.inputLegend:GetAlpha()==0 and ChatCatChatMenu.title.text=='正常-甲服')
    choose(-90);assert(ChatCatChatMenu.cursor.point[2].label.text=='邀请');selected(1)
    tap('PAD2');assert(not padBinds.PAD1 and not padBinds.PAD2 and a.footer.inputLegend:GetAlpha()==.77);draft()
    local Q=addon.Favorites
    Q.Save({[7]={label='集合',text='来'},[3]={label='感谢',text='/thanks'}})
    tap('PADDDOWN');assert(labels()=='重载,Roll点,跟随,聊天链接,集合,感谢,设置')
    assert(ChatCatChatMenu:GetWidth()<playerWidth and ChatCatFavorite7Name.maxLetters==3)
    choose(0);choose(180);draft()
    tap('PADDUP');assert(ChatCatChatMenu.cursor.point[2].label.text=='设置');tap('PAD2')
    for i=1,5 do tap('PADDDOWN') end
    addon.db.favorites[7].text='已修改';tap('PAD1');draft()
    addon.db.favorites[7].text='来'
    favorite(5);assert(edit.text=='保留这个草稿来');edit.text='保留这个草稿';edit.cursor=6
    favorite(1);assert(calls.reload==1);beforeReload=1
    do
        local oldRoll,oldPlayer,rolls=RandomRoll,UnitIsPlayer,0
        RandomRoll=function(lo,hi)assert(lo==1 and hi==100);rolls=rolls+1 end
        favorite(2);assert(rolls==1);draft()
        UnitIsPlayer=function()return false end
        favorite(3);assert(not calls.follow and calls.error:find('请先选中'));draft()
        RandomRoll,UnitIsPlayer=oldRoll,oldPlayer
        favorite(3);assert(calls.follow==1 and rolls==1);beforeFollow=1;draft()
        print('PASS: Favorites roll 1-100, follow current player only, preserve chat draft')
    end
    do
        local previous,clear,focus=ChatFrameUtil,edit.ClearFocus,edit.SetFocus
        local restores,forbidden=0,0
        local function unsafe() forbidden=forbidden+1;error('editor must not close or activate native chat') end
        ChatFrameUtil={ActivateChat=unsafe,DeactivateChat=unsafe,OpenChat=unsafe}
        edit.ClearFocus=unsafe
        function edit:SetFocus() assert(not self.focused and not combat);self.focused=true;restores=restores+1 end
        local window=addon.settingsWindow
        local function back()
            window.scripts.OnGamePadButtonDown(window,'PAD2');assert(window.shown and not window.propagate)
            window.scripts.OnGamePadButtonUp(window,'PAD2')
        end
        local function open()
            favorite(7);poll()
            assert(menu.opened==0 and not next(padBinds) and not B.Active() and edit.focused)
            assert(a.allowed and a.navInfo.currentScrollFrame==a)
            assert(ChatCatFavoritesPane:IsVisible() and ChatCatFavorite7Text:GetText()=='来')
            draft()
        end
        local function borrow()
            -- Real focus transfers only when the user selects an editor field.
            edit.focused=false;edit.text='';edit.cursor=0;edit.kind='SAY';edit.tell=nil
            ChatCatFavorite7Name:SetFocus();back();assert(window.shown and not edit.focused)
        end
        latestKey();tick();a:ScrollByAmount(3);tick();choose(90);selected(4)
        open();assert(a.offset==3 and stickyQuery(true)==window and not stickyQuery(false))
        back();assert(not window.shown and restores==0 and forbidden==0 and not stickyQuery(true))
        poll();draft();live();assert(a.offset==3);latestKey();tick()
        open();borrow();assert(not stickyQuery(true));back();poll();draft();assert(restores==1 and B.Active() and padLive())
        open();ChatCatFavorite7Name:SetFocus();edit.focused=false;dock.selected=b;window:Hide()
        assert(not edit.focused and restores==1)
        dock.selected=a;edit.focused=true;poll();open();ChatCatFavorite7Name:SetFocus();edit.focused=false
        window.scripts.OnEvent(window,'PLAYER_LEAVING_WORLD');assert(not edit.focused and restores==1)
        assert(forbidden==0 and a.navInfo.currentScrollFrame==a)
        ChatFrameUtil,edit.ClearFocus,edit.SetFocus=previous,clear,focus
        edit.focused=true;poll();draft();Q.Save({})
        print('PASS: Favorites never closes native chat, one restore only after field editing, no stale tab/world return')
    end
    local cursor
    function nav:GetActiveFrame()return dock.selected end
    function nav:GetCurrentButton()return cursor end
    function nav:SetTargetButtonForFrame(frame,box)assert(frame==dock.selected);cursor=box end
    live();choose(90);tap('PADDUP');assert(padBinds.PAD1);dock.selected=b;edit.chatFrame=b;sample(.01)
    assert(B.Frame()==b and cursor==edit and padLive() and not padBinds.PAD1 and a.allowed);live()
    choose(90);status('其他窗口')
    b.footer={bindings={}};sample(.01);assert(padLive() and not padBinds.PAD1)
    dock.selected=a;edit.chatFrame=a;poll();assert(B.Frame()==a and b.allowed)
    GamepadRadial:Show();poll();assert(not next(padBinds) and not B.Active());GamepadRadial:Hide();poll()
    live();a:ScrollByAmount(2);tick();choose(90);assert(not a.allowed);tap('PADDDOWN');combat=true;w.scripts.OnEvent(w,'PLAYER_REGEN_DISABLED')
    for _,owner in ipairs({ChatCatBrowseDPad,ChatCatMenuConfirm})do owner.driver(owner,'combat') end
    assert(not next(padBinds) and not B.Active() and not ChatCatChatMenu.shown)
    assert(a.offset==2);combat=false;w.scripts.OnEvent(w,'PLAYER_REGEN_ENABLED');assert(a.allowed and a.offset==0)
    failKey='PAD2';poll();tap('PADDDOWN');assert(padLive() and not padBinds.PAD1);failKey=nil
    addon.StopChat();failKey='PADDUP';poll();assert(not next(padBinds));failKey=nil;addon.StopChat()
    print('PASS: channels, movement/L3 passthrough, popup order and cancel, direct editor, tab cursor, combat and partial overrides')
    do
        local savedParty,savedChat,savedBN=C_PartyInfo,ChatFrameUtil,C_BattleNet
        local oldIndex,oldProgram,oldProject,oldSelf,oldGroup,oldUnit=BNGetFriendIndex,BNET_CLIENT_WOW,WOW_PROJECT_ID,BNIsSelf,CanGroupWithAccount,UnitName
        local oldMenus={FriendsFrame_ShowDropdown,FriendsFrame_ShowBNDropdown,Menu}
        local invited,menus={},0
        local can,full,group,otherMenu=true,false,false,false
        local f=chat(8);f.dock=dock;f.isDocked=true;edit.chatFrame=f;dock.selected=f
        local function menu()menus=menus+1 end
        FriendsFrame_ShowDropdown,FriendsFrame_ShowBNDropdown=menu,menu
        Menu={GetManager=function()return {IsAnyMenuOpen=function()return otherMenu end} end}
        function UnitName()return '自己' end
        local function dismissed()
            return not edit.focused and not next(padBinds) and f.allowed and not B.Active() and not w.stickEnabled
        end
        local function record(target)
            assert(dismissed() and not combat and not locked)
            invited[#invited+1]=target
        end
        C_PartyInfo={InviteUnit=record,CanInvite=function()return can end,IsPartyFull=function()return full end,
            IsGUIDInGroup=function(guid) return group end}
        C_ChatInfo.IsValidChatLine=function(id)return id~=620 end
        C_ChatInfo.GetChatLineSenderGUID=function(id)if id==621 then return 'Player-99-99' end end
        local function hint(txt)assert(bar.labels[2].text:find(txt,1,true),bar.labels[2].text)end
        local function start(...)
            addon.StopChat();f.offset=0;f:push(...);f:render();poll();draft();live();choose(90)
        end
        local function closed()
            assert(dismissed() and f.offset==0);poll();assert(dismissed() and edit.text=='保留这个草稿' and edit.cursor==6)
        end
        local function reopen()
            edit.focused=true;f:render();poll();draft();live();choose(90)
        end
        local function invite(expected)
            local n=#invited;player(2)
            assert(#invited==n+1 and invited[#invited]==expected,tostring(invited[#invited])..' '..bar.labels[2].text)
            closed();reopen()
        end
        local function blocked()
            local n=#invited;player(2);assert(#invited==n);draft()
        end
        local function whisper()player(1)end
        local function noAction() blocked();whisper();draft() end
        local function checkTell(name,kind)
            assert(B.Active() and padLive() and not padBinds.PAD1)
            assert(edit.tell==name and edit.kind==(kind or 'WHISPER') and edit.text=='保留这个草稿' and edit.cursor==6 and edit.focused)
            edit.tell='原对象-甲服';edit.kind='WHISPER';draft()
        end
        start('小白',601,'CHAT_MSG_PARTY_LEADER','Player-2-55')
        tap('PADDUP');tap('PADDDOWN');f:push('不同人-丙服',602);tick();tap('PAD1');closed();reopen()
        assert(invited[1]=='小白-乙服');latestKey();tick();live();choose(90)
        invite('不同人-丙服');assert(#invited==2 and invited[2]=='不同人-丙服')
        invite('不同人-丙服')
        latestKey();tick();live();choose(90);selected(1);assert(#invited==3 and B.Active());draft()
        can=false;blocked();hint('权限');can=true;full=true;blocked();hint('队伍已满');full=false
        local orig=C_PartyInfo.InviteUnit;C_PartyInfo.InviteUnit=nil;blocked();hint('不支持');C_PartyInfo.InviteUnit=orig
        C_PartyInfo.InviteUnit=function()error('refused')end;player(2);closed('RightButton');assert(calls.error:find('未能发起'));C_PartyInfo.InviteUnit=orig;reopen()
        addon.db.diagnosticNoCommands=true;blocked();addon.db.diagnosticNoCommands=false
        otherMenu=true;noAction();otherMenu=false
        start('小白',607,'CHAT_MSG_SAY','Player-2-55');group=true;blocked();hint('已在队伍');group=false
        stick(45);tick(10);draft();f:push('不能抢走目标',608);tick();draft();stick(0,0);whisper();checkTell('小白-乙服')
        start('同服角色',609,'CHAT_MSG_WHISPER');invite('同服角色');whisper();checkTell('同服角色')
        start('交叉手势',644);stick(45);invite('交叉手势');stick(0,0);assert(B.Active());draft()
        start('临时目标',645);stick(45);f.entries[1].args[2]='被替换';stick(0,0);noAction();hint('发言人已变化')
        start('过期',646);tap('PADDUP');tap('PADDDOWN');edge('PAD1',true)
        local count=#invited
        for i=1,f.capacity do f:push('顶掉',700+i)end
        tick();edge('PAD1',false);assert(not padBinds.PAD1 and #invited==count);draft()
        start('重排中',647);f.isDisplayDirty=true;stick(90);stick(0,0);blocked();hint('箭头')
        start('窗口切换',648);dock.selected=a;blocked();dock.selected=f
        start('元数据变化',650,'CHAT_MSG_CHANNEL','Player-12-9');f.entries[1].args[12]='Player-12-8';noAction()
        start('锁定',651);locked=true;noAction();tick();arrowOnly(1);locked=false;tick();status('锁定-甲服')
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
        whisper();checkTell(account.accountName,'BN_WHISPER')
        start('原生战网标识',655,'CHAT_MSG_BN_WHISPER',nil,71);stick(45);f.entries[1].args[13]=77;stick(0,0);noAction()
        start('自己-甲服',661);noAction();arrowOnly(1)
        start('自己-其他服',662);status('自己-其他服')
        start('系统',662,'CHAT_MSG_SYSTEM');noAction();arrowOnly(1)
        start('小白-乙 服',663,'CHAT_MSG_SAY','Player-2-55');invite('小白-乙服');whisper();checkTell('小白-乙服')
        start('小白-其他服',664,'CHAT_MSG_SAY','Player-2-55');noAction();hint('服务器不一致')
        start('小白',620,'CHAT_MSG_CHANNEL','Player-2-55');invite('小白-乙服');whisper();checkTell('小白-乙服')
        start('无编号',0,'CHAT_MSG_CHANNEL','Player-12-10');invite('无编号');whisper();checkTell('无编号')
        start('无身份',0);noAction();hint('已过期')
        start('短按测试',665);choose(90);tick();latestKey();tick();live()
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
            assert(player(5)=='/targetexact '..who);selected(2);draft()
            addon.db.diagnosticNoCommands=true;assert(not player(5));addon.db.diagnosticNoCommands=false
            local raw=f.entries[2].args[2];f.entries[2].args[2]='青山 他人'
            assert(not player(5));f.entries[2].args[2]=raw;draft()
            invite(who);tick();selected(1);choose(90);tick();selected(2);whisper();checkTell(who)
            start(who,835,'CHAT_MSG_CHANNEL','Player-91-55');noAction();arrowOnly(1)
            start('青山',836,'CHAT_MSG_CHANNEL','Player-91-55');assert(bar.labels[1].text==who);invite(who);whisper();checkTell(who)
            start(who,837,'CHAT_MSG_CHANNEL','Player-91-55');invite(who);whisper();checkTell(who)
            start('青山 自己',838);noAction();arrowOnly(1);assert(not player(5))
            choose(90);status(who);selected(2)
            latestKey();live();draft()
            start('[player] 青山',856);assert(not player(5))
            start('青山; 夜雨',857);assert(not player(5))
            print('PASS: Exact-target secure attributes, pinned sender, repeats, stale or unsafe names, self, BN and draft preservation')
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
            print('PASS: own full name, GUID and Battle.net identity hide the player prompt')
            start('青山',839);noAction();arrowOnly(1)
            start('青山  夜雨',840);noAction()
            start('青山 夜雨',841);f.entries[1].args[2]='青山 秋雨';noAction();hint('发言人已变化')
            UnitNameFromGUID=function(guid)if guid=='Player-91-55' then return who,'不是姓名的一部分' end end
            start('青山',842,'CHAT_MSG_CHANNEL','Player-91-55');assert(bar.labels[1].text==who);invite(who);whisper();checkTell(who)
            start('青山 秋雨',843);choose(90);tick();latestKey();tick();live();choose(90);assert(bar.labels[1].text=='青山 秋雨');whisper();checkTell('青山 秋雨')
            start('原生战网标识',844,'CHAT_MSG_BN_WHISPER',nil,71);invite(993);whisper();checkTell(account.accountName,'BN_WHISPER')
            Constants.CharacterNameSeparatorConsts.CHARACTERNAME_SURNAME_SEPARATOR='·'
            RegionalUniqueNamesEnabled=function()return false end
            start(who,846,'CHAT_MSG_SAY','Player-2-55');assert(bar.labels[1].text==who);invite(who);whisper();checkTell(who)
            NameUtil,Constants,RegionalUniqueNamesEnabled=nil,nil,nil
            start(who,845);assert(bar.labels[1].text==who);invite(who);whisper();checkTell(who)
            incoming('甲乙 丙');incoming('甲 乙丙')
            local keys={}; for _,item in ipairs(W.Contacts()) do keys[item.name]=item.key end
            assert(keys['甲乙 丙'] and keys['甲 乙丙'] and keys['甲乙 丙']~=keys['甲 乙丙'])
            assert(realmCalls==0 and menus==0)
            C_ChatInfo.GetChatLineSenderName,UnitNameFromGUID,GetNormalizedRealmName=oldLine,fromGuid,oldRealm
            RegionalUniqueNamesEnabled,NameUtil,Constants=region,util,constants
            print('PASS: .32 native two-part names retained in HUD, menu invites, whispers and recents; same first name / changed surname / self / missing surname guarded')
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
                    if dismissed() then ignored[#ignored+1]=n end
                    return true
                end}
            StaticPopup_Show=function(id,text,_,accountID)
                if dismissed() and id=='CONFIRM_BLOCK_FRIEND' then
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
                if dismissed() and info.reportType==Enum.ReportType.Chat then
                    reports[#reports+1]={name=who,id=loc.line,bnet=bn}
                end
            end}
            start('青山 夜雨',901,'CHAT_MSG_CHANNEL','Player-91-55')
            tap('PADDUP');tap('PADDDOWN');edge('PAD1',true);tap('PADDDOWN');edge('PAD1',false)
            assert(dismissed() and #ignored==0);reopen()
            player(3);closed('MiddleButton');assert(#ignored==1 and ignored[1]=='青山 夜雨')
            reopen();already=true;player(3);closed('MiddleButton');already=false
            assert(#ignored==1 and unblocks==0);reopen()
            f:push('青山 秋雨',902,'CHAT_MSG_CHANNEL','Player-91-66');tick(2);selected(2)
            player(4);closed('Button4')
            assert(#reports==1 and reports[1].id==901 and reports[1].name=='青山 夜雨' and reports[1].bnet==false);reopen()
            start('战网账号',903,'CHAT_MSG_BN_WHISPER',nil,71);player(3);closed('MiddleButton')
            assert(#confirmations==1 and confirmations[1][1]=='屏蔽 云朵#7711？' and confirmations[1][2]==71 and #ignored==1);reopen()
            player(4);closed('Button4')
            assert(#reports==2 and reports[2].id==903 and reports[2].bnet and reports[2].name=='云朵#7711');reopen()
            local function reject(k)
                player(k=='PADDUP' and 3 or 4);assert(B.Active() and padLive() and edit.focused);draft()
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
            player(3);assert(not B.Active() and not next(padBinds) and edit.focused and calls.error:find('已取消'));draft()
            edit.ClearFocus=clear;poll();assert(B.Active() and padLive())
            assert(#ignored==1 and #confirmations==1 and #reports==2 and unblocks==0 and sent==0 and menus==0)
            C_FriendList,StaticPopup_Show,BLOCK_FRIEND_CONFIRMATION=friend,dialog,confirmation
            Enum,PlayerLocation,C_ReportSystem,ReportInfo,ReportFrame=enum,location,service,reportInfo,form
            print('PASS: .32 menu block/report, no unblock, exact chat-line report form only, BN confirmation, no submit, unfocus and restore inputs')
        end
        addon.StopChat();edit.chatFrame=nil;dock.selected=a
        C_PartyInfo,ChatFrameUtil,C_BattleNet=savedParty,savedChat,savedBN
        BNGetFriendIndex,BNET_CLIENT_WOW,WOW_PROJECT_ID,BNIsSelf,CanGroupWithAccount,UnitName=oldIndex,oldProgram,oldProject,oldSelf,oldGroup,oldUnit
        FriendsFrame_ShowDropdown,FriendsFrame_ShowBNDropdown,Menu=unpack(oldMenus,1,3)
        C_ChatInfo.IsValidChatLine=nil;C_ChatInfo.GetChatLineSenderGUID=nil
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
    edit.chatFrame=simple;dock.selected=simple;poll();choose(90)
    simple:push('第二条',2);tick(2);assert(simple.offset==1);selected(2)
    simple:SetScrollOffset(0);sample(.01);assert(simple.offset==1);tick();selected(2)
    addon.StopChat();assert(simple.offset==0);edit.chatFrame=a;GENERAL_CHAT_DOCK=nil;draft()
    SmartNavigation,hooksecurefunc=oldNav,oldHook
    C_BattleNet=oldBN;ChatFrameUtil=oldChat
    print('PASS: native scroll lock, pinned viewport through chat bursts, per-frame drift correction, release and direct chat actions')
end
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
    assert(check(8):GetChecked());set(7,true);click('保存常用项')
    addon.settingsWindow:Hide();edit.focused=true;edit.kind='PARTY';edit.languageID=7
    edit.text='未发送的草稿';edit.cursor=3;poll()
    local function use(slot) Q.Use(slot,saved(slot),edit) end
    use(8)
    assert(#messages==1 and messages[1].text=='来门口' and messages[1].kind=='PARTY' and messages[1].language==7)
    local function same()assert(edit.text=='未发送的草稿' and edit.cursor==3 and edit.focused)end
    same();use(2);assert(rolls==1 and #messages==1);same()
    print('PASS: .39 opt-in UI, old saved rows, automatic commands, edit/clear/cancel/reopen, separate draft')
    edit.kind='WHISPER';edit.tell='青枫 归舟';use(8);same()
    assert(#messages==2 and messages[2].target=='青枫 归舟' and messages[2].kind=='WHISPER')
    edit.tell='';use(8);assert(#messages==2)
    edit.kind='CHANNEL';edit.target=0;use(8);assert(#messages==2)
    edit.target=8;use(8);assert(#messages==3 and messages[3].target==8);same()
    edit.kind='BN_WHISPER';edit.tell='missing';use(8)
    assert(#whispers==0 and #messages==3);edit.tell='Friend';use(8)
    assert(#whispers==1 and whispers[1][1]==77 and whispers[1][2]=='来门口');same()
    reject=true;use(8);assert(#whispers==2);same()
    edit.kind='GUILD';use(8);assert(#messages==4);same();reject=false
    fail=true;use(8);stick(0,0);assert(#messages==5);same();fail=false
    locked=true;use(8);locked=false;assert(#messages==5)
    addon.db.diagnosticNoCommands=true;use(8);addon.db.diagnosticNoCommands=false
    assert(#messages==5);local row=saved(8);combat=true;Q.Use(8,row,edit);combat=false;assert(#messages==5)
    edit.focused=false;Q.Use(8,row,edit);edit.focused=true;assert(#messages==5)
    assert(Q.Save(configured('来门口',false)));local previous=saved(8)
    assert(Q.Save(configured('来门口',true)));Q.Use(8,previous,edit);assert(#messages==5)
    assert(Q.Save(configured('来门口','true')));assert(not saved(8).direct)
    assert(Q.Save(configured('来门口',false)));use(8);assert(#messages==5 and edit.text=='未发送的草稿来门口')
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
    assert(Q.Save(configured('/wave',true)));use(8);intact()
    assert(#commands==1 and commands[1][1]=='/wave' and #messages==5)
    assert(Q.Save(configured('/p 集合',true)));use(8);intact()
    assert(#commands==2 and commands[2][1]=='集合' and commands[2][2]=='PARTY')
    assert(Q.Save(configured('/wave',true)));fail=true;use(8);stick(0,0);fail=false
    assert(#commands==3);intact()
    local oldAlias=SLASH_SCRIPT1;SLASH_SCRIPT1='/脚本'
    for _,blocked in ipairs({'/cast example','/script example','/run example','/脚本 example'}) do
        assert(Q.Save(configured(blocked,true)));use(8);assert(#commands==3);intact()
    end
    SLASH_SCRIPT1=oldAlias
    assert(Q.Save(configured('/wave',false)));edit.text='';use(8)
    assert(edit.text=='/wave' and #commands==3 and #messages==5)
    edit.SetText=setter;edit.SendText=nil;addon.StopChat();Q.Save({})
    C_ChatInfo,C_BattleNet,BNet_GetBNetIDAccount,RandomRoll,IsSecureCmd=prevChat,prevBN,prevLookup,prevRoll,prevSecure
    print('PASS: .39 checked slash requests routed once to native SendText, unchecked and protected paths, channel/draft and cursor recovery')
end
edit.focused=false
-- Native tab switches must retain the cursor fix without routing LB/RB
-- through add-on buttons or invoking any native tab selection handlers.
do
    local B=addon.Browse
    local oldDock,oldEdit,oldChat,oldPad=GENERAL_CHAT_DOCK,ACTIVE_CHAT_EDIT_BOX,ChatFrameUtil,C_GamePad
    local oldNav,oldHook,oldSecret=SmartNavigation,hooksecurefunc,issecretvalue
    local direct,menu,shared=0,false,false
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
    local function hints()
        assert(dock.LeftTabHint:GetAlpha()==.75 and dock.RightTabHint:GetAlpha()==1)
        assert(GamepadScrollBarHint:GetAlpha()==1 and not dock.RightTabHint.shown)
    end
    local function selectTab(n,dirty)
        dock.selected=tabs[n]
        dock.selected.footer.bindings={}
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
    GENERAL_CHAT_DOCK=dock
    local function renderFrame(dt)dock.selected:render();poll(dt)end
    selectTab(1);nav.button=t1.editBox;poll();hints()
    assert(not markFrame.shown and t1.allowed);choose(90)
    assert(markFrame.shown and barFrame.labels[1].text=='综合乙-甲服')
    selectTab(2,true);poll(.016);hints()
    assert(t4.editBox:HasFocus() and nav.button==t4.editBox and nav.moves==1)
    nav.button=t4;poll();poll();assert(nav.button==t4 and nav.moves==1)
    assert(t1.allowed and t1.navInfo.currentScrollFrame==t1,'old tab scroll lock must be restored')
    assert(t1.footer.inputLegend:GetAlpha()==1 and t4.footer.inputLegend:GetAlpha()==1)
    assert(t4.allowed and t4.navInfo.currentScrollFrame==t4 and not markFrame.shown,'new tab starts live')
    choose(90);assert(not t4.allowed and not t4.navInfo.currentScrollFrame)
    assert(barFrame.labels[1].text=='自建丙-甲服')
    -- Next frame after OnPostUpdate clears isDisplayDirty: arrow appears immediately via PinViewport (16ms frame, no 45ms wait)!
    renderFrame(.016)
    assert(markFrame.shown and near(markFrame.point[4],65) and near(markFrame.point[5],165))
    tap('PADDUP');t4.footer.bindings={};poll();assert(padBinds.PAD1 and padBinds.PAD2)
    tap('PAD2');local before=binds
    for i=1,10 do poll(.05) end
    assert(before==binds and padLive())
    -- Right-stick browse on custom tab ChatFrame4 moves arrow to each message.
    choose(90);renderFrame(.016);assert(barFrame.labels[1].text=='自建乙-甲服' and markFrame.shown and near(markFrame.point[5],195))
    choose(90);renderFrame(.016);assert(barFrame.labels[1].text=='自建甲-甲服' and markFrame.shown and near(markFrame.point[5],225))
    assert(player(5)=='/targetexact 自建甲' and B.Active())
    latestKey();renderFrame(.05);assert(not B.Speaker() and t4.offset==0 and not markFrame.shown and B.Active())
    selectTab(3);poll(.016)
    assert(t4.allowed and t4.navInfo.currentScrollFrame==t4 and t5.allowed and not markFrame.shown)
    choose(90);assert(not t5.allowed)
    assert(markFrame.shown and barFrame.labels[1].text=='容器乙-甲服' and near(markFrame.point[5],165))
    choose(90);renderFrame(.05);assert(markFrame.shown and barFrame.labels[1].text=='容器甲-甲服' and near(markFrame.point[5],195))

    -- Test custom tab with NEITHER visibleLines NOR FontStringContainer regions (leading-edge arrow fallback).
    local savedContainer=t5.FontStringContainer
    t5.FontStringContainer=nil
    choose(-90);renderFrame(.05);assert(markFrame.shown and barFrame.labels[1].text=='容器乙-甲服' and t5.offset==0)
    choose(90);renderFrame(.05);assert(markFrame.shown and barFrame.labels[1].text=='容器甲-甲服' and t5.offset==1)
    t5.FontStringContainer=savedContainer

    -- RB -> ChatFrame6 (custom tab with secret-anchored rows: leading-edge arrow on rank 1, scrolling rank 2 clears secret below!)
    selectTab(4);poll(.016)
    assert(t6.allowed and not markFrame.shown);choose(90);renderFrame(.05)
    assert(barFrame.labels[1].text=='受限新-甲服' and markFrame.shown)
    choose(90);renderFrame(.05);renderFrame(.05)
    assert(barFrame.labels[1].text=='受限旧-甲服' and t6.offset==1 and markFrame.shown and near(markFrame.point[5],165))
    -- Combat log: its message viewport is shorter, but the title is still
    -- on the shared dock. The filter strip and title can settle separately.
    local filters,tab=widget(),_G[tabName(5)]
    t7.CombatLogQuickButtonFrame=filters
    filters.scale=1.2
    function filters:GetTop()return 162 end
    selectTab(5);poll(.016)
    assert(near(barFrame.point[5],162*1.5+32),'allow for filters while the dock is laying out')
    dock.GetTop=function()return 224 end
    dock.GetEffectiveScale=function()return 1 end
    renderFrame(.05);assert(near(barFrame.point[5],224/.8+6))
    tab.GetTop=function()return 234 end
    renderFrame(.05);assert(near(barFrame.point[5],234/.8+6),'follow moved title without moving the marker')
    tab.GetTop=nil;dock.GetTop=nil;filters:Hide()
    renderFrame(.05);assert(near(barFrame.point[5],160*1.5+32),'use shared primary height during handoff')
    choose(90);assert(not markFrame.shown and not B.Speaker() and padLive() and t7.allowed)
    assert(not barFrame.note.text:find('编辑') and barFrame.note.text:find('最新'))
    tap('PADDUP');assert(not padBinds.PAD1)
    tap('PADDDOWN');assert(padBinds.PAD1);tap('PAD2')
    t7:push(nil,nil,'COMBAT_LOG_EVENT_UNFILTERED');renderFrame(.05)
    assert(not B.Speaker() and padLive() and t7.allowed and not markFrame.shown)
    choose(90);assert(markFrame.shown and not B.Speaker() and not t7.allowed)
    shared=true;selectTab(1);poll();selectTab(2);poll(.016)
    assert(B.Frame()==t4 and padLive());selectTab(1);poll(.016);shared=false
    assert(B.Frame()==t1 and padLive());hints()
    menu=true;poll(.016);assert(not B.Active() and not next(padBinds));menu=false
    -- Undocked user-created custom tab (not in GENERAL_CHAT_DOCK, own coordinates): shows arrow & browses properly!
    local undocked=makeChat(8,{left=600,top=400,bottom=260})
    undocked.editBox=setmetatable({chatFrame=undocked,focused=true,text='浮窗草稿',kind='SAY',tell=''},{__index=edit})
    undocked:push('浮窗甲',501);undocked:push('浮窗乙',502);undocked:render()
    t1.editBox.focused=false;ACTIVE_CHAT_EDIT_BOX=undocked.editBox;poll()
    assert(undocked.allowed and not markFrame.shown);choose(90)
    assert(B.Active() and markFrame.shown and barFrame.labels[1].text=='浮窗乙-甲服')
    assert(near(markFrame.point[4],897.5) and near(markFrame.point[5],405))
    choose(90);undocked:render();poll(.05);assert(markFrame.shown and barFrame.labels[1].text=='浮窗甲-甲服')
    undocked.editBox.focused=false;poll(.016);assert(not w.stickEnabled and not B.Active() and undocked.allowed and undocked.navInfo.currentScrollFrame==undocked)
    GamepadScrollBarHint=oldScroll
    for i,t in ipairs(tabs)do assert(t.editBox.text=='草稿'..i and t.editBox.tell=='对象'..i);_G[tabName(i)]=nil end
    assert(direct==0 and not next(padBinds))
    GENERAL_CHAT_DOCK,ACTIVE_CHAT_EDIT_BOX,ChatFrameUtil,C_GamePad=oldDock,oldEdit,oldChat,oldPad
    SmartNavigation,hooksecurefunc,issecretvalue=oldNav,oldHook,oldSecret
    print('PASS: native dock handoff, combat log title clearance, custom/empty/shared/undocked chat, scroll and focus')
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
    event('PLAYER_LEAVING_WORLD');disabled();assert(not next(padBinds) and clears>0 and unsafe==0)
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
assert(loadfile('tests/links.lua'))(addon,methods,frames,edit,favorite,poll,click,widget,calls,
    function()return next(padBinds) end,clearRow)
assert(loadfile('tests/settings.lua'))(addon,frames,edit,poll,button,stick,widget)
menu.test()
