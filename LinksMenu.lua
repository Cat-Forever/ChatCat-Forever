-- Chat Links for ChatCat. Adapted from ControllerCompanion v1.2.4,
-- LinksMenu.lua and DirectionalMenu.lua, copyright (c) 2026 Mathis Becker.
-- MIT: see LICENSE-ControllerCompanion.txt. No external add-on required.
local _, addon = ...
local ns, L = addon.Links, addon.L

local function mappedState()
  local api = C_GamePad
  if not api or not api.GetDeviceMappedState then return end
  local id = api.GetActiveDeviceID and api.GetActiveDeviceID()
  return api.GetDeviceMappedState(id)
end
function ns.IsKeyHeld(key)
  local ok, state = pcall(mappedState)
  local buttons = ok and state and state.buttons
  if not buttons or not C_GamePad.ButtonBindingToIndex then return end
  local index = C_GamePad.ButtonBindingToIndex(key)
  if index and index>=0 then return buttons[index+(buttons[0]~=nil and 0 or 1)] end
end
function ns.RightStick()
  local ok,state = pcall(mappedState)
  if not ok or not state or not state.sticks or not C_GamePad.StickIndexToConfigName then return end
  for i,stick in ipairs(state.sticks) do
    if C_GamePad.StickIndexToConfigName(i-1)=='Right' then return stick.x,stick.y end
  end
end

-- Each number is the number of tips in one column, starting with the link.
-- Prefer a full-size row. On a handheld, two short tips often fit vertically
-- without reducing the font size. Rings/trinkets can use a second column.
local columnsByCount = {
  {{1}},
  {{1,1}, {2}},
  {{1,1,1}, {1,2}, {2,1}, {3}},
}
local GAP, READABLE_SCALE = 10, 0.8

local function FitTooltips(tips, count, leftRoom, rightRoom, height, overlayRoom, overlayRight)
  local best, fallback
  for _,pattern in ipairs(columnsByCount[count]) do
    local columns, index, width, tallest = {}, 1, 0, 0
    -- Align the item names across the first row, below "Currently equipped".
    local heading = #pattern > 1 and tips[2].header or 0
    for i,rows in ipairs(pattern) do
      local col = {first=index, last=index+rows-1, width=0, height=i==1 and heading or 0}
      for j=col.first,col.last do
        local tip = tips[j]
        col.width = math.max(col.width, tip.width)
        col.height = col.height + tip.height + (j==col.first and 0 or GAP)
      end
      columns[i],index = col,col.last+1
      width = width + col.width + (i==1 and 0 or GAP)
      tallest = math.max(tallest, col.height)
    end

    -- Try the whole group on one side first, then split at column boundaries.
    local maxScale = math.min(1, height/tallest)
    local firstWidth = width
    for split=#columns,1,-1 do
      local rest = width-firstWidth-GAP
      for side=1,2 do
        local right = (rightRoom >= leftRoom) == (side==1)
        local scale = math.min(maxScale, (right and rightRoom or leftRoom)/firstWidth)
        if rest>0 then scale = math.min(scale, (right and leftRoom or rightRoom)/rest) end
        if not best or scale > best.scale then
          best = {columns=columns, split=split, right=right, scale=scale, height=tallest, heading=heading}
          if scale==1 then return best end
        end
      end
      firstWidth = firstWidth-columns[split].width-GAP
    end

    -- If the model leaves almost no side space, borrow the smallest possible
    -- strip of the list, never the model. Move the group, not individual tips.
    local scale = math.min(READABLE_SCALE, maxScale, overlayRoom/width)
    if not fallback or scale>fallback.scale or (scale==fallback.scale and width<fallback.overlayWidth) then
      fallback = {columns=columns, split=#columns, right=overlayRight, scale=scale, height=tallest,
                  heading=heading, overlayWidth=width}
    end
  end
  if fallback.scale > best.scale then return fallback end
  return best
end

-- Build once on first use, after ChatCat's language and saved data are ready.
function ns.BuildMenu()
  local HEIGHT = 594 -- as tall as the professions window
  local ROW_HEIGHT = 22
  local VISIBLE_ROWS -- as many as fit, set below
  local LIST_WIDTH = 657 -- the quest-log panel (window 705 wide); rows sit 8 in from its edges
  local LIST_PADDING = 8
  local TABS_HEIGHT = 36 -- the tab row between the title bar and the list
  local STATUS_HEIGHT = 26 -- under the list: the count
  local PORTRAIT = "Interface\\Icons\\INV_Misc_Note_01"
  local REPEAT_DELAY = 0.35
  local REPEAT_RATE = 0.07

  local CATEGORIES = ns.LINK_CATEGORIES
  local SOURCES = ns.LINK_SOURCES
  local QUEST_ICON = "Interface\\GossipFrame\\AvailableQuestIcon"

  local function LookUpIcon(data)
    local kind, id = data:match("^(%a+):(%d+)")
    id = tonumber(id)
    if kind == "item" then
      return C_Item.GetItemIconByID(id)
    elseif kind == "quest" then
      return QUEST_ICON
    elseif kind == "spell" or kind == "enchant" then
      return C_Spell.GetSpellTexture(id)
    elseif kind == "currency" then
      local info = C_CurrencyInfo.GetCurrencyInfo(id)
      return info and info.iconFileID
    elseif kind == "achievement" then
      return (select(10, GetAchievementInfo(id)))
    end
    local tradeSpell = data:match("^trade:[^:]*:(%d+)")
    if tradeSpell then
      return C_Spell.GetSpellTexture(tonumber(tradeSpell))
    end
  end

  local function IconFor(entry)
    local ok, icon = pcall(LookUpIcon, entry.data)
    return ok and icon or "Interface\\Icons\\INV_Misc_QuestionMark"
  end

  local function Age(timestamp)
    local seconds = time() - (timestamp or time())
    if seconds < 60 then
      return L.LinksNow
    elseif seconds < 3600 then
      return L.LinksMinutes:format(math.floor(seconds / 60))
    elseif seconds < 86400 then
      return L.LinksHours:format(math.floor(seconds / 3600))
    end
    return L.LinksDays:format(math.floor(seconds / 86400))
  end

  local function MetaText(entry)
    local sender = entry.sender == false and L.LinksYou or entry.sender or L.BattleNet
    local text = ("%s · %s · %s"):format(sender, entry.channel or L[entry.channelKey] or "?", Age(entry.time))
    if (entry.count or 1) > 1 then
      text = ("%dx  %s"):format(entry.count, text)
    end
    return text
  end

  local menu, inset = ns.CreateWindow("ChatCatLinksMenu", UIParent, L.ChatLinks, PORTRAIT)
  local LIST_HEIGHT = HEIGHT - inset.top - TABS_HEIGHT - STATUS_HEIGHT - inset.bottom
  VISIBLE_ROWS = math.floor((LIST_HEIGHT - 2 * LIST_PADDING) / ROW_HEIGHT)
  local SCROLL_ROOM = 24 -- right of the list, for the scrollbar and its arrows
  local WIDTH = inset.left + LIST_WIDTH + SCROLL_ROOM + inset.right
  menu:SetSize(WIDTH, HEIGHT)
  menu:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16, -116) -- the left window spot, as the map
  menu:SetFrameStrata("HIGH")
  menu:SetClampedToScreen(true)
  menu:EnableMouse(true)
  menu:Hide()

  if UISpecialFrames then table.insert(UISpecialFrames, menu:GetName()) end

  local SPOT_TOP = -116 -- as the game's windows (the map, the character window)
  local SPOT_EDGE, SPOT_GAP = 16, 8
  local OVERHANG = 150

  -- Place the menu beside existing windows without writing to the native focus manager.
  local function WithOverhang(frame, left, right)
    local scale = frame:GetEffectiveScale()
    local function Visit(parent, depth)
      for _, child in ipairs({ parent:GetChildren() }) do
        if child:IsVisible() then
          local childLeft, childRight = child:GetLeft(), child:GetRight()
          if childLeft and childRight and childRight - childLeft > 1 then
            local ratio = child:GetEffectiveScale() / scale -- in the window's scale
            childLeft, childRight = childLeft * ratio, childRight * ratio
            if childRight > right and childRight - right <= OVERHANG then
              right = childRight
            end
            if childLeft < left and left - childLeft <= OVERHANG then
              left = childLeft
            end
          end
          if depth < 2 then
            Visit(child, depth + 1)
          end
        end
      end
    end
    pcall(Visit, frame, 1)
    return left, right
  end

  local function GameWindows(includeOverhang)
    local found = {}
    local controls = GamepadMode and GamepadMode.FrameControlsManager
    local shown = type(controls) == "table" and rawget(controls, "shownFrames")
    if type(shown) ~= "table" then
      return found
    end
    local scale = UIParent:GetEffectiveScale()
    for _, frame in ipairs(shown) do
      if type(frame) == "table" and frame ~= menu and frame.IsVisible and frame:IsVisible() then
        local left, right = frame:GetLeft(), frame:GetRight()
        if not ns.IsSecret(left) and not ns.IsSecret(right) and left and right then
          if includeOverhang then left, right = WithOverhang(frame, left, right) end
          local ratio = frame:GetEffectiveScale() / scale
          table.insert(found, { frame = frame, left = left * ratio, right = right * ratio })
        end
      end
    end
    return found
  end

  local function Overlaps(windows, left, right)
    for _, window in ipairs(windows) do
      if left < window.right and right > window.left then
        return true
      end
    end
    return false
  end

  local function FreeSpot(windows)
    local width = menu:GetWidth()
    local screen = UIParent:GetWidth()
    local candidates = { SPOT_EDGE }
    for _, window in ipairs(windows) do
      table.insert(candidates, window.right + SPOT_GAP)
    end
    table.sort(candidates)
    for _, left in ipairs(candidates) do
      if left + width <= screen - SPOT_EDGE and not Overlaps(windows, left, left + width) then
        return left
      end
    end
    return math.max(SPOT_EDGE, screen - width - SPOT_EDGE)
  end

  local function PlaceAt(left)
    menu:ClearAllPoints()
    menu:SetPoint("TOPLEFT", UIParent, "TOPLEFT", left, SPOT_TOP)
  end

  local function KeepClear()
    local left = menu:GetLeft()
    if not left then
      return
    end
    local spot = FreeSpot(GameWindows(true))
    if math.abs(spot - left) > 1 then
      PlaceAt(spot)
    end
  end

  local function OpenMenu()
    if InCombatLockdown() then
      addon.Notify(L.Combat)
      return
    end
    PlaceAt(FreeSpot(GameWindows(true)))
    menu:Show()
  end

  local function CloseMenu()
    menu:Hide()
  end

  -- Trigger navigation follows the horizontal order of visible game windows.
  local hasPad = false

  local function WheelOpen()
    return (GamepadRadial and GamepadRadial:IsShown()) or (addon.wheel and addon.wheel:IsShown())
      or (_G.ControllerCompanionWheel and _G.ControllerCompanionWheel:IsShown())
      or (_G.ControllerCompanionLinksMenu and _G.ControllerCompanionLinksMenu:IsShown())
      or (GameMenuFrame and GameMenuFrame:IsVisible()) or addon.Browse.MenuOpen()
  end

  local function Active()
    return menu:IsShown() and hasPad and not WheelOpen() and not InCombatLockdown()
  end

  local function FocusManager()
    local controls = GamepadMode and GamepadMode.FrameControlsManager
    return type(controls) == "table" and controls or nil
  end

  local function Center(window)
    return (window.left + window.right) / 2
  end

  local function OwnCenter()
    local left, right = menu:GetLeft(), menu:GetRight()
    return left and right and (left + right) / 2
  end

  local function Neighbour(trigger)
    local own = OwnCenter()
    if not own then
      return nil
    end
    local best
    for _, window in ipairs(GameWindows()) do
      local center = Center(window)
      if trigger == "PADLTRIGGER" and center < own and (not best or center > Center(best)) then
        best = window
      elseif trigger == "PADRTRIGGER" and center > own and (not best or center < Center(best)) then
        best = window
      end
    end
    return best
  end

  local function FocusedGameFrame()
    local controls = FocusManager()
    return controls and controls.isUIFocused and rawget(controls, "focusedFrame") or nil
  end

  local function TakesBack(trigger)
    local focused = FocusedGameFrame()
    local own = OwnCenter()
    if not (focused and own) then
      return false
    end
    local from
    local windows = GameWindows()
    for _, window in ipairs(windows) do
      if window.frame == focused then
        from = Center(window)
      end
    end
    if not from then
      return false
    end
    if (trigger == "PADRTRIGGER" and own <= from) or (trigger == "PADLTRIGGER" and own >= from) then
      return false
    end
    local low, high = math.min(from, own), math.max(from, own)
    for _, window in ipairs(windows) do
      local center = Center(window)
      if center > low and center < high then
        return false -- a window of the game's is in between
      end
    end
    return true
  end

  local TABS_TOP = inset.top + 6
  local TAB_PADDING = 12
  local leftHint = menu:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  local rightHint = menu:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")

  -- Category tabs, rows, cursor and status strip.
  local tabs = {}
  for i = 1,#CATEGORIES do
    local tab = CreateFrame("Button", nil, menu)
    tab.text = tab:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    tab.text:SetPoint("CENTER", -2, 0)
    tab.pill = ns.CreatePill(tab)
    tab.index = i
    tabs[i] = tab
  end
  local function LayoutTabs()
    local total = 0
    for i,tab in ipairs(tabs) do
      tab.text:SetText(L['Links'..CATEGORIES[i]])
      local width = math.max(tab.text:GetStringWidth(), 45) + TAB_PADDING
      tab:SetSize(width,20)
      total = total + width
    end
    local x = inset.portrait + 24
    x = x + math.max(0,(WIDTH - inset.right - 24 - x - total)/2)
    for _,tab in ipairs(tabs) do
      tab:ClearAllPoints()
      tab:SetPoint('TOPLEFT', x, -TABS_TOP)
      x = x + tab:GetWidth()
    end
  end
  leftHint:SetPoint("RIGHT", tabs[1], "LEFT", -2, 0)
  rightHint:SetPoint("LEFT", tabs[#tabs], "RIGHT", 2, 0)

  local list = ns.CreateQuestPanel(menu)
  list:SetSize(LIST_WIDTH, LIST_HEIGHT)
  list:SetPoint("TOPLEFT", inset.left, -(inset.top + TABS_HEIGHT))

  local scrollBar = ns.CreateScrollIndicator(menu)
  scrollBar:SetPoint("TOPLEFT", list, "TOPRIGHT", 8, 2) -- where the quest log has its bar
  scrollBar:SetPoint("BOTTOMLEFT", list, "BOTTOMRIGHT", 8, -4)

  local countText = menu:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  countText:SetPoint("TOPLEFT", list, "BOTTOMLEFT", 4, -12)

  local emptyText = list:CreateFontString(nil, "OVERLAY", "GameFontDisable")
  emptyText:SetPoint("TOP", 0, -40)
  emptyText:SetWidth(LIST_WIDTH - 48)
  local credit = menu:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
  credit:SetPoint('TOPRIGHT', list, 'BOTTOMRIGHT', -4, -12)
  credit:SetTextColor(0.94, 0.78, 0.44)

  local footer = ns.CreatePromptBar(menu)
  footer:SetPoint("TOPRIGHT", menu, "BOTTOMRIGHT", 0, 0)
  footer:Hide() -- shown while the window is focused (UpdateActive)

  local rows = {}
  for i = 1, VISIBLE_ROWS do
    local row = CreateFrame("Button", nil, list)
    row:SetHeight(ROW_HEIGHT)
    row:SetPoint("TOPLEFT", LIST_PADDING, -(LIST_PADDING + (i - 1) * ROW_HEIGHT))
    row:SetPoint("TOPRIGHT", -LIST_PADDING, -(LIST_PADDING + (i - 1) * ROW_HEIGHT))
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")

    row.selection = row:CreateTexture(nil, "BACKGROUND")
    row.selection:SetAllPoints()
    ns.SkinHighlight(row.selection)

    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(ROW_HEIGHT - 4, ROW_HEIGHT - 4)
    row.icon:SetPoint("LEFT", 2, 0)

    row.meta = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    row.meta:SetPoint("RIGHT", -4, 0)
    row.meta:SetJustifyH('RIGHT')
    row.meta:SetWordWrap(false)

    row.text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    row.text:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
    row.text:SetPoint("RIGHT", row.meta, "LEFT", -8, 0)
    row.text:SetJustifyH("LEFT")
    row.text:SetWordWrap(false)

    rows[i] = row
  end

  local listCursor = ns.CreateListCursor(list)
  listCursor:Hide()

  local filterIndex = 1
  local filtered = {}
  local selectedIndex = 0
  local selectedEntry -- kept by identity so new links do not move the selection
  local offset = 0
  local hideChannels = false
  local hiddenCount = 0

  local function BuildFiltered()
    wipe(filtered)
    hiddenCount = 0
    local category = CATEGORIES[filterIndex]
    local source = SOURCES[category]
    for _, entry in ipairs(ns.GetLinks(source)) do
      if source or category == "Chat" or entry.category == category then
        if not source and hideChannels and entry.public then
          hiddenCount = hiddenCount + 1
        else
          table.insert(filtered, entry)
        end
      end
    end
  end

  local function SelectedEntry()
    return filtered[selectedIndex]
  end

  -- Use private tooltip instances. Never repurpose the shared gamepad tooltip.
  local tooltip = CreateFrame("GameTooltip", "ChatCatLinksTooltip", UIParent, "GameTooltipTemplate")
  tooltip:SetFrameStrata("TOOLTIP")

  local compareTooltips = {}
  for i = 1, 2 do
    local tip = CreateFrame("GameTooltip", "ChatCatLinksCompare" .. i, UIParent, "GameTooltipTemplate")
    tip:SetFrameStrata("TOOLTIP")
    tip.header = tip:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    tip.header:SetPoint("BOTTOMLEFT", tip, "TOPLEFT", 6, 2)
    compareTooltips[i] = tip
  end

  local EQUIP_SLOTS = {
    INVTYPE_HEAD = { 1 }, INVTYPE_NECK = { 2 }, INVTYPE_SHOULDER = { 3 }, INVTYPE_BODY = { 4 },
    INVTYPE_CHEST = { 5 }, INVTYPE_ROBE = { 5 }, INVTYPE_WAIST = { 6 }, INVTYPE_LEGS = { 7 },
    INVTYPE_FEET = { 8 }, INVTYPE_WRIST = { 9 }, INVTYPE_HAND = { 10 }, INVTYPE_FINGER = { 11, 12 },
    INVTYPE_TRINKET = { 13, 14 }, INVTYPE_CLOAK = { 15 }, INVTYPE_WEAPON = { 16, 17 },
    INVTYPE_SHIELD = { 17 }, INVTYPE_2HWEAPON = { 16 }, INVTYPE_WEAPONMAINHAND = { 16 },
    INVTYPE_WEAPONOFFHAND = { 17 }, INVTYPE_HOLDABLE = { 17 }, INVTYPE_RANGED = { 18 },
    INVTYPE_RANGEDRIGHT = { 18 }, INVTYPE_THROWN = { 18 }, INVTYPE_RELIC = { 18 }, INVTYPE_TABARD = { 19 },
  }
  local FALLBACK_SLOTS = { INVTYPE_RANGED = 16, INVTYPE_RANGEDRIGHT = 16, INVTYPE_THROWN = 16 }

  local tooltipEntry -- the link the tooltip shows, nil while it is hidden
  -- SharedTooltipTemplate normally clamps each frame separately, pushing the
  -- outer comparison back over its neighbor. Only opt our private frames out.
  local tips = {{frame=tooltip}, {frame=compareTooltips[1]}, {frame=compareTooltips[2]}}
  for _,tip in ipairs(tips) do tip.frame:SetClampedToScreen(false) end

  local function HideTooltips()
    tooltipEntry = nil
    tooltip:Hide()
    for _, tip in ipairs(compareTooltips) do
      tip:Hide()
    end
  end

  local function ShowComparisons(entry)
    for _, tip in ipairs(compareTooltips) do
      tip:Hide()
    end
    if not entry.data:match("^item:") then
      return
    end
    local ok, _, _, _, equipLoc = pcall(C_Item and C_Item.GetItemInfoInstant, entry.data)
    local slots = ok and EQUIP_SLOTS[equipLoc]
    if not slots then
      return
    end
    local shown = 0
    local function Try(slot)
      local tip = compareTooltips[shown + 1]
      if not tip then
        return
      end
      tip:SetOwner(menu, "ANCHOR_NONE")
      tip:ClearAllPoints()
      tip:SetPoint('TOPLEFT',menu,'TOPLEFT') -- temporary anchor while measuring
      local setOk, hasItem = pcall(tip.SetInventoryItem, tip, "player", slot)
      if setOk and hasItem then
        shown = shown + 1
        tip:Show()
      else
        tip:Hide()
      end
    end
    for _, slot in ipairs(slots) do
      Try(slot)
    end
    if shown == 0 and FALLBACK_SLOTS[equipLoc] then
      Try(FALLBACK_SLOTS[equipLoc])
    end
  end

  -- Try items on a private model rather than opening the native dressing room.
  local TRYON_WIDTH = 300
  local TRYON_TURN = 3 -- radians per second at full right stick

  local tryOn, tryOnInset = ns.CreateSkinnedFrame("dialog", "ChatCatLinksTryOn", UIParent)
  tryOn:SetFrameStrata("HIGH")
  tryOn:SetSize(TRYON_WIDTH, HEIGHT)
  tryOn:SetClampedToScreen(true)
  tryOn:EnableMouse(true)
  tryOn:Hide()

  local tryOnTitle = tryOn:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  tryOnTitle:SetPoint("TOPLEFT", tryOnInset.left + 4, -tryOnInset.top - 4)
  tryOnTitle:SetPoint("TOPRIGHT", -tryOnInset.right - 4, -tryOnInset.top - 4)
  tryOnTitle:SetWordWrap(false)

  local model = CreateFrame("DressUpModel", nil, tryOn)
  model:SetPoint("TOPLEFT", tryOnInset.left, -tryOnInset.top - 24)
  model:SetPoint("BOTTOMRIGHT", -tryOnInset.right, tryOnInset.bottom)
  local facing = 0
  model:EnableMouseWheel(true)
  model:SetScript("OnMouseWheel", function(_, delta)
    facing = facing + delta * 0.4
    model:SetFacing(facing)
  end)

  local tryOnLink -- the item on the model now

  local function TryOnEntry(entry)
    local data = entry and entry.data
    if not (data and data:match("^item:")) then
      return false
    end
    local ok, dressable = pcall(C_Item and C_Item.IsDressableItemByID, entry.link)
    if not (ok and dressable) then
      return false
    end
    if tryOnLink ~= entry.link then
      pcall(model.Dress, model)
      pcall(model.TryOn, model, entry.link)
      tryOnLink = entry.link
      tryOnTitle:SetText(entry.link)
    end
    return true
  end

  local function Edges(frame)
    local scale = frame:GetEffectiveScale()/UIParent:GetEffectiveScale()
    return (frame:GetLeft() or 0)*scale, (frame:GetRight() or 0)*scale
  end

  local function PlaceTryOn()
    local left,right = Edges(menu)
    tryOn:ClearAllPoints()
    if UIParent:GetWidth()-right >= left then
      tryOn:SetPoint("TOPLEFT", menu, "TOPRIGHT", 4, 0)
    else
      tryOn:SetPoint("TOPRIGHT", menu, "TOPLEFT", -4, 0)
    end
  end

  local function OpenTryOn(entry)
    PlaceTryOn()
    tryOnLink = nil
    if not tryOn:IsShown() then
      model:SetUnit("player")
      facing = 0
      model:SetFacing(facing)
    end
    tryOn:Show()
    return TryOnEntry(entry)
  end

  local function CloseTryOn()
    tryOn:Hide()
    tryOnLink = nil
  end

  local function TurnWithStick(elapsed)
    local x = ns.RightStick()
    if x and math.abs(x) >= 0.3 then
      facing = facing + x * TRYON_TURN * elapsed
      model:SetFacing(facing)
    end
  end

  local TOOLTIP_KINDS = {
    item = true, quest = true, spell = true, enchant = true, achievement = true, currency = true,
  }

  -- Measure after Show, in UIParent coordinates. The tooltips are direct
  -- children of UIParent; their unscaled dimensions ignore the previous fit.
  local last = {}
  local function LayoutTooltips(force)
    if not tooltipEntry or not tooltip:IsShown() then return end
    local w,h = UIParent:GetWidth(),UIParent:GetHeight()
    if w<=2*GAP or h<=2*GAP then return end
    local left,right = Edges(menu)
    local top = h - (menu:GetTop() or h)*menu:GetEffectiveScale()/UIParent:GetEffectiveScale()
    local overlayRoom,overlayRight = w, w-right >= left
    if tryOn:IsShown() then
      local modelLeft,modelRight = Edges(tryOn)
      left,right = math.min(left,modelLeft),math.max(right,modelRight)
      overlayRoom,overlayRight = math.max(modelLeft,w-modelRight), w-modelRight >= modelLeft
    end
    local changed = force or w~=last.w or h~=last.h or left~=last.left or right~=last.right
        or top~=last.top or overlayRoom~=last.overlayRoom or overlayRight~=last.overlayRight
    local count = 0
    for i,tip in ipairs(tips) do
      local frame = tip.frame
      if not frame:IsShown() then break end
      count = i
      local header = frame.header and math.max(18,frame.header:GetStringHeight()+4) or 0
      local width = math.max(frame:GetWidth(), frame.header and frame.header:GetStringWidth()+12 or 0, 1)
      local height = math.max(1,frame:GetHeight()) + header
      if width~=tip.width or height~=tip.height or header~=tip.header then changed = true end
      tip.width,tip.height,tip.header = width,height,header
    end
    if not changed and count==last.count then return end
    last.w,last.h,last.left,last.right,last.top = w,h,left,right,top
    last.overlayRoom,last.overlayRight,last.count = overlayRoom,overlayRight,count
    local plan = FitTooltips(tips,count,left-2*GAP,w-right-2*GAP,h-2*GAP,overlayRoom-2*GAP,overlayRight)
    local scale = plan.scale
    if scale<=0 then return end
    local y0 = math.max(GAP,math.min(top-plan.heading*scale,h-GAP-plan.height*scale))
    local xLeft,xRight = left-GAP,right+GAP
    if plan.overlayWidth then
      local span = GAP+plan.overlayWidth*scale
      if plan.right then xRight=w-span else xLeft=span end
    end
    for i,col in ipairs(plan.columns) do
      local toRight = (i<=plan.split) == plan.right
      local x = toRight and xRight or xLeft-col.width*scale
      local y = i==1 and y0+plan.heading*scale or y0
      for j=col.first,col.last do
        local tip = tips[j]
        local frame = tip.frame
        if frame:GetScale()~=scale then frame:SetScale(scale) end
        frame:ClearAllPoints()
        frame:SetPoint('TOPLEFT',UIParent,'TOPLEFT',x/scale,-y/scale-tip.header)
        y = y + (tip.height+GAP)*scale
      end
      if toRight then xRight = x+(col.width+GAP)*scale else xLeft = x-GAP*scale end
    end
  end

  local picker, pending, pendingLink -- keep the exact link shown when the picker opened
  local function UpdateTooltip()
    local entry = SelectedEntry()
    if not entry or not Active() or picker:IsShown() then
      HideTooltips()
      return
    end
    tooltip:SetOwner(menu, "ANCHOR_NONE")
    tooltip:ClearAllPoints()
    tooltip:SetPoint('TOPLEFT',menu,'TOPLEFT')
    local kind = entry.data:match("^([^:]+)")
    local ok = TOOLTIP_KINDS[kind] and pcall(tooltip.SetHyperlink, tooltip, entry.data)
    if not ok or tooltip:NumLines() == 0 then
      tooltip:SetText(entry.link)
      if kind == "trade" and entry.sender then
        tooltip:AddLine(entry.sender, 1, 1, 1)
      end
    end
    tooltip:Show()
    tooltipEntry = entry
    ShowComparisons(entry)
    LayoutTooltips(true)
  end

  local function PreviewKind(entry)
    if not entry then
      return nil
    end
    local kind = entry.data:match("^([^:]+)")
    if kind == "item" then
      local ok, dressable = pcall(C_Item and C_Item.IsDressableItemByID, entry.link)
      if ok and dressable then
        return "tryon"
      end
    end
  end

  local targets, targetIndex = {}, 1

  local function UpdateFooter()
    if picker and picker:IsShown() then
      footer:SetPrompts({ { "DPAD_UPDOWN", L.LinksSelect }, { "PAD1", targets[targetIndex] and targets[targetIndex].chatType and L.LinksSend or L.LinksInsert }, { "PAD2", L.Back } })
      return
    end
    local prompts = { { "DPAD_UPDOWN", L.LinksSelect } }
    if #filtered > VISIBLE_ROWS then
      table.insert(prompts, { "RSTICK_UPDOWN", L.LinksScroll })
    end
    if SelectedEntry() then table.insert(prompts, { "PAD1", L.LinksPost }) end
    if tryOn:IsShown() then
      table.insert(prompts, { "PAD3", L.LinksCloseTryOn })
    else
      local preview = PreviewKind(SelectedEntry())
      if preview then
        table.insert(prompts, { "PAD3", L.LinksTryOn })
      end
    end
    if not SOURCES[CATEGORIES[filterIndex]] then -- loot and crafts aren't from channels
      table.insert(prompts, { "PAD4", hideChannels and L.LinksShowPublic or L.LinksHidePublic })
    end
    if Neighbour("PADLTRIGGER") then
      table.insert(prompts, { "PADLTRIGGER", L.LinksWindow })
    end
    if Neighbour("PADRTRIGGER") then
      table.insert(prompts, { "PADRTRIGGER", L.LinksWindow })
    end
    table.insert(prompts, { "PAD2", L.LinksClose })
    footer:SetPrompts(prompts)
  end

  -- Retain the selected link by identity while new messages arrive.
  local function Render()
    if not menu:IsShown() then
      return
    end
    if selectedIndex > 0 and selectedIndex <= offset then
      offset = selectedIndex - 1
    elseif selectedIndex > offset + VISIBLE_ROWS then
      offset = selectedIndex - VISIBLE_ROWS
    end
    offset = math.max(0, math.min(offset, #filtered - VISIBLE_ROWS))

    for i, row in ipairs(rows) do
      local index = offset + i
      local entry = filtered[index]
      if entry then
        row.index = index
        row.icon:SetTexture(IconFor(entry))
        row.text:SetText(entry.link)
        row.meta:SetText(MetaText(entry))
        if row.meta.GetUnboundedStringWidth then
          row.meta:SetWidth(math.min(306, row.meta:GetUnboundedStringWidth()+2))
        end
        row.selection:SetShown(index == selectedIndex)
        row:Show()
      else
        row:Hide()
      end
    end
    scrollBar:Update(offset, VISIBLE_ROWS, #filtered)
    scrollBar:SetStickHint(Active() and #filtered > VISIBLE_ROWS)
    local cursorRow = selectedIndex - offset
    if Active() and rows[cursorRow] and rows[cursorRow]:IsShown() then
      listCursor:ClearAllPoints()
      listCursor:SetPoint("RIGHT", rows[cursorRow], "LEFT", ns.LIST_CURSOR_GAP, 0)
      listCursor:Show()
    else
      listCursor:Hide()
    end

    local source = SOURCES[CATEGORIES[filterIndex]]
    local count
    if #filtered > VISIBLE_ROWS then
      count = L.LinksRange:format(offset + 1, math.min(offset + VISIBLE_ROWS, #filtered), #filtered)
    elseif #filtered == 1 then
      count = source and L.LinksOneItem or L.LinksOne
    else
      count = (source and L.LinksItemCount or L.LinksCount):format(#filtered)
    end
    if hideChannels and not source then
      count = count.."  |cffff9933"..L.LinksHiddenCount:format(hiddenCount).."|r"
    end
    countText:SetText(count)
    if tryOn:IsShown() then
      TryOnEntry(SelectedEntry())
    end
    UpdateFooter()
    if SelectedEntry() ~= tooltipEntry then
      UpdateTooltip()
    end
  end

  local function Rebuild()
    if not menu:IsShown() then
      return
    end
    BuildFiltered()

    selectedIndex = 0
    if selectedEntry then
      for i, entry in ipairs(filtered) do
        if entry == selectedEntry then
          selectedIndex = i
          break
        end
      end
    end
    if selectedIndex == 0 and #filtered > 0 then
      selectedIndex = 1
    end
    selectedEntry = filtered[selectedIndex]
    if pending and (pending~=selectedEntry or pending.link~=pendingLink) then picker:Hide() end

    for i, tab in ipairs(tabs) do
      local active = i == filterIndex
      tab.text:SetTextColor(active and 1 or 0.6, active and 0.82 or 0.6, active and 0 or 0.6)
      for _, piece in ipairs(tab.pill) do
        piece:SetShown(active)
      end
    end
    emptyText:SetShown(#filtered == 0)
    local category = CATEGORIES[filterIndex]
    emptyText:SetText(category=='Loot' and L.LinksEmptyLoot or category=='Crafted' and L.LinksEmptyCrafted
      or hideChannels and hiddenCount>0 and L.LinksHidden:format(ns.KeyGlyph('PAD4'))
      or category=='Chat' and L.LinksEmpty or L.LinksEmptyFilter)
    Render()
  end

  local function UpdateHints()
    local K = ns.KeyGlyph
    leftHint:SetText(K("PADLSHOULDER"))
    rightHint:SetText(K("PADRSHOULDER"))
  end

  local function Select(index)
    if #filtered == 0 then
      return
    end
    selectedIndex = math.max(1, math.min(index, #filtered))
    selectedEntry = filtered[selectedIndex]
    Render()
  end

  local function Move(delta)
    Select(selectedIndex + delta)
  end

  local function SwitchFilter(delta)
    filterIndex = (filterIndex - 1 + delta) % #CATEGORIES + 1
    selectedEntry = nil
    offset = 0
    Rebuild()
  end

  local function PreviewSelected()
    if tryOn:IsShown() then
      CloseTryOn()
    elseif PreviewKind(SelectedEntry()) == "tryon" then
      OpenTryOn(SelectedEntry())
    end
    UpdateTooltip() -- the tooltip goes past the model, or back beside the window
    UpdateFooter()
  end

  -- Share only the selected link. Default to inserting it into the current draft.
  local PICKER_ROW = 20
  local PICKER_MIN_WIDTH = 170
  local GROUP_LABELS = { PARTY = "Party", RAID = "Raid", INSTANCE_CHAT = "LinksInstance" }

  local pickerInset
  picker, pickerInset = ns.CreateSkinnedFrame("menu", "ChatCatLinksTarget", UIParent)
  picker:SetFrameStrata("DIALOG")
  picker:SetClampedToScreen(true)
  picker:EnableMouse(true)
  picker:Hide()

  local pickerTitle = picker:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  pickerTitle:SetPoint("TOPLEFT", pickerInset.left, -pickerInset.top)
  local pickerRows = {}

  local function LastTellTarget()
    local get = (ChatFrameUtil and ChatFrameUtil.GetLastTellTarget) or ChatEdit_GetLastTellTarget
    if not get then return end
    local ok, name, kind = pcall(get)
    -- Never treat a Battle.net display name as a character whisper target.
    if not ok or ns.IsSecret(name) or ns.IsSecret(kind) or (kind and kind~='WHISPER') then return end
    if type(name) == "string" and name ~= "" and not name:find("[|%c]") then
      return name
    end
  end

  local function BuildTargets(entry)
    wipe(targets)
    local function Add(key, label, chatType, target)
      table.insert(targets, { key = key, label = label, chatType = chatType, target = target })
    end
    Add("CHATBOX", L.LinksDraft)
    Add("SAY", L.Say, "SAY")
    local group = IsInGroup(LE_PARTY_CATEGORY_INSTANCE) and "INSTANCE_CHAT" or IsInRaid() and "RAID"
      or IsInGroup(LE_PARTY_CATEGORY_HOME) and "PARTY"
    if group then Add("GROUP", L[GROUP_LABELS[group]], group) end
    if IsInGuild() then Add("GUILD", L.Guild, "GUILD") end
    local last = LastTellTarget()
    if last and last ~= entry.sender then
      Add("WHISPER_LAST", L.LinksWhisper:format(last), "WHISPER", last)
    end
    if GetChannelList then
      local channels = { GetChannelList() }
      local stride = type(channels[3])=='number' and 2 or 3
      for i = 1,#channels,stride do
        local id,name = channels[i],channels[i+1]
        if not ns.IsSecret(id) and not ns.IsSecret(name) and type(id)=='number' and id>0
          and type(name)=='string' and name~='' and (stride==2 or channels[i+2]~=true) then
          Add('CHANNEL:'..name, ('%d. %s'):format(id,name), 'CHANNEL', id)
        end
      end
    end
  end

  local ShowTargets, PostTo -- defined below; the rows' mouse scripts call them

  local function OnPickerRowEnter(self)
    targetIndex = self.index
    ShowTargets()
  end

  local function OnPickerRowClick(self)
    PostTo(self.index)
  end

  local function PickerRow(i)
    local row = pickerRows[i]
    if not row then
      row = CreateFrame("Button", nil, picker)
      row:SetHeight(PICKER_ROW)
      local top = pickerInset.top + 16 + (i - 1) * PICKER_ROW
      row:SetPoint("TOPLEFT", pickerInset.left, -top)
      row:SetPoint("TOPRIGHT", -pickerInset.right, -top)
      row.highlight = row:CreateTexture(nil, "BACKGROUND")
      row.highlight:SetAllPoints()
      ns.SkinHighlight(row.highlight)
      row.text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
      row.text:SetPoint("LEFT", 4, 0)
      row.index = i
      row:SetScript("OnEnter", OnPickerRowEnter)
      row:SetScript("OnClick", OnPickerRowClick)
      pickerRows[i] = row
    end
    return row
  end

  function ShowTargets()
    local width = math.max(PICKER_MIN_WIDTH, pickerTitle:GetStringWidth() + 8)
    for i, target in ipairs(targets) do
      local row = PickerRow(i)
      row.text:SetText(target.label)
      row.highlight:SetShown(i == targetIndex)
      row:Show()
      width = math.max(width, row.text:GetStringWidth() + 16)
    end
    for i = #targets + 1, #pickerRows do
      pickerRows[i]:Hide()
    end
    if picker:IsShown() then UpdateFooter() end
    picker:SetSize(width + pickerInset.left + pickerInset.right,
      pickerInset.top + 16 + #targets * PICKER_ROW + pickerInset.bottom)
  end

  local function ClosePicker()
    picker:Hide() -- its OnHide puts the window's prompts back
  end

  local function OpenPicker()
    local entry = SelectedEntry()
    if not entry then
      return
    end
    if not ns.CanUse(ns.box) or not Active() then return end
    pending, pendingLink = entry, entry.link
    BuildTargets(entry)
    targetIndex = 1
    for i,target in ipairs(targets) do
      if target.key == ns.history.target then targetIndex = i end
    end
    ShowTargets()
    local anchor = menu
    for _, row in ipairs(rows) do
      if row:IsShown() and row.index == selectedIndex then
        anchor = row
      end
    end
    picker:ClearAllPoints()
    if anchor == menu then
      picker:SetPoint("CENTER", menu)
    else
      local x = ROW_HEIGHT + 12 + math.min(anchor.text:GetStringWidth(), anchor.text:GetWidth())
      picker:SetPoint("TOPLEFT", anchor, "TOPLEFT", x, 0)
    end
    -- The tooltip layer is above the picker. On narrow screens it may use
    -- part of the list, so clear it while choosing a destination.
    HideTooltips()
    picker:Show()
    UpdateFooter()
  end

  function PostTo(index)
    if not picker:IsShown() or not Active() or not ns.CanUse(ns.box) then return end
    local target,entry,link = targets[index],pending,pendingLink
    ClosePicker()
    if not target or not entry or entry ~= SelectedEntry() or entry.link ~= link then
      addon.Notify(L.LinksChanged)
      return
    end
    if not target.chatType then
      if not ns.Insert(entry.link) then addon.Notify(L.LinksInsertFailed); return end
      ns.history.target = target.key
      CloseMenu()
      return
    end
    -- Revalidate channel IDs, group type and whisper recipient before posting.
    BuildTargets(entry)
    local valid = false
    for _,now in ipairs(targets) do
      if now.key==target.key and now.chatType==target.chatType and now.target==target.target then
        valid = true
        break
      end
    end
    if not valid then addon.Notify(L.LinksChanged); return end
    if C_ChatInfo and C_ChatInfo.InChatMessagingLockdown and C_ChatInfo.InChatMessagingLockdown() then
      addon.Notify(L.SendRestricted)
      return
    end
    local send = (C_ChatInfo and C_ChatInfo.SendChatMessage) or SendChatMessage
    local ok, result = pcall(send, entry.link, target.chatType, nil, target.target)
    if not ok or result==false then addon.Notify(L.LinksSendFailed); return end
    ns.history.target = (target.target or target.key=='GROUP') and 'CHATBOX' or target.key
  end

  local function MovePicker(delta)
    targetIndex = math.max(1, math.min(targetIndex + delta, #targets))
    ShowTargets()
  end

  local function HandlePicker(button)
    if button == "PADDUP" then
      MovePicker(-1)
    elseif button == "PADDDOWN" then
      MovePicker(1)
    elseif button == "PAD1" then
      PostTo(targetIndex)
    elseif button == "PAD2" then
      ClosePicker()
    end
    return true
  end

  picker:SetScript("OnHide", function()
    pending, pendingLink = nil, nil
    if menu:IsShown() then
      if Active() then UpdateTooltip() end
      UpdateFooter()
    end
  end)

  for _, row in ipairs(rows) do
    row:SetScript("OnEnter", function(self)
      if not picker:IsShown() then
        Select(self.index)
      end
    end)
    row:SetScript("OnClick", function(self, button)
      if picker:IsShown() or not Active() then return end
      Select(self.index)
      if button == "RightButton" or IsModifiedClick("DRESSUP") then
        PreviewSelected()
      else
        OpenPicker()
      end
    end)
  end

  for _, tab in ipairs(tabs) do
    tab:SetScript("OnClick", function(self)
      if not picker:IsShown() then SwitchFilter(self.index - filterIndex) end
    end)
  end

  menu:EnableMouseWheel(true)
  menu:SetScript("OnMouseWheel", function(_, delta)
    if picker:IsShown() then MovePicker(-delta) else Move(-delta) end
  end)

  local REPEATABLE = { PADDUP = true, PADDDOWN = true, PADDLEFT = true, PADDRIGHT = true }
  local repeatButton, repeatTimer

  local function HandleButton(button)
    if button == "PADDUP" then
      Move(-1)
    elseif button == "PADDDOWN" then
      Move(1)
    elseif button == "PADDLEFT" then
      Move(-VISIBLE_ROWS)
    elseif button == "PADDRIGHT" then
      Move(VISIBLE_ROWS)
    elseif button == "PADLSHOULDER" then
      SwitchFilter(-1)
    elseif button == "PADRSHOULDER" then
      SwitchFilter(1)
    elseif button == "PAD1" then
      OpenPicker()
    elseif button == "PAD3" then
      PreviewSelected()
    elseif button == "PAD4" then
      if not SOURCES[CATEGORIES[filterIndex]] then
        hideChannels = not hideChannels
        Rebuild()
      end
    elseif button == "PAD2" then
      CloseMenu()
    else
      return false
    end
    return true
  end

  local function Handle(button)
    if picker:IsShown() then
      return HandlePicker(button)
    end
    return HandleButton(button)
  end

  local STICK_DEADZONE = 0.3
  local STICK_MIN_RATE, STICK_MAX_RATE = 4, 24 -- rows per second
  local scrollCarry = 0

  local function Scroll(delta)
    if #filtered <= VISIBLE_ROWS then
      Move(delta)
      return
    end
    local onScreen = selectedIndex - offset
    local newOffset = math.max(0, math.min(offset + delta, #filtered - VISIBLE_ROWS))
    if newOffset == offset then
      Move(delta) -- at an end: the selection goes on to the first/last link
      return
    end
    offset = newOffset
    Select(math.max(1, math.min(offset + onScreen, #filtered)))
  end

  local function ScrollWithStick(elapsed)
    local _, y = ns.RightStick()
    if not y or math.abs(y) < STICK_DEADZONE then
      scrollCarry = 0
      return
    end
    local push = (math.abs(y) - STICK_DEADZONE) / (1 - STICK_DEADZONE)
    local rate = STICK_MIN_RATE + (STICK_MAX_RATE - STICK_MIN_RATE) * math.min(1, push)
    scrollCarry = scrollCarry + rate * elapsed
    local rowsToMove = math.floor(scrollCarry)
    if rowsToMove > 0 then
      scrollCarry = scrollCarry - rowsToMove
      Scroll(y > 0 and -rowsToMove or rowsToMove) -- pushed up: back to newer links
    end
  end

  -- Controller input and focus handoff. Never alter propagation during combat.
  local function Pass(self, pass)
    if not InCombatLockdown() and self:GetPropagateKeyboardInput() ~= pass then
      self:SetPropagateKeyboardInput(pass)
    end
  end

  local function SetPad(on)
    if hasPad == on then
      return
    end
    hasPad = on
    repeatButton = nil
    PlaySound(SOUNDKIT.IG_CHARACTER_INFO_TAB)
  end

  local confirmHeld = false
  menu:SetScript("OnGamePadButtonDown", function(self, button)
    if InCombatLockdown() then
      return
    end
    if button=='PAD1' and Active() then
      if confirmHeld then Pass(self,false); return end
      confirmHeld = true
    end
    if not hasPad then
      local back = (button == "PADLTRIGGER" or button == "PADRTRIGGER") and not WheelOpen() and TakesBack(button)
      Pass(self, not back)
      if back then
        SetPad(true)
      end
      return
    end
    local handled = false
    if Active() then
      if (button == "PADLTRIGGER" or button == "PADRTRIGGER") and not picker:IsShown() then
        local neighbour = Neighbour(button)
        handled = true
        if neighbour then
          SetPad(false)
          local focused = FocusedGameFrame()
          local own = OwnCenter()
          if focused and focused ~= neighbour.frame and own then
            for _, window in ipairs(GameWindows()) do
              if window.frame == focused then
                local across = (button == "PADLTRIGGER" and Center(window) > own)
                  or (button == "PADRTRIGGER" and Center(window) < own)
                handled = not across
              end
            end
          end
        end
      else
        handled = Handle(button)
      end
    end
    Pass(self, not handled)
    if REPEATABLE[button] and handled then
      repeatButton, repeatTimer = button, REPEAT_DELAY
    end
  end)

  local SCROLL_STICKS = { Right = true, RightStick = true, Camera = true, Look = true }

  menu:SetScript("OnGamePadStick", function(self, stick)
    if InCombatLockdown() then
      return
    end
    Pass(self, not (Active() and SCROLL_STICKS[stick]))
  end)

  menu:SetScript("OnGamePadButtonUp", function(_, button)
    if button=="PAD1" then confirmHeld = false end
    if button == repeatButton then
      repeatButton = nil
    end
  end)

  -- Fade the native cursor only while the custom menu owns the controller.
  local ownGlow = menu.FrameGlow or (menu.GetFocusFrameGlow and menu:GetFocusFrameGlow())
  local fadedGlow -- the game's border faded now

  local function GameGlow()
    local focused = FocusedGameFrame()
    if not (focused and focused.GetFocusFrameGlow) then
      return nil
    end
    local ok, glow = pcall(focused.GetFocusFrameGlow, focused)
    return ok and glow or nil
  end

  local function FadeGameCursor(hide)
    local nav = SmartNavigation
    if nav and nav.Pointer then
      ns.FadeGameFrame(nav.Pointer, hide)
    end
  end

  local function UpdateFocusLooks(active)
    if ownGlow then
      ownGlow:SetShown(active)
    end
    local glow = active and GameGlow() or nil
    if glow ~= fadedGlow then
      if fadedGlow then
        ns.FadeGameFrame(fadedGlow, false)
      end
      if glow then
        ns.FadeGameFrame(glow, true)
      end
      fadedGlow = glow
    end
  end

  local wasActive
  local function UpdateActive()
    local active = Active()
    if active == wasActive then
      return
    end
    wasActive = active
    footer:SetShown(active)
    scrollBar:SetStickHint(active and #filtered > VISIBLE_ROWS)
    FadeGameCursor(active)
    UpdateFocusLooks(active)
    if active then
      UpdateTooltip()
    else
      repeatButton = nil
      HideTooltips()
      picker:Hide()
      CloseTryOn()
    end
    Render()
  end

  local gameWindowCount = 0
  local sincePlaced = 0

  local function FollowGameWindows(elapsed)
    local count = #GameWindows()
    if count > gameWindowCount and hasPad then
      SetPad(false)
    elseif count == 0 and not hasPad then
      SetPad(true)
    end
    gameWindowCount = count
    sincePlaced = sincePlaced + elapsed
    if sincePlaced >= 0.2 then
      sincePlaced = 0
      KeepClear()
      if tryOn:IsShown() then
        PlaceTryOn() -- follows the window when it moved
      end
      UpdateFooter() -- the trigger to the game's window, as it comes and goes
    end
  end

  local function StillHeld(button)
    return ns.IsKeyHeld(button) ~= false
  end

  menu:SetScript("OnUpdate", function(_, elapsed)
    if InCombatLockdown() or not ns.box or not ns.box:HasFocus() or addon.GetActiveEditBox() ~= ns.box
      or not addon.db.autoOpen or addon.preview or addon.db.diagnosticVisualOnly or addon.db.diagnosticNoCommands then
      CloseMenu()
      return
    end
    FollowGameWindows(elapsed)
    UpdateActive()
    UpdateFocusLooks(wasActive and true or false)
    -- Item data can resize a shown tooltip without changing its selected row.
    LayoutTooltips()
    if wasActive and not picker:IsShown() then
      ScrollWithStick(elapsed)
      if tryOn:IsShown() then
        TurnWithStick(elapsed)
      end
    end
    if not repeatButton then
      return
    end
    if not StillHeld(repeatButton) then
      repeatButton = nil
      return
    end
    repeatTimer = repeatTimer - elapsed
    if repeatTimer <= 0 then
      repeatTimer = REPEAT_RATE
      Handle(repeatButton)
    end
  end)

  pcall(menu.EnableGamePadButton, menu, true)
  pcall(menu.EnableGamePadStick, menu, true)

  menu:SetScript("OnShow", function()
    confirmHeld = ns.IsKeyHeld('PAD1') == true
    wasActive = nil
    hasPad = true
    gameWindowCount = #GameWindows()
    UpdateHints()
    Rebuild()
    UpdateActive()
  end)

  menu:SetScript("OnHide", function(self)
    ns.box = nil
    scrollCarry = 0
    picker:Hide()
    CloseTryOn()
    Pass(self, false)
    repeatButton = nil
    hasPad = false
    HideTooltips()
    FadeGameCursor(false)
    UpdateFocusLooks(false)
  end)

  ns.Show = OpenMenu
  ns.menu = menu
  ns.Rebuild = Rebuild
  function ns.RefreshLanguage()
    if menu.linksTitle then menu.linksTitle:SetText(L.ChatLinks)
    elseif menu.SetTitle then menu:SetTitle(L.ChatLinks)
    elseif menu.TitleContainer and menu.TitleContainer.TitleText then menu.TitleContainer.TitleText:SetText(L.ChatLinks) end
    credit:SetText(L.LinksCredit)
    pickerTitle:SetText(L.LinksTarget)
    for _,tip in ipairs(compareTooltips) do tip.header:SetText(L.LinksEquipped) end
    LayoutTabs()
    if picker:IsShown() then ClosePicker() end
    Rebuild()
  end
  ns.RefreshLanguage()
end
