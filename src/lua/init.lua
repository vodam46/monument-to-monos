local M = {}

local sim = require'simulator'
local world

function M.load()
	math.random(os.time())

	world = sim.generate_world{
		population=50,
		update_wait_time=0.01,
		-- election_time = 1,
		-- building_time = 5,
		-- happiness_limit = 0.99,
	}
end

function M.update(dt)
	sim.update(world, dt)
end

function M.draw(x, y)
	sim.draw(world, x, y)
end

function M.draw2d(width, height)
	sim.draw2d(world, width, height)
end

return M
