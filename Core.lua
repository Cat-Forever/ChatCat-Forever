-- ChatCat session and persisted preferences. Keep the old SavedVariables key
-- so upgrading doesn't need to touch the user's WTF folder.
local packageName, addon = ...
local L = addon.L
addon.VERSION = '1.0.0.63'
addon.art = 'Interface\\AddOns\\' .. packageName .. '\\Textures\\'
local host = CreateFrame('Frame')
local function preferences()
    local s = GamepadChatWheelDB
    if type(s) ~= 'table' then s = {} end
    GamepadChatWheelDB = s
    local function number(k, fallback, lo, hi)
        local v = tonumber(s[k]) or fallback
        if v ~= v then v = fallback end
        s[k] = lo and math.max(lo, math.min(hi, v)) or v
    end
    number('scale', 1, .6, 1.6)
    number('opacity', .62, .35, 1)
    number('theme', 1, 1, 4)
    number('guiOpacity', 1, .45, 1)
    number('minimapGap', 6, 0, 20)
    number('minimapAngle', 225)
    for _, key in ipairs({'x','y','guiX','guiY'}) do number(key, 0) end
    s.theme, s.minimapAngle = math.floor(s.theme), s.minimapAngle % 360
    if s.placement ~= 'CHAT' and s.placement ~= 'CUSTOM' then s.placement = 'CENTER' end
    if not s.customPositionUiparentV071 and s.placement == 'CUSTOM' then
        s.x, s.y = s.scale * s.x, s.scale * s.y
    end
    if not s.opacityMigratedV055 and math.abs(s.opacity - .88) < 1e-4 then s.opacity = .62 end
    s.customPositionUiparentV071, s.opacityMigratedV055 = true, true
    s.autoOpen, s.nativeLayout = s.autoOpen ~= false, s.nativeLayout ~= false
    s.chatLinksEnabled = s.chatLinksEnabled ~= false
    s.minimapHidden, s.exclusiveR3 = s.minimapHidden == true, nil
    -- A hidden top favorite now stays in its own slot. Restore the copy
    -- archived by .56 without activating it while Chat Links is enabled.
    if type(s.favorites) ~= 'table' then s.favorites = {} end
    local favorites = s.favorites
    if not favorites[1] and type(s.previousTopFavorite) == 'table' then
        favorites[1], s.previousTopFavorite = s.previousTopFavorite, nil
    end
    -- Move .51–.53 favorites straight up with their direct-send flags.
    -- Older saves already use the top diagonals; never overwrite them.
    for old, new in pairs({[6]=8, [5]=1, [4]=2}) do
        if favorites[old] and not favorites[new] then
            favorites[new], favorites[old] = favorites[old], nil
        end
    end
    return s
end

function addon.Notify(text)
    if UIErrorsFrame and text then UIErrorsFrame:AddMessage(L.Prefix .. text, 1, .72, .31) end
end

-- One lightweight drag surface for the settings title and wheel preview.
-- Only sample the pointer from mouse-down until release. All deltas use UI units.
function addon.Drag(handle, permitted, begin, move)
    local mx, my, ox, oy
    local function finish()
        handle:SetScript('OnUpdate', nil)
        mx = nil
    end
    local function track()
        if not mx or not permitted() then finish(); return end
        local x, y = GetCursorPosition()
        local ratio = UIParent:GetEffectiveScale()
        if x and y and ratio > 0 then move(ox + (x-mx)/ratio, oy + (y-my)/ratio) end
    end
    handle:RegisterForDrag('LeftButton')
    handle:SetScript('OnDragStart', function()
        if not permitted() then return end
        mx, my = GetCursorPosition()
        ox, oy = begin()
        if mx and my and ox and oy then handle:SetScript('OnUpdate', track) end
    end)
    handle:SetScript('OnDragStop', finish)
    handle:SetScript('OnMouseUp', finish)
    handle:SetScript('OnHide', finish)
    return finish
end

-- A stale focus pointer can survive longer than the tab it refers to.
local function focused(box)
    if box and box.HasFocus and box:HasFocus() then return box end
end
function addon.GetActiveEditBox()
    local api = ChatFrameUtil and ChatFrameUtil.GetActiveWindow
    local tab = GENERAL_CHAT_DOCK and GENERAL_CHAT_DOCK.selected
    return focused(api and api()) or focused(ACTIVE_CHAT_EDIT_BOX)
        or focused(tab and tab.editBox) or focused(ChatFrame1 and ChatFrame1.editBox)
        or focused(ChatFrame1EditBox)
end

-- While visible the pad controller owns focus-loss detection. Re-evaluate
-- immediately on a tab handoff; idle chat only needs a five-Hz check.
local delay = 0
local function tick(_, seconds)
    if addon.preview then return end
    if addon.settingsWindow and addon.settingsWindow:IsShown() then return end
    if addon.Links and addon.Links.IsOpen() then return end
    if not addon.db.autoOpen or (InCombatLockdown and InCombatLockdown()) or (SettingsPanel and SettingsPanel:IsVisible()) then
        if addon.wheel:IsShown() then addon.HideWheel() end
        return
    end
    if addon.wheel:IsShown() then
        addon.PollR3(seconds)
        if addon.wheel:IsShown() then return end
        delay = 0
    end
    delay = delay - seconds
    if delay > 0 then return end
    local box = addon.GetActiveEditBox()
    delay = box and .05 or .20
    if box then addon.ShowWheel(box, false) end
end
function addon.SetAutoOpen(on)
    addon.db.autoOpen = not not on
    delay = 0
    if on then tick(host, 0) else addon.HideWheel() end
end
local function registerSettings(frame, event, name)
    if event == 'ADDON_LOADED' and not (name and name:match('^Blizzard_Settings')) then return end
    frame:UnregisterEvent(event)
    addon.RegisterSettings()
    if not addon.settingsCategory then frame:RegisterEvent('ADDON_LOADED') end
end

host:RegisterEvent('ADDON_LOADED')
host:SetScript('OnEvent', function(frame, _, name)
    if name ~= packageName then return end
    frame:UnregisterEvent('ADDON_LOADED')
    frame:SetScript('OnEvent', registerSettings)
    frame:RegisterEvent('PLAYER_LOGIN')
    addon.db = preferences()
    addon.SetLanguage(addon.db.language)
    addon.Whispers.Listen()
    if addon.Links then addon.Links.Listen() end
    addon.InitializeWheel()
    host:SetScript('OnUpdate', tick)
    addon.InitializeMinimap()
    addon.Browse.WatchFriends()
end)

-- ChatCat recent conversations and contact identity resolution.

-- The only persisted values here are character names (including realm) and
-- BattleTags. Never keep message bodies, Real ID names or session account IDs.
local W = { limit = 7 }
addon.Whispers = W
local function valid(s)
    return not (issecretvalue and issecretvalue(s)) and type(s) == 'string'
        and s ~= '' and #s <= 240 and not s:find('[%c|]')
end
local function query(fn, ...)
    if type(fn) ~= 'function' then return end
    local ok, v = pcall(fn, ...)
    if ok and not (issecretvalue and issecretvalue(v)) then return v end
end
local function realm()
    return (query(GetNormalizedRealmName) or query(GetRealmName) or ''):gsub('%s+', '')
end
-- Forever's second component is part of the character's identity, not a
-- realm. Only opt into legacy realm matching on an explicit client signal.
function W.UsesSurnames(value)
    if valid(value) and value:find(' ',1,true) and not value:find('-',1,true) then return true end
    return query(RegionalUniqueNamesEnabled) ~= false
end
local function id(name)
    if not name:find('#',1,true) and W.UsesSurnames(name) then return name:lower() end
    if not name:find('#',1,true) and not name:find('-',1,true) then name = name .. '-' .. realm() end
    return name:gsub('%s+', ''):lower()
end
local function find(t, name)
    local key = id(name)
    for i, value in ipairs(t) do if id(value) == key then return i end end
end
local function clean(src, limit)
    local dst = {}
    if type(src) == 'table' then
        for _, v in ipairs(src) do
            if valid(v) and not find(dst,v) then dst[#dst+1] = v end
            if #dst == limit then break end
        end
    end
    return dst
end
local activeBook, temporary = nil, { recent={} }
local function book()
    if activeBook then return activeBook end
    local char = query(UnitGUID,'player')
    if not valid(char) or not addon.db then return temporary end
    if type(addon.db.whispers) ~= 'table' then addon.db.whispers = {} end
    local saved = addon.db.whispers[char]
    if type(saved) ~= 'table' then saved = {} end
    -- Leave older versions' settings intact, but never seed recency from them.
    saved.recent = clean(saved.recent, W.limit)
    addon.db.whispers[char] = saved
    activeBook = saved
    return activeBook
end

local function battleTag(info)
    if info and valid(info.battleTag) and info.battleTag:find('#',1,true) then return info.battleTag end
end
local function bnContact(info)
    local tag = battleTag(info)
    if tag then return tag end
    if info then
        local target = query(C_BattleNet and C_BattleNet.GetDefaultTitleWhisperTarget,info.bnetAccountID)
        if valid(target) then return target end
    end
end
local function account(index)
    return query(C_BattleNet and C_BattleNet.GetFriendAccountInfo,index)
end
local function lookup(tag)
    for i=1,(query(BNGetNumFriends) or 0) do
        local info = account(i)
        if battleTag(info) and id(info.battleTag) == id(tag) then return info end
    end
end
function W.Contacts()
    local entries = {}
    for i, name in ipairs(book().recent) do
        entries[i] = {name=name, key=id(name), recentRank=i}
    end
    return entries
end
-- Use the current roster entry matched by full BattleTag. An autocomplete miss
-- is not an offline check. Never trust a bare nickname on its own.
local function usableName(s)
    return not (issecretvalue and issecretvalue(s)) and type(s)=='string' and s~=''
end
local function findTellName(info)
    local uid = info.bnetAccountID
    if not uid then return nil, false end
    local primary, alternate, conflict
    local function consider(value, fromRoster)
        if not usableName(value) then return end
        local got = query(BNet_GetBNetIDAccount,value)
        if got and got ~= 0 then
            if tostring(got) == tostring(uid) then return value end
            conflict = true
        elseif fromRoster and not primary then
            primary = value
        end
    end
    local function checkAccount(row)
        if not row or row.bnetAccountID~=uid or not battleTag(row) or id(row.battleTag)~=id(info.battleTag) then return end
        return consider(row.accountName,true) or consider(query(BNet_GetBNetAccountName,row),false)
    end
    local verified = checkAccount(info) or checkAccount(query(C_BattleNet.GetAccountInfoByID,uid))
    if not verified then
        alternate = query(BNet_GetTruncatedBattleTag,info.battleTag) or info.battleTag:match('^([^#]+)#')
        verified = consider(info.battleTag,false) or consider(alternate,false)
    end
    if verified then return verified,true end
    if conflict then return nil,false,L.AccountConflict end
    if not primary then return nil,false,L.MissingAccountName end
    -- The native friends pane passes this exact value to SendBNetTell. Only
    -- allow that path when autocomplete has not produced an ID yet.
    return primary,false
end

local function openBNet(info,edit)
    local target,verified,reason = findTellName(info)
    if not target then return false,reason end
    local chat = ChatFrameUtil
    -- Don't let a global helper choose a different box, open another chat, or
    -- replace a draft with /w text. Title-only friends are handled separately.
    local native = chat and type(chat.SendBNetTell)=='function' and
        query(chat.GetActiveWindow)==edit and query(chat.ChooseBoxForSend)==edit
    if native then
        local draft = query(edit.GetText,edit)
        local cursor = query(edit.GetCursorPosition,edit)
        local ok = pcall(chat.SendBNetTell,target)
        if draft and query(edit.GetText,edit)~=draft and edit.SetText then
            edit:SetText(draft)
            if cursor and edit.SetCursorPosition then edit:SetCursorPosition(cursor) end
        end
        if ok and query(edit.GetChatType,edit)=='BN_WHISPER' and query(edit.GetTellTarget,edit)==target then
            return true
        end
    end
    if not verified then
        return false, native and L.NativeWhisperFailed or L.WrongEditBox
    end
    -- A verified account can still be selected in a secondary chat window.
    edit:SetTellTarget(target)
    edit:SetChatType('BN_WHISPER')
    if edit.UpdateHeader then edit:UpdateHeader() end
    return true
end

function W.Apply(name,edit,expectedID)
    if not valid(name) or not edit or not edit.SetTellTarget or not edit.SetChatType or
        not edit.HasFocus or not edit:HasFocus() then return false end
    local target = name
    if name:find('#',1,true) then
        local f = lookup(name)
        if expectedID then
            -- Browsing already has the native message's account ID. Never
            -- retarget a whisper to another account with a matching label.
            if not f then f = query(C_BattleNet and C_BattleNet.GetAccountInfoByID, expectedID) end
            if not f or f.bnetAccountID ~= expectedID or battleTag(f) ~= name then
                return false, L.AccountNotVerified
            end
        end
        if not f then return false, L.FriendNotFound end
        local title = query(C_BattleNet.GetDefaultTitleWhisperTarget,f.bnetAccountID)
        if not valid(title) then return openBNet(f,edit) end
        target = title
    end
    edit:SetTellTarget(target)
    edit:SetChatType('WHISPER')
    if edit.UpdateHeader then edit:UpdateHeader() end
    return true
end

-- Resolve delayed Battle.net data in arrival order, not callback order. Only
-- the persisted names have a rank; no message body is captured by timers.
local arrival, lastResolved, rank, pending = 0, 0, {}, {}
local function record(sender, seq)
    if not valid(sender) then return end
    local key, recent = id(sender), book().recent
    if rank[key] and rank[key] >= seq then return end
    local pos = 1
    while recent[pos] and (rank[id(recent[pos])] or 0) > seq do pos = pos+1 end
    if pos > W.limit then return end
    local old = find(recent,sender)
    if old then table.remove(recent,old) end
    table.insert(recent,pos,sender)
    rank[key] = seq
    lastResolved = math.max(lastResolved,seq)
    if #recent > W.limit then rank[id(table.remove(recent))] = nil end
    if addon.RefreshWhisperPage then addon.RefreshWhisperPage() end
end

local function contactByID(accountID)
    local info = query(C_BattleNet and C_BattleNet.GetAccountInfoByID,accountID)
    if info and info.bnetAccountID == accountID then
        local name = bnContact(info)
        if name then return name end
    end
    -- The friends pane can be ready before the by-ID cache, or vice versa.
    for i=1,(query(BNGetNumFriends) or 0) do
        local friend = account(i)
        if friend and friend.bnetAccountID == accountID then return bnContact(friend) end
    end
end

local retryDelay = {0.35, 1, 3}
local function resolveSender(accountID, seq, attempt)
    if pending[accountID] ~= seq then return end
    local name = contactByID(accountID)
    if name then
        pending[accountID] = nil
        record(name,seq)
    elseif retryDelay[attempt] and C_Timer and C_Timer.After then
        C_Timer.After(retryDelay[attempt],function()
            resolveSender(accountID,seq,attempt+1)
        end)
    else
        pending[accountID] = nil
    end
end

-- If the latest Battle.net event has not resolved yet, do not open a
-- conversation with an older contact by mistake. Refreshing the list later
-- must never take over an edit box where the player may already be typing.
function W.LatestReady()
    return lastResolved == arrival
end

local function remember(self,event,unusedText,sender,...)
    if event == 'PLAYER_LOGIN' then
        book()
        self:UnregisterEvent(event)
        return
    elseif event == 'BN_DISCONNECTED' then
        pending = {}
        return
    end
    if not addon.db or (issecretvalue and issecretvalue(sender)) then return end
    arrival = arrival+1
    if event == 'CHAT_MSG_BN_WHISPER' or event == 'CHAT_MSG_BN_WHISPER_INFORM' then
        local accountID = select(11,...) -- event argument 13: bnSenderID
        if issecretvalue and issecretvalue(accountID) then return end
        if type(accountID) ~= 'number' or accountID <= 0 then
            accountID = query(BNet_GetBNetIDAccount,sender)
        end
        if type(accountID) ~= 'number' or accountID <= 0 then return end
        pending[accountID] = arrival
        resolveSender(accountID,arrival,1)
    else
        record(sender,arrival)
    end
end
function W.Listen()
    local f = CreateFrame('Frame')
    f:RegisterEvent('PLAYER_LOGIN')
    -- Only actual chat events update recency, never wheel selection or a draft.
    f:RegisterEvent('CHAT_MSG_WHISPER')
    f:RegisterEvent('CHAT_MSG_WHISPER_INFORM')
    pcall(f.RegisterEvent,f,'CHAT_MSG_BN_WHISPER')
    pcall(f.RegisterEvent,f,'CHAT_MSG_BN_WHISPER_INFORM')
    pcall(f.RegisterEvent,f,'BN_DISCONNECTED')
    f:SetScript('OnEvent',remember)
end
