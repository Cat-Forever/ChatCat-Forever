-- Sandbox both Social UI implementations, using the actual contact resolver.
local addonName,widget,frames=...
local env=setmetatable({}, {__index=_G});env._G=env
setfenv(1,env)
local app={db={}}
local nativeCreate=CreateFrame
InputPromptMixin,InputIconTextureMixin={},{}
function CreateFrame(kind,id,parent,template)
    local f=nativeCreate(kind,nil,parent,template)
    f.parent=parent
    if id then _G[id]=f end
    return f
end
local function load(file) setfenv(assert(loadfile(file)),env)(addonName,app) end
local function hook(self,event,fn)self:SetScript(event,fn)end
function hooksecurefunc(t,k,f)
    if type(t)=='string' then t,k,f=_G,t,k end
    local orig=assert(t[k],k)
    t[k]=function(...) local result=orig(...);f(...);return result end
end
local function panel()
    local pane=widget();pane:Hide();pane.ScrollBox=widget();pane.HookScript=hook
    return pane
end
local manager={isUIFocused=true,GetActiveFrame=function(s)return s.active end}
GamepadMode={FrameControlsManager=manager}
local locked,menu,combat,otherFocus,full,can,inGroup=false,false,false,false,false,true,false
function InCombatLockdown()return combat end
C_ChatInfo={InChatMessagingLockdown=function()return locked end}
Menu={GetManager=function()return {IsAnyMenuOpen=function()return menu end}end}
local box={draft='保留草稿',cursor=3}
function box:HasFocus()return self.focus end
function box:GetText()return self.draft end
function box:GetCursorPosition()return self.cursor end
function box:GetTellTarget()return self.target end
function box:GetChatType()return self.kind end
function box:SetChatType(k)self.kind=k end
function box:SetTellTarget(t)self.target=t end
function box:UpdateHeader()end
function GetCurrentKeyBoardFocus()return otherFocus or (box.focus and box) end
ACTIVE_CHAT_EDIT_BOX=box
ChatFrameUtil={GetActiveWindow=function()return box.focus and box end,ChooseBoxForSend=function()return box end}
function ChatFrameUtil.OpenChat()box.focus=true;box.kind='SAY';box.target=nil end
local native,unsafe=false,0
function ChatFrameUtil.SendTell(who)
    if not native then unsafe=unsafe+1 end
    box.focus=true;box.kind='WHISPER';box.target=who
end
function ChatFrameUtil.SendBNetTell(who)
    if not (native or box.focus) then unsafe=unsafe+1 end
    box.focus=true;box.kind='BN_WHISPER';box.target=who
end
local friend={name='青枫 归舟',guid='Player-1',connected=true}
local account={accountName='晚风',battleTag='晚风#1234',bnetAccountID=51,gameAccountInfo={isOnline=true}}
local game={clientProgram='WoW',isOnline=true,isInCurrentRegion=true,hasRealmInfo=true,wowProjectID=9,gameAccountID=77,playerGuid='Player-2'}
local games,title,valid=1,nil,true
local isSelf,inviteKind=false,'INVITE'
function BNIsSelf()return isSelf end
function GetDisplayedInviteType()return inviteKind end
WOW_PROJECT_ID=9;BNET_CLIENT_WOW='WoW'
function BNGetNumFriends()return 1 end
function BNGetFriendIndex(uid)return uid==51 and 1 or nil end
function BNet_GetBNetIDAccount(who)return who=='晚风' and 51 or nil end
function CanGroupWithAccount()return valid end
C_BattleNet={GetFriendAccountInfo=function(i)if i==1 then return account end end,
    GetDefaultTitleWhisperTarget=function()return title end,
    GetFriendNumGameAccounts=function()return games end,GetFriendGameAccountInfo=function()return game end}
C_FriendList={GetFriendInfoByIndex=function(i)if i==2 then return friend end end}
local invitations={}
C_PartyInfo={CanInvite=function()return can end,IsPartyFull=function()return full end,
    IsGUIDInGroup=function()return inGroup end,
    InviteUnit=function(name)invitations[#invitations+1]='wow:'..name end}
function C_BattleNet.InviteFriend(id)invitations[#invitations+1]='bn:'..id end
local held,style,fail={},'Letters',false
local keys={PAD3=2,PAD4=3}
C_GamePad={ButtonBindingToIndex=function(k)return keys[k]end,
    GetDeviceMappedState=function()return {labelStyle=style,buttons=held}end}
InputDeviceIconSetManager={GetActiveInputDeviceIconSet=function()return style end}
InputIconTextureSetUtility={GetNormalActiveInputIconButtonTexture=function(k)return style..'-'..k end}
local mapped,drivers={},{}
local function bind(owner,priority,key,target)
    if not keys[key] or mapped[key] or not priority or combat then unsafe=unsafe+1;error('unexpected binding') end
    if fail and next(mapped) then error('cannot bind Y') end
    mapped[key]={owner=owner,target=target}
end
function SetOverrideBindingClick(owner,priority,key,id,button)
    assert(button=='LeftButton');bind(owner,priority,key,assert(_G[id]))
end
function SetOverrideBinding(owner,priority,key,action)assert(action=='OPENCHAT');bind(owner,priority,key,action)end
function ClearOverrideBindings(owner)
    assert(not combat)
    for key,v in pairs(mapped)do if v.owner==owner then mapped[key]=nil end end
end
function RegisterStateDriver(owner,state,values)
    assert(state=='combat' and values=='[combat] combat; idle')
    drivers[owner]=assert(loadstring('return function(self,newstate) '..owner['_onstate-combat']..' end'))()
    function owner:ClearBindings()assert(combat);mapped={}end
end
local function fire(key,down)
    local target=assert(mapped[key]).target
    held[keys[key]+1]=down
    if target=='OPENCHAT' then
        if down then ChatFrameUtil.OpenChat(nil) end
    elseif target==FriendsFrameSendMessageButton then
        if not down then
            native=true
            FriendsFrameSendMessageButton_OnClick(target)
            native=false
            target.scripts.OnClick(target,'LeftButton')
        end
    else target.scripts.OnClick(target,'LeftButton',down) end
end
local function press(key)
    local old=mapped[key];fire(key,true)
    if mapped[key]==old then fire(key,false) else held[keys[key]+1]=false end
end
local function tick(w) if w.scripts.OnUpdate then w.scripts.OnUpdate(w,.1) end end
local function event(w,e,...)assert(w.events[e]);w.scripts.OnEvent(w,e,...)end
local function inactive(plate)assert(not plate.shown and not next(mapped))end
local function shown(plate,parent,who,x,y)
    assert(plate.shown and plate.point[1]=='TOP' and plate.point[2]==parent and plate.point[3]=='BOTTOM')
    assert(plate.point[4]==0 and plate.point[5]==-6 and plate.height==64)
    assert(plate.textures[1].atlas=='gamepad-footer-slot-bg' and plate.textures[2].atlas=='gamepad-footer-slot-frameneutral')
    assert(plate.labels[1].text==who,plate.labels[1].text)
    assert(mapped[x] and not mapped.PAD2 and not mapped.PADLTRIGGER and not mapped.PADRTRIGGER)
    local p,q=plate.prompts[1],plate.prompts[2]
    assert(p.shown and p.key==x and p.text=='密语好友')
    local row=p.width+15+(y and q.width or plate.note:GetStringWidth())
    assert(plate.caption.point[1]=='TOP' and plate.caption.point[4]==0 and plate.caption.point[5]<0)
    assert(plate.width==math.max(row,plate.caption:GetStringWidth())+20)
    assert(p.point[3]=='BOTTOM' and p.point[4]==-row/2 and p.point[5]==22)
    if y then assert(mapped[y] and q.shown and q.key==y and q.text=='组队邀请' and not plate.note.shown)
    else assert(not mapped[x=='PAD3' and 'PAD4' or 'PAD3'] and not q.shown and plate.note.shown and plate.note.text:find('暂不可邀请')) end
end
load('Locale.lua');load('Core.lua');load('Browse.lua')
app.Browse.WatchFriends();local loader=frames[#frames]
assert(loader.events.ADDON_LOADED)
FRIENDS_BUTTON_TYPE_WOW,FRIENDS_BUTTON_TYPE_BNET,FRIEND_TAB_FRIENDS=3,2,1
FriendsFrame=widget();FriendsFrame.selectedTab=1;FriendsFrame.IgnoreListWindow=widget();FriendsFrame.IgnoreListWindow:Hide()
FriendsListFrame=panel();FriendsFrameSendMessageButton=widget()
local send=FriendsFrameSendMessageButton;send.HookScript=hook;send.enabled=true
function send:GetName()return 'FriendsFrameSendMessageButton' end
function send:IsEnabled()return self.enabled end
function FriendsFrame_SelectFriend(kind,id)FriendsFrame.selectedFriendType=kind;FriendsFrame.selectedFriend=id end
function FriendsFrameSendMessageButton_OnClick()
    if FriendsFrame.selectedFriendType==3 then ChatFrameUtil.SendTell(friend.name)
    else ChatFrameUtil.SendBNetTell(account.accountName) end
end
event(loader,'ADDON_LOADED','Blizzard_FriendsFrame')
local plate,watch=frames[#frames-1],frames[#frames]
manager.active=FriendsFrame; FriendsListFrame:Show()
assert(plate.shown and not next(mapped) and plate.labels[2].text:find('请选择'))
held[3]=true;FriendsFrame_SelectFriend(3,2);inactive(plate);held[3]=false;tick(watch)
shown(plate,FriendsFrame,friend.name,'PAD3','PAD4');assert(mapped.PAD3.target==send)
app.SetLanguage('enUS');tick(watch)
assert(plate.prompts[1].text=='Whisper friend' and plate.prompts[2].text=='Invite to group' and plate.labels[1].text==friend.name)
app.SetLanguage('AUTO');tick(watch);shown(plate,FriendsFrame,friend.name,'PAD3','PAD4')
press('PAD3');assert(box.target==friend.name and box.kind=='WHISPER');inactive(plate)
box.focus=false;tick(watch);fire('PAD4',true);fire('PAD4',true);fire('PAD4',false)
assert(#invitations==1 and invitations[1]=='wow:青枫 归舟')
friend.name='另一 玩家';press('PAD4');assert(#invitations==1);tick(watch);shown(plate,FriendsFrame,friend.name,'PAD3','PAD4')
friend.connected=false;event(watch,'FRIENDLIST_UPDATE');assert(not next(mapped) and plate.labels[2].text=='好友离线')
friend.connected=true;FriendsFrame_SelectFriend(2,1);press('PAD3');assert(box.kind=='BN_WHISPER' and box.target==account.accountName);inactive(plate)
box.focus=false;tick(watch);press('PAD4');assert(invitations[2]=='bn:77')
games=2;press('PAD4');assert(#invitations==2);tick(watch);shown(plate,FriendsFrame,account.battleTag,'PAD3')
games=1;full=true;event(watch,'GROUP_ROSTER_UPDATE');shown(plate,FriendsFrame,account.battleTag,'PAD3')
full=false;can=false;event(watch,'GROUP_ROSTER_UPDATE');assert(not mapped.PAD4)
can=true;inGroup=true;event(watch,'GROUP_ROSTER_UPDATE');assert(not mapped.PAD4)
inGroup=false;valid=false;event(watch,'BN_FRIEND_INFO_CHANGED');assert(not mapped.PAD4)
valid=true;event(watch,'BN_FRIEND_INFO_CHANGED');assert(mapped.PAD4)
inviteKind='REQUEST_INVITE';event(watch,'GROUP_ROSTER_UPDATE');assert(not mapped.PAD4)
inviteKind='INVITE';isSelf=true;event(watch,'BN_FRIEND_INFO_CHANGED');assert(not next(mapped))
isSelf=false;event(watch,'BN_FRIEND_INFO_CHANGED');assert(mapped.PAD4)
FriendsFrame.IgnoreListWindow:Show();tick(watch);inactive(plate);FriendsFrame.IgnoreListWindow:Hide();tick(watch)
FriendsFrame.selectedTab=2;tick(watch);inactive(plate);FriendsFrame.selectedTab=1;tick(watch)
FriendsListFrame:Hide();inactive(plate);assert(not watch.scripts.OnUpdate)
print('PASS: Friends bottom footer, native character/BN whisper, full-name and game-account invites, stale identity, multi-login and party restrictions')

SocialUITabType={Friends=5};SocialUIFrame=widget();SocialUIFrame.tab=5
function SocialUIFrame:GetSelectedTab()return self.tab end
function SocialUIFrame:GetActiveSideWindowType()return self.side end
local modern=panel();SocialUIFrame.FriendsList=modern;manager.active=SocialUIFrame
local node,changed
SelectionBehaviorMixin={Event={OnSelectionChanged='selection'}}
modern.selectionBehavior={GetFirstSelectedElementData=function()return node end,
    RegisterCallback=function(_,kind,fn)assert(kind=='selection');changed=fn end}
function modern:Refresh()node=nil end
local function choose(uid)
    local data={friendIndex=1,accountInfo={bnetAccountID=uid}}
    node={GetData=function()return data end};changed()
end
event(loader,'ADDON_LOADED','Blizzard_SocialUI');assert(not loader.events.ADDON_LOADED)
plate,watch=frames[#frames-1],frames[#frames];modern:Show();assert(not next(mapped))
choose(999);assert(not next(mapped));choose(51)
game.wowProjectID=8;event(watch,'BN_FRIEND_INFO_CHANGED');assert(not mapped.PAD4 and mapped.PAD3)
game.wowProjectID=9;event(watch,'BN_FRIEND_INFO_CHANGED');assert(mapped.PAD4)
for _,s in ipairs({'Letters','Shapes','Reverse'}) do
    style=s;event(watch,'GAME_PAD_ACTIVE_CHANGED')
    local x,y='PAD3','PAD4';if s=='Reverse' then x,y=y,x end
    shown(plate,SocialUIFrame,account.battleTag,x,y)
    press(x);assert(box.kind=='BN_WHISPER' and box.target=='晚风' and box.draft=='保留草稿');inactive(plate)
    box.focus=false;tick(watch);press(y);assert(invitations[#invitations]=='bn:77')
end
assert(#invitations==5)
ChatFrameUtil.OpenChat(nil);assert(box.kind=='SAY' and not box.target);tick(watch);inactive(plate)
box.focus=false;tick(watch);title='夏月 青山';event(watch,'BN_FRIEND_INFO_CHANGED');press('PAD4')
assert(box.kind=='WHISPER' and box.target==title);box.focus=false;tick(watch)
account.bnetAccountID=55;press('PAD3');assert(#invitations==5 and not next(mapped))
account.bnetAccountID=51;choose(51);modern:Refresh();assert(not next(mapped));choose(51)
SocialUIFrame.side=1;tick(watch);inactive(plate);SocialUIFrame.side=nil;tick(watch)
otherFocus=true;tick(watch);inactive(plate);otherFocus=false;tick(watch)
menu=true;tick(watch);inactive(plate);menu=false;tick(watch)
locked=true;tick(watch);inactive(plate);locked=false;tick(watch)
manager.active=widget();tick(watch);inactive(plate);manager.active=SocialUIFrame;tick(watch)
local pad=mapped.PAD3.owner;combat=true;drivers[pad](pad,'combat');event(watch,'PLAYER_REGEN_DISABLED');inactive(plate)
combat=false;event(watch,'PLAYER_REGEN_ENABLED');shown(plate,SocialUIFrame,title,'PAD4','PAD3')
modern:Hide();inactive(plate);fail=true;modern:Show();assert(not next(mapped));fail=false;choose(51)
shown(plate,SocialUIFrame,title,'PAD4','PAD3');modern:Hide();inactive(plate)
assert(unsafe==0 and not watch.scripts.OnUpdate)
print('PASS: SocialUI native OPENCHAT + selected card, title / BN whisper, X/Y on 3 layouts, normal Enter unaffected, focus, combat and cleanup')
