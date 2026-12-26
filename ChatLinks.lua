-- ChatCat adaptation of ControllerCompanion v1.2.4, ChatLinks.lua.
-- Copyright (c) 2026 Mathis Becker. MIT: see LICENSE-ControllerCompanion.txt.
local _, addon = ...
local ns = {}
addon.Links = ns
local L = addon.L
local function IsSecret(value)
    return issecretvalue and issecretvalue(value)
end
ns.IsSecret = IsSecret

-- Keep category IDs and channel keys independent of the display language.
ns.LINK_CATEGORIES = {'Chat','Items','Quests','Professions','Loot','Crafted'}
ns.LINK_SOURCES = {Loot='loot', Crafted='crafted'}
local category = {
    item='Items', battlepet='Items', currency='Items', quest='Quests',
    trade='Professions', enchant='Professions', spell='Other', achievement='Other',
    mount='Other', journal='Other',
}
local channels = {
    CHAT_MSG_SAY='Say', CHAT_MSG_YELL='LinksYell', CHAT_MSG_EMOTE='LinksEmote',
    CHAT_MSG_WHISPER='Whisper', CHAT_MSG_WHISPER_INFORM='Whisper',
    CHAT_MSG_BN_WHISPER='Whisper', CHAT_MSG_BN_WHISPER_INFORM='Whisper',
    CHAT_MSG_PARTY='Party', CHAT_MSG_PARTY_LEADER='Party', CHAT_MSG_RAID='Raid',
    CHAT_MSG_RAID_LEADER='Raid', CHAT_MSG_RAID_WARNING='LinksWarning',
    CHAT_MSG_INSTANCE_CHAT='LinksInstance', CHAT_MSG_INSTANCE_CHAT_LEADER='LinksInstance',
    CHAT_MSG_GUILD='Guild', CHAT_MSG_OFFICER='LinksOfficer',
    CHAT_MSG_CHANNEL='LinksChannel', CHAT_MSG_COMMUNITIES_CHANNEL='LinksCommunity',
}
local limits = {entries=200, loot=100, crafted=100}
function ns.GetLinks(source)
    return ns.history[source or 'entries']
end
function ns.ClearLinks()
    for key in pairs(limits) do ns.history[key] = {} end
    if ns.Rebuild then ns.Rebuild() end
end

-- Only retain recognized hyperlinks and their source, never the surrounding
-- text. Restrict the color prefix to WoW color escapes, not arbitrary markup.
local function ExtractLinks(text)
    local found, seen = {}, {}
    for start, data, stop in text:gmatch('()|H([^|]+)|h[^|]*|h()') do
        local kind = data:match('^(%a+):')
        if category[kind] and not seen[data] then
            seen[data] = true
            local link = text:sub(start,stop-1)
            if text:sub(stop,stop+1)=='|r' then
                local prefix = text:sub(math.max(1,start-48),start-1)
                local color = prefix:match('(|c%x%x%x%x%x%x%x%x)$') or prefix:match('(|cn[%w_]+:)$')
                if color then link = color..link..'|r' end
            end
            found[#found+1] = {data=data,link=link,category=category[kind]}
        end
    end
    return found
end

-- Reuse an existing entry so a duplicate cannot change the picker target.
local function Record(found, sender, channelKey, publicName, source)
    local entries, now = ns.GetLinks(source), time()
    local entry = found
    local public = channelKey == 'LinksChannel'
    for i,old in ipairs(entries) do
        if old.data == found.data then
            if source and old.sender==sender and old.time==now then return false end
            public = public and old.public
            entry = table.remove(entries,i)
            entry.link = found.link
            break
        end
    end
    entry.sender,entry.channelKey,entry.channel = sender,channelKey,publicName
    entry.public,entry.time,entry.count = public,now,(entry.count or 0)+1
    table.insert(entries,1,entry)
    entries[limits[source or 'entries']+1] = nil
    return true
end

local function Plain(value)
    if not IsSecret(value) and type(value)=='string' and value~='' and not value:find('[%c|]') then return value end
end
local function OnChatMessage(event,text,sender,_,channelName,_,_,_,_,channelBaseName)
    local who,where
    if event:match('_INFORM$') then who = false -- localized "You"
    elseif event=='CHAT_MSG_BN_WHISPER' then who = nil -- never save a Real ID or account token
    else who = Plain(sender) or '?' end
    if event=='CHAT_MSG_CHANNEL' then
        where = Plain(channelBaseName) or Plain(channelName)
        if where then where = where:gsub('^%d+%.%s*','') end
    end
    local changed = false
    for _,found in ipairs(ExtractLinks(text)) do
        changed = Record(found,who,channels[event],where) or changed
    end
    return changed
end
---------------------------------------------------------------------------
-- Looted and crafted items
---------------------------------------------------------------------------

-- "%s receives loot: %s." into "^(.+) receives loot: (.+)%.$".
local function FormatToPattern(format)
  local pattern = format:gsub("([%(%)%.%+%-%*%?%[%]%^%$])", "%%%1")
  pattern = pattern:gsub("%%%d%%%$s", "(.+)") -- "%1$s" in some languages
  pattern = pattern:gsub("%%s", "(.+)"):gsub("%%d", "(%%d+)")
  return "^" .. pattern .. "$"
end

-- Chat message formats (GlobalStrings), what they report and whether the
-- player is you. Formats this client doesn't have are skipped.
local ITEM_MESSAGES = {
  CHAT_MSG_LOOT = {
    { "LOOT_ITEM_CREATED_SELF", "crafted", true },
    { "LOOT_ITEM_CREATED_SELF_MULTIPLE", "crafted", true },
    { "LOOT_ITEM_SELF", "loot", true },
    { "LOOT_ITEM_SELF_MULTIPLE", "loot", true },
    { "LOOT_ITEM_PUSHED_SELF", "loot", true },
    { "LOOT_ITEM_PUSHED_SELF_MULTIPLE", "loot", true },
    { "LOOT_ITEM_BONUS_ROLL_SELF", "loot", true },
    { "LOOT_ITEM_BONUS_ROLL_SELF_MULTIPLE", "loot", true },
    { "LOOT_ITEM", "loot" },
    { "LOOT_ITEM_MULTIPLE", "loot" },
    { "LOOT_ITEM_PUSHED", "loot" },
    { "LOOT_ITEM_PUSHED_MULTIPLE", "loot" },
    { "LOOT_ITEM_BONUS_ROLL", "loot" },
    { "LOOT_ITEM_BONUS_ROLL_MULTIPLE", "loot" },
  },
  CHAT_MSG_TRADESKILLS = {
    { "TRADESKILL_LOG_FIRSTPERSON", "crafted", true },
    { "TRADESKILL_LOG_THIRDPERSON", "crafted" },
  },
}

for _, formats in pairs(ITEM_MESSAGES) do
  for _, format in ipairs(formats) do
    local text = _G[format[1]]
    format.pattern = type(text) == "string" and FormatToPattern(text) or nil
  end
end

local POOR = 0

local function ItemQuality(found)
  local id = tonumber(found.data:match("^item:(%d+)"))
  local quality = id and C_Item and C_Item.GetItemQualityByID and C_Item.GetItemQualityByID(id)
  if quality then
    return quality
  end
  local tag = found.link:match("|cnIQ(%d+):") -- quality color code in newer clients
  if tag then
    return tonumber(tag)
  end
  if found.link:find("|cff9d9d9d", 1, true) then
    return POOR
  end
end

-- The player in the message: the capture that isn't the link or a number.
local function PlayerIn(captures)
  for _, capture in ipairs(captures) do
    local linked = capture:match("^|Hplayer:([^:|]+)") -- a clickable name
    if linked then
      return Ambiguate(linked, "short")
    end
    if not capture:find("|H", 1, true) and not capture:match("^%d+$") then
      return Ambiguate(capture, "short")
    end
  end
  return "?"
end

local function OnItemMessage(event,text)
    if not text:find('|Hitem:',1,true) then return end
    for _,format in ipairs(ITEM_MESSAGES[event]) do
        local captures = format.pattern and {text:match(format.pattern)}
        if captures and #captures>0 then
            local source, who = format[2], false
            if not format[3] then who = Plain(PlayerIn(captures)) or '?' end
            local key = source=='loot' and 'LinksLoot' or 'LinksCrafted'
            local changed = false
            for _,found in ipairs(ExtractLinks(text)) do
                if found.data:match('^item:') and not (source=='loot' and ItemQuality(found)==POOR) then
                    changed = Record(found,who,key,nil,source) or changed
                end
            end
            return changed
        end
    end
end

local function onEvent(_,event,text,...)
    if not addon.db.chatLinksEnabled then return end
    if event=='PLAYER_REGEN_DISABLED' or event=='PLAYER_LEAVING_WORLD' then
        if ns.IsOpen() then ns.menu:Hide() end
        return
    end
    if IsSecret(text) or type(text)~='string' or not text:find('|H',1,true) then return end
    local collect = ITEM_MESSAGES[event] and OnItemMessage or OnChatMessage
    if collect(event,text,...) and ns.IsOpen() then ns.Rebuild() end
end

local listener
function ns.SyncEnabled()
    if not addon.db.chatLinksEnabled then
        if ns.IsOpen() then ns.menu:Hide() end
        if listener then listener:UnregisterAllEvents() end
        return
    end
    if not listener then
        listener = CreateFrame('Frame')
        listener:SetScript('OnEvent',onEvent)
    end
    for event in pairs(channels) do pcall(listener.RegisterEvent,listener,event) end
    for event in pairs(ITEM_MESSAGES) do pcall(listener.RegisterEvent,listener,event) end
    listener:RegisterEvent('PLAYER_REGEN_DISABLED')
    listener:RegisterEvent('PLAYER_LEAVING_WORLD')
end

function ns.Listen()
    local db = addon.db
    if type(db.links)~='table' then db.links = {} end
    ns.history = db.links
    for key,limit in pairs(limits) do
        local entries = ns.history[key]
        if type(entries)~='table' then entries = {}; ns.history[key]=entries end
        for i=#entries,1,-1 do
            local item = entries[i]
            if type(item)~='table' or type(item.data)~='string' or type(item.link)~='string'
                or not category[item.data:match('^(%a+):')] or i>limit then table.remove(entries,i) end
        end
    end
    ns.SyncEnabled()
end

function ns.IsOpen()
    return ns.menu and ns.menu:IsShown()
end
function ns.CanUse(box)
    return addon.db.chatLinksEnabled and box and box:HasFocus() and addon.GetActiveEditBox()==box and not addon.preview
        and not addon.db.diagnosticVisualOnly and not addon.db.diagnosticNoCommands
        and not InCombatLockdown() and not addon.Browse.MenuOpen() and not addon.Browse.Active()
end

-- Suspend the wheel, not the editor. Only the originating edit box may receive
-- an insert; OpenChat would replace a draft and could select another tab.
function ns.Open(box)
    if not ns.CanUse(box) or ns.IsOpen() then return end
    if not ns.menu then
        local ok,err = pcall(ns.BuildMenu)
        if not ok then
            addon.Notify(L.LinksUnavailable)
            if geterrorhandler then geterrorhandler()(err) end
            return
        end
    end
    addon.HideWheel()
    ns.box = box
    ns.Show()
end
function ns.Insert(link)
    local box = ns.box
    if not ns.CanUse(box) then return false end
    local draft = box:GetText()
    if IsSecret(draft) or type(draft)~='string' or not box.Insert then return false end
    local bytes = box.GetMaxBytes and box:GetMaxBytes() or 0
    if bytes>0 and #draft+#link>bytes then return false end
    -- Use the native cursor/selection rather than concatenating or parsing a slash command.
    local ok, result = pcall(box.Insert,box,link)
    local after = box:GetText()
    return ok and result~=false and not IsSecret(after) and after~=draft
end
