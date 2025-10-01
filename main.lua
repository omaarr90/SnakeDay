local game = require "game"

function love.load()
  game.load()
end

function love.update(dt)
  game.update(dt)
end

function love.draw()
  game.draw()
end

function love.keypressed(key)
  game.keypressed(key)
end

function love.resize(w, h)
  game.resize(w, h)
end

function love.touchpressed(id, x, y, dx, dy, pressure)
  game.touchpressed(id, x, y)
end

function love.touchmoved(id, x, y, dx, dy, pressure)
  game.touchmoved(id, x, y)
end

function love.touchreleased(id, x, y, dx, dy, pressure)
  game.touchreleased(id, x, y)
end

function love.mousepressed(x, y, button, istouch, presses)
  if not istouch then
    game.mousepressed(button, x, y)
  end
end

function love.mousemoved(x, y, dx, dy, istouch)
  if not istouch then
    game.mousemoved(x, y)
  end
end

function love.mousereleased(x, y, button, istouch, presses)
  if not istouch then
    game.mousereleased(button, x, y)
  end
end
