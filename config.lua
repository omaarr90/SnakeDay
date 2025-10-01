local config = {
  gridWidth = 32,
  gridHeight = 24,
  startingStepInterval = 0.16,
  minStepInterval = 0.06,
  speedDecay = 0.005,
  maxBoostAdjustment = 0.06,
  maxSlowAdjustment = 0.08,
  holdBoostStep = 0.04,
  holdSlowStep = 0.04,
  baseCellSize = 20,
}

config.cellSize = config.baseCellSize
config.screenWidth = config.gridWidth * config.cellSize
config.screenHeight = config.gridHeight * config.cellSize
config.playAreaX = 0
config.playAreaY = 0
config.playAreaWidth = config.screenWidth
config.playAreaHeight = config.screenHeight
config.uiScale = 1

local function clampCellSize(value)
  if value < 10 then
    return 10
  end
  return value
end

function config.refreshDimensions(width, height)
  if not width or not height then
    width, height = love.graphics.getDimensions()
  end

  config.screenWidth = width
  config.screenHeight = height

  local cell = math.floor(math.min(width / config.gridWidth, height / config.gridHeight))
  cell = clampCellSize(cell)

  config.cellSize = cell
  config.playAreaWidth = cell * config.gridWidth
  config.playAreaHeight = cell * config.gridHeight
  config.playAreaX = math.floor((width - config.playAreaWidth) / 2)
  config.playAreaY = math.floor((height - config.playAreaHeight) / 2)

  if config.baseCellSize > 0 then
    config.uiScale = config.cellSize / config.baseCellSize
  else
    config.uiScale = 1
  end
end

function config.gridToPixel(x, y)
  local px = config.playAreaX + x * config.cellSize
  local py = config.playAreaY + y * config.cellSize
  return px, py
end

function config.cellRect(x, y)
  local px, py = config.gridToPixel(x, y)
  return px, py, config.cellSize - 1, config.cellSize - 1
end

return config
