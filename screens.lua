local config = require "config"
local levels = require "levels"

local screens = {}

local fonts = nil

local function ensureFonts()
  if fonts then
    return
  end
  fonts = {
    heading = love.graphics.newFont(36),
    subheading = love.graphics.newFont(24),
    body = love.graphics.newFont(18),
    small = love.graphics.newFont(14),
    button = love.graphics.newFont(18),
  }
end

function screens.updateFonts(scale)
  local function size(base, minimum)
    local value = math.floor(base * scale)
    if value < minimum then
      value = minimum
    end
    return value
  end

  fonts = {
    heading = love.graphics.newFont(size(44, 26)),
    subheading = love.graphics.newFont(size(28, 20)),
    body = love.graphics.newFont(size(20, 16)),
    small = love.graphics.newFont(size(16, 14)),
    button = love.graphics.newFont(size(22, 16)),
  }
end

function screens.getFonts()
  ensureFonts()
  return fonts
end

local function centerText(text, y, font)
  ensureFonts()
  local previous = love.graphics.getFont()
  if font then
    love.graphics.setFont(font)
  end
  love.graphics.printf(text, 0, y, config.screenWidth, "center")
  love.graphics.setFont(previous)
end

function screens.drawWelcome()
  ensureFonts()
  love.graphics.setColor(1, 1, 1)

  centerText("Snake Sprint", config.screenHeight * 0.18, fonts.heading)
  centerText("Eat every food in order as fast as you can!", config.screenHeight * 0.27, fonts.subheading)

  centerText("How to Play", config.screenHeight * 0.40, fonts.subheading)
  centerText("Tap the arrow pad to steer the snake", config.screenHeight * 0.47, fonts.body)
  centerText("Hold the current direction to boost speed", config.screenHeight * 0.54, fonts.body)
  centerText("Use the Menu button to return to level select", config.screenHeight * 0.61, fonts.body)

  centerText("Tap Continue to get started", config.screenHeight * 0.78, fonts.body)
end

function screens.drawLevelSelect(selectedLevelIndex)
  ensureFonts()
  love.graphics.setColor(1, 1, 1)
  centerText("Select a Level", config.playAreaY + config.playAreaHeight * 0.10, fonts.heading)

  local count = levels.count()
  if count == 0 then
    centerText("No levels configured", config.screenHeight * 0.5, fonts.body)
    return
  end

  local lineHeight = fonts.body:getHeight() * 1.6
  local startY = config.playAreaY + config.playAreaHeight * 0.20

  for index = 1, count do
    local y = startY + (index - 1) * lineHeight
    local label = string.format("Level %d", index)
    local best = levels.best(index)
    if best then
      label = string.format("%s  (Best %.2fs)", label, best)
    end

    if index == selectedLevelIndex then
      love.graphics.setColor(0.2, 0.8, 0.3, 0.8)
      local textWidth = config.screenWidth * 0.8
      local x = (config.screenWidth - textWidth) / 2
      love.graphics.rectangle("fill", x, y - fonts.body:getHeight() * 0.3, textWidth, fonts.body:getHeight() * 1.2, 12, 12)
      love.graphics.setColor(0.05, 0.05, 0.05)
      love.graphics.printf(label, 0, y, config.screenWidth, "center")
    else
      love.graphics.setColor(0.8, 0.8, 0.8)
      love.graphics.printf(label, 0, y, config.screenWidth, "center")
    end
  end

  love.graphics.setColor(1, 1, 1)
  centerText("Tap Prev/Next to choose and Start to play", config.screenHeight * 0.82, fonts.body)
end

local function drawCellList(list, r, g, b)
  if not list then
    return
  end
  love.graphics.setColor(r, g, b)
  for _, cell in ipairs(list) do
    local x, y, w, h = config.cellRect(cell.x, cell.y)
    love.graphics.rectangle("fill", x, y, w, h, 4, 4)
  end
end

function screens.drawGameplay(snake, food, obstacles, bombs)
  love.graphics.setColor(0.05, 0.05, 0.06)
  love.graphics.rectangle("fill", config.playAreaX, config.playAreaY, config.playAreaWidth, config.playAreaHeight, 12, 12)

  drawCellList(obstacles, 0.18, 0.20, 0.23)
  drawCellList(bombs, 0.95, 0.75, 0.2)

  if food then
    local x, y, w, h = config.cellRect(food.x, food.y)
    love.graphics.setColor(0.9, 0.2, 0.2)
    love.graphics.rectangle("fill", x, y, w, h, 6, 6)
  end

  love.graphics.setColor(0.2, 0.8, 0.3)
  for index, segment in ipairs(snake.segments) do
    local x, y, w, h = config.cellRect(segment.x, segment.y)
    if index == 1 then
      love.graphics.rectangle("fill", x, y, w, h, 8, 8)
    else
      love.graphics.rectangle("fill", x, y, w, h, 4, 4)
    end
  end
end

function screens.drawTimer(elapsed)
  ensureFonts()
  love.graphics.setColor(1, 1, 1)
  local text = string.format("Time %.2fs", elapsed)
  local previous = love.graphics.getFont()
  love.graphics.setFont(fonts.body)
  love.graphics.print(text, config.playAreaX + 12, config.playAreaY + 12)
  love.graphics.setFont(previous)
end

function screens.drawGameOver(time)
  ensureFonts()
  love.graphics.setColor(1, 1, 1)
  centerText("Crashed!", config.screenHeight * 0.35, fonts.heading)
  centerText(string.format("Finished in %.2fs", time), config.screenHeight * 0.45, fonts.subheading)
  centerText("Tap Retry to run it again", config.screenHeight * 0.58, fonts.body)
end

function screens.drawLevelComplete(time, best)
  ensureFonts()
  love.graphics.setColor(1, 1, 1)
  centerText("Level Complete!", config.screenHeight * 0.32, fonts.heading)
  centerText(string.format("Time %.2fs", time), config.screenHeight * 0.42, fonts.subheading)
  if best then
    centerText(string.format("Best %.2fs", best), config.screenHeight * 0.50, fonts.body)
  end
  centerText("Nice run!", config.screenHeight * 0.60, fonts.body)
end

return screens
