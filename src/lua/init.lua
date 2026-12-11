local M = {}

local sim = require'simulator'
local world

local function create_world()
	world = sim.generate_world{
		population=50,
		update_wait_time=0.01,
		-- election_time = 1,
		-- happiness_limit = 0.90,
	}
end

function M.restart()
	create_world()
end

function M.load()
	-- require'jit.p'.start("2m1i1l")

	math.randomseed(os.time())

	create_world()
end

function M.stop()
	-- require'jit.p'.stop()
end

function M.update(dt)
	sim.update(world, dt)
end

function M.draw(camera)
	sim.draw(world, camera)
end

function M.draw2d()
	sim.draw2d(world)
end

return M
