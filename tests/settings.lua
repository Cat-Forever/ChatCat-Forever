-- Drive the actual settings scripts after Chat Links. No override bindings,
-- SmartNavigation focus changes or chat sends are needed for the editor.
local addon,frames,chat,poll,button,stick,widget=...
local window,db=addon.settingsWindow,addon.db
window:Hide()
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
addon.OpenFavoriteSettings();poll()
assert(window.buttons and window.stickEnabled and footer.shown and cursor.shown and not addon.Browse.Active())
assert(window.scale*(window.height+88)<=600)
at(ChatCatEnableChatLinks)
press('PADSYSTEM');assert(window.propagate)
assert(not window.scripts.OnGamePadStick(window,'Camera') and not window.propagate)
assert(window.scripts.OnGamePadStick(window,'Movement') and window.propagate)
press('PADLSTICK');assert(window.propagate);at(ChatCatEnableChatLinks)
press(LB);press(RB);at(ChatCatEnableChatLinks)
press(RT);at(ChatCatFavorite7Name)
down(D);at(ChatCatFavorite8Name);tick(.25);at(ChatCatFavorite8Name);tick(.16);at(ChatCatFavorite1Name)
up(D);axis=1;tick(.09);axis=0;at(ChatCatFavorite8Name)
press(LT);at(ChatCatEnableChatLinks)
down(D);GamepadRadial:Show();tick();assert(not window.buttons and not window.stickEnabled)
GamepadRadial:Hide();tick(.6);at(ChatCatFavorite7Name);assert(window.buttons)
GameMenuFrame=widget();tick();assert(not window.buttons);GameMenuFrame=nil;tick()
press(B);assert(not window.shown and not window.buttons and not window.stickEnabled)
print('PASS: single-page editor, list, prompts, no tabs, repeat, stick, B to close and menu handoff')

addon.OpenFavoriteSettings();at(ChatCatEnableChatLinks)
press(D);at(ChatCatFavorite7Name);press(A);assert(ChatCatFavorite7Name.focus)
ChatCatFavorite7Name:SetText('集合');press(D);press(LB);at(ChatCatFavorite7Name)
press(B);assert(not ChatCatFavorite7Name.focus and window.shown)
press(R);press(A);assert(ChatCatFavorite7Text.focus)
ChatCatFavorite7Text:SetText('到门口了');press(A);assert(not ChatCatFavorite7Text.focus)
press(R);press(A);assert(ChatCatFavorite7Direct:GetChecked())
press(D);at(ChatCatFavorite8Text) -- locked Direct column
press(R);assert(cursor.point[2].text=='清除');press(L);press(D);at(ChatCatFavorite1Text)
press(LB);press(RB);at(ChatCatFavorite1Text);press(LT);at(ChatCatEnableChatLinks)
assert(ChatCatFavorite7Text:GetText()=='到门口了' and not db.favorites[7])
press(A);assert(not ChatCatEnableChatLinks:GetChecked() and db.chatLinksEnabled)
press(RT);press(D);press(D);at(ChatCatFavorite1Name)
press(RT);at(button('清空链接记录'))
local history=#addon.Links.GetLinks();assert(history>0)
down(A);down(A);tick(.5);up(A);assert(#addon.Links.GetLinks()==history)
press(RT);at(button('保存常用项'));press(A)
assert(not db.chatLinksEnabled and db.favorites[7].text=='到门口了' and db.favorites[7].direct)
press(B);assert(not ChatCatFavoritesPane:IsVisible() and not window.shown)
addon.OpenFavoriteSettings();press(A);press(RT);press(A);ChatCatFavorite7Name:SetText('未保存')
combat=true;window.scripts.OnEvent(window,'PLAYER_REGEN_DISABLED')
assert(not window.shown and not ChatCatFavorite7Name.focus and chat.text==draft)
addon.OpenSettings();assert(not window.shown)
combat=false;window.scripts.OnEvent(window,'PLAYER_REGEN_ENABLED');assert(not window.buttons and not window.stickEnabled)
addon.OpenFavoriteSettings();assert(ChatCatFavorite7Name:GetText()=='集合' and not ChatCatEnableChatLinks:GetChecked())
window.CloseButton:Click();assert(not window.shown and not window.buttons)
print('PASS: favorite grid, edit/exit, five rows, forced checkbox, draft isolation, single press, save, cancel and combat')
