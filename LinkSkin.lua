-- ChatCat adaptation of ControllerCompanion v1.2.4, Skin.lua and Core.lua.
-- Copyright (c) 2026 Mathis Becker. MIT: see LICENSE-ControllerCompanion.txt.
local _, addon = ...
local ns = addon.Links

-- Use the game’s current button layout; no settings or globals from the other add-on.
local labels = {
  Letters = {PAD1='A', PAD2='B', PAD3='X', PAD4='Y', PADLSHOULDER='LB', PADRSHOULDER='RB', PADLTRIGGER='LT', PADRTRIGGER='RT'},
  Shapes = {PAD1='×', PAD2='○', PAD3='□', PAD4='△', PADLSHOULDER='L1', PADRSHOULDER='R1', PADLTRIGGER='L2', PADRTRIGGER='R2'},
  Reverse = {PAD1='B', PAD2='A', PAD3='Y', PAD4='X', PADLSHOULDER='L', PADRSHOULDER='R', PADLTRIGGER='ZL', PADRTRIGGER='ZR'},
}
local pseudo = {DPAD_UPDOWN='DIRPADVERTICAL', DPAD_LEFTRIGHT='DIRPADHORIZONTAL', RSTICK_UPDOWN='PADRSTICKAXIS'}
local stickGlyph = {Letters='Gamepad-Xbox1-StickR-UpDown-Normal', Shapes='Gamepad-PS-StickR-UpDown-Normal', Reverse='gamepad-switch-128x-stick-r-normal'}
local function style()
  local manager = InputDeviceIconSetManager
  return manager and manager.GetActiveInputDeviceIconSet and manager:GetActiveInputDeviceIconSet() or 'Letters'
end
function ns.AtlasExists(atlas)
  return type(atlas)=='string' and C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(atlas) ~= nil
end
local fixedLabels = {PADRSTICK='R3', PADDUP='↑', PADDDOWN='↓', PADDLEFT='←', PADDRIGHT='→'}
function ns.KeyLabel(key)
  if fixedLabels[key] then return fixedLabels[key] end
  if key=='DPAD_UPDOWN' then return '↑↓' end
  if key=='DPAD_LEFTRIGHT' then return '←→' end
  if key=='RSTICK_UPDOWN' then return 'RS ↑↓' end
  return (labels[style()] or labels.Letters)[key] or key
end
function ns.KeyGlyphAtlas(key)
  local api = InputIconTextureSetUtility
  if key=='RSTICK_UPDOWN' then
    local atlas = stickGlyph[style()]
    if ns.AtlasExists(atlas) then return atlas end
  end
  if api and api.GetNormalActiveInputIconButtonTexture then
    local ok,atlas = pcall(api.GetNormalActiveInputIconButtonTexture, pseudo[key] or key)
    if ok and ns.AtlasExists(atlas) then return atlas end
  end
end
function ns.KeyGlyph(key)
  local atlas = ns.KeyGlyphAtlas(key)
  return atlas and ('|A:%s:22:22|a'):format(atlas) or ns.KeyLabel(key)
end

local DIALOG_INSETS = { left = 18, top = 16, right = 18, bottom = 16 }

local TOOLTIP_BACKDROP = {
  bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
  edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
  tile = true,
  tileSize = 16,
  edgeSize = 16,
  insets = { left = 4, right = 4, top = 4, bottom = 4 },
}

local DIALOG_BACKDROP = {
  bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
  edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
  tile = true,
  tileSize = 32,
  edgeSize = 24,
  insets = { left = 6, right = 6, top = 6, bottom = 6 },
}

local function HasTemplate(name)
  return C_XMLUtil and C_XMLUtil.GetTemplateInfo and C_XMLUtil.GetTemplateInfo(name) ~= nil
end

local function TryCreate(name, parent, template)
  if not HasTemplate(template) then
    return
  end
  local ok, frame = pcall(CreateFrame, "Frame", name, parent, template)
  if ok then
    return frame
  end
end

-- A tooltip's backdrop on a BackdropTemplate frame (the look before
-- Skin.lua, in the game's tooltip colors when it has them).
local function TooltipBackdrop(frame, border)
  frame:SetBackdrop(TOOLTIP_BACKDROP)
  if border then
    frame:SetBackdropColor(0, 0, 0, 0.92)
    frame:SetBackdropBorderColor(unpack(border))
  elseif TOOLTIP_DEFAULT_BACKGROUND_COLOR and TOOLTIP_DEFAULT_COLOR then
    frame:SetBackdropColor(TOOLTIP_DEFAULT_BACKGROUND_COLOR:GetRGB())
    frame:SetBackdropBorderColor(TOOLTIP_DEFAULT_COLOR:GetRGB())
  else
    frame:SetBackdropColor(0, 0, 0, 0.92)
    frame:SetBackdropBorderColor(0.6, 0.6, 0.6, 1)
  end
end

local function Dialog(frame)
  for _, template in ipairs({ "DialogBorderDarkTemplate", "DialogBorderTemplate" }) do
    if TryCreate(nil, frame, template) then
      return
    end
  end
  frame:SetBackdrop(DIALOG_BACKDROP)
end

-- Blizzard's menu style (MenuStyle1Mixin and MenuVariants): the classic
-- gold-bordered background where the client has it, the retail one
-- otherwise, a gold-edged tooltip as the last resort.
local function Menu(frame)
  -- Both atlases may exist. Follow the active client's MenuStyle1 rather
  -- than assuming availability of the classic art means it is in use.
  local style = MenuStyle1Mixin
  local native = style and style.GetInset and style:GetInset()
  local retail = native and native.left == 8 and ns.AtlasExists("common-dropdown-bg")
  if not retail and ns.AtlasExists("common-dropdown-classic-bg") then
    local bg = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
    bg:SetAtlas("common-dropdown-classic-bg")
    bg:SetPoint("TOPLEFT", -3, 3)
    bg:SetPoint("BOTTOMRIGHT", 3, -4)
    local fill = frame:CreateTexture(nil, "BACKGROUND", nil, 0)
    fill:SetColorTexture(0, 0, 0, 0.8)
    fill:SetPoint("TOPLEFT", bg, "TOPLEFT", 6, -6)
    fill:SetPoint("BOTTOMRIGHT", bg, "BOTTOMRIGHT", -6, 6)
    return { left = 16, top = 10, right = 16, bottom = 10 }
  elseif ns.AtlasExists("common-dropdown-bg") then
    local bg = frame:CreateTexture(nil, "BACKGROUND")
    bg:SetAtlas("common-dropdown-bg")
    bg:SetPoint("TOPLEFT", -10, 3)
    bg:SetPoint("BOTTOMRIGHT", 10, -3)
    bg:SetAlpha(0.925)
    return { left = 8, top = 8, right = 8, bottom = 15 }
  end
  TooltipBackdrop(frame, { 1, 0.82, 0, 1 })
  return { left = 12, top = 10, right = 12, bottom = 10 }
end

function ns.CreateSkinnedFrame(style, name, parent)
  local frame = CreateFrame("Frame", name, parent, "BackdropTemplate")
  local ok, insets = pcall(function()
    if style == "menu" then
      return Menu(frame)
    end
    Dialog(frame)
    return DIALOG_INSETS
  end)
  if not ok then
    insets = DIALOG_INSETS
  end
  return frame, insets
end

-- The highlight of a selected row in a list, as on the game's quest log
-- and menus.
function ns.SkinHighlight(texture)
  texture:SetTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
  texture:SetBlendMode("ADD")
end

---------------------------------------------------------------------------
-- The Map & Quest Log's look
---------------------------------------------------------------------------

-- Copied from Forever's WorldMapFrame (/ccomp uidump, 2026-11-11): a metal
-- portrait window (PortraitFrameTemplate: title in the top bar, round
-- portrait in the top left corner, rock background), the quest list as a
-- panel (QuestLog-main-background, the gold QuestLog-frame border with its
-- filigree on top, a shadow at the bottom, a slim scrollbar), search and
-- count fields as pills (common-search-border), and under the window a
-- footer strip with button prompts (gamepad-footer-slot-*: 44 high, prompts
-- 24 high at 10 in, 15 apart, glyph drawn 34 wide around them, gold
-- GameFontNormal labels).

local function GamepadUI()
  return InputUtil and InputUtil.IsGamepadUIEnabled and InputUtil.IsGamepadUIEnabled()
end
ns.GamepadUI = GamepadUI

-- A window like the Map & Quest Log. Returns the frame and where content can
-- start: insets.top is below the title bar, insets.portrait how far right
-- of the portrait the top row has to start.
function ns.CreateWindow(name, parent, title, portrait)
  local frame = TryCreate(name, parent, "PortraitFrameTemplate")
  if not frame then
    local insets
    frame, insets = ns.CreateSkinnedFrame("dialog", name, parent)
    local text = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    text:SetPoint("TOP", 0, -14)
    text:SetText(title)
    frame.linksTitle = text
    return frame, { left = insets.left, top = 36, right = insets.right, bottom = insets.bottom, portrait = insets.left }
  end
  pcall(function()
    if frame.SetTitle then
      frame:SetTitle(title)
    elseif frame.TitleContainer and frame.TitleContainer.TitleText then
      frame.TitleContainer.TitleText:SetText(title)
    end
    if portrait then
      if frame.SetPortraitToAsset then
        frame:SetPortraitToAsset(portrait)
      elseif frame.PortraitContainer and frame.PortraitContainer.portrait then
        SetPortraitToTexture(frame.PortraitContainer.portrait, portrait)
      end
    end
  end)
  -- The game hides its windows' close buttons in the controller UI. A child
  -- frame watches for the window showing, so the window's own OnShow stays
  -- free for its file to set.
  local close = frame.CloseButton
  if close then
    local watcher = CreateFrame("Frame", nil, frame)
    watcher:SetScript("OnShow", function()
      close:SetShown(not GamepadUI())
    end)
  end
  return frame, { left = 12, top = 26, right = 12, bottom = 10, portrait = 64 }
end

local function Atlas(texture, atlas)
  if ns.AtlasExists(atlas) then
    texture:SetAtlas(atlas)
    return true
  end
end

-- A list panel like the quest log's. The frame returned is the content
-- area; rows go inside it, the border is drawn over their edges.
function ns.CreateQuestPanel(parent)
  local panel = CreateFrame("Frame", nil, parent)

  local bg = panel:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints()
  if not Atlas(bg, "QuestLog-main-background") then
    bg:SetColorTexture(0, 0, 0, 0.5)
  end

  local shadow = panel:CreateTexture(nil, "BACKGROUND", nil, 1)
  if Atlas(shadow, "QuestLog-Frame-Gradient-bottom") then
    shadow:SetPoint("BOTTOMLEFT", 0, -2)
    shadow:SetPoint("BOTTOMRIGHT", 0, -2)
    shadow:SetHeight(66)
  else
    shadow:Hide()
  end

  local border = CreateFrame("Frame", nil, panel)
  border:SetPoint("TOPLEFT", -3, 7)
  border:SetPoint("BOTTOMRIGHT", 4, -6)
  border:SetFrameLevel(panel:GetFrameLevel() + 20)
  local edge = border:CreateTexture(nil, "BORDER")
  edge:SetAllPoints()
  if Atlas(edge, "QuestLog-frame") then
    local filigree = border:CreateTexture(nil, "ARTWORK")
    if Atlas(filigree, "QuestLog-frame-filigree") then
      filigree:SetSize(48, 19)
      filigree:SetPoint("TOP", 0, 1)
    end
  else
    edge:Hide()
  end
  return panel
end

-- A slim scrollbar beside a panel, as the quest log's (QuestScrollFrame
-- .ScrollBar in the map dump): 8 wide, an arrow at each end (17x11,
-- minimal-scrollbar-arrow-*), the track 19 in from both ends, the thumb
-- sized by how much of the list shows. Blizzard anchors it 8 right of the
-- list, 2 above its top and 4 below its bottom.
-- bar:Update(offset, visible, total) moves the thumb; hidden while
-- everything fits. bar:SetStickHint(shown) shows the quest log's line
-- beside the bar (questlog_line_scrollbar, the list's Edge texture, hidden
-- in the dump while the quest log wasn't focused) and the right stick's
-- glyph riding on the thumb, here while the right stick scrolls the list. Arrows and thumb are textures and plain frames,
-- not buttons, so the game's cursor never stops on them.
local ARROW_INSET = 19

function ns.CreateScrollIndicator(parent)
  local bar = CreateFrame("Frame", nil, parent)
  bar:SetWidth(8)
  local function Piece(owner, atlas, layer)
    local texture = owner:CreateTexture(nil, layer or "ARTWORK")
    if not Atlas(texture, atlas) then
      texture:SetColorTexture(1, 1, 1, owner == bar and 0.15 or 0.5)
    end
    return texture
  end
  local function Vertical(owner, prefix, middle)
    local top = Piece(owner, prefix .. "top")
    top:SetSize(8, 8)
    top:SetPoint("TOPLEFT")
    local bottom = Piece(owner, prefix .. "bottom")
    bottom:SetSize(8, 8)
    bottom:SetPoint("BOTTOMLEFT")
    local mid = Piece(owner, middle)
    mid:SetPoint("TOPLEFT", top, "BOTTOMLEFT")
    mid:SetPoint("BOTTOMRIGHT", bottom, "TOPRIGHT")
  end

  local back = bar:CreateTexture(nil, "ARTWORK")
  back:SetSize(17, 11)
  back:SetPoint("TOP")
  local forward = bar:CreateTexture(nil, "ARTWORK")
  forward:SetSize(17, 11)
  forward:SetPoint("BOTTOM")
  if not (Atlas(back, "minimal-scrollbar-arrow-top") and Atlas(forward, "minimal-scrollbar-arrow-bottom")) then
    back:Hide()
    forward:Hide()
  end

  local track = CreateFrame("Frame", nil, bar)
  track:SetPoint("TOPLEFT", 0, -ARROW_INSET)
  track:SetPoint("BOTTOMRIGHT", 0, ARROW_INSET)
  Vertical(track, "minimal-scrollbar-track-", "!minimal-scrollbar-track-middle")
  local thumb = CreateFrame("Frame", nil, track)
  thumb:SetWidth(8)
  thumb:SetFrameLevel(track:GetFrameLevel() + 1)
  Vertical(thumb, "minimal-scrollbar-small-thumb-", "minimal-scrollbar-small-thumb-middle")

  local edge = bar:CreateTexture(nil, "BACKGROUND")
  edge:SetPoint("TOPLEFT", -10, -2)
  edge:SetPoint("BOTTOMRIGHT", 9, 7)
  if not Atlas(edge, "questlog_line_scrollbar") then
    edge:SetColorTexture(1, 0.82, 0, 0.15)
  end
  edge:Hide()

  -- The right stick's glyph on the thumb, drawn like the game's prompt
  -- icons (34 wide around a 24 slot), over the thumb's edges.
  local glyphFrame = CreateFrame("Frame", nil, thumb)
  glyphFrame:SetSize(24, 24)
  glyphFrame:SetPoint("CENTER")
  glyphFrame:SetFrameLevel(thumb:GetFrameLevel() + 5)
  local glyph = glyphFrame:CreateTexture(nil, "OVERLAY")
  glyph:SetSize(34, 34)
  glyph:SetPoint("CENTER")
  glyphFrame:Hide()

  function bar:SetStickHint(shown)
    edge:SetShown(shown and true or false)
    local atlas = shown and ns.KeyGlyphAtlas("RSTICK_UPDOWN")
    if atlas then
      glyph:SetAtlas(atlas)
    end
    glyphFrame:SetShown(atlas and true or false)
  end

  function bar:Update(offset, visible, total)
    if total <= visible then
      self:Hide()
      return
    end
    self:Show()
    local height = track:GetHeight()
    local size = math.max(16, height * visible / total)
    local position = (height - size) * offset / (total - visible)
    thumb:SetHeight(size)
    thumb:ClearAllPoints()
    thumb:SetPoint("TOPLEFT", 0, -position)
  end
  bar:Hide()
  return bar
end

-- The rounded field behind the quest log's search box and quest count.
function ns.CreatePill(parent)
  local left = parent:CreateTexture(nil, "BACKGROUND")
  local right = parent:CreateTexture(nil, "BACKGROUND")
  local middle = parent:CreateTexture(nil, "BACKGROUND")
  if not (Atlas(left, "common-search-border-left") and Atlas(right, "common-search-border-right")
      and Atlas(middle, "common-search-border-middle")) then
    left:Hide()
    right:Hide()
    middle:SetColorTexture(1, 1, 1, 0.08)
    middle:SetAllPoints()
    return { middle }
  end
  left:SetSize(8, 20)
  left:SetPoint("LEFT", -5, 0)
  right:SetSize(8, 20)
  right:SetPoint("RIGHT")
  middle:SetHeight(20)
  middle:SetPoint("LEFT", left, "RIGHT")
  middle:SetPoint("RIGHT", right, "LEFT")
  return { left, middle, right }
end

-- The strip of button prompts under a window, as under the Map & Quest Log.
-- bar:SetPrompts({ { "PAD1", "Link in chat" }, ... }) lays it out; anchor
-- it with bar:SetPoint (Blizzard: TOPRIGHT to the window's BOTTOMRIGHT).
local PROMPT_HEIGHT, PROMPT_INSET, PROMPT_GAP, GLYPH_SIZE = 24, 10, 15, 34

function ns.CreatePromptBar(parent)
  local bar = CreateFrame("Frame", nil, parent)
  bar:SetHeight(PROMPT_HEIGHT + 2 * PROMPT_INSET)
  bar:SetFrameLevel(parent:GetFrameLevel() + 520) -- over the window's metal edge

  local slot = bar:CreateTexture(nil, "BACKGROUND")
  slot:SetAllPoints()
  local frame = bar:CreateTexture(nil, "BORDER")
  frame:SetAllPoints()
  if not (Atlas(slot, "gamepad-footer-slot-bg") and Atlas(frame, "gamepad-footer-slot-frameneutral")) then
    slot:SetColorTexture(0, 0, 0, 0.75)
    frame:Hide()
  end

  local prompts = {}
  local function Prompt(i)
    local prompt = prompts[i]
    if not prompt then
      prompt = CreateFrame("Frame", nil, bar)
      prompt:SetHeight(PROMPT_HEIGHT)
      prompt.glyph = prompt:CreateTexture(nil, "ARTWORK")
      prompt.glyph:SetSize(GLYPH_SIZE, GLYPH_SIZE)
      prompt.glyph:SetPoint("TOPLEFT", -5, 5)
      prompt.text = prompt:CreateFontString(nil, "OVERLAY", "GameFontNormal")
      prompts[i] = prompt
    end
    return prompt
  end

  function bar:SetPrompts(list)
    local x = PROMPT_INSET
    for i, entry in ipairs(list) do
      local prompt = Prompt(i)
      local atlas = ns.KeyGlyphAtlas(entry[1])
      prompt.text:ClearAllPoints()
      if atlas then
        prompt.glyph:SetAtlas(atlas)
        prompt.glyph:Show()
        prompt.text:SetPoint("LEFT", PROMPT_HEIGHT + 4, 0)
        prompt.text:SetText(entry[2])
      else
        prompt.glyph:Hide()
        prompt.text:SetPoint("LEFT")
        prompt.text:SetText(ns.KeyLabel(entry[1]) .. " " .. entry[2])
      end
      local width = (atlas and PROMPT_HEIGHT + 4 or 0) + prompt.text:GetStringWidth()
      prompt:SetWidth(width)
      prompt:ClearAllPoints()
      prompt:SetPoint("TOPLEFT", x, -PROMPT_INSET)
      prompt:Show()
      x = x + width + PROMPT_GAP
    end
    for i = #list + 1, #prompts do
      prompts[i]:Hide()
    end
    self:SetWidth(x - PROMPT_GAP + PROMPT_INSET)
  end
  return bar
end

-- Fade the cursor only while this panel has focus. Do not change native
-- frame properties: stop our animation to restore the original appearance.
local fades = {}
function ns.FadeGameFrame(region,hide)
  if not region then return end
  local group = fades[region]
  if not hide then
    if group then group:Stop() end
    return
  end
  if group == nil then
    local ok, animation = pcall(function()
      local g = ns.menu:CreateAnimationGroup()
      local alpha = g:CreateAnimation('Alpha')
      alpha:SetTarget(region)
      alpha:SetFromAlpha(0)
      alpha:SetToAlpha(0)
      alpha:SetDuration(3600)
      g:SetLooping('REPEAT')
      return g
    end)
    group = ok and animation or false
    fades[region] = group
  end
  if group then group:Play() end
end
ns.LIST_CURSOR_GAP = -2
function ns.CreateListCursor(parent)
  -- Blizzard's cursor arrow (SmartNavigationPointerTemplate): its atlas at
  -- 0.8, its colour, bobbing 4 to the right and back, left of the row.
  local holder = CreateFrame("Frame", nil, parent)
  holder:SetSize(10, 10)
  holder:SetFrameLevel(parent:GetFrameLevel() + 600) -- over the window's metal edge
  local icon = holder:CreateTexture(nil, "OVERLAY")
  if ns.AtlasExists("gamepad-largecursor-white") then
    icon:SetAtlas("gamepad-largecursor-white", true)
    icon:SetScale(0.8)
  else
    icon:SetSize(16, 16)
    icon:SetColorTexture(1, 0.82, 0)
  end
  -- By its tip: the arrow is wider than the holder, and it is the tip that
  -- must stay clear of the row.
  icon:SetPoint("RIGHT")
  local color = _G.GAMEPAD_SMARTNAV_CURSOR_COLOR
  if color and color.GetRGBA then
    icon:SetVertexColor(color:GetRGBA())
  end
  local bob = holder:CreateAnimationGroup()
  bob:SetLooping("REPEAT")
  for step, offset in ipairs({ 4, -4 }) do
    local move = bob:CreateAnimation("Translation")
    move:SetTarget(icon)
    move:SetOffset(offset, 0)
    move:SetDuration(1)
    move:SetOrder(step)
    move:SetSmoothing("IN_OUT")
  end
  bob:Play()
  return holder
end
