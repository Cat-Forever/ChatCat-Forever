-- Load the real add-on preferences in isolation, as on a fresh login or /reload.
local addonName,widget=...
local function loadClient(locale, saved)
    local host=widget()
    local env=setmetatable({GetLocale=function()return locale end,
        GamepadChatWheelDB=saved,CreateFrame=function()return host end},{__index=_G})
    env._G=env
    local function noop()end
    local app={InitializeMinimap=noop,Browse={WatchFriends=noop},InitializeChat=noop}
    for _,file in ipairs({'Locale.lua','Core.lua','Commands.lua'}) do
        setfenv(assert(loadfile(file)),env)(addonName,app)
    end
    app.Whispers.Listen=noop
    host.scripts.OnEvent(host,'ADDON_LOADED',addonName)
    assert(app.db==saved)
    return app
end

local saved={}
local cn=loadClient('zhCN',saved)
assert(saved.language==nil and cn.locale=='zhCN' and cn.L.Channels=='聊天频道')
assert(saved.chatLinksEnabled==true)
local archived={label='Hi',text='Hello',direct=true}
local upgrade={previousTopFavorite=archived}
loadClient('zhCN',upgrade)
assert(upgrade.chatLinksEnabled and upgrade.favorites[1]==archived and not upgrade.previousTopFavorite)
upgrade.chatLinksEnabled=false
loadClient('enUS',upgrade)
assert(upgrade.chatLinksEnabled==false and upgrade.favorites[1]==archived and archived.direct)
assert(loadClient('zhTW',saved).locale=='zhCN')
assert(loadClient('enGB',saved).locale=='enUS')
assert(loadClient('frFR',saved).locale=='enUS')
local en=loadClient('enUS',saved)
assert(en.locale=='enUS' and en.L.Channels=='Chat Channels')
-- A saved preference from .63 must not override the new client's locale.
for _,legacy in ipairs({'zhCN','enUS','AUTO','invalid'}) do
    local db={language=legacy,favorites={[8]={label='Party',text='集合'}}}
    local english=loadClient('enUS',db)
    assert(english.L.Channels=='Chat Channels' and english.L.Save=='Save Favorites')
    local ok,reason=english.Favorites.Save({[8]={label='TooLong',text='message'}})
    assert(not ok and reason=='Item 2: Names can have up to 3 characters.')
    local chinese=loadClient('zhCN',db)
    assert(chinese.L.Channels=='聊天频道' and chinese.L.Save=='保存常用项')
    assert(chinese.Favorites.List()[8].label=='Par' and db.favorites[8].label=='Party')
    assert(chinese.Favorites.Save(chinese.Favorites.List(), true))
    assert(db.favorites[8].label=='Party' and db.favorites[8].text=='集合')
    assert(not chinese.Favorites.Save({[8]={label='集合出发',text='集合'}}))
    assert(chinese.Favorites.Save({[8]={label='集合了',text='集合'}}))
    assert(db.favorites[8].label=='集合了')
end

local function placeholders(s)
    local fields={}
    for field in s:gmatch('%%[sd]') do fields[#fields+1]=field end
    return table.concat(fields)
end
for key,text in pairs(cn.L) do
    local translated=assert(en.L[key],key)
    assert(translated~='' and not translated:find('[\228-\233][\128-\191][\128-\191]'),key)
    assert(placeholders(text)==placeholders(translated),key)
end
for key in pairs(en.L) do assert(cn.L[key] and cn.L[key]~='',key) end
print('PASS: client locale, legacy overrides ignored, bilingual labels, validation and matching format fields')
