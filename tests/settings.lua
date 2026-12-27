-- Drive the actual settings scripts after Chat Links. No override bindings,
-- SmartNavigation focus changes or chat sends are needed for either tab.
local addon,frames,chat,poll,button,stick,widget=...
local window,db=addon.settingsWindow,addon.db
window:Hide()
addon.SetLanguage('AUTO')
db.autoOpen,db.nativeLayout,db.scale,db.theme=true,true,1,1
assert(addon.Favorites.Save({[8]={label='骰子',text='/roll'}},true))
local draft=chat.text
local combat,axis=false,0
function InCombatLockdown()return combat end
function SetOverrideBindingClick() error('settings must not install bindings') end
C_GamePad={GetDeviceMappedState=function()return {sticks={{x=0,y=axis}}} end,
    StickIndexToConfigName=function(i)if i==0 then return 'Right' end end}
UIParent:SetSize(1024,600)
local panel,cursor,footer
for _,f in ipairs(frames) do
    local first=f.textures[1]
    if f.parent==window and first then
        if first.atlas=='QuestLog-main-background' then panel=f end
        if first.atlas=='gamepad-footer-slot-bg' then footer=f end
    elseif panel and f.parent==panel and first and first.atlas=='gamepad-largecursor-white' then cursor=f end
end
assert(panel and cursor and footer)
local function tick(dt)window.scripts.OnUpdate(window,dt or .016)end
local function down(key)window.scripts.OnGamePadButtonDown(window,key)end
local function up(key)window.scripts.OnGamePadButtonUp(window,key)end
local function press(key)down(key);up(key)end
local function at(frame)assert(cursor.point[2]==frame,'wrong cursor target')end
local A,B='PAD1','PAD2'
local D,U,R,L='PADDDOWN','PADDUP','PADDRIGHT','PADDLEFT'
local RT,LT='PADRTRIGGER','PADLTRIGGER'
local LB,RB='PADLSHOULDER','PADRSHOULDER'
addon.OpenSettings();poll()
assert(window.buttons and window.stickEnabled and footer.shown and cursor.shown and not addon.wheel.shown)
assert(window.scale*(window.height+88)<=600)
at(button('语言：跟随客户端').parent)
press('PADSYSTEM');assert(window.propagate)
press(R);assert(db.language=='enUS' and not window.propagate)
press(L);assert(db.language=='AUTO')
press(D);down(A);down(A);up(A);assert(not db.autoOpen)
press(A);assert(db.autoOpen and not addon.wheel.shown)
press(RT);press(D);at(button('显示 / 隐藏轮盘预览').parent) -- locked settings skipped
press(A);tick();assert(addon.preview and not window.stickEnabled and footer.ignoreParentAlpha)
stick(-90);stick(0,0);assert(chat.text==draft)
press(B);tick();assert(not addon.preview and window.shown and window.stickEnabled and window.alpha==db.guiOpacity)
press(U);press(A);assert(not db.nativeLayout)
press(D);at(ChatCatRange_scale.parent)
down(R);assert(db.scale==1.05);tick(.25);assert(db.scale==1.05);tick(.16);assert(db.scale==1.1)
up(R);tick(.6);assert(db.scale==1.1)
for i=1,18 do press(L) end
assert(db.scale==.6)
axis=-1;tick(.09);axis=0;at(ChatCatRange_opacity.parent)
press(D);press(R);assert(db.theme==2);press(L);assert(db.theme==1)
press(RT);press(D);at(ChatCatRange_minimapGap.parent)
press(LT);press(D);at(ChatCatRange_scale.parent)
down(R);GamepadRadial:Show();tick();assert(not window.buttons and not window.stickEnabled)
GamepadRadial:Hide();tick(.6);assert(db.scale==.65 and window.buttons)
GameMenuFrame=widget();tick();assert(not window.buttons);GameMenuFrame=nil;tick()
press(B);assert(not window.shown and not window.buttons and not window.stickEnabled)
print('PASS: native portrait, list, prompts, controller selection, steps, lockouts, repeat, stick, preview and menu handoff')

addon.OpenFavoriteSettings();at(ChatCatEnableChatLinks)
press(D);at(ChatCatFavorite7Name);press(A);assert(ChatCatFavorite7Name.focus)
ChatCatFavorite7Name:SetText('集合');press(D);press(LB);at(ChatCatFavorite7Name)
press(B);assert(not ChatCatFavorite7Name.focus and window.shown)
press(R);press(A);assert(ChatCatFavorite7Text.focus)
ChatCatFavorite7Text:SetText('到门口了');press(A);assert(not ChatCatFavorite7Text.focus)
press(R);press(A);assert(ChatCatFavorite7Direct:GetChecked())
press(D);at(ChatCatFavorite8Text) -- locked Direct column
press(R);assert(cursor.point[2].text=='清除');press(L);press(D);at(ChatCatFavorite2Text) -- hidden Up slot
press(LB);press(R);press(RB);at(ChatCatEnableChatLinks)
assert(ChatCatFavorite7Text:GetText()=='到门口了' and not db.favorites[7])
press(A);assert(not ChatCatEnableChatLinks:GetChecked() and db.chatLinksEnabled)
press(RT);press(D);press(D);at(ChatCatFavorite1Name)
press(RT);at(button('Clear link history'))
local history=#addon.Links.GetLinks();assert(history>0)
down(A);down(A);tick(.5);up(A);assert(#addon.Links.GetLinks()==history)
press(RT);at(button('Save Favorites'));press(A)
assert(not db.chatLinksEnabled and db.favorites[7].text=='到门口了' and db.favorites[7].direct)
press(R);press(A);tick();assert(addon.preview);press(B);tick();assert(not addon.preview and ChatCatFavoritesPane.shown)
press(B);assert(not ChatCatFavoritesPane.shown and window.shown)
press(RB);press(A);press(RT);press(A);ChatCatFavorite7Name:SetText('未保存')
combat=true;window.scripts.OnEvent(window,'PLAYER_REGEN_DISABLED')
assert(not window.shown and not ChatCatFavorite7Name.focus and chat.text==draft)
addon.OpenSettings();assert(not window.shown)
combat=false;window.scripts.OnEvent(window,'PLAYER_REGEN_ENABLED');assert(not window.buttons and not window.stickEnabled)
addon.OpenFavoriteSettings();assert(ChatCatFavorite7Name:GetText()=='集合' and not ChatCatEnableChatLinks:GetChecked())
window.CloseButton:Click();assert(not window.shown and not window.buttons)
print('PASS: favorite grid, edit/exit, hidden row, forced checkbox, language/tab draft, single press, save, preview, cancel and combat')
