-- Load the real add-on preferences in isolation, as on a fresh login or /reload.
local addonName,widget=...
local function loadClient(locale, saved)
    local host=widget()
    local env=setmetatable({GetLocale=function()return locale end,
        GamepadChatWheelDB=saved,CreateFrame=function()return host end},{__index=_G})
    env._G=env
    local function noop()end
    local app={InitializeMinimap=noop,InitializeOptions=noop,Browse={WatchFriends=noop},
        InitializeWheel=function()assert(saved.language)end}
    for _,file in ipairs({'Locale.lua','Core.lua'}) do
        setfenv(assert(loadfile(file)),env)(addonName,app)
    end
    app.Whispers.Listen=noop
    host.scripts.OnEvent(host,'ADDON_LOADED',addonName)
    assert(app.db==saved)
    return app
end

local saved={}
local cn=loadClient('zhCN',saved)
assert(saved.language=='AUTO' and cn.locale=='zhCN')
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
en.SetLanguage('zhCN')
assert(loadClient('enUS',saved).L.Channels=='聊天频道')
en.SetLanguage('enUS')
assert(loadClient('zhCN',saved).L.Channels=='Chat Channels')
saved.language='invalid'
assert(loadClient('zhCN',saved).locale=='zhCN' and saved.language=='AUTO')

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
print('PASS: client locale, saved language overrides, invalid setting fallback and matching format fields')
