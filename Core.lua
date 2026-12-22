-- ChatCat session and persisted preferences. Keep the old SavedVariables key
-- so upgrading doesn't need to touch the user's WTF folder.
local packageName, addon = ...
addon.VERSION = '1.0.0-zhCN.45'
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
    s.minimapHidden, s.exclusiveR3 = s.minimapHidden == true, nil
    return s
end

function addon.Notify(text)
    if UIErrorsFrame and text then UIErrorsFrame:AddMessage('ChatCat：' .. text, 1, .72, .31) end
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
    if not addon.db.autoOpen or (InCombatLockdown and InCombatLockdown()) then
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
host:RegisterEvent('ADDON_LOADED')
host:SetScript('OnEvent', function(frame, _, name)
    if name ~= packageName then return end
    frame:UnregisterEvent('ADDON_LOADED')
    addon.db = preferences()
    addon.Whispers.Listen()
    addon.InitializeWheel()
    host:SetScript('OnUpdate', tick)
    addon.InitializeMinimap()
    addon.InitializeOptions()
    addon.Browse.WatchFriends()
end)

-- ChatCat contact history, identity resolution and pinning.

-- The only persisted values here are character names (including realm) and
-- BattleTags. Never keep message bodies, Real ID names or session account IDs.
local W = { limit = 8, maxPins = 5 }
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
local activeBook, temporary = nil, { pins={}, recent={} }
local function book()
    if activeBook then return activeBook end
    local char = query(UnitGUID,'player')
    if not valid(char) or not addon.db then return temporary end
    if type(addon.db.whispers) ~= 'table' then addon.db.whispers = {} end
    local saved = addon.db.whispers[char]
    if type(saved) ~= 'table' then saved = {} end
    activeBook = {pins=clean(saved.pins,W.maxPins), recent=clean(saved.recent,W.limit)}
    addon.db.whispers[char] = activeBook
    return activeBook
end
function W.Pins() return book().pins end
function W.Pinned(name) return find(W.Pins(),name) ~= nil end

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
function W.Friends()
    local rows, seen = {}, {}
    local function add(name, online, isBN)
        if not valid(name) or seen[id(name)] then return end
        seen[id(name)] = true
        rows[#rows+1] = { name=name, online=online == true, bn=isBN }
    end
    if C_FriendList and query(C_FriendList.IsLegacyFriendSystemEnabled) ~= false then
        for i=1,(query(C_FriendList.GetNumFriends) or 0) do
            local f = query(C_FriendList.GetFriendInfoByIndex,i)
            if f then add(f.name, f.connected, false) end
        end
    end
    for i=1,(query(BNGetNumFriends) or 0) do
        local f = account(i)
        if f then add(bnContact(f),f.gameAccountInfo and f.gameAccountInfo.isOnline,battleTag(f) ~= nil) end
    end
    table.sort(rows,function(a,b)
        if a.online ~= b.online then return a.online end
        return a.name:lower() < b.name:lower()
    end)
    return rows
end
local function changed()
    if addon.RefreshWhisperPage then addon.RefreshWhisperPage() end
end
function W.Pin(name)
    local pins = W.Pins()
    if not valid(name) or #pins >= W.maxPins or find(pins,name) then return false end
    for _,row in ipairs(W.Friends()) do
        if id(row.name) == id(name) then
            pins[#pins+1] = row.name
            changed()
            return true
        end
    end
    return false
end
function W.Unpin(name)
    local pins = W.Pins()
    local i = find(pins,name)
    if not i then return false end
    table.remove(pins,i)
    changed()
    return true
end
function W.Contacts()
    local b = book()
    local entries, seen = {}, {}
    local function append(names,pinned)
        for _,name in ipairs(names) do
            if #entries >= W.limit then break end
            local key = id(name)
            if not seen[key] then
                seen[key] = true
                entries[#entries+1] = {name=name, key=key, pinned=pinned, recentRank=find(b.recent,name)}
            end
        end
    end
    append(b.pins,true); append(b.recent,false)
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
    if conflict then return nil,false,'战网返回了不同的账号，已阻止切换（A2）' end
    if not primary then return nil,false,'战网未提供可确认的聊天名称（A1）' end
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
        return false, native and '原生战网密语没有切换成功（A3）' or '当前输入框并非原生密语框（A4）'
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
                return false, '战网账号无法核实，未切换密语'
            end
        end
        if not f then return false, '战网好友列表尚未匹配到此人，请稍后重试' end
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
-- the eight persisted names have a rank; no message body is captured by timers.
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
    changed()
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
