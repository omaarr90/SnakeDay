local config = require "config"
local input = require "input"

local Snake = {}
Snake.__index = Snake

local START_LENGTH = 4

local function containsPosition(list, x, y)
  if not list then
    return false
  end

  for _, item in ipairs(list) do
    if item.x == x and item.y == y then
      return true
    end
  end

  return false
end

function Snake.new()
  local self = setmetatable({}, Snake)
  self.config = config
  self.startLength = START_LENGTH
  self.segments = {}
  self.turnQueue = {}
  self.length = START_LENGTH
  self.direction = "right"
  self.baseStepInterval = self.config.startingStepInterval
  self.currentStepInterval = self.config.startingStepInterval
  self.stepTimer = 0
  self.score = 0
  self:reset()
  return self
end

function Snake:reset()
  self.segments = {}
  self.turnQueue = {}
  self.length = self.startLength
  self.direction = "right"
  self.baseStepInterval = self.config.startingStepInterval
  self.currentStepInterval = self.config.startingStepInterval
  self.stepTimer = 0
  self.score = 0

  local startX = math.floor(self.config.gridWidth / 2)
  local startY = math.floor(self.config.gridHeight / 2)

  for i = 0, self.length - 1 do
    table.insert(self.segments, { x = startX - i, y = startY })
  end
end

function Snake:enqueueTurn(dir)
  local last = self.turnQueue[#self.turnQueue] or self.direction
  if dir ~= last and not input.isOpposite(dir, last) then
    table.insert(self.turnQueue, dir)
  end
end

function Snake:updateDirectionFromQueue()
  while #self.turnQueue > 0 do
    local candidate = table.remove(self.turnQueue, 1)
    if not input.isOpposite(candidate, self.direction) then
      self.direction = candidate
      break
    end
  end
end

function Snake:isOn(x, y)
  for _, segment in ipairs(self.segments) do
    if segment.x == x and segment.y == y then
      return true
    end
  end
  return false
end

function Snake:computeStepInterval(isDownFn)
  local interval = self.baseStepInterval

  if input.isDirectionHeld(self.direction, isDownFn) then
    interval = interval - self.config.holdBoostStep
  end

  local opposite = input.opposite(self.direction)
  if opposite and input.isDirectionHeld(opposite, isDownFn) then
    interval = interval + self.config.holdSlowStep
  end

  local minInterval = math.max(self.config.minStepInterval, self.baseStepInterval - self.config.maxBoostAdjustment)
  local maxInterval = math.min(self.baseStepInterval + self.config.maxSlowAdjustment, self.config.startingStepInterval + self.config.maxSlowAdjustment)
  if minInterval > maxInterval then
    minInterval = maxInterval
  end

  if interval < minInterval then
    interval = minInterval
  elseif interval > maxInterval then
    interval = maxInterval
  end

  self.currentStepInterval = interval
  return interval
end

function Snake:advance(food, obstacles, bombs)
  self:updateDirectionFromQueue()

  local dirVec = input.directionVectors[self.direction]
  local head = self.segments[1]
  local newX = head.x + dirVec.x
  local newY = head.y + dirVec.y
  local tail = self.segments[#self.segments]
  local willGrow = food and newX == food.x and newY == food.y

  if newX < 0 or newX >= self.config.gridWidth or newY < 0 or newY >= self.config.gridHeight then
    return { dead = true }
  end

  if containsPosition(obstacles, newX, newY) or containsPosition(bombs, newX, newY) then
    return { dead = true }
  end

  if self:isOn(newX, newY) and not (not willGrow and tail.x == newX and tail.y == newY) then
    return { dead = true }
  end

  table.insert(self.segments, 1, { x = newX, y = newY })

  if willGrow then
    self.score = self.score + 1
    self.length = self.length + 1
    self.baseStepInterval = math.max(self.config.minStepInterval, self.baseStepInterval - self.config.speedDecay)
  end

  while #self.segments > self.length do
    table.remove(self.segments)
  end

  return { ateFood = willGrow }
end

return Snake
