-- Run last: exercise the integrated ChatCat wheel and the lazy link browser
-- using synthetic chat events and native-control stubs. No actual messages.
local addon,methods,frames,box,choose,poll,page,click,widget,calls,bound,button,stick,label,clearRow=...
local links=addon.Links
local clock=700
function time()return clock end
function GetTime()return clock end
function wipe(t)for k in pairs(t)do t[k]=nil end end
function Ambiguate(name)return name end
function IsModifiedClick()return false end
function PlaySound()end
SOUNDKIT={IG_CHARACTER_INFO_TAB=1}
UIParent:SetSize(1600,960)
GamepadRadial:Hide()
UISpecialFrames={}
local oldCreate=CreateFrame
function CreateFrame(kind,id,parent,template)
    local f=oldCreate(kind,id,parent,template)
    f.type,f.id,f.parent=kind,id,parent
    return f
end
function methods:GetName()return self.id end
function methods:GetLeft()return 16 end
function methods:GetRight()return 720 end
function methods:GetTop()return UIParent:GetHeight()-116 end
function methods:SetClampedToScreen(flag)self.clamped=flag end
function methods:GetHeight()return self.height or 480 end
function methods:GetStringHeight()return 14 end
function methods:GetWidth()return self.width or 260 end
function methods:EnableGamePadButton(flag)self.buttons=flag end
function methods:SetPropagateKeyboardInput(flag)self.propagate=flag end
function methods:GetPropagateKeyboardInput()return self.propagate end
function methods:CreateAnimationGroup()return widget()end
function methods:CreateAnimation()return widget()end
function methods:TryOn(link)self.preview=link end
function methods:SetHyperlink(data)self.link=data end
function methods:NumLines()return 1 end
function methods:SetInventoryItem()return true end
function methods:SetTitle(text)self.title=text end
for key in ('SetLooping SetOrder SetSmoothing Stop Play SetTarget SetOffset SetDuration SetOwner SetFacing SetUnit Dress AddLine SetBackdrop EnableMouseWheel SetPortraitToAsset'):gmatch('%S+')do
    methods[key]=function()end
end
C_XMLUtil={GetTemplateInfo=function()return true end}
C_Item={GetItemIconByID=function(id)return id end,GetItemInfoInstant=function()return 1,2,3,'INVTYPE_HEAD' end,
    IsDressableItemByID=function(link)return link:find('item:10:',1,true)~=nil end}
local channelName,whisper='综合 - 暴风城','云舟 轻羽'
function GetChannelList()return 7,channelName,false end
function IsInGroup()return false end
function IsInRaid()return false end
function IsInGuild()return false end
ChatFrameUtil={GetLastTellTarget=function() return whisper end}
local sent={}
C_ChatInfo={SendChatMessage=function(text,kind,_,target)sent[#sent+1]={text,kind,target} end}
local source
for _,f in ipairs(frames)do if f.events.CHAT_MSG_LOOT then source=f end end
local function event(e,...)
    assert(source and source.events[e]);source.scripts.OnEvent(source,e,...)
end
local function caption(frame,part)
    for _,f in ipairs(frame.labels or {})do
        if f.shown and f:GetText():find(part,1,true) then return true end
    end
    return false
end
local function childrenWith(parent,part)
    for _,f in ipairs(frames)do if f.parent==parent and caption(f,part) then return f end end
end
local item='|cffa335ee|Hitem:10:1|h[星辰]|h|r'
local quest='|Hquest:20|h[启程]|h'
local trade='|Htrade:Player-1:30|h[锻造]|h'
local public='|cnIQ2:|Hitem:14|h[草药]|h|r'
function issecretvalue(v)return v=='secret'..item end
links.ClearLinks()
event('CHAT_MSG_SAY','secret'..item,'玩家')
event('CHAT_MSG_SAY','|Hplayer:No|h[No]|h |Hurl:example|h[URL]|h','玩家')
assert(#links.GetLinks()==0)
event('CHAT_MSG_CHANNEL','正文'..item..quest..item,'小白',nil,'1. 综合')
assert(#links.GetLinks()==2 and links.GetLinks()[2].link==item and links.GetLinks()[2].public)
event('CHAT_MSG_GUILD',item,'玩家')
assert(links.GetLinks()[1].count==2 and not links.GetLinks()[1].public)
event('CHAT_MSG_BN_WHISPER',trade,'Private account name')
assert(not links.GetLinks()[1].sender and links.GetLinks()[1].category=='Professions')
event('CHAT_MSG_LOOT','You receive loot: |cff9d9d9d|Hitem:11|h[Junk]|h|r.')
assert(#links.GetLinks('loot')==0)
event('CHAT_MSG_LOOT','You receive loot: '..item..'.')
event('CHAT_MSG_TRADESKILLS','You create '..public..'.')
assert(links.GetLinks('loot')[1].link==item and links.GetLinks('crafted')[1].link==public)
event('CHAT_MSG_CHANNEL',public,'玩家',nil,'7. 综合')
assert(links.GetLinks()[1].link==public and not links.menu)
assert(links.history==GamepadChatWheelDB.links and not ControllerCompanionDB)
print('PASS: Chat Links event capture, filtering, color, deduplication, private data, loot and crafting')

box.text,box.kind,box.tell,box.focused,box.cursor='leftRIGHT','WHISPER','原对象',true,4
function box:Insert(value)
    self.text=self.text:sub(1,self.cursor)..value..self.text:sub(self.cursor+1)
    self.cursor=self.cursor+#value
end
ACTIVE_CHAT_EDIT_BOX=box
local function open()
    poll();assert(addon.wheel.shown and bound());page();choose(90)
    assert(links.IsOpen() and not addon.wheel.shown and not bound() and box.focused)
    poll();assert(not addon.wheel.shown and links.IsOpen())
end
local function down(key)links.menu.scripts.OnGamePadButtonDown(links.menu,key)end
local function up(key)links.menu.scripts.OnGamePadButtonUp(links.menu,key)end
local function press(key)down(key);up(key) end
local function tick()links.menu.scripts.OnUpdate(links.menu,.1)end
open()
local m,picker=ChatCatLinksMenu,ChatCatLinksTarget
assert(m and m.buttons and m.title=='聊天链接' and caption(m,'ControllerCompanion'))
assert(childrenWith(m,'拾取') and childrenWith(m,'专业') and childrenWith(m,'制作'))
assert(ChatCatLinksTooltip.link=='item:14')
press('PAD4');assert(ChatCatLinksTooltip.text==trade)
press('PADRSHOULDER');assert(ChatCatLinksTooltip.link=='item:10:1' and ChatCatLinksCompare1.shown)
assert(loadfile('tests/link_layout.lua'))(m,press,tick)
press('PAD3');assert(ChatCatLinksTryOn.shown);press('PAD3');assert(not ChatCatLinksTryOn.shown)
press('PAD4');press('PADRSHOULDER');assert(ChatCatLinksTooltip.link=='quest:20')
press('PADRSHOULDER');assert(ChatCatLinksTooltip.text==trade)
press('PADRSHOULDER');assert(ChatCatLinksTooltip.link=='item:10:1')
press('PADRSHOULDER');assert(ChatCatLinksTooltip.link=='item:14')
press('PADRSHOULDER');press('PADLSHOULDER');press('PADRSHOULDER')
addon.SetLanguage('enUS')
assert(m.title=='Chat Links' and caption(m,'ControllerCompanion') and childrenWith(m,'Professions'))
down('PAD1');down('PAD1');up('PAD1')
assert(picker.shown and childrenWith(picker,'Insert into draft') and #sent==0 and box.text=='leftRIGHT')
event('CHAT_MSG_SAY',quest,'新消息')
press('PAD1');assert(not m.shown and not picker.shown and #sent==0)
assert(box.text=='left'..public..'RIGHT' and box.tell=='原对象' and box.kind=='WHISPER')
local draft=box.text
open();addon.SetLanguage('AUTO');assert(m.title=='聊天链接')
press('PAD1');press('PADDDOWN');press('PAD1')
assert(#sent==1 and sent[1][1]==public and sent[1][2]=='SAY' and box.text==draft)
press('PAD1');press('PADDDOWN');whisper='另一 角色';press('PAD1')
assert(#sent==1 and calls.error:find('已变化'))
press('PAD1');press('PADDDOWN');press('PADDDOWN');channelName='交易';press('PAD1')
assert(#sent==1 and calls.error:find('已变化'))
press('PAD1');press('PADDDOWN');press('PADDDOWN');press('PAD1')
assert(#sent==2 and sent[2][2]=='CHANNEL' and sent[2][3]==7 and box.text==draft)
press('PAD1');press('PAD2');assert(m.shown and not picker.shown);press('PAD2');assert(not m.shown)
open();press('PAD1');function box:GetMaxBytes()return #self.text end
press('PAD1');assert(m.shown and box.text==draft and calls.error:find('无法插入') and #sent==2)
box.GetMaxBytes=nil
ChatFrameUtil.GetLastTellTarget=function()return 'AccountName','BN_WHISPER' end
press('PAD1');assert(not childrenWith(picker,'AccountName'));press('PAD2');press('PAD2')
open();box.focused=false;tick();assert(not links.IsOpen());box.focused=true
open();event('PLAYER_REGEN_DISABLED');assert(not m.shown and not picker.shown and not ChatCatLinksTooltip.shown)
print('PASS: top slot, translated UI and credit, six tabs, preview, stable selection, cursor insertion, stale targets, explicit send and cleanup')

for i=1,220 do
    local link='|Hitem:'..i..'|h[Thing]|h'
    event('CHAT_MSG_PARTY',link,'Tester');event('CHAT_MSG_LOOT','You receive loot: '..link..'.')
end
assert(#links.GetLinks()==200 and #links.GetLinks('loot')==100 and links.GetLinks()[1].data=='item:220')
open();assert(ChatCatLinksTooltip.link=='item:220')
local pad=C_GamePad
C_GamePad={GetDeviceMappedState=function()return {sticks={{x=0,y=-1}}} end,
    StickIndexToConfigName=function(i)assert(i==0);return 'Right' end}
tick();assert(ChatCatLinksTooltip.link=='item:218')
C_GamePad=pad
press('PADDUP');assert(ChatCatLinksTooltip.link=='item:219')
press('PAD1');event('CHAT_MSG_PARTY','|Hitem:219|h[Changed]|h','Other')
assert(not picker.shown and #sent==2 and box.text==draft)
press('PAD2')
addon.OpenFavoriteSettings();click('清空链接记录');assert(#links.GetLinks()==200)
click('清空链接记录');assert(#links.GetLinks()==0 and #links.GetLinks('loot')==0 and #links.GetLinks('crafted')==0)
click('取回原正上项');assert(ChatCatFavorite7Text:GetText()=='嗨' and not ChatCatFavorite7Direct:GetChecked())
click('保存常用项');assert(not addon.db.favorites[1] and addon.db.favorites[7].text=='嗨')
addon.settingsWindow:Hide();assert(not ControllerCompanionLinksMenu)
print('PASS: bounded independent history, explicit clearing and restoring the old top favorite')

local toggle = ChatCatEnableChatLinks
local top = ChatCatFavorite1Name.point[2]
local function enable(flag)
    toggle:SetChecked(flag)
    toggle.scripts.OnClick(toggle)
    assert(top.shown==not flag)
end
event('CHAT_MSG_PARTY',item,'Tester')
addon.OpenFavoriteSettings()
assert(toggle:GetChecked() and not top.shown and caption(ChatCatFavoritesPane,'常用项  1/4'))
enable(false)
ChatCatFavorite1Name:SetText('新项');ChatCatFavorite1Text:SetText('一')
enable(true);enable(false);assert(ChatCatFavorite1Text:GetText()=='一')
click('取消并关闭');addon.OpenFavoriteSettings()
assert(toggle:GetChecked() and not top.shown and ChatCatFavorite1Name:GetText()=='')
enable(false);ChatCatFavorite1Name:SetText('集合');click('保存常用项')
assert(addon.db.chatLinksEnabled and source.events.CHAT_MSG_PARTY and not addon.db.favorites[1])
ChatCatFavorite1Text:SetText('到门口了');click('保存并预览常用页')
assert(not addon.db.chatLinksEnabled and caption(ChatCatFavoritesPane,'常用项  2/5') and not next(source.events))
assert(label('集合') and not label('聊天链接'))
source.scripts.OnEvent(source,'CHAT_MSG_PARTY',quest,'Tester')
assert(#links.GetLinks()==1 and links.GetLinks()[1].link==item)
choose(90);assert(box.text==draft and #sent==2 and not links.IsOpen())
addon.settingsWindow:Hide();box.text='草稿';poll();page();choose(90)
assert(box.text=='草稿到门口了' and not links.IsOpen() and label('聊天频道'))
links.Open(box);assert(not links.IsOpen())

-- A toggle never reuses an armed stick gesture, or erases a hidden row.
page();stick(90);addon.OpenFavoriteSettings()
assert(not addon.wheel.shown and not bound());addon.PreviewFavorites()
ChatCatFavorite1Direct:SetChecked(true);click('保存常用项')
local oldTop=addon.Favorites.List()[1];assert(oldTop.direct)
enable(true);click('保存常用项');stick(0,0)
assert(not links.IsOpen() and label('聊天链接') and not label('集合') and #sent==2)
assert(source.events.CHAT_MSG_PARTY and source.events.CHAT_MSG_LOOT and source.events.CHAT_MSG_TRADESKILLS)
assert(addon.db.favorites[1].direct and caption(ChatCatFavoritesPane,'常用项  1/4'))
addon.Favorites.Use(1,oldTop,box);assert(#sent==2)
click('保存常用项');enable(false)
assert(ChatCatFavorite1Direct:GetChecked() and ChatCatFavorite1Text:GetText()=='到门口了')
clearRow(1);click('保存常用项');assert(caption(ChatCatFavoritesPane,'常用项  1/5') and not label('聊天链接'))
choose(90);assert(not links.IsOpen() and #sent==2 and not addon.db.favorites[1])
addon.SetLanguage('enUS');assert(caption(ChatCatFavoritesPane,'Favorites  1/5') and caption(top,'Up'))
enable(true);click('Save Favorites');assert(label('Chat Links') and caption(ChatCatFavoritesPane,'Favorites  1/4'))
addon.settingsWindow:Hide();poll();page();choose(90);assert(links.IsOpen())
addon.OpenFavoriteSettings();enable(false);click('Save Favorites')
assert(not links.IsOpen() and not next(source.events) and #links.GetLinks()==1)
print('PASS: Chat Links defaults on, staged toggle, validation/cancel, 4/5 slots, draft and direct safety, history pause and resume')
