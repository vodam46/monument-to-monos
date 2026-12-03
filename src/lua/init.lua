local M = {}

local sim = require'simulator'
local world

function M.load()
	math.random(os.time())

	world = sim.generate_world{
		population=20,
		update_wait_time=0.01,
		-- election_time = 1,
	}
end

function M.update(dt)
	sim.update(world, dt)
end

function M.draw(x, y)
	sim.draw(world, x, y)
end

return M
