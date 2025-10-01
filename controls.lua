local config = require "config"

local controls = {
  dpad = {},
  actionButtons = {},
  activeActionTouches = {},
}

local function pointInRect(x, y, rect)
  return x >= rect.x and x <= rect.x + rect.w and y >= rect.y and y <= rect.y + rect.h
end

local function makeButton(id, label, x, y, w, h)
  return { id = id, label = label, x = x, y = y, w = w, h = h }
end

local function buildDirectionPad()
  local cell = config.cellSize
  local margin = math.max(16, math.floor(cell * 0.6))
  local pad = math.max(60, math.floor(cell * 2.4))
  local gap = math.max(12, math.floor(pad * 0.18))

  local originX = margin
  local originY = config.screenHeight - margin - (pad * 2 + gap)
  if originY < margin then
    originY = margin
  end

  local leftX = originX
  local centerX = originX + pad + gap
  local rightX = centerX + pad + gap
  local topY = originY
  local bottomY = originY + pad + gap

  controls.dpad = {
    up = { x = centerX, y = topY, w = pad, h = pad },
    down = { x = centerX, y = bottomY, w = pad, h = pad },
    left = { x = leftX, y = bottomY, w = pad, h = pad },
    right = { x = rightX, y = bottomY, w = pad, h = pad },
  }
end

local function buildActionButtons()
  local margin = math.max(16, math.floor(config.cellSize * 0.5))
  local buttonHeight = math.max(44, math.floor(config.cellSize * 1.4))
  local wideWidth = math.max(160, math.floor(config.screenWidth * 0.28))
  local mediumWidth = math.max(120, math.floor(config.screenWidth * 0.22))
  local gap = math.max(14, math.floor(buttonHeight * 0.4))

  controls.actionButtons = {}

  -- Welcome screen
  do
    local w = wideWidth
    local h = buttonHeight
    local x = (config.screenWidth - w) / 2
    local y = config.screenHeight - margin - h
    controls.actionButtons.welcome = {
      makeButton("continue", "Continue", x, y, w, h),
    }
  end

  -- Level select screen
  do
    local w = wideWidth
    local h = buttonHeight
    local count = 3
    local totalWidth = w * count + gap * (count - 1)
    local startX = (config.screenWidth - totalWidth) / 2
    local y = config.screenHeight - margin - h
    controls.actionButtons.level_select = {
      makeButton("prev_level", "Prev", startX, y, w, h),
      makeButton("start_level", "Start", startX + w + gap, y, w, h),
      makeButton("next_level", "Next", startX + (w + gap) * 2, y, w, h),
      makeButton("back", "Back", margin, margin, mediumWidth, h),
    }
  end

  -- Playing state buttons
  do
    local w = mediumWidth
    local h = buttonHeight
    local x = config.screenWidth - margin - w
    local bottomY = config.screenHeight - margin - h
    local topY = math.max(config.playAreaY + margin, margin)
    controls.actionButtons.playing = {
      makeButton("menu", "Menu", x, topY, w, h),
      makeButton("restart", "Restart", x, bottomY, w, h),
    }
  end

  -- Game over state
  do
    local w = wideWidth
    local h = buttonHeight
    local count = 2
    local totalWidth = w * count + gap
    local startX = (config.screenWidth - totalWidth) / 2
    local y = config.screenHeight - margin - h
    controls.actionButtons.game_over = {
      makeButton("retry", "Retry", startX, y, w, h),
      makeButton("menu", "Menu", startX + w + gap, y, w, h),
    }
  end

  -- Level complete state
  do
    local w = wideWidth
    local h = buttonHeight
    local count = 3
    local totalWidth = w * count + gap * (count - 1)
    local startX = (config.screenWidth - totalWidth) / 2
    local y = config.screenHeight - margin - h
    controls.actionButtons.level_complete = {
      makeButton("replay", "Replay", startX, y, w, h),
      makeButton("next", "Next", startX + w + gap, y, w, h),
      makeButton("menu", "Menu", startX + (w + gap) * 2, y, w, h),
    }
  end
end

function controls.updateLayout()
  buildDirectionPad()
  buildActionButtons()
end

function controls.resetTouches()
  controls.activeActionTouches = {}
end

function controls.directionAt(x, y)
  for dir, rect in pairs(controls.dpad) do
    if pointInRect(x, y, rect) then
      return dir
    end
  end
  return nil
end

function controls.hitAction(x, y, phase)
  local buttons = controls.actionButtons[phase]
  if not buttons then
    return nil
  end

  for _, button in ipairs(buttons) do
    if pointInRect(x, y, button) then
      return button.id
    end
  end

  return nil
end

function controls.beginActionTouch(pointerId, phase, actionId)
  controls.activeActionTouches[pointerId] = {
    phase = phase,
    action = actionId,
    inside = true,
  }
end

function controls.updateActionTouch(pointerId, phase, x, y)
  local data = controls.activeActionTouches[pointerId]
  if not data or data.phase ~= phase then
    return false
  end

  local buttons = controls.actionButtons[phase]
  if not buttons then
    data.inside = false
    return false
  end

  for _, button in ipairs(buttons) do
    if button.id == data.action then
      data.inside = pointInRect(x, y, button)
      return data.inside
    end
  end

  data.inside = false
  return false
end

function controls.endActionTouch(pointerId)
  controls.activeActionTouches[pointerId] = nil
end

function controls.isActionActive(phase, actionId)
  for _, data in pairs(controls.activeActionTouches) do
    if data.phase == phase and data.action == actionId and data.inside then
      return true
    end
  end
  return false
end

local function drawButton(button, isActive, font)
  local r, g, b = 0.14, 0.16, 0.18
  if isActive then
    r, g, b = 0.3, 0.5, 0.3
  end
  love.graphics.setColor(r, g, b, isActive and 0.9 or 0.75)
  love.graphics.rectangle("fill", button.x, button.y, button.w, button.h, 12, 12)
  love.graphics.setColor(0.05, 0.05, 0.05, 0.9)
  love.graphics.rectangle("line", button.x, button.y, button.w, button.h, 12, 12)

  if font then
    local previous = love.graphics.getFont()
    love.graphics.setFont(font)
    love.graphics.setColor(1, 1, 1)
    love.graphics.printf(button.label, button.x, button.y + (button.h - font:getHeight()) / 2, button.w, "center")
    love.graphics.setFont(previous)
  else
    love.graphics.setColor(1, 1, 1)
    love.graphics.printf(button.label, button.x, button.y + button.h / 3, button.w, "center")
  end
end

local function drawPadArrow(rect, dir, isActive)
  local cx = rect.x + rect.w / 2
  local cy = rect.y + rect.h / 2
  local size = math.min(rect.w, rect.h) * 0.35
  if dir == "up" then
    love.graphics.polygon("fill",
      cx, cy - size,
      cx - size, cy + size,
      cx + size, cy + size
    )
  elseif dir == "down" then
    love.graphics.polygon("fill",
      cx, cy + size,
      cx - size, cy - size,
      cx + size, cy - size
    )
  elseif dir == "left" then
    love.graphics.polygon("fill",
      cx - size, cy,
      cx + size, cy - size,
      cx + size, cy + size
    )
  elseif dir == "right" then
    love.graphics.polygon("fill",
      cx + size, cy,
      cx - size, cy - size,
      cx - size, cy + size
    )
  end
end

function controls.drawDirectionPad(activeDirections)
  if not controls.dpad.up then
    return
  end

  for dir, rect in pairs(controls.dpad) do
    local active = activeDirections and activeDirections[dir]
    love.graphics.setColor(0.1, 0.11, 0.12, 0.85)
    love.graphics.rectangle("fill", rect.x, rect.y, rect.w, rect.h, 10, 10)
    if active then
      love.graphics.setColor(0.2, 0.6, 0.3, 0.85)
    else
      love.graphics.setColor(0.7, 0.7, 0.7, 0.9)
    end
    drawPadArrow(rect, dir, active)
  end
end

function controls.drawActionButtons(phase, font)
  local buttons = controls.actionButtons[phase]
  if not buttons then
    return
  end

  for _, button in ipairs(buttons) do
    local isActive = controls.isActionActive(phase, button.id)
    drawButton(button, isActive, font)
  end
end

function controls.drawOverlay(phase, activeDirections, fonts)
  if phase == "playing" then
    controls.drawDirectionPad(activeDirections)
  end

  local buttonFont = fonts and fonts.button or nil
  controls.drawActionButtons(phase, buttonFont)
end

return controls
