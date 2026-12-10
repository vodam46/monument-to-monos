local M = {}

local sim = require'simulator'
local world

function M.load()
	math.random(os.time())

	world = sim.generate_world{
		population=50,
		update_wait_time=0.01,
		-- election_time = 1,
		-- happiness_limit = 0.90,
	}
end

function M.update(dt)
	sim.update(world, dt)
end

function M.draw(camera)
	sim.draw(world, camera)
end

function M.draw2d(width, height)
	sim.draw2d(world, width, height)
end

return M
