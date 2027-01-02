-- Live channels, built-in actions and opt-in direct favorites.
local _, addon = ...
local L = addon.L

-- Channel identities come from the game, not the user's display language.
addon.channels = {
    { key = "Say",     type = "SAY" },
    { key = "Party",   type = "PARTY" },
    { key = "Raid",    type = "RAID" },
    { key = "Guild",   type = "GUILD" },
    { key = "Whisper", type = "WHISPER" },
    { key = "Trade",   type = "CHANNEL", names = {"交易", "Trade"} },
    { key = "LFG",     type = "CHANNEL",
      names = {"寻求组队", "尋求組隊", "LookingForGroup", "Looking For Group"} },
    { key = "World",   type = "CHANNEL", exact = true, names = {"大脚世界频道"},
      fallback = { key = "General", names = {"综合", "綜合", "General"} } },
}

local function matches(spec, label)
    for _,name in ipairs(spec.names) do
        if label == name then return true end
    end
end
local function channelNumber(spec)
    if not GetChannelList then
        if not GetChannelName then return end
        for _,name in ipairs(spec.names) do
            local n, actual = GetChannelName(name)
            if type(n) == 'number' and n > 0 and (not spec.exact or not actual or actual == name) then return n end
        end
        return
    end
    local rows = {GetChannelList()}
    local stride = type(rows[3]) == 'number' and 2 or 3
    local regional
    for i = 1, #rows, stride do
        local n, label = rows[i], rows[i+1]
        if type(label) == 'string' and type(n) == 'number' and n > 0 and rows[i+2] ~= true then
            if matches(spec, label) then return n end
            if not spec.exact and not regional then
                local base = label:match('^(.-)%s*%-%s*.+$')
                if base and matches(spec, base) then regional = n end
            end
        end
    end
    return regional
end
local function membership(fn)
    return fn and (fn(LE_PARTY_CATEGORY_HOME) or fn(LE_PARTY_CATEGORY_INSTANCE)) or false
end
function addon.ChannelAvailable(i)
    local ch = addon.channels[i]
    if not ch then return false end
    local kind = ch.type
    if kind == 'CHANNEL' then
        local n = channelNumber(ch)
        if not n and ch.fallback then
            ch = ch.fallback
            n = channelNumber(ch)
        end
        return n ~= nil, n, ch.key
    end
    if kind == 'PARTY' then return membership(IsInGroup) end
    if kind == 'RAID' then return membership(IsInRaid) end
    if kind == 'GUILD' then return IsInGuild and IsInGuild() or false end
    if kind == 'WHISPER' then
        local W = addon.Whispers
        local last = W.LatestReady() and W.Contacts()[1]
        if last then return true, last.name end
    end
    return kind == 'SAY'
end
function addon.ApplyChannel(i, box)
    local spec = addon.channels[i]
    if not (spec and box and box.SetChatType) then return false end
    local allowed, channel, key = addon.ChannelAvailable(i)
    if not allowed then return false, L.ChannelUnavailable:format(L[key or spec.key]) end
    if spec.type == 'WHISPER' then return addon.Whispers.Apply(channel, box) end
    if channel then
        if not box.SetChannelTarget then return false end
        box:SetChannelTarget(channel)
    end
    box:SetChatType(spec.type)
    if box.SetStickyType then box:SetStickyType(spec.type) end
    if box.UpdateHeader then box:UpdateHeader() end
    return true
end

-- Walk the former channel order, resolving membership and channel IDs on
-- each press. A whisper is an explicit destination, never a public fallback.
function addon.CycleChannel(box, step)
    local kind = box:GetChatType()
    local target = kind == 'CHANNEL' and box:GetChannelTarget()
    local current = step == 1 and 0 or 1
    for i, ch in ipairs(addon.channels) do
        if kind == ch.type or (kind == 'BN_WHISPER' and ch.type == 'WHISPER') then
            if kind ~= 'CHANNEL' then current = i; break end
            local _, id = addon.ChannelAvailable(i)
            if id and id == target then current = i; break end
        end
    end
    for offset = 1, #addon.channels do
        local i = (current - 1 + step * offset) % #addon.channels + 1
        if addon.ChannelAvailable(i) then
            local ok, why = addon.ApplyChannel(i, box)
            if not ok then addon.Notify(why or L.ChannelUnavailable:format(L[addon.channels[i].key])) end
            return
        end
    end
end

-- A roll is requested from the game, never synthesized locally. Never retry a
-- call after it throws: the client might have accepted the roll already.
local function roll(low, high)
    if type(RandomRoll) ~= 'function' then return L.RollUnavailable end
    if RandomRoll(low or 1, high or 100) == false then return L.RollFailed end
end

-- These built-ins have dedicated game APIs. They never enter the chat editor.
local actions = {
    ROLL = roll,
    FOLLOW = function()
        if not (UnitExists and UnitExists('target') and UnitIsPlayer and UnitIsPlayer('target')) then
            return L.SelectFollowTarget
        end
        if not FollowUnit then return L.FollowUnavailable end
        if FollowUnit('target') == false then return L.FollowFailed end
    end,
    RELOAD = function()
        if not ReloadUI then return L.ReloadUnavailable end
        ReloadUI()
    end,
}
function addon.ExecuteCommand(id, low, high)
    if addon.db.diagnosticNoCommands or addon.db.diagnosticVisualOnly then return false end
    if (InCombatLockdown and InCombatLockdown()) or not actions[id] then return false end
    local ok, message = pcall(actions[id], low, high)
    if ok and not message then return true end
    addon.Notify(ok and message or L.CommandUnavailable)
    return false
end

-- Keep the legacy IDs for existing saves, but menu order is independent of
-- Chat Links. Empty rows are omitted from the popup, not the editor.
local Q = { slots = {7, 8, 1, 2, 3}, nameLimit=3, byteLimit=255 }
addon.Favorites = Q
local function plain(value)
    if type(value) ~= 'string' or value:find('[%c|]') then return nil end
    return value:match('^%s*(.-)%s*$')
end
local function letters(value)
    local _, n = value:gsub('[^\128-\191]','')
    return n
end
local fixed = {['/follow']='FOLLOW', ['/reload']='RELOAD', ['/reloadui']='RELOAD'}
local function builtin(content)
    local key, args = content:lower():match('^(/%S+)%s*(.*)$')
    if key=='/roll' or key=='/random' then
        local lo, hi = 1, 100
        if args:match('^%d+$') then hi = tonumber(args)
        elseif args~='' then
            local a, b = args:match('^(%d+)%s+(%d+)$')
            lo, hi = tonumber(a), tonumber(b)
        end
        if not lo or not hi or lo<1 or lo>=hi or hi>1000000 then
            return nil, nil, nil, L.InvalidRoll
        end
        return 'ROLL', lo, hi
    end
    if key and args=='' then return fixed[key] end
end
function Q.AlwaysDirect(text)
    return builtin(plain(text) or '') ~= nil
end
local function describe(value, saved)
    local title, content = plain(value.label), plain(value.text)
    if not title or not content then return nil, L.InvalidCharacters end
    if title=='' and content=='' then return nil end
    if title=='' or content=='' then return nil, L.IncompleteRow end
    local legacyLabel
    if letters(title)>Q.nameLimit then
        if not saved or letters(title)>5 then return nil, L.NameLimit end
        -- Pre-.67 names still work. Shorten on a UTF-8 boundary for the
        -- editor and popup, without changing an untouched saved name.
        legacyLabel = title
        local count = 0
        for pos in title:gmatch('()[^\128-\191]') do
            if count == Q.nameLimit then title = plain(title:sub(1,pos-1)); break end
            count = count + 1
        end
    end
    if #content>Q.byteLimit then return nil, L.TextLimit end
    local action, low, high, err = builtin(content)
    if err then return nil, err end
    return { label=title, legacyLabel=legacyLabel, text=content, action=action, low=low, high=high,
             slash=content:sub(1,1)=='/', direct=not action and value.direct==true }
end
local function readSlot(slot)
    local db = addon.db and addon.db.favorites
    local row = type(db)=='table' and db[slot]
    if type(row) == 'table' then return describe(row,true) end
end
function Q.List()
    local items, count = {}, 0
    for _, slot in ipairs(Q.slots) do
        local item = readSlot(slot)
        if item then items[slot], count = item, count+1 end
    end
    return items, count, #Q.slots
end
function Q.Save(rows, linksEnabled)
    local db, clean = addon.db, {}
    for index, slot in ipairs(Q.slots) do
        if rows[slot] then
            local item, err = describe(rows[slot])
            if err then return false, L.SlotError:format(index,err) end
            if item then
                local old = readSlot(slot)
                local label = old and old.label == item.label and old.legacyLabel or item.label
                clean[slot] = { label=label, text=item.text, direct=item.direct }
            end
        end
    end
    db.favorites = clean
    if linksEnabled ~= nil and db.chatLinksEnabled ~= linksEnabled then
        db.chatLinksEnabled = linksEnabled
        if addon.Links then addon.Links.SyncEnabled() end
    end
    return true
end
local function fits(box, text)
    local bytes = box.GetMaxBytes and box:GetMaxBytes() or 0
    local maxLetters = box.GetMaxLetters and box:GetMaxLetters() or 0
    return #text<=math.min(bytes>0 and bytes or Q.byteLimit,Q.byteLimit)
        and (maxLetters<=0 or letters(text)<=maxLetters)
end
local function insertDraft(box, item)
    local before = box:GetText()
    if (issecretvalue and issecretvalue(before)) or type(before)~='string' then return L.DraftUnreadable end
    if before~='' and (item.slash or before:match('^%s*/')) then return L.DraftBusy end
    local text = before .. item.text
    if not fits(box,text) then
        return L.DraftTooLong
    end
    box:SetText(text)
    -- The native editor may have consumed a channel prefix, e.g. /p.
    if box.SetCursorPosition then box:SetCursorPosition(#box:GetText()) end
end

-- Plain messages bypass SetText: the player's existing draft is never part of
-- the outgoing message. A missing recipient must not turn into a public SAY.
local function sendMessage(box, text)
    local kind = box:GetChatType()
    if type(kind)~='string' or kind=='' then return L.UnknownChannel end
    local target
    if kind=='WHISPER' or kind=='BN_WHISPER' then
        target = box:GetTellTarget()
        if type(target)~='string' or target=='' then return L.ChooseRecipient end
        if kind=='BN_WHISPER' then
            local id = BNet_GetBNetIDAccount and BNet_GetBNetIDAccount(target)
            if type(id)~='number' or id<=0 then return L.UnknownRecipient end
            if not (C_BattleNet and C_BattleNet.SendWhisper) then return L.BNUnavailable end
            if C_BattleNet.SendWhisper(id,text)==false then return L.BNSendFailed end
            return
        end
    elseif kind=='CHANNEL' then
        target = box:GetChannelTarget()
        if type(target)~='number' or target<=0 then return L.ChooseChannel end
    end
    local send = C_ChatInfo and C_ChatInfo.SendChatMessage or SendChatMessage
    if not send then return L.SendUnavailable end
    if send(text,kind,box.languageID,target)==false then return L.SendFailed end
end

-- Give slash input to the focused native parser once; never dispatch saved
-- text via RunScript, macros, or private command handlers. SendText(false)
-- does not run the end-of-edit logic in SendMessage or add a history line.
local function sendSlash(box,item)
    local command = item.text:match('^(/%S+)')
    if not command then return L.InvalidCommand end
    command = command:upper()
    local restricted = (IsSecureCmd and IsSecureCmd(command)) or command=='/RUN' or command=='/SCRIPT'
        or (hash_ChatTypeInfoList and hash_ChatTypeInfoList[command]=='SCRIPT')
    local alias = 1
    while _G['SLASH_SCRIPT'..alias] do
        if _G['SLASH_SCRIPT'..alias]:upper()==command then restricted=true; break end
        alias = alias+1
    end
    if restricted or not box.SendText then return L.ManualCommand end
    local before = box:GetText()
    if (issecretvalue and issecretvalue(before)) or type(before)~='string' then return L.DraftUnreadable end
    if not fits(box,item.text) then return L.CommandTooLong end
    local cursor = box.GetCursorPosition and box:GetCursorPosition()
    local kind = box:GetChatType()
    local sticky = box.GetStickyType and box:GetStickyType()
    local tell = box.GetTellTarget and box:GetTellTarget()
    local channel = box.GetChannelTarget and box:GetChannelTarget()
    local ok, accepted = pcall(function()
        box:SetText(item.text)
        -- OnTextChanged may consume a channel prefix like /p or /w. Only
        -- accept an exact input or the message suffix, never a second slash.
        local staged = box:GetText()
        if staged~=item.text then
            if staged=='' or staged:match('^%s*/') or item.text:sub(-#staged)~=staged then return false end
            if staged==before and box:GetChatType()==kind then return false end
        end
        if addon.GetActiveEditBox()~=box or not box:HasFocus() then return false end
        return box:SendText(false) ~= false
    end)
    -- Restore on failure as well as success, without refocusing a closed box.
    if box:GetText()~=before then box:SetText(before) end
    if kind and box:GetChatType()~=kind then box:SetChatType(kind) end
    if sticky and box:GetStickyType()~=sticky then box:SetStickyType(sticky) end
    if box.GetTellTarget and box:GetTellTarget()~=tell then box:SetTellTarget(tell) end
    if channel and box:GetChannelTarget()~=channel then box:SetChannelTarget(channel) end
    if cursor and box.SetCursorPosition then box:SetCursorPosition(cursor) end
    if box.UpdateHeader and box:HasFocus() then box:UpdateHeader() end
    if not ok or not accepted then return L.CommandFailed end
end
local function sendDirect(box,item)
    if C_ChatInfo and C_ChatInfo.InChatMessagingLockdown and C_ChatInfo.InChatMessagingLockdown() then
        return L.SendRestricted
    end
    if item.slash then return sendSlash(box,item) end
    return sendMessage(box,item.text)
end
function Q.Use(slot, visible, box)
    if addon.db.diagnosticVisualOnly or addon.db.diagnosticNoCommands
        or (InCombatLockdown and InCombatLockdown()) or not box or not box:HasFocus()
        or addon.GetActiveEditBox()~=box or addon.Browse.MenuOpen() then return end
    local item = readSlot(slot)
    if not item or not visible or item.text~=visible.text or item.label~=visible.label
        or item.direct~=visible.direct then return end
    if item.action then return addon.ExecuteCommand(item.action,item.low,item.high) end
    local ok, errorText = pcall(item.direct and sendDirect or insertDraft,box,item)
    if ok and not errorText then return true end
    addon.Notify(ok and errorText or (item.direct and L.DirectFailed or L.InsertFailed))
    return false
end
