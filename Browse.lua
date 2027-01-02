-- Browse native chat history. Never infer a sender from the message body.
local addonName, addon = ...
local L = addon.L
local arrowSheet = "Interface\\AddOns\\" .. addonName .. "\\Textures\\browse_hud.tga"
local B = {}
addon.Browse = B
local view, panel, marker
local min, max = math.min, math.max

local function public(value)
    if issecretvalue and issecretvalue(value) then return nil end
    if type(value) == "table" and canaccesstable and not canaccesstable(value) then return nil end
    return value
end
local function query(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, value = pcall(fn, ...)
    if ok then return public(value) end
end
local function name(value)
    value = public(value)
    if type(value) == "string" and value ~= "" and #value <= 180 and not value:find("[|%c]") then
        return value
    end
end
local function chatFor(edit)
    local owner = edit.chatFrame
    local dock = (owner and owner.isDocked and owner.dock) or (not owner and GENERAL_CHAT_DOCK)
    local frame = (dock and (query(FCFDock_GetSelectedWindow, dock) or dock.selected)) or owner
        or SELECTED_CHAT_FRAME or DEFAULT_CHAT_FRAME or ChatFrame1
    if frame and frame.GetNumMessages and frame.GetScrollOffset and frame.SetScrollOffset
        and (not frame.IsVisible or frame:IsVisible()) then return frame end
end

-- SmartNavigation also consumes the right axis, independently of our stick
-- listener. Detach only this chat panel, never a different UI's scroll frame.
-- SetScrollAllowed gates ScrollByAmount; our explicit SetScrollOffset still works.
local deferredScroll
local observed = setmetatable({}, {__mode = "k"})
local function afterMessage(frame)
    -- Adjust before the native display pass, even at offset zero. No message
    -- text is read from the hook, and it is inert outside this one session.
    if view and view.locked and view.frame == frame and not (InCombatLockdown and InCombatLockdown()) then
        pcall(B.PinViewport)
    end
end
local function lockScroll(v)
    local frame, nav = v.frame, SmartNavigation
    v.locked, v.offset = true, frame:GetScrollOffset()
    if not observed[frame] and hooksecurefunc and frame.AddMessage then
        observed[frame] = pcall(hooksecurefunc, frame, "AddMessage", afterMessage)
    end
    if frame.SetScrollAllowed and query(frame.IsScrollAllowed, frame) then
        v.restoreAllowed = pcall(frame.SetScrollAllowed, frame, false)
    end
    local info = nav and query(nav.GetPanelInfo, nav, frame, true)
    if info and info.currentScrollFrame == frame and nav.SetScrollFrameForFrame then
        v.panelInfo = info
        pcall(nav.SetScrollFrameForFrame, nav, frame, nil)
    end
end
local function unlockScroll(v)
    local frame, nav = v.frame, SmartNavigation
    if v.restoreAllowed and query(frame.IsScrollAllowed, frame) == false then
        pcall(frame.SetScrollAllowed, frame, true)
    end
    if v.panelInfo and nav and query(nav.GetPanelInfo, nav, frame, true) == v.panelInfo
        and v.panelInfo.currentScrollFrame == nil then
        pcall(nav.SetScrollFrameForFrame, nav, frame, frame)
    end
    v.locked, v.restoreAllowed, v.panelInfo = false, nil, nil
end

-- GetMessageInfo is oldest-first; the native buffer and visibleLines are
-- newest-first. Use the entry itself as an opaque, session-only identity,
-- even when the buffer is full or two senders posted identical text.
local function metadata(frame, count, rank)
    if not frame.GetMessageInfo then return end
    local event, args = select(8, frame:GetMessageInfo(count - rank + 1))
    return public(event), public(args)
end
local function keyAt(frame, count, rank)
    if rank < 1 or rank > count then return nil end
    local buffer = public(frame.historyBuffer)
    if buffer and buffer.GetEntryAtIndex then
        return public(buffer:GetEntryAtIndex(rank))
    end
    local _, args = metadata(frame, count, rank)
    if type(args) == "table" then return args end
end
local function relocate(v, count)
    if not v.rank then return min(count, v.frame:GetScrollOffset() + 1) end
    if not v.key then return min(count, v.rank + max(0, count - v.count)) end
    local frame, rank = v.frame, v.rank
    if keyAt(frame, count, rank) == v.key then return rank end
    -- Fast path for appended messages, including the circular buffer at capacity.
    local guess = rank + max(1, count - v.count)
    if keyAt(frame, count, guess) == v.key then return guess end
    for i = 1, count do
        if keyAt(frame, count, i) == v.key then return i end
    end
end

local playerEvents = {}
for kind in ("SAY YELL PARTY PARTY_LEADER RAID RAID_LEADER RAID_WARNING GUILD OFFICER " ..
    "WHISPER CHANNEL INSTANCE_CHAT INSTANCE_CHAT_LEADER EMOTE TEXT_EMOTE BATTLEGROUND " ..
    "BATTLEGROUND_LEADER COMMUNITIES_CHANNEL"):gmatch("%S+") do
    playerEvents["CHAT_MSG_" .. kind] = true
end
-- The native full name is the action target. Never create a name from a
-- display label, concatenate the two components, or append the local realm.
local function regional(value)
    return addon.Whispers and addon.Whispers.UsesSurnames(value)
end
local function namePart(s)
    return name(s) and not s:find("[%s:#/%-]")
end
local function splitFull(s)
    if not name(s) then return end
    local c = Constants and Constants.CharacterNameSeparatorConsts
    local sep = (c and c.CHARACTERNAME_SURNAME_SEPARATOR) or " "
    -- Chat event data can use an ASCII space even if a client helper
    -- expects a different display separator. Keep the original spelling.
    if s:find(" ",1,true) then sep = " " end
    if type(sep) ~= "string" or sep == "" then return end
    local first, last
    if NameUtil and NameUtil.SplitPlayerNameIntoParts then
        local ok, a, b = pcall(NameUtil.SplitPlayerNameIntoParts, s)
        if ok then first, last = name(a), name(b) end
    end
    if not first or not last or first .. sep .. last ~= s then
        local i, j = s:find(sep, 1, true)
        if not i then return end
        first, last = s:sub(1, i-1), s:sub(j+1)
    end
    if namePart(first) and namePart(last) and first .. sep .. last == s then return first, last end
end
local function fullTarget(raw, line, guid)
    local first = splitFull(raw)
    local live = line and name(query(C_ChatInfo and C_ChatInfo.GetChatLineSenderName, line))
    local liveFirst = splitFull(live)
    if first then
        if liveFirst and raw:lower() ~= live:lower() then return nil, L.FullNameMismatch end
        return raw
    end
    -- A first name on its own is ambiguous. Require the native chat line
    -- or the exact player GUID to supply the rest; never search by nickname.
    if not namePart(raw) then return nil, L.FullNameUnreadable end
    if liveFirst then
        if raw:lower() ~= liveFirst:lower() then return nil, L.NameMismatch end
        return live
    end
    if guid and guid:find("^Player%-") and UnitNameFromGUID then
        local ok, full = pcall(UnitNameFromGUID, guid)
        local fromGUID = ok and splitFull(full)
        if fromGUID and fromGUID:lower() == raw:lower() then return full end
    end
    return nil, L.MissingSurname
end
local function sender(frame, count, rank)
    local event, args = metadata(frame, count, rank)
    if type(args) ~= "table" or not event or public(args[6]) == "GM" then return end
    local id = public(args[11])
    local chat = C_ChatInfo
    if type(id) ~= "number" or id <= 0 then id = nil end
    if id and chat and query(chat.IsChatLineCensored, id) then return end
    if event == "CHAT_MSG_BN_WHISPER" then
        local uid = public(args[13])
        if type(uid) ~= "number" or uid <= 0 then return end
        if BNIsSelf and query(BNIsSelf,uid) ~= false then return end
        local info = query(C_BattleNet and C_BattleNet.GetAccountInfoByID, uid)
        local tag = info and public(info.bnetAccountID) == uid and name(info.battleTag)
        if tag and tag:find("#",1,true) then return L.BattleNet .. " · " .. tag, nil, tag end
        return
    end
    if not playerEvents[event] then return end
    -- Use only native sender metadata. A link embedded in message text is
    -- not evidence of authorship. In particular, never parse chat bodies.
    local guid = name(args[12]) or (id and name(query(chat and chat.GetChatLineSenderGUID, id)))
    if guid and (not guid:find("^Player%-") or guid == query(UnitGUID,"player")) then return end
    local author = name(args[2])
    if regional(author) then
        local target = fullTarget(author, id, guid)
        return target, target
    end
    if id and chat and (not author or not author:find("-",1,true)) then
        local resolved = name(query(chat.GetChatLineSenderName, id))
        if resolved then author = resolved end
    end
    if guid and GetPlayerInfoByGUID then
        local ok, _, _, _, _, _, player, realm = pcall(GetPlayerInfoByGUID, guid)
        if ok and name(player) then
            if name(realm) then
                local full = player .. "-" .. realm
                return full, full
            end
            if not author then author = player end
        end
    end
    if not author then return end
    if author:find("-",1,true) then return author, author end
    local realm = name(query(GetNormalizedRealmName)) or name(query(GetRealmName))
    -- Only the label gets an inferred realm. Never use a guessed realm for player actions.
    return realm and (author .. "-" .. realm) or author, author
end

function B.MenuOpen()
    if SettingsPanel and SettingsPanel:IsVisible() then return true end
    local manager = query(Menu and Menu.GetManager)
    return manager and query(manager.IsAnyMenuOpen, manager)
end

-- Same visual components as the combined bags' InputPromptLegend, without
-- registering a second Blizzard binding group or touching the bag frame.
local function makeFooter(owner, anchor)
    local bar = CreateFrame("Frame", nil, owner)
    bar:Hide()
    bar:EnableMouse(false)
    bar:SetClampedToScreen(true)
    if anchor then bar:SetPoint("TOP", anchor, "BOTTOM", 0, -6) end
    local bg = bar:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(bar)
    local border = bar:CreateTexture(nil, "BORDER")
    border:SetAllPoints(bar)
    if bg.SetAtlas and query(C_Texture and C_Texture.GetAtlasInfo, "gamepad-footer-slot-bg") then
        bg:SetAtlas("gamepad-footer-slot-bg")
        border:SetAtlas("gamepad-footer-slot-frameneutral")
    elseif bg.SetColorTexture then
        bg:SetColorTexture(.04, .04, .05, .92)
    end
    bar.caption = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    bar.caption:SetWordWrap(false)
    bar.caption:SetJustifyH("CENTER")
    bar.caption:SetPoint("TOP", bar, "TOP", 0, -9)
    bar.note = bar:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    bar.note:SetWordWrap(false)
    bar.prompts = {}
    return bar
end

local function textWidth(font)
    return math.ceil(font:GetStringWidth() or 0)
end

-- Center the name and controls independently. The wider row sets the width;
-- a long name must not push the buttons sideways or widen the bar by its sum.
local function renderFooter(bar, who, actions, message)
    who = who or ""
    if bar.caption:GetText() ~= who then bar.caption:SetText(who) end
    local count, rowWidth = 0, 0
    if actions and InputPromptMixin and InputIconTextureMixin then
        for i, action in ipairs(actions) do
            local prompt = bar.prompts[i]
            if not prompt then
                prompt = CreateFrame("Frame", nil, bar, "InputPromptOneIconWithTextTemplate")
                bar.prompts[i] = prompt
            end
            if prompt.inputKey ~= action[1] then
                prompt:SetPromptInputIconKey(1, action[1])
                prompt.inputKey = action[1]
            end
            local caption = L[action[2]]
            if prompt.caption ~= caption then
                prompt:SetPromptText(caption)
                prompt.caption = caption
            end
            prompt:Show()
            rowWidth = rowWidth + (i > 1 and 15 or 0) + prompt:GetWidth()
            count = i
        end
    elseif actions then
        -- Older clients may have only the atlas API, not the prompt template.
        local parts, icons = {}, InputIconTextureSetUtility
        for i, action in ipairs(actions) do
            local atlas = query(icons and icons.GetNormalActiveInputIconButtonTexture, action[1])
            local icon = type(atlas) == "string" and atlas ~= "" and ("|A:" .. atlas .. ":24:24|a")
                or ("|cffffd477" .. action[3] .. "|r")
            parts[i] = icon .. " " .. L[action[2]]
        end
        if message then parts[#parts+1] = message end
        message = table.concat(parts, "    ")
    end
    for i=count+1,#bar.prompts do bar.prompts[i]:Hide() end
    local note = bar.note
    if note:GetText() ~= (message or "") then note:SetText(message or "") end
    note:SetShown(message ~= nil)
    if message then rowWidth = rowWidth + (count > 0 and 15 or 0) + textWidth(note) end
    local nameHeight = math.max(16, math.ceil(query(bar.caption.GetStringHeight, bar.caption) or 0))
    bar:SetSize(math.max(textWidth(bar.caption), rowWidth) + 20, who ~= "" and nameHeight + 48 or 44)
    local x = -rowWidth / 2
    for i=1,count do
        local prompt = bar.prompts[i]
        prompt:ClearAllPoints()
        prompt:SetPoint("LEFT", bar, "BOTTOM", x, 22)
        x = x + prompt:GetWidth() + 15
    end
    if message then
        note:ClearAllPoints()
        note:SetPoint("LEFT", bar, "BOTTOM", x, 22)
    end
end

local shortcuts = {
    {"PADDDOWN", "Favorites", "↓"}, {"DIRPADHORIZONTAL", "LinksChannel", "←→"},
    {"PADRSTICK", "Latest", "R3"},
}
local withPlayer = {{"PADDUP", "PlayerMenu", "↑"}, unpack(shortcuts)}
local function updateControls()
    if view and not view.hintTime then
        renderFooter(panel, view.speaker, view.speaker and withPlayer or shortcuts)
    end
end
local function feedback(v, text)
    if not v or view ~= v then return end
    v.hintTime = text and 2 or nil
    if text then renderFooter(panel, v.speaker, nil, text) else updateControls() end
end
-- Resolve the person, not a formatted chat string. The row pins the sender;
-- markup, channel decorations, body links and guessed realms are never targets.
-- Explicitly legacy clients only: Name-Realm, not FirstName LastName.
local function character(s)
    s = name(s)
    if not s or s:find("[:#/]") then return end
    local who, realm = s:match("^([^%-]+)%-(.+)$")
    who = who or s
    if who:find("[%s%-]") then return end
    if realm then
        realm = realm:gsub("%s+", "")
        if realm == "" then return end
    end
    return who, realm
end
-- Use the same identity check when presenting the actions and when executing
-- them. A matching first name alone does not identify a Forever character.
local function isMyCharacter(target)
    if regional(target) then
        local first, last = splitFull(target)
        if not first then return false end
        local me = name(query(NameUtil and NameUtil.GetUnmodifiedUnitFullName, "player"))
            or name(query(UnitName,"player"))
        return (me and me:lower() == target:lower()) or query(NameUtil and NameUtil.IsPlayerMe,first,last)
    end
    local who, realm = character(target)
    local me = name(query(UnitName, "player"))
    if not who or not me or who:lower() ~= me:lower() then return false end
    if not realm then return true end
    local home = name(query(GetNormalizedRealmName)) or name(query(GetRealmName))
    return home and realm:lower() == home:gsub("%s+", ""):lower()
end
local function playerTarget(raw, resolved, initial)
    -- Match character and realm separately. Some APIs omit the local realm
    -- or use a version of the realm name that includes display spaces.
    local who, realm = character(raw)
    if not who then return nil, L.UnknownSender end
    for _,other in ipairs({resolved or false, initial or false}) do
        if other then
            local player, server = character(other)
            if not player or player:lower() ~= who:lower() then return nil, L.NameMismatch end
            if server and realm and server:lower() ~= realm:lower() then return nil, L.RealmMismatch end
            realm = realm or server
        end
    end
    local target = realm and (who .. "-" .. realm) or who
    if isMyCharacter(target) then return nil, L.Self end
    return target
end
local function resolve(v)
    if not v or v ~= view or v.expired then return nil, L.SenderGone end
    if not v.key then return nil, L.NoSender end
    if v.key ~= v.markedKey or not marker:IsShown() then return nil, L.MarkerPending end
    if not v.edit:HasFocus() or chatFor(v.edit) ~= v.frame then return nil, L.ChatChanged end
    if addon.db.diagnosticVisualOnly or not addon.db.autoOpen then return nil, L.ReadOnly end
    if InCombatLockdown and InCombatLockdown() then return nil, L.Combat end
    if B.MenuOpen() then return nil, L.CloseMenus end
    local chat = C_ChatInfo
    if v.restricted or (chat and chat.InChatMessagingLockdown and query(chat.InChatMessagingLockdown) ~= false) then
        return nil, L.ChatRestricted
    end
    if not v.target and not v.tag then return nil, L.NoTarget end
    local frame = v.frame
    local count = frame:GetNumMessages()
    local rank = relocate(v, count)
    if not rank or keyAt(frame,count,rank) ~= v.key then return nil, L.SenderGone end
    local event, args = metadata(frame,count,rank)
    local bn = event == "CHAT_MSG_BN_WHISPER"
    if event == "CHAT_MSG_WHISPER_INFORM" or event == "CHAT_MSG_BN_WHISPER_INFORM" then return nil, L.Outgoing end
    if not bn and not playerEvents[event] then return nil, L.NoTarget end
    if type(args) ~= "table" or public(args[6]) == "GM" then return nil, L.SenderUnreadable end
    local line = public(args[11])
    if line ~= v.line or event ~= v.event then return nil, L.SenderInfoChanged end
    local hasLine = type(line) == "number" and line > 0
    if hasLine and chat and chat.IsChatLineCensored and query(chat.IsChatLineCensored,line) ~= false then
        return nil, L.SenderRestricted
    end
    if bn then
        local uid = public(args[13])
        if type(uid) ~= "number" or uid <= 0 or uid ~= v.uid then return nil, L.UnknownAccount end
        if BNIsSelf and query(BNIsSelf,uid) ~= false then return nil, L.OwnAccount end
        local account = query(C_BattleNet and C_BattleNet.GetAccountInfoByID, uid)
        if not account or public(account.bnetAccountID) ~= uid then return nil, L.AccountUnavailable end
        local tag = name(account.battleTag)
        if not tag or not tag:find("#",1,true) then return nil, L.TagPending end
        if v.tag and v.tag ~= tag then return nil, L.AccountChanged end
        return {uid=uid, name=tag}
    end
    local discord = public(args[18])
    if (type(discord)=="table" and (public(discord.userID) or 0) ~= 0)
        or (event == "CHAT_MSG_COMMUNITIES_CHANNEL" and (public(args[13]) or 0) ~= 0) then
        return nil, L.UnknownCharacter
    end
    local raw, guid = name(args[2]), name(args[12])
    if guid ~= v.guid or raw ~= v.raw then return nil, L.SenderChanged end
    local validLine = hasLine and (not chat or not chat.IsValidChatLine or query(chat.IsValidChatLine,line) == true)
    local live = validLine and name(query(chat and chat.GetChatLineSenderGUID,line)) or nil
    if live and guid and guid ~= live then return nil, L.CharacterMismatch end
    guid = guid or live
    if guid and not guid:find("^Player%-") then return nil, L.NotPlayer end
    if guid and guid == query(UnitGUID,"player") then return nil, L.Self end
    -- A preserved native sender GUID can still identify an older player even
    -- when the transient chat-line lookup has expired. Never use just a label.
    if not validLine and not guid then return nil, L.SenderExpired end
    if regional(raw) then
        local target, why = fullTarget(raw, validLine and line or nil, guid)
        if not target then return nil, why end
        if not v.target or v.target:lower() ~= target:lower() then return nil, L.FullNameChanged end
        if isMyCharacter(target) then return nil, L.Self end
        return {guid=guid, name=target}
    end
    local resolved
    if validLine then
        local _, target = sender(frame,count,rank)
        resolved = target
    elseif guid and GetPlayerInfoByGUID then
        local ok, _, _, _, _, _, who, realm = pcall(GetPlayerInfoByGUID,guid)
        if ok and name(who) then resolved = name(realm) and who .. "-" .. realm or who end
    end
    local target, why = playerTarget(raw, resolved, v.target)
    if not target then return nil, why end
    return {guid=guid, name=target}
end

-- A Battle.net whisper identifies an account, not necessarily a single WoW
-- character. Do not pick a random session or treat a BattleTag as a unit.
local function gameFor(target, friendIndex)
    local bn = C_BattleNet
    local index = friendIndex or query(BNGetFriendIndex, target.uid)
    if type(index) ~= "number" or index < 1 or not bn then return end
    local function sameFriend()
        local friend = query(bn.GetFriendAccountInfo, index)
        return friend and public(friend.bnetAccountID) == target.uid and name(friend.battleTag) == target.name
    end
    if not sameFriend() or (CanGroupWithAccount and query(CanGroupWithAccount, target.uid) ~= true) then return end
    local found, guid
    for i=1, (query(bn.GetFriendNumGameAccounts,index) or 0) do
        local game = query(bn.GetFriendGameAccountInfo,index,i)
        if not game then return end
        if public(game.clientProgram) == (BNET_CLIENT_WOW or "WoW") and public(game.isOnline) == true
            and public(game.isInCurrentRegion) == true and public(game.hasRealmInfo) == true
            and WOW_PROJECT_ID and public(game.wowProjectID) == WOW_PROJECT_ID then
            if found then return nil, L.MultipleCharacters end
            found, guid = public(game.gameAccountID), name(game.playerGuid)
            if type(found) ~= "number" or found <= 0 or not guid or not guid:find("^Player%-") then return end
        end
    end
    if found and sameFriend() and guid ~= query(UnitGUID,"player") then return found, nil, guid end
end

-- Resolve the speaker again on each physical button press. Check
-- permissions before giving up chat focus or preparing a secure action.
local function actionTarget(v)
    if not v then return end
    v.direction = nil
    local target, why = resolve(v)
    if not target then feedback(v, why); return end
    if addon.db.diagnosticNoCommands then feedback(v, L.ActionsDisabled); return end
    return target
end
local function actionError(text)
    if UIErrorsFrame then UIErrorsFrame:AddMessage(L.Prefix .. text, 1, .72, .35) end
end
function addon.LeaveChat(edit)
    -- Unbind before opening a native prompt. ClearFocus uses the game's own
    -- focus-loss path; DeactivateChat can erase drafts, so only use that
    -- fallback for an empty box. Never send text or touch another chat box.
    addon.StopChat()
    if query(edit.HasFocus, edit) and edit.ClearFocus then pcall(edit.ClearFocus, edit) end
    if query(edit.HasFocus, edit) and query(edit.GetText, edit) == "" and ChatFrameUtil and ChatFrameUtil.DeactivateChat then
        pcall(ChatFrameUtil.DeactivateChat, edit)
    end
    if query(edit.HasFocus, edit) ~= false then
        actionError(L.LeaveFailed)
        return false
    end
    return true
end
local function leaveChat(v)
    if view ~= v or not v.edit:HasFocus() or chatFor(v.edit) ~= v.frame then return false end
    return addon.LeaveChat(v.edit)
end

-- Only the hardware Confirm click can run this exact-target action. Use the
-- validated native name (including the Forever surname), never the label,
-- a BattleTag, or text that could introduce macro options or another line.
function B.TargetMacro()
    local v = view
    if not v or not v.speaker then addon.Notify(L.TargetUnavailable); return end
    local target = actionTarget(v)
    if not target then return end
    if target.uid or not target.name:match("^[%a\128-\255 '%-]+$") then
        feedback(v, L.TargetUnavailable)
        return
    end
    return (SLASH_TARGET_EXACT1 or "/targetexact") .. " " .. target.name
end

function B.Block()
    local v = view
    local target = actionTarget(v)
    if not target then return end
    if target.uid then
        -- Battle.net blocking affects the entire account, so defer to the
        -- native confirmation dialog. Never call SetBlocked ourselves.
        if type(StaticPopup_Show) ~= "function" or type(BLOCK_FRIEND_CONFIRMATION) ~= "string" then
            feedback(v, L.IgnoreDialogUnavailable); return
        end
        local text = BLOCK_FRIEND_CONFIRMATION:format(target.name)
        if not leaveChat(v) then return end
        if not query(StaticPopup_Show, "CONFIRM_BLOCK_FRIEND", text, nil, target.uid) then
            actionError(L.IgnoreDialogFailed)
        end
        return
    end
    local friends = C_FriendList
    if not friends or type(friends.AddIgnore) ~= "function" then feedback(v, L.IgnoreUnavailable); return end
    local ignored = (target.guid and query(friends.IsIgnoredByGuid, target.guid))
        or query(friends.IsOnIgnoredList, target.name)
    if not leaveChat(v) then return end
    -- Add only, never toggle: repeated input must not remove a prior block.
    if ignored then actionError(L.AlreadyIgnored); return end
    if query(friends.AddIgnore, target.name) ~= true then actionError(L.AddIgnoreFailed) end
end

function B.Report()
    local v = view
    local target = actionTarget(v)
    if not target then return end
    -- A chat report must refer to this exact chat line. Never substitute a
    -- standalone GUID, the current target or another line from the same player.
    local line = v.line
    if type(line) ~= "number" or line <= 0 or query(C_ChatInfo and C_ChatInfo.IsValidChatLine, line) ~= true then
        feedback(v, L.ReportExpired); return
    end
    local kind = Enum and Enum.ReportType and Enum.ReportType.Chat
    if not kind or not ReportFrame or type(ReportFrame.InitiateReport) ~= "function" or not ReportInfo
        or not PlayerLocation or not C_ReportSystem then feedback(v, L.ReportUnavailable); return end
    if query(ReportFrame.IsShown, ReportFrame) then feedback(v, L.PendingReport); return end
    local loc = query(PlayerLocation.CreateFromChatLineID, PlayerLocation, line)
    if not loc or query(loc.IsValid,loc) ~= true or query(loc.IsChatLineID,loc) ~= true
        or query(C_ReportSystem.CanReportPlayer,loc) ~= true then
        feedback(v, L.ReportBlocked); return
    end
    local info = query(ReportInfo.CreateReportInfoFromType, ReportInfo, kind)
    if not info then feedback(v, L.CreateReportFailed); return end
    if not leaveChat(v) then return end
    -- Only launch the native form. The player chooses reasons and submits.
    local ok, result = pcall(ReportFrame.InitiateReport, ReportFrame, info, target.name, loc, target.uid ~= nil)
    if not ok or result == false then actionError(L.OpenReportFailed) end
end

function B.Invite()
    local v = view
    local target = actionTarget(v)
    if not target then return end
    local party = C_PartyInfo
    if not party then feedback(v, L.InviteUnsupported); return end
    if query(party.IsPartyFull) then feedback(v, L.PartyFull); return end
    if party.CanInvite and query(party.CanInvite) ~= true then feedback(v, L.NoInvitePermission); return end
    local fn, value, guid = party.InviteUnit, target.name, target.guid
    if target.uid then
        local gameID, reason, playerGUID = gameFor(target)
        if not gameID then feedback(v, reason or L.NoOnlineCharacter); return end
        fn, value, guid = C_BattleNet.InviteFriend, gameID, playerGUID
    end
    if guid and query(party.IsGUIDInGroup, guid) then feedback(v, L.AlreadyGrouped); return end
    if type(fn) ~= "function" then feedback(v, L.InviteUnsupported); return end
    if not leaveChat(v) then return end
    local ok, result = pcall(fn, value)
    -- InviteUnit has no acknowledgement. Do not claim server-side success
    -- or handle the game's own confirmation prompts on the user's behalf.
    if not ok or result == false then actionError(L.InviteNotSent) end
end

function B.Whisper()
    local v = view
    if not v then return end
    v.direction = nil
    local target, why = resolve(v)
    if not target then feedback(v, why); return end
    local ok, applied, reason = pcall(addon.Whispers.Apply, target.name, v.edit, target.uid)
    if ok and applied then return true end
    feedback(v, (ok and reason) or L.SwitchWhisperFailed)
end

-- Only borrow the static SmartNavigation cursor art. The live cursor frame
-- owns focus and runs an intro animation, neither of which belongs here.
local function focusArrow(texture)
    for _, atlas in ipairs({"gamepad-largecursor-white", "gamepad-largecursor"}) do
        local info = query(C_Texture and C_Texture.GetAtlasInfo, atlas)
        if info and info.width and info.height and info.width > 0 and info.height > 0 then
            local ok, applied = pcall(texture.SetAtlas, texture, atlas)
            if ok and applied ~= false then
                if atlas == "gamepad-largecursor-white" then
                    local color = GAMEPAD_SMARTNAV_CURSOR_COLOR
                    if color and color.GetRGB then texture:SetVertexColor(color:GetRGB())
                    else texture:SetVertexColor(1, .82, .14) end
                end
                local extent = max(info.width, info.height)
                return info.width / extent, info.height / extent
            end
        end
    end
    -- Only the fallback arrow still uses the original sheet.
    texture:SetTexture(arrowSheet)
    texture:SetTexCoord(832 / 1024, 896 / 1024, .25, .75)
    return 1, 1
end

-- Keep general shortcuts available even for system lines and empty tabs.
local function setSpeaker(label)
    if view then
        view.speaker, view.hintTime = label, nil
        updateControls()
        if not panel:IsShown() then panel:Show() end
    else
        panel:Hide()
        renderFooter(panel)
    end
end

-- A menu is bound to one history entry, not its mutable on-screen rank.
function B.Speaker()
    if view and view.speaker then return view.key, view.speaker end
end
function B.PauseStick()
    if view then view.direction = nil end
end

local function makeHUD()
    marker = CreateFrame("Frame", nil, UIParent)
    marker:SetFrameStrata("FULLSCREEN_DIALOG")
    marker:EnableMouse(false)
    marker:Hide()
    marker:SetClampedToScreen(true)
    local arrow = marker:CreateTexture(nil, "ARTWORK")
    arrow:SetAllPoints(marker)
    marker.widthRatio, marker.heightRatio = focusArrow(arrow)

    panel = makeFooter(UIParent)
    panel:SetFrameStrata("FULLSCREEN_DIALOG")
    local manager = InputDeviceIconSetManager
    if manager and manager.RegisterActiveInputDeviceIconSetUpdatedCallback then
        manager:RegisterActiveInputDeviceIconSetUpdatedCallback(updateControls, panel)
    end
end

-- Snapshot screen coordinates only. Do not reparent native font strings or
-- anchor our frames to pooled chat rows. One row can contain wrapped text.
local function getField(t, k)
    return t[k]
end
local function field(obj, k)
    if type(obj) ~= "table" then return nil end
    local ok, value = pcall(getField, obj, k)
    if ok then return public(value) end
end
local function scaleFor(obj, inheritedScale)
    local objectScale = query(obj.GetEffectiveScale, obj)
    local uiScale = query(UIParent.GetEffectiveScale, UIParent)
    if objectScale and objectScale > 0 and uiScale and uiScale > 0 then
        return objectScale / uiScale
    end
    return inheritedScale or 1
end
local function bounds(obj, inheritedScale)
    if not obj then return end
    local top, bottom = query(obj.GetTop, obj), query(obj.GetBottom, obj)
    if (not top or not bottom or top <= bottom) and type(obj.GetRect) == "function" then
        local ok, _, b, _, h = pcall(obj.GetRect, obj)
        if ok then
            b, h = public(b), public(h)
            if type(b) == "number" and type(h) == "number" and h > 0 then
                bottom, top = b, b + h
            end
        end
    end
    if not top or not bottom or top <= bottom then return end
    local scale = scaleFor(obj, inheritedScale)
    return top * scale, bottom * scale, scale
end
local function rectOf(obj, inheritedScale)
    if not obj then return end
    local top, bottom, scale = bounds(obj, inheritedScale)
    local left, width = query(obj.GetLeft, obj), query(obj.GetWidth, obj)
    if (not top or not left or not width or width <= 0) and type(obj.GetRect) == "function" then
        local ok, l, b, w, h = pcall(obj.GetRect, obj)
        if ok then
            l, b, w, h = public(l), public(b), public(w), public(h)
            if type(l) == "number" and type(b) == "number" and type(w) == "number" and type(h) == "number"
                and w > 0 and h > 0 then
                scale = scaleFor(obj, inheritedScale)
                return (b + h) * scale, b * scale, l * scale, w * scale, scale
            end
        end
    end
    if not top or not left or not width or width <= 0 then return end
    return top, bottom, left * scale, width * scale, scale
end
local function viewport(frame)
    local top, bottom, left, width, scale = rectOf(frame)
    if top then return top, bottom, left, width, scale end
    local container = field(frame, "FontStringContainer")
    if container then
        top, bottom, left, width, scale = rectOf(container)
        if top then return top, bottom, left, width, scale end
    end
    local dock = frame.isDocked and (field(frame, "dock") or GENERAL_CHAT_DOCK)
    local primary = dock and field(dock, "primary")
    if primary and primary ~= frame then
        top, bottom, left, width, scale = rectOf(primary)
        if top then return top, bottom, left, width, scale end
    end
    local bg = field(frame, "Background")
    if bg then
        top, bottom, left, width, scale = rectOf(bg)
        if top then
            local s = scale or 1
            local inTop, inBottom = top - 3 * s, bottom + 6 * s
            local inLeft, inWidth = left + 2 * s, width - 17 * s
            if inTop > inBottom and inWidth > 0 then
                return inTop, inBottom, inLeft, inWidth, scale
            end
        end
    end
end
-- The combat log shrinks the message viewport to make room for its filter
-- strip. The tab bar stays above the strip, at the primary chat's height.
-- Keep this offset separate from the message marker's clipping rectangle.
local function headerTop(region)
    if not region or query(region.IsVisible, region) == false then return end
    local y = query(region.GetTop, region)
    if type(y) == "number" then return y * scaleFor(region) end
end
local function promptBottom(frame, top)
    local dock = frame.isDocked and (field(frame, "dock") or GENERAL_CHAT_DOCK)
    local id = query(frame.GetID, frame)
    local tab = id and (query(FCFTab_GetChatTabByID, id) or _G["ChatFrame"..id.."Tab"])
    local header = max(headerTop(dock) or 0, headerTop(tab) or 0)
    local filters = headerTop(field(frame, "CombatLogQuickButtonFrame"))
    if header <= (filters or top) then
        -- Layout can lag a tab switch. Reserve the usual tab clearance above
        -- the filters even before the dock or tab returns valid bounds.
        local primary = field(dock, "primary")
        local primaryTop = primary and query(primary.GetTop, primary)
        if type(primaryTop) == "number" then top = max(top, primaryTop * scaleFor(primary)) end
        top = max(top, filters or top)
    end
    return max(top + 32, header + 6)
end
local function position(v, frame)
    local top, bottom, left, width, scale = viewport(frame)
    if not top then
        panel:ClearAllPoints()
        panel:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 110)
        v.width = nil
        return
    end
    v.scale, v.top, v.bottom = scale, top, bottom
    local y = promptBottom(frame, top)
    if v.left ~= left or v.width ~= width or v.promptY ~= y then
        v.left, v.width, v.promptY = left, width, y
        panel:ClearAllPoints()
        panel:SetPoint("BOTTOM", UIParent, "BOTTOMLEFT", left + width / 2, y)
    end
end
-- Anchor beside the chat viewport, not to a native frame with potentially
-- unavailable geometry. Use the same UIParent units as the message marker.
function B.PlaceMenu(menu)
    local v = view
    menu:ClearAllPoints()
    if not v or not v.width then menu:SetPoint("CENTER", UIParent); return end
    local x, y = v.left + v.width + 36, v.bottom + 16
    local screenWidth = UIParent:GetWidth()
    if screenWidth and x + menu:GetWidth() + 10 > screenWidth and v.left > menu:GetWidth() + 40 then
        x = v.left - menu:GetWidth() - 36
    end
    menu:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x, y)
end
local function mark(v, row, top, bottom)
    -- Point at the start of a wrapped message, not its last line. Clip to
    -- the viewport and snap to physical pixels so small layout shifts are inert.
    local lines = max(1, (row and query(row.GetNumLines, row)) or 1)
    local lineHeight = (top - bottom) / lines
    top, bottom = min(top, v.top), max(bottom, v.bottom)
    if top <= bottom then return end
    local scale = UIParent:GetEffectiveScale()
    local size = min(24, max(12, v.left - 2))
    local x = math.floor((v.left - 2) * scale + .5) / scale
    local y = math.floor((top - min(top - bottom, lineHeight) / 2) * scale + .5) / scale
    if size ~= v.markSize then
        marker:SetSize(size * marker.widthRatio, size * marker.heightRatio)
        v.markSize = size
    end
    if x ~= v.markX or y ~= v.markY then
        marker:ClearAllPoints()
        marker:SetPoint("RIGHT", UIParent, "BOTTOMLEFT", x, y)
        v.markX, v.markY = x, y
    end
    v.markedKey, v.markedRank = v.key, v.rank
    if not marker:IsShown() then marker:Show() end
    return true
end
local function leadingBounds(v, frame, row)
    local lineHeight = row and query(row.GetLineHeight, row)
    if not lineHeight or lineHeight <= 0 then
        if type(frame.GetFont) == "function" then
            local ok, _, size = pcall(frame.GetFont, frame)
            size = ok and public(size)
            if type(size) == "number" and size > 0 then lineHeight = size end
        end
    end
    lineHeight = (lineHeight and lineHeight > 0 and lineHeight or 18) * (v.scale or 1)
    local insertTop = query(frame.GetInsertMode, frame) == (SCROLLING_MESSAGE_FRAME_INSERT_MODE_TOP or 1)
    if insertTop then
        return v.top, max(v.bottom, v.top - lineHeight)
    end
    return min(v.top, v.bottom + lineHeight), v.bottom
end
local function scanContainer(frame, key)
    local container = field(frame, "FontStringContainer")
    if not container or type(container.GetRegions) ~= "function" then return nil, 0 end
    local function match(ok, ...)
        if not ok then return nil, 0 end
        local found, count = nil, 0
        for i = 1, select("#", ...) do
            local region = public(select(i, ...))
            if type(region) == "table" and not (region.IsForbidden and region:IsForbidden()) then
                local info = field(region, "messageInfo")
                if info ~= nil then
                    count = count + 1
                    if key ~= nil and info == key and not found then found = region end
                end
            end
        end
        return found, count
    end
    return match(pcall(container.GetRegions, container))
end
local function findInContainer(frame, key)
    local region = scanContainer(frame, key)
    return region
end
local function findRow(frame, rows, rowIndex, key, buffer)
    local hasBuffer = key ~= nil and buffer ~= nil and type(buffer.GetEntryAtIndex) == "function"
    local hasRows = type(rows) == "table" and #rows > 0
    if hasRows then
        local row = public(rows[rowIndex])
        if not hasBuffer then return row, row ~= nil, rowIndex, false end
        if row and field(row, "messageInfo") == key then return row, true, rowIndex, false end
        local hasAnyInfo = false
        for i = 1, #rows do
            local candidate = public(rows[i])
            if candidate then
                local info = field(candidate, "messageInfo")
                if info == key then return candidate, true, i, false end
                if info ~= nil then hasAnyInfo = true end
            end
        end
        local region = findInContainer(frame, key)
        if region then return region, true, rowIndex, false end
        if hasAnyInfo then return nil, false, rowIndex, false end
        return row, row ~= nil, rowIndex, false
    end
    if hasBuffer then
        local region = findInContainer(frame, key)
        if region then return region, true, rowIndex, false end
    end
    return nil, false, rowIndex, true
end
local function scroll(v, offset)
    local frame = v.frame
    local limit = query(frame.GetMaxScrollRange, frame)
    v.offset = max(0, min(offset, limit or (frame:GetNumMessages() - 1)))
    offset = v.offset
    if frame:GetScrollOffset() == offset then return end
    if offset == 0 and frame.ScrollToBottom then frame:ScrollToBottom()
    else
        frame:SetScrollOffset(offset)
        if frame.ResetAllFadeTimes then frame:ResetAllFadeTimes() end
    end
end
local function clearSender(v)
    v.event, v.line, v.guid, v.uid = nil, nil, nil, nil
    v.raw, v.target, v.tag = nil, nil, nil
end
local function clearSelection(v, expired)
    clearSender(v)
    setSpeaker(nil)
    v.key, v.rank, v.markedKey, v.markedRank = nil, nil, nil, nil
    v.expired = expired
end
local function refreshSelection(v, move)
    local frame = v.frame
    local count, offset = frame:GetNumMessages(), v.offset
    position(v, frame)
    if count < 1 then
        if v.rank or v.expired or not panel:IsShown() then clearSelection(v, false) end
        v.offset = 0
        -- Indicate the insertion edge without selecting a player or reusing the last row.
        if v.width then mark(v, nil, leadingBounds(v, frame)) else marker:Hide() end
        return
    end
    -- If a line aged out, don't substitute another speaker until the
    -- player deliberately navigates.
    local rank
    if not v.expired then
        rank = relocate(v, count)
        -- A new message changes rank, not screen position. Ignore any native
        -- right-stick displacement; only our own intended offset is authoritative.
        if rank and v.rank then offset = offset + rank - v.rank end
    end
    if not rank then
        if not v.expired then
            clearSelection(v, true)
            if v.direction then v.direction = 0 end -- stop a held auto-repeat
            marker:Hide()
            return
        end
        if not move then return end
        rank = move > 0 and count or 1
    elseif move then
        rank = max(1, min(count, rank + move))
    end
    local key = keyAt(frame, count, rank)
    local restricted = query(C_ChatInfo and C_ChatInfo.InChatMessagingLockdown)
    local changed = not v.rank or key ~= v.key or v.restricted ~= restricted or (not key and rank ~= v.rank)
    if changed then
        local author
        clearSender(v)
        if key and not restricted then
            local ok, label, target, tag = pcall(sender, frame, count, rank)
            if ok and not (target and isMyCharacter(target)) then
                author, v.target, v.tag = public(label), name(target), name(tag)
            end
            local event, args = metadata(frame, count, rank)
            if type(args) == "table" then
                v.event, v.line, v.guid, v.uid = event, public(args[11]), name(args[12]), public(args[13])
                v.raw = name(args[2])
            end
        end
        setSpeaker(author)
    end
    v.rank, v.count, v.key, v.restricted, v.expired = rank, count, key, restricted, false

    local rows = public(frame.visibleLines)
    local hasRows = type(rows) == "table" and #rows > 0
    local containerRows = 0
    if not hasRows and v.width then
        local _, n = scanContainer(frame, nil)
        containerRows = n
    end
    -- Without line geometry, scroll the selected message to the leading edge
    -- instead of guessing a pixel height or drawing on the wrong line.
    local capacity = v.width and (hasRows and #rows or (containerRows > 0 and containerRows)) or 1
    local wanted = min(rank - 1, max(offset, rank - capacity))
    scroll(v, wanted)
    offset = v.offset
    local rowIndex = rank - offset
    -- Keep the last committed arrow in place across transient native layout
    -- passes. Never hide/show it per scroll tick or attach it to a recycled row.
    if frame.isDisplayDirty or frame.isLayoutDirty then return end
    if not v.width then marker:Hide(); return end
    local buffer = public(frame.historyBuffer)
    local row, matched, foundIndex, noRows = findRow(frame, rows, rowIndex, key, buffer)
    if foundIndex then rowIndex = foundIndex end
    if matched then
        local top, bottom = bounds(row, v.scale)
        if top then
            if rowIndex > 1 and (top > v.top + .5 or bottom < v.bottom - .5) then
                scroll(v, offset + 1)
                if v.offset ~= offset then return end
            end
            if mark(v, row, top, bottom) then return end
            if offset == rank - 1 and frame:GetScrollOffset() == offset then
                local leadTop, leadBottom = leadingBounds(v, frame, row)
                mark(v, row, leadTop, leadBottom)
            end
            return
        end
        if offset < rank - 1 then
            scroll(v, rank - 1)
            if v.offset ~= offset then return end
        end
        if offset == rank - 1 and frame:GetScrollOffset() == offset then
            local leadTop, leadBottom = leadingBounds(v, frame, row)
            mark(v, row, leadTop, leadBottom)
        end
    elseif noRows and offset == rank - 1 and frame:GetScrollOffset() == offset then
        local leadTop, leadBottom = leadingBounds(v, frame, nil)
        mark(v, nil, leadTop, leadBottom)
    end
end

-- Once chat loses focus B.Latest can't run. Release the original frame
-- directly, never a newly selected tab, and never reopen the input box.
local function finishScroll(v, latest)
    if v.locked then unlockScroll(v) end
    if latest then pcall(scroll, v, 0) end
end
function B.RestoreScrolling()
    if deferredScroll and not (InCombatLockdown and InCombatLockdown()) then
        local old = deferredScroll
        deferredScroll = nil
        finishScroll(old, old.latest)
    end
end
function B.Stop(latest)
    local v = view
    view = nil
    if v and (v.locked or latest) then
        -- Do not retain message handles or alter navigation in combat.
        if InCombatLockdown and InCombatLockdown() then
            deferredScroll = {frame=v.frame, locked=v.locked, restoreAllowed=v.restoreAllowed,
                              panelInfo=v.panelInfo, latest=latest}
        else
            finishScroll(v, latest)
        end
    end
    if marker then marker:Hide() end
    if panel then setSpeaker(nil) end
end
function B.Active() return view ~= nil end
function B.Frame() return view and view.frame end
function B.Start(edit)
    local frame = chatFor(edit)
    if not frame then return false end
    if not panel then makeHUD() end
    B.RestoreScrolling()
    -- Chat shortcuts and the HUD are available immediately. Let the client
    -- own scrolling and don't inspect senders until the first upward gesture.
    view = { frame = frame, edit = edit, locked = false }
    position(view, frame)
    setSpeaker(nil)
    return true
end
-- Selection updates run less often than native drawing. Correct external
-- changes on the intervening frames too, without repeating a stick action.
function B.PinViewport()
    local v = view
    if not v or not v.locked or v.expired or not v.rank then return end
    local frame = v.frame
    local needsMark = not frame.isDisplayDirty and not frame.isLayoutDirty
        and (not marker or not marker:IsShown() or v.markedKey ~= v.key or v.markedRank ~= v.rank)
    if not needsMark and not frame.isDisplayDirty and frame:GetScrollOffset() == v.offset then return end
    if chatFor(v.edit) ~= frame then return end
    local count = frame:GetNumMessages()
    if needsMark or count ~= v.count or (v.key and keyAt(frame, count, v.rank) ~= v.key) then
        refreshSelection(v)
    elseif frame:GetScrollOffset() ~= v.offset then
        scroll(v, v.offset)
    end
end
function B.Latest()
    local v = view
    if not v or not v.edit:HasFocus() or chatFor(v.edit) ~= v.frame
        or (InCombatLockdown and InCombatLockdown()) or B.MenuOpen() then return end
    v.direction = nil
    if v.locked then
        unlockScroll(v)
        clearSelection(v, false)
        marker:Hide()
    end
    scroll(v, 0)
end
function B.Stick(x, y)
    local v = view
    if math.abs(y) <= math.abs(x) * 1.15 then
        if v.direction then v.direction = 0 end -- cancel repeat until neutral
        return
    end
    if v.direction ~= nil or chatFor(v.edit) ~= v.frame then return end
    local first = not v.locked
    if first then
        if y <= 0 or v.frame:GetNumMessages() == 0 then return end
        lockScroll(v)
    end
    v.direction = y > 0 and 1 or -1
    v.held, v.delay = 0, .34
    -- relocate() already starts at offset + 1, the bottom visible message.
    -- Only a subsequent flick or a held-stick repeat should step past it.
    refreshSelection(v, not first and v.direction)
end
function B.Update(elapsed)
    local v = view
    if chatFor(v.edit) ~= v.frame then return false end
    if not v.locked then
        position(v, v.frame)
        return true
    end
    local move
    if v.hintTime then
        v.hintTime = v.hintTime - elapsed
        if v.hintTime <= 0 then feedback(v) end
    end
    if v.direction and v.direction ~= 0 then
        v.held, v.delay = v.held + elapsed, v.delay - elapsed
        if v.delay <= 0 then
            move = v.direction
            v.delay = v.held < 1 and .16 or (v.held < 2 and .10 or .06)
        end
    end
    refreshSelection(v, move)
    return true
end

-- Group Browser and Friends share the two-button HUD. Use native selection,
-- never a pooled row or a transient gamepad hover target.
do
    local listener = CreateFrame("Frame")
    local padName = addonName .. "GroupBrowserPad"
    local left, top = GAMEPAD_FACE_LEFT or "PAD3", GAMEPAD_FACE_TOP or "PAD4"
    local friendsPanel, syncFinder

    local function browsing(browser, parent)
        return parent:IsVisible() and browser:IsVisible()
            and parent.selectedTab == (LFGPARENT_BROWSING_TAB_INDEX or 2) and not browser.searching
    end
    local function selectedResult(browser, parent)
        if not browsing(browser, parent) or browser.searchFailed then return end
        local selected = browser.selectionBehavior:GetSelectedElementData()
        local data = selected[1] and selected[1].data
        local id = data and not data.dividerType and public(data.resultID)
        if type(id) == "number" and id > 0 then return id end
    end

    local function listing(id)
        if C_ChatInfo and C_ChatInfo.InChatMessagingLockdown and C_ChatInfo.InChatMessagingLockdown() then return end
        local info = public(C_LFGList.GetSearchResultInfo(id))
        if not info or info.isDelisted or info.hasSelf or info.censored then return end
        if info.searchResultID and info.searchResultID ~= id then return end
        -- The listing title is not a player. Use the same name and member
        -- count as the client's Name column and Invite button.
        local who, count = name(info.leaderName), public(info.numMembers)
        if who and who:find("%S") and type(count) == "number" and count >= 1 then
            return {id=id, who=who, solo=count == 1}
        end
    end

    local function inputStyle()
        local manager = InputDeviceIconSetManager
        local style = query(manager and manager.GetActiveInputDeviceIconSet, manager)
        if style and style ~= "Generic" then return style end
        local gp = C_GamePad
        local state = query(gp and gp.GetDeviceMappedState, query(gp and gp.GetActiveDeviceID))
        return state and public(state.labelStyle) or "Generic"
    end
    local function faceKeys(style)
        -- Reverse uses the Switch layout: X above, Y to the left.
        if style == "Reverse" then return top, left end
        return left, top
    end
    local function faceActions(style, primary, secondary)
        local x, y = faceKeys(style)
        local actions = {}
        if primary then actions[1] = {x, primary, style == "Shapes" and "□" or "X"} end
        if secondary then actions[#actions+1] = {y, secondary, style == "Shapes" and "△" or "Y"} end
        return actions
    end
    local function faceHeld(only)
        local gp = C_GamePad
        local state = query(gp and gp.GetDeviceMappedState)
        local buttons = state and public(state.buttons)
        if not buttons then return false end
        local base = buttons[0] ~= nil and 0 or 1
        local x, y = query(gp.ButtonBindingToIndex, left), query(gp.ButtonBindingToIndex, top)
        return (only ~= top and x and x >= 0 and buttons[x + base])
            or (only ~= left and y and y >= 0 and buttons[y + base])
    end
    local function blocked(parent)
        local db = addon.db
        local manager = GamepadMode and GamepadMode.FrameControlsManager
        local active = manager and manager.isUIFocused and query(manager.GetActiveFrame, manager)
        return (InCombatLockdown and InCombatLockdown()) or B.Active()
            or (addon.settingsWindow and addon.settingsWindow:IsShown())
            or (addon.Links and addon.Links.IsOpen())
            or (active and active ~= parent) or (not active and friendsPanel and parent ~= friendsPanel)
            or (db and (db.diagnosticVisualOnly or db.diagnosticNoCommands))
            or B.MenuOpen() or (GameMenuFrame and GameMenuFrame:IsVisible())
            or query(GetCurrentKeyBoardFocus) or query(addon.GetActiveEditBox)
    end
    local function makePad(id, onClick)
        local pad = CreateFrame("Button", id, UIParent, "SecureHandlerStateTemplate")
        pad:EnableMouse(false)
        pad:RegisterForClicks("AnyDown", "AnyUp")
        pad:SetScript("OnClick", onClick)
        pad:SetAttribute("_onstate-combat", [[
            if newstate == "combat" then self:ClearBindings() end
        ]])
        RegisterStateDriver(pad, "combat", "[combat] combat; idle")
        return pad
    end

    local function attach()
        local browser, parent = LFGBrowseFrame, LFGParentFrame
        if not browser or not parent or not browser.selectionBehavior or not browser.UpdateButtonState then return end
        listener:UnregisterEvent("ADDON_LOADED")
        local plate = makeFooter(browser, parent)
        local resultID, current, owner, bound, held, failed, rendered
        local refresh, sync
        local function release()
            held = false
            if not bound or (InCombatLockdown and InCombatLockdown()) then return end
            local ok, cleared = pcall(ClearOverrideBindings, owner)
            if ok and cleared ~= false then bound = nil end
        end
        local function hide()
            release()
            rendered = nil
            if plate:IsShown() then plate:Hide() end
            renderFooter(plate)
        end

        -- Only solo invitations use an addon click handler. Never open chat
        -- from addon Lua: it contaminates the native gamepad focus transition.
        local function onInvite(_, button, down)
            if button ~= "LeftButton" then return end
            if not down then held = false; return end
            if held or not bound or not current or not current.solo or not plate:IsVisible() or blocked(parent) then return end
            held = true
            local id = query(selectedResult, browser, parent)
            local live = id and query(listing, id)
            if not live or not live.solo or id ~= current.id or live.who ~= current.who
                or inputStyle() ~= bound then refresh(); return end
            local target = browser.GroupInviteButton
            if not target or not target:IsEnabled() then
                actionError(L.InviteUnavailable); return
            end
            local party = C_PartyInfo
            if party and (query(party.IsPartyFull) or (party.CanInvite and not query(party.CanInvite))) then
                actionError(L.CannotInvite); return
            end
            local ok, done = pcall(party and party.InviteUnit, live.who)
            if not ok or done == false then actionError(L.InvitationFailed) end
            sync()
        end
        local function nativeTarget(button)
            if not button or not button:IsVisible() or not button:IsEnabled() then return end
            local key = button:GetName()
            if key and _G[key] == button then return key end
        end
        local function bind(style, xTarget, yTarget)
            if not owner then owner = makePad(padName, onInvite) end
            local x, y = faceKeys(style)
            bound = style -- release must unwind a partially installed pair
            if xTarget and SetOverrideBindingClick(owner, true, x, xTarget, "LeftButton") == false then return false end
            -- Native refresh preserves category/activities and owns the protected search.
            if yTarget and SetOverrideBindingClick(owner, true, y, yTarget, "LeftButton") == false then return false end
            return true
        end
        local elapsed = 0
        local function tick(_, dt)
            elapsed = elapsed + dt
            if elapsed >= .08 then elapsed = 0; sync() end
        end
        sync = function()
            if not browsing(browser, parent) or blocked(parent) then
                if bound or plate:IsShown() then hide() end
                return
            end
            -- Refresh belongs to the browser, not to a selected search result.
            local style = inputStyle()
            local id, who = current and current.id, current and current.who
            local xTarget = current and (current.solo and padName or query(nativeTarget, browser.SendMessageButton))
            local yTarget = query(nativeTarget, browser.RefreshButton)
            if rendered and (rendered.style ~= style or rendered.id ~= id or rendered.who ~= who
                or rendered.x ~= xTarget or rendered.y ~= yTarget) then hide() end
            if not bound and not failed and (xTarget or yTarget) and browser.RefreshButton
                and SetOverrideBindingClick and ClearOverrideBindings and RegisterStateDriver then
                if faceHeld() then return end
                local ok, installed = pcall(bind, style, xTarget, yTarget)
                if not ok or not installed then failed = true; release() end
                rendered = nil
            end
            if not bound and not current then return end
            if rendered then return end
            rendered = {style=style, id=id, who=who, x=xTarget, y=yTarget}
            if bound then
                local primary = xTarget and (current.solo and 'InvitePlayer' or 'WhisperLeader')
                renderFooter(plate, who, faceActions(style, primary, yTarget and 'SearchAgain'))
            else
                renderFooter(plate, who, nil, current.solo and L.Solo or L.Leader)
            end
            if not plate:IsShown() then plate:Show() end
        end
        syncFinder = sync
        local function close()
            resultID, current, failed = nil, nil, nil
            listener:SetScript("OnUpdate", nil)
            hide()
        end
        refresh = function()
            if not browsing(browser, parent) then close(); return end
            resultID = query(selectedResult, browser, parent)
            current = resultID and query(listing, resultID)
            if not current then failed = nil end
            -- Watch focus and button availability even when the result list is empty.
            -- Never poll the scroll tree or perform an action from OnUpdate.
            listener:SetScript("OnUpdate", tick)
            sync()
        end
        hooksecurefunc(browser, "UpdateButtonState", refresh)
        -- Release X/Y as soon as chat takes focus. Leave all navigation to the game.
        if browser.SendMessageButton then browser.SendMessageButton:HookScript("OnClick", sync) end
        browser:HookScript("OnShow", refresh)
        browser:HookScript("OnHide", close)
        for _, event in ipairs({"LFG_LIST_SEARCH_RESULT_UPDATED", "PLAYER_REGEN_DISABLED",
            "PLAYER_REGEN_ENABLED", "PLAYER_LEAVING_WORLD", "GAME_PAD_ACTIVE_CHANGED",
            "GAME_PAD_CONFIGS_CHANGED", "GAME_PAD_CONNECTED", "GAME_PAD_DISCONNECTED"}) do
            listener:RegisterEvent(event)
        end
        listener:SetScript("OnEvent", function(_, event, id)
            if event == "PLAYER_LEAVING_WORLD" then close(); return end
            if event == "PLAYER_REGEN_ENABLED" then release() end
            if event == "LFG_LIST_SEARCH_RESULT_UPDATED" and (not resultID or public(id) ~= resultID) then return end
            if event:find("^GAME_PAD_") then failed = nil end
            refresh()
        end)
        refresh()
    end

    listener:RegisterEvent("ADDON_LOADED")
    listener:SetScript("OnEvent", function(_, _, loaded)
        if loaded == "Blizzard_GroupFinder_VanillaStyle" then attach() end
    end)
    attach()

    -- The original panel records a friend type/index. The newer Social UI
    -- selects tree nodes containing an account snapshot. A roster reorder can
    -- reuse that index, so check the current account against the selected node.
    local function selectedFriend(parent, pane, modern)
        local index, snapshot
        if modern then
            local node = pane.selectionBehavior:GetFirstSelectedElementData()
            local data = node and public(node:GetData())
            snapshot = data and public(data.accountInfo)
            if not snapshot then return end
            index = public(data.friendIndex)
        else
            index = public(parent.selectedFriend)
        end
        if type(index) ~= "number" or index < 1 then return end
        if not modern and parent.selectedFriendType == FRIENDS_BUTTON_TYPE_WOW then
            if query(C_FriendList.IsLegacyFriendSystemEnabled) == false then return end
            local info = public(C_FriendList.GetFriendInfoByIndex(index))
            local who = info and name(info.name)
            local guid = info and name(info.guid)
            if not who or not guid or guid == query(UnitGUID, "player") or isMyCharacter(who) then return end
            return {index=index, who=who, guid=guid, online=public(info.connected) == true}
        end
        if not modern and parent.selectedFriendType ~= FRIENDS_BUTTON_TYPE_BNET then return end
        local info = public(C_BattleNet.GetFriendAccountInfo(index))
        local uid = info and public(info.bnetAccountID)
        if type(uid) ~= "number" or uid <= 0 or (snapshot and public(snapshot.bnetAccountID) ~= uid)
            or (BNIsSelf and query(BNIsSelf, uid) ~= false) then return end
        local game = public(info.gameAccountInfo)
        local tag = name(info.battleTag)
        local title = name(query(C_BattleNet.GetDefaultTitleWhisperTarget, uid))
        local who = title or tag
        if not who or not game or (not title and not who:find("#", 1, true)) then return end
        return {index=index, uid=uid, name=tag, who=who, online=public(game.isOnline) == true}
    end

    local function inviteTarget(row)
        local party = C_PartyInfo
        if not party or not row.online or query(party.IsPartyFull)
            or (party.CanInvite and query(party.CanInvite) ~= true) then return end
        local value, guid = row.who, row.guid
        if row.uid then
            local gameID, _, player = gameFor(row, row.index)
            if not gameID or not C_BattleNet.InviteFriend then return end
            value, guid = gameID, player
        elseif not party.InviteUnit then return end
        if query(party.IsGUIDInGroup, guid) then return end
        -- Some native party buttons request to join the friend's group or
        -- suggest a player to its leader. Y must only issue a direct invite.
        local kind = query(GetDisplayedInviteType, guid)
        if kind and kind ~= "INVITE" and kind ~= "INVITE_CROSS_FACTION" then return end
        return value
    end

    local function sameFriend(a, b)
        return a and b and a.index == b.index and a.uid == b.uid and a.guid == b.guid
            and a.who == b.who and a.name == b.name and a.online == b.online
    end

    local function watchPane(parent, pane, modern)
        local id = addonName .. (modern and "SocialFriendsPad" or "FriendsPad")
        local send = not modern and FriendsFrameSendMessageButton
        local plate = makeFooter(pane, parent)
        local watch = CreateFrame("Frame")
        local owner, bound, held, current, failed, rendered
        local refresh, sync

        local function available()
            if not parent:IsVisible() or not pane:IsVisible() or friendsPanel ~= parent then return false end
            if modern then
                if parent:GetSelectedTab() ~= SocialUITabType.Friends or parent:GetActiveSideWindowType() then return false end
            elseif (parent.selectedTab and parent.selectedTab ~= FRIEND_TAB_FRIENDS)
                or (parent.IgnoreListWindow and parent.IgnoreListWindow:IsVisible())
                or (pane.RIDWarning and pane.RIDWarning:IsVisible()) then return false end
            return pane.ScrollBox:IsVisible() and not (FriendsFriendsFrame and FriendsFriendsFrame:IsVisible())
                and not query(C_SocialRestrictions and C_SocialRestrictions.IsFriendsDisabled)
                and not query(C_ChatInfo and C_ChatInfo.InChatMessagingLockdown)
        end

        local function release()
            held = false
            if not bound or (InCombatLockdown and InCombatLockdown()) then return end
            local ok, cleared = pcall(ClearOverrideBindings, owner)
            if ok and cleared ~= false then bound = nil end
        end
        local function hide()
            release()
            rendered = nil
            if plate:IsShown() then plate:Hide() end
        end
        local function liveFriend()
            if not bound or not plate:IsVisible() or not query(available) or inputStyle() ~= bound then return end
            local live = query(selectedFriend, parent, pane, modern)
            if sameFriend(live, current) then return live end
        end
        local function onInvite(_, button, down)
            if button ~= "LeftButton" then return end
            if not down then held = false; return end
            if held or not current or not current.invite or blocked(parent) then return end
            held = true
            local live = liveFriend()
            if not live or query(inviteTarget, live) ~= current.invite then
                refresh(); actionError(L.FriendChanged); return
            end
            local fn = live.uid and C_BattleNet.InviteFriend or C_PartyInfo.InviteUnit
            local ok, result = pcall(fn, current.invite)
            if not ok or result == false then actionError(L.InviteNotSent) end
        end

        -- SocialUIFrame has no Send Message button. OPENCHAT opens the box
        -- natively; only retarget that focused box on a physical X press.
        -- Never intercept Enter, /commands, or other callers of OpenChat.
        local function afterOpen(text, frame)
            if not bound or type(text) ~= "nil" or frame ~= nil or B.MenuOpen()
                or (InCombatLockdown and InCombatLockdown()) then return end
            local x = faceKeys(bound)
            if not faceHeld(x) then return end
            local box = query(addon.GetActiveEditBox)
            local row = box and liveFriend()
            hide()
            if not row or not row.online or query(ChatFrameUtil.GetActiveWindow) ~= box then return end
            local ok, done, why = pcall(addon.Whispers.Apply, row.who, box, row.uid)
            if not ok or not done then actionError(why or L.FriendWhisperFailed) end
        end
        local function bind(style)
            if not owner then owner = makePad(id, onInvite) end
            local x, y = faceKeys(style)
            bound = style -- include partial installs in rollback
            if modern then
                if SetOverrideBinding(owner, true, x, "OPENCHAT") == false then return false end
            elseif SetOverrideBindingClick(owner, true, x, send:GetName(), "LeftButton") == false then return false end
            if current.invite and SetOverrideBindingClick(owner, true, y, id, "LeftButton") == false then return false end
            return true
        end
        sync = function()
            if blocked(parent) or not query(available) then hide(); return end
            local style = inputStyle()
            local ready = current and current.online and (modern or (send and send:IsVisible() and send:IsEnabled()))
            if bound and (not ready or bound ~= style) then release() end
            if ready and not bound and not failed then
                if faceHeld() then hide(); return end
                local ok, installed = pcall(bind, style)
                if not ok or not installed then failed = true; release() end
            end
            -- The idle tick only checks focus and layout, not the roster or icons.
            if rendered == (bound or false) then return end
            rendered = bound or false
            local who = current and current.who or L.Friend
            if bound and ready then
                local actions = faceActions(style, 'WhisperFriend', current.invite and 'GroupInvite')
                local note = not current.invite and "|cffaaaaaa" .. L.InviteDisabled .. "|r" or nil
                renderFooter(plate, who, actions, note)
            else
                local text = not current and L.ChooseFriend or not current.online and L.FriendOffline or L.ShortcutsUnavailable
                renderFooter(plate, who, nil, text)
            end
            if not plate:IsShown() then plate:Show() end
        end
        refresh = function()
            if friendsPanel ~= parent or not pane:IsVisible() then return end
            local row = query(selectedFriend, parent, pane, modern)
            if row then row.invite = query(inviteTarget, row) end
            if (row or current) and (not sameFriend(row, current) or row.invite ~= current.invite) then hide() end
            current, failed = row, nil
            sync()
        end

        local elapsed = 0
        local function tick(_, dt)
            elapsed = elapsed + dt
            if elapsed >= .08 then elapsed = 0; sync() end
        end
        local function close()
            watch:SetScript("OnUpdate", nil)
            hide()
            current = nil
            if friendsPanel == parent then friendsPanel = nil end
            if syncFinder then syncFinder() end
        end
        local function show()
            friendsPanel = parent
            if syncFinder then syncFinder() end
            watch:SetScript("OnUpdate", tick)
            refresh()
        end
        if modern then
            pane.selectionBehavior:RegisterCallback(SelectionBehaviorMixin.Event.OnSelectionChanged, refresh, watch)
            hooksecurefunc(pane, "Refresh", refresh)
            hooksecurefunc(ChatFrameUtil, "OpenChat", afterOpen)
        else
            hooksecurefunc("FriendsFrame_SelectFriend", refresh)
            if send then send:HookScript("OnClick", sync) end
        end
        pane:HookScript("OnShow", show)
        pane:HookScript("OnHide", close)
        for _, event in ipairs({"FRIENDLIST_UPDATE", "BN_FRIEND_LIST_SIZE_CHANGED", "BN_FRIEND_INFO_CHANGED",
            "BN_DISCONNECTED", "GROUP_ROSTER_UPDATE", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
            "GAME_PAD_ACTIVE_CHANGED", "GAME_PAD_CONFIGS_CHANGED", "GAME_PAD_CONNECTED", "GAME_PAD_DISCONNECTED",
            "PLAYER_LEAVING_WORLD"}) do watch:RegisterEvent(event) end
        watch:SetScript("OnEvent", function(_, event)
            if event == "PLAYER_LEAVING_WORLD" then close(); return end
            if event == "PLAYER_REGEN_ENABLED" then release() end
            refresh()
        end)
        if pane:IsVisible() then show() end
    end

    function B.WatchFriends()
        local loader = CreateFrame("Frame")
        local legacy, modern
        local function install(_, event, loaded)
            if event == "ADDON_LOADED" and loaded ~= "Blizzard_FriendsFrame" and loaded ~= "Blizzard_SocialUI" then return end
            if not legacy and FriendsFrame and FriendsListFrame then
                legacy = true
                watchPane(FriendsFrame, FriendsListFrame, false)
            end
            local pane = SocialUIFrame and SocialUIFrame.FriendsList
            if not modern and pane and pane.selectionBehavior then
                modern = true
                watchPane(SocialUIFrame, pane, true)
            end
            if (legacy and modern) or event == "PLAYER_LOGIN" then
                loader:UnregisterEvent("PLAYER_LOGIN")
                loader:UnregisterEvent("ADDON_LOADED")
            end
        end
        loader:RegisterEvent("ADDON_LOADED")
        loader:RegisterEvent("PLAYER_LOGIN")
        loader:SetScript("OnEvent", install)
        install()
    end
end
