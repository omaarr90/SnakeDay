local levelsData = {
  {
    foods = {
      { x = 20, y = 12 },
      { x = 22, y = 8 },
      { x = 10, y = 5 },
      { x = 5, y = 15 },
      { x = 23, y = 18 },
    },
    obstacles = {
      { x = 14, y = 9 },
      { x = 15, y = 9 },
      { x = 16, y = 9 },
      { x = 14, y = 10 },
      { x = 15, y = 10 },
      { x = 16, y = 10 },
      { x = 14, y = 11 },
      { x = 15, y = 11 },
      { x = 16, y = 11 },
    },
    bombs = {
      { x = 21, y = 10, spawnAfter = 1 },
      { x = 18, y = 8, spawnAfter = 2 },
      { x = 7, y = 9, spawnAfter = 3 },
      { x = 12, y = 16, spawnAfter = 4 },
    },
  },
  {
    foods = {
      { x = 2, y = 2 },
      { x = 29, y = 2 },
      { x = 29, y = 21 },
      { x = 2, y = 21 },
      { x = 16, y = 4 },
      { x = 16, y = 18 },
    },
    obstacles = {
      { x = 10, y = 10 },
      { x = 11, y = 10 },
      { x = 12, y = 10 },
      { x = 19, y = 10 },
      { x = 20, y = 10 },
      { x = 21, y = 10 },
      { x = 10, y = 13 },
      { x = 11, y = 13 },
      { x = 12, y = 13 },
      { x = 19, y = 13 },
      { x = 20, y = 13 },
      { x = 21, y = 13 },
    },
    bombs = {
      { x = 25, y = 2, spawnAfter = 1 },
      { x = 29, y = 16, spawnAfter = 2 },
      { x = 6, y = 21, spawnAfter = 3 },
      { x = 16, y = 8, spawnAfter = 4 },
      { x = 16, y = 16, spawnAfter = 5 },
    },
  },
}

local bestTimes = {}

local levels = {}
levels.data = levelsData
levels.bestTimes = bestTimes

function levels.count()
  return #levelsData
end

function levels.wrapIndex(index)
  local count = #levelsData
  if count == 0 then
    return 1
  end
  index = ((index - 1) % count) + 1
  return index
end

function levels.get(index)
  return levelsData[index]
end

function levels.recordBest(index, time)
  local best = bestTimes[index]
  if not best or time < best then
    bestTimes[index] = time
  end
  return bestTimes[index]
end

function levels.best(index)
  return bestTimes[index]
end

return levels
