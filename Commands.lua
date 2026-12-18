-- Channels resolve to live game targets; commands never pass through a chat draft.
local _, addon = ...

addon.channels = {
    { name = "说",           type = "SAY",     icon = "say" },
    { name = "队伍",         type = "PARTY",   icon = "party" },
    { name = "团队",         type = "RAID",    icon = "raid" },
    { name = "公会",         type = "GUILD",   icon = "guild" },
    { name = "密语",         type = "WHISPER_PAGE", icon = "reply" },
    { name = "交易",         type = "CHANNEL", icon = "trade",   alias = "Trade" },
    { name = "大脚世界频道", type = "CHANNEL", icon = "general", exact = true },
    { name = "寻求组队",     type = "CHANNEL", icon = "groupfinder", alias = "LookingForGroup" },
}

local function channelNumber(spec)
    if not GetChannelList then
        if not GetChannelName then return end
        local n = GetChannelName(spec.name)
        if (not n or n == 0) and spec.alias then n = GetChannelName(spec.alias) end
        if type(n) == 'number' and n > 0 then return n end
        return
    end
    local rows = {GetChannelList()}
    local stride = type(rows[3]) == 'number' and 2 or 3
    local regional
    for i = 1, #rows, stride do
        local n, label = rows[i], rows[i+1]
        if type(label) == 'string' and type(n) == 'number' and n > 0 and rows[i+2] ~= true then
            if label == spec.name or label == spec.alias then return n end
            if not spec.exact and not regional then
                local base = label:match('^(.-)%s*%-%s*.+$')
                if base and (base == spec.name or base == spec.alias) then regional = n end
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
        return n ~= nil, n
    end
    if kind == 'PARTY' then return membership(IsInGroup) end
    if kind == 'RAID' then return membership(IsInRaid) end
    if kind == 'GUILD' then return IsInGuild and IsInGuild() or false end
    return kind == 'SAY' or kind == 'WHISPER_PAGE'
end
function addon.ApplyChannel(i, box)
    local spec = addon.channels[i]
    if not (spec and box and box.SetChatType) or spec.type == 'WHISPER_PAGE' then return false end
    local allowed, channel = addon.ChannelAvailable(i)
    if not allowed then return false, '当前无法使用「' .. spec.name .. '」频道' end
    if channel then
        if not box.SetChannelTarget then return false end
        box:SetChannelTarget(channel)
    end
    box:SetChatType(spec.type)
    if box.SetStickyType then box:SetStickyType(spec.type) end
    if box.UpdateHeader then box:UpdateHeader() end
    return true
end

-- A roll is requested from the game, never synthesized locally. Never retry a
-- call after it throws: the client might have accepted the roll already.
local function roll(low, high)
    if type(RandomRoll) ~= 'function' then return '当前客户端无法掷骰子' end
    if RandomRoll(low or 1, high or 100) == false then return 'Roll 点失败，请稍后再试' end
end

-- Only these direct game actions are permitted. Never execute arbitrary
-- macros, scripts or slash handlers from a saved string.
local actions = {
    ROLL = roll,
    FOLLOW = function()
        if not (UnitExists and UnitExists('target') and UnitIsPlayer and UnitIsPlayer('target')) then
            return '请先选中要跟随的玩家'
        end
        if not FollowUnit then return '此客户端无法跟随目标' end
        if FollowUnit('target') == false then return '无法跟随当前目标' end
    end,
    RELOAD = function()
        if not ReloadUI then return '当前不能重载界面' end
        ReloadUI()
    end,
}
function addon.ExecuteCommand(id, low, high)
    if addon.preview or addon.db.diagnosticNoCommands or addon.db.diagnosticVisualOnly then return false end
    if (InCombatLockdown and InCombatLockdown()) or not actions[id] then return false end
    local ok, message = pcall(actions[id], low, high)
    if ok and not message then return true end
    addon.Notify(ok and message or '当前无法执行该命令')
    return false
end

-- Favorites are stored by physical sector. Deleting a row must not move the
-- other entries. Only the title and raw content are persisted, never callbacks.
local Q = { slots = { {8,'左上'}, {2,'右上'}, {7,'正左'} }, nameLimit=5, byteLimit=255 }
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
local function describe(value)
    local title, content = plain(value.label), plain(value.text)
    if not title or not content then return nil, '不能包含换行、控制符或竖线' end
    if title=='' and content=='' then return nil end
    if title=='' or content=='' then return nil, '请同时填写名称和内容，或清空这一行' end
    if letters(title)>Q.nameLimit then return nil, '名称最多 5 个字' end
    if #content>Q.byteLimit then return nil, '内容最多 255 字节' end
    local entry = { label=title, text=content }
    local key, args = content:lower():match('^(/%S+)%s*(.*)$')
    if key=='/roll' or key=='/random' then
        local lo, hi = 1, 100
        if args:match('^%d+$') then hi = tonumber(args)
        elseif args~='' then
            local a, b = args:match('^(%d+)%s+(%d+)$')
            lo, hi = tonumber(a), tonumber(b)
        end
        if not lo or not hi or lo<1 or lo>=hi or hi>1000000 then
            return nil, '请使用 /roll、/roll 20 或 /roll 1 100 等有效范围'
        end
        entry.action, entry.low, entry.high = 'ROLL', lo, hi
    elseif key and args=='' and fixed[key] then entry.action = fixed[key]
    elseif content:sub(1,1)=='/' then entry.slash = true end
    return entry
end
local function readSlot(slot)
    local db = addon.db and addon.db.favorites
    local row = type(db)=='table' and db[slot]
    if type(row) == 'table' then return describe(row) end
end
function Q.List()
    local items, count = {}, 0
    for _, spec in ipairs(Q.slots) do
        local entry = readSlot(spec[1])
        if entry then items[spec[1]], count = entry, count+1 end
    end
    return items, count
end
function Q.Save(rows)
    local clean = {}
    for _, spec in ipairs(Q.slots) do
        local slot = spec[1]
        if rows[slot] then
            local item, err = describe(rows[slot])
            if err then return false, spec[2]..'：'..err end
            if item then clean[slot] = { label=item.label, text=item.text } end
        end
    end
    addon.db.favorites = clean
    if addon.RefreshFavorites then addon.RefreshFavorites() end
    return true
end
function Q.Hint(entry)
    local tip = entry.action and '回中执行' or (entry.slash and '填入命令 · 手动确认' or '追加到草稿')
    local text, count = entry.text, 0
    for offset in text:gmatch('()[^\128-\191]') do
        count = count + 1
        if count>17 then text = text:sub(1,offset-1)..'…'; break end
    end
    return '|cffffd477'..tip..'|r\n'..text
end
local function insertDraft(box, item)
    local before = box:GetText()
    if (issecretvalue and issecretvalue(before)) or type(before)~='string' then return '当前无法读取草稿' end
    if before~='' and (item.slash or before:match('^%s*/')) then return '请先处理当前草稿，再填入这条内容' end
    local text = before .. item.text
    local bytes = box.GetMaxBytes and box:GetMaxBytes() or 0
    local maxLetters = box.GetMaxLetters and box:GetMaxLetters() or 0
    if #text>math.min(bytes>0 and bytes or Q.byteLimit,Q.byteLimit) or (maxLetters>0 and letters(text)>maxLetters) then
        return '追加后将超出聊天长度，已保留原草稿'
    end
    box:SetText(text)
    -- The native editor may have consumed a channel prefix, e.g. /p.
    if box.SetCursorPosition then box:SetCursorPosition(#box:GetText()) end
end
function Q.Use(slot, visible, box)
    if addon.preview or addon.db.diagnosticVisualOnly or addon.db.diagnosticNoCommands
        or (InCombatLockdown and InCombatLockdown()) or not box or not box:HasFocus()
        or addon.GetActiveEditBox()~=box or addon.Browse.Active() or addon.Browse.MenuOpen() then return end
    local item = readSlot(slot)
    if not item or not visible or item.text~=visible.text or item.label~=visible.label then return end
    if item.action then return addon.ExecuteCommand(item.action,item.low,item.high) end
    local ok, errorText = pcall(insertDraft,box,item)
    if ok and not errorText then return true end
    addon.Notify(ok and errorText or '无法填入常用项')
    return false
end
