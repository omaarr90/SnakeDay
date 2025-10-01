local input = {}

input.directionVectors = {
  up = { x = 0, y = -1 },
  down = { x = 0, y = 1 },
  left = { x = -1, y = 0 },
  right = { x = 1, y = 0 },
}

input.opposites = {
  up = "down",
  down = "up",
  left = "right",
  right = "left",
}

input.keyToDirection = {
  up = "up",
  down = "down",
  left = "left",
  right = "right",
  w = "up",
  s = "down",
  a = "left",
  d = "right",
}

input.directionInputs = {
  up = { "up", "w" },
  down = { "down", "s" },
  left = { "left", "a" },
  right = { "right", "d" },
}

local touchAssignments = {}
local touchCounts = {
  up = 0,
  down = 0,
  left = 0,
  right = 0,
}

local function incrementDirection(dir)
  if not dir then
    return
  end
  touchCounts[dir] = (touchCounts[dir] or 0) + 1
end

local function decrementDirection(dir)
  if not dir then
    return
  end
  local nextValue = (touchCounts[dir] or 1) - 1
  if nextValue < 0 then
    nextValue = 0
  end
  touchCounts[dir] = nextValue
end

local function isAnyKeyDown(keys, isDownFn)
  if not keys then
    return false
  end

  for _, key in ipairs(keys) do
    if isDownFn(key) then
      return true
    end
  end

  return false
end

function input.directionForKey(key)
  return input.keyToDirection[key]
end

function input.isOpposite(a, b)
  return input.opposites[a] == b
end

function input.opposite(direction)
  return input.opposites[direction]
end

function input.isDirectionHeld(direction, isDownFn)
  if touchCounts[direction] and touchCounts[direction] > 0 then
    return true
  end

  return isAnyKeyDown(input.directionInputs[direction], isDownFn)
end

function input.setTouchDirection(pointerId, direction)
  local previous = touchAssignments[pointerId]
  if previous == direction then
    return previous, direction
  end

  if previous then
    decrementDirection(previous)
  end

  if direction then
    incrementDirection(direction)
    touchAssignments[pointerId] = direction
  else
    touchAssignments[pointerId] = nil
  end

  return previous, direction
end

function input.getTouchDirection(pointerId)
  return touchAssignments[pointerId]
end

function input.clearTouchDirections()
  for pointerId, dir in pairs(touchAssignments) do
    decrementDirection(dir)
    touchAssignments[pointerId] = nil
  end
end

function input.getActiveDirectionState()
  local state = {}
  for dir, count in pairs(touchCounts) do
    state[dir] = count > 0
  end
  return state
end

return input
