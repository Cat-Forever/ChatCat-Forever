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

-- Only fixed, local command IDs are accepted. No text parsing or slash macros.
local actions = {
    FOLLOW = function()
        if not (UnitExists and UnitExists('target') and UnitIsPlayer and UnitIsPlayer('target')) then
            return '请先选中要跟随的玩家'
        end
        if not FollowUnit then return '此客户端无法跟随目标' end
        FollowUnit('target')
    end,
    RELOAD = function()
        if not ReloadUI then return '当前不能重载界面' end
        ReloadUI()
    end,
}
function addon.ExecuteCommand(id)
    if addon.preview or addon.db.diagnosticNoCommands or addon.db.diagnosticVisualOnly then return false end
    if (InCombatLockdown and InCombatLockdown()) or not actions[id] then return false end
    local ok, message = pcall(actions[id])
    if ok and not message then return true end
    addon.Notify(ok and message or '当前无法执行该命令')
    return false
end
