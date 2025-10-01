local config = require "config"
local input = require "input"
local levels = require "levels"
local Snake = require "snake"
local screens = require "screens"
local controls = require "controls"

local game = {}

local STATE = {
  WELCOME = "welcome",
  LEVEL_SELECT = "level_select",
  PLAYING = "playing",
  GAME_OVER = "game_over",
  LEVEL_COMPLETE = "level_complete",
}

game.STATE = STATE

local state = {
  phase = STATE.WELCOME,
  snake = Snake.new(),
  currentLevelIndex = 1,
  currentLevel = nil,
  currentFoodIndex = 1,
  selectedLevelIndex = 1,
  food = nil,
  levelStartTime = 0,
  runTimeSnapshot = nil,
  obstacles = {},
  activeBombs = {},
  pendingBombs = {},
}

local pointerStates = {}

local function resetPointers()
  input.clearTouchDirections()
  controls.resetTouches()
  pointerStates = {}
end

local function loadCurrentFood()
  local level = state.currentLevel
  if not level then
    state.food = nil
    return
  end

  local target = level.foods[state.currentFoodIndex]
  if target then
    state.food = { x = target.x, y = target.y }
  else
    state.food = nil
  end
end

local function copyBombs(list)
  local copy = {}
  if not list then
    return copy
  end

  for _, bomb in ipairs(list) do
    table.insert(copy, {
      x = bomb.x,
      y = bomb.y,
      spawnAfter = bomb.spawnAfter or bomb.afterFood or 0,
      duration = bomb.duration,
    })
  end

  return copy
end

local function spawnEligibleBombs(eatenCount, currentTime)
  for index = #state.pendingBombs, 1, -1 do
    local bomb = state.pendingBombs[index]
    local trigger = bomb.spawnAfter or 0
    if eatenCount >= trigger then
      local newBomb = { x = bomb.x, y = bomb.y }
      if bomb.duration and bomb.duration > 0 then
        newBomb.expiresAt = currentTime + bomb.duration
      end
      table.insert(state.activeBombs, newBomb)
      table.remove(state.pendingBombs, index)
    end
  end
end

local function pruneExpiredBombs(currentTime)
  for index = #state.activeBombs, 1, -1 do
    local bomb = state.activeBombs[index]
    if bomb.expiresAt and currentTime >= bomb.expiresAt then
      table.remove(state.activeBombs, index)
    end
  end
end

local function beginLevel(index)
  if levels.count() == 0 then
    return
  end

  state.currentLevelIndex = levels.wrapIndex(index or state.currentLevelIndex)
  state.selectedLevelIndex = state.currentLevelIndex
  state.currentLevel = levels.get(state.currentLevelIndex)
  state.currentFoodIndex = 1
  state.levelStartTime = love.timer.getTime()
  state.runTimeSnapshot = nil
  state.phase = STATE.PLAYING
  state.food = nil

  state.obstacles = state.currentLevel.obstacles or {}
  state.activeBombs = {}
  state.pendingBombs = copyBombs(state.currentLevel.bombs)

  resetPointers()
  spawnEligibleBombs(0, state.levelStartTime)

  state.snake:reset()
  loadCurrentFood()
end

local function changeSelection(offset)
  if levels.count() == 0 then
    return
  end

  state.selectedLevelIndex = levels.wrapIndex(state.selectedLevelIndex + offset)
end

local function handleAction(actionId)
  if state.phase == STATE.WELCOME then
    if actionId == "continue" then
      state.phase = STATE.LEVEL_SELECT
      resetPointers()
    end
    return
  end

  if state.phase == STATE.LEVEL_SELECT then
    if actionId == "back" then
      state.phase = STATE.WELCOME
      resetPointers()
    elseif actionId == "prev_level" then
      changeSelection(-1)
    elseif actionId == "next_level" then
      changeSelection(1)
    elseif actionId == "start_level" then
      beginLevel(state.selectedLevelIndex)
    end
    return
  end

  if state.phase == STATE.PLAYING then
    if actionId == "restart" then
      beginLevel(state.currentLevelIndex)
    elseif actionId == "menu" then
      state.selectedLevelIndex = state.currentLevelIndex
      state.phase = STATE.LEVEL_SELECT
      resetPointers()
    end
    return
  end

  if state.phase == STATE.GAME_OVER then
    if actionId == "retry" then
      beginLevel(state.currentLevelIndex)
    elseif actionId == "menu" then
      state.selectedLevelIndex = state.currentLevelIndex
      state.phase = STATE.LEVEL_SELECT
      resetPointers()
    end
    return
  end

  if state.phase == STATE.LEVEL_COMPLETE then
    if actionId == "replay" then
      beginLevel(state.currentLevelIndex)
    elseif actionId == "next" then
      beginLevel(state.currentLevelIndex + 1)
    elseif actionId == "menu" then
      state.selectedLevelIndex = state.currentLevelIndex
      state.phase = STATE.LEVEL_SELECT
      resetPointers()
    end
    return
  end
end

local function pointerPressed(pointerId, x, y)
  local phase = state.phase
  local actionId = controls.hitAction(x, y, phase)
  if actionId then
    pointerStates[pointerId] = { type = "action", action = actionId }
    controls.beginActionTouch(pointerId, phase, actionId)
    handleAction(actionId)
    return
  end

  if phase == STATE.PLAYING then
    local direction = controls.directionAt(x, y)
    if direction then
      pointerStates[pointerId] = { type = "direction" }
      input.setTouchDirection(pointerId, direction)
      state.snake:enqueueTurn(direction)
      return
    end
  end

  pointerStates[pointerId] = { type = "idle" }
end

local function pointerMoved(pointerId, x, y)
  local pointer = pointerStates[pointerId]
  if not pointer then
    return
  end

  if pointer.type == "direction" then
    local previous = input.getTouchDirection(pointerId)
    local direction = controls.directionAt(x, y)
    if direction ~= previous then
      input.setTouchDirection(pointerId, direction)
      if direction then
        state.snake:enqueueTurn(direction)
      end
    end
    if not direction then
      pointerStates[pointerId] = { type = "idle" }
    end
  elseif pointer.type == "action" then
    local inside = controls.updateActionTouch(pointerId, state.phase, x, y)
    if not inside then
      controls.endActionTouch(pointerId)
      pointerStates[pointerId] = { type = "idle" }
    end
  elseif pointer.type == "idle" then
    -- Allow sliding into controls after press
    local phase = state.phase
    local actionId = controls.hitAction(x, y, phase)
    if actionId then
      pointer.type = "action"
      pointer.action = actionId
      controls.beginActionTouch(pointerId, phase, actionId)
      handleAction(actionId)
      return
    end
    if phase == STATE.PLAYING then
      local direction = controls.directionAt(x, y)
      if direction then
        pointer.type = "direction"
        input.setTouchDirection(pointerId, direction)
        state.snake:enqueueTurn(direction)
      end
    end
  end
end

local function pointerReleased(pointerId)
  local pointer = pointerStates[pointerId]
  if not pointer then
    return
  end

  if pointer.type == "direction" then
    input.setTouchDirection(pointerId, nil)
  elseif pointer.type == "action" then
    controls.endActionTouch(pointerId)
  end

  pointerStates[pointerId] = nil
end

function game.load()
  love.window.setTitle("Snake Sprint")
  local baseWidth = config.gridWidth * config.baseCellSize
  local baseHeight = config.gridHeight * config.baseCellSize
  love.window.setMode(baseWidth, baseHeight, { resizable = true })

  config.refreshDimensions(love.graphics.getWidth(), love.graphics.getHeight())
  screens.updateFonts(config.uiScale)
  controls.updateLayout()

  love.graphics.setBackgroundColor(0.08, 0.08, 0.08)
  love.math.setRandomSeed(os.time())
end

function game.resize(width, height)
  config.refreshDimensions(width, height)
  screens.updateFonts(config.uiScale)
  controls.updateLayout()
end

function game.update(dt)
  local now = love.timer.getTime()
  pruneExpiredBombs(now)

  if state.phase ~= STATE.PLAYING then
    return
  end

  local snake = state.snake
  snake.stepTimer = snake.stepTimer + dt
  snake:computeStepInterval(love.keyboard.isDown)

  while snake.stepTimer >= snake.currentStepInterval and state.phase == STATE.PLAYING do
    snake.stepTimer = snake.stepTimer - snake.currentStepInterval
    local outcome = snake:advance(state.food, state.obstacles, state.activeBombs)

    if outcome.dead then
      local crashTime = love.timer.getTime()
      state.phase = STATE.GAME_OVER
      state.runTimeSnapshot = crashTime - state.levelStartTime
      resetPointers()
      break
    end

    if outcome.ateFood then
      state.currentFoodIndex = state.currentFoodIndex + 1
      local foodsEaten = state.currentFoodIndex - 1
      spawnEligibleBombs(foodsEaten, love.timer.getTime())

      if state.currentLevel and state.currentFoodIndex > #state.currentLevel.foods then
        local finishTime = love.timer.getTime()
        local elapsed = finishTime - state.levelStartTime
        state.runTimeSnapshot = elapsed
        levels.recordBest(state.currentLevelIndex, elapsed)
        state.phase = STATE.LEVEL_COMPLETE
        state.food = nil
        resetPointers()
        break
      else
        loadCurrentFood()
      end
    end

    snake:computeStepInterval(love.keyboard.isDown)
  end

  pruneExpiredBombs(love.timer.getTime())
end

function game.keypressed(key)
  if key == "escape" then
    love.event.quit()
    return
  end

  if state.phase == STATE.WELCOME then
    if key == "space" or key == "return" or key == "kpenter" then
      state.phase = STATE.LEVEL_SELECT
      resetPointers()
    end
    return
  end

  if state.phase == STATE.LEVEL_SELECT then
    if key == "up" or key == "w" then
      changeSelection(-1)
    elseif key == "down" or key == "s" then
      changeSelection(1)
    elseif key == "left" or key == "a" then
      changeSelection(-1)
    elseif key == "right" or key == "d" then
      changeSelection(1)
    elseif key == "space" or key == "return" or key == "kpenter" then
      beginLevel(state.selectedLevelIndex)
    elseif key == "backspace" then
      state.phase = STATE.WELCOME
      resetPointers()
    end
    return
  end

  if state.phase == STATE.PLAYING then
    if key == "space" then
      beginLevel(state.currentLevelIndex)
      return
    end

    local mapped = input.directionForKey(key)
    if mapped then
      state.snake:enqueueTurn(mapped)
    end
    return
  end

  if state.phase == STATE.GAME_OVER then
    if key == "space" then
      beginLevel(state.currentLevelIndex)
    elseif key == "return" or key == "kpenter" then
      state.selectedLevelIndex = state.currentLevelIndex
      state.phase = STATE.LEVEL_SELECT
      resetPointers()
    end
    return
  end

  if state.phase == STATE.LEVEL_COMPLETE then
    if key == "space" then
      beginLevel(state.currentLevelIndex)
    elseif key == "n" then
      beginLevel(state.currentLevelIndex + 1)
    elseif key == "return" or key == "kpenter" then
      state.selectedLevelIndex = state.currentLevelIndex
      state.phase = STATE.LEVEL_SELECT
      resetPointers()
    end
    return
  end
end

function game.draw()
  love.graphics.clear()

  if state.phase == STATE.WELCOME then
    screens.drawWelcome()
    controls.drawOverlay(state.phase, input.getActiveDirectionState(), screens.getFonts())
    return
  end

  if state.phase == STATE.LEVEL_SELECT then
    screens.drawLevelSelect(state.selectedLevelIndex)
    controls.drawOverlay(state.phase, input.getActiveDirectionState(), screens.getFonts())
    return
  end

  screens.drawGameplay(state.snake, state.food, state.obstacles, state.activeBombs)

  if state.phase == STATE.PLAYING then
    local elapsed = love.timer.getTime() - state.levelStartTime
    screens.drawTimer(elapsed)
  elseif state.phase == STATE.GAME_OVER then
    local timeShown = state.runTimeSnapshot or 0
    screens.drawGameOver(timeShown)
  elseif state.phase == STATE.LEVEL_COMPLETE then
    local timeShown = state.runTimeSnapshot or 0
    local best = levels.best(state.currentLevelIndex)
    screens.drawLevelComplete(timeShown, best)
  end

  controls.drawOverlay(state.phase, input.getActiveDirectionState(), screens.getFonts())
end

function game.touchpressed(id, x, y)
  pointerPressed(id, x, y)
end

function game.touchmoved(id, x, y)
  pointerMoved(id, x, y)
end

function game.touchreleased(id, x, y)
  pointerReleased(id)
end

local function mousePointerId(button)
  return "mouse_" .. tostring(button)
end

function game.mousepressed(button, x, y)
  local id = mousePointerId(button)
  pointerPressed(id, x, y)
end

function game.mousemoved(x, y)
  for id in pairs(pointerStates) do
    if id:sub(1, 6) == "mouse_" then
      pointerMoved(id, x, y)
    end
  end
end

function game.mousereleased(button, x, y)
  local id = mousePointerId(button)
  pointerReleased(id)
end

return game
