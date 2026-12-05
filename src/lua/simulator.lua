-- TODO: better chunk generation
	-- more materials
		-- !!! make the wood look like wood
			-- make it little sticks
		-- bricks

-- TODO: monos have preferences
-- TODO: better voting

-- TODO: architect can sometimes escape? - returns after a while
-- TODO: proper combat - no deathtouch
		-- hp, damage, speed, xp?

-- TODO: activities for the monos to do when theyre being lazy
	-- sleep
	-- drink coffee
	-- smoke
	-- play cards
	-- just look around

-- TODO: preferences of the architect - tall, wide, spires, colors
-- TODO: destroying part of the monument
-- TODO: restarting the loop
-- TODO: unhappiness
-- TODO: make the monument actually look good! not just a black cube in space

-- TODO: guide on how to use it

-- TODO: architect speeches

-- TODO: models - draw in sim or in raylib?
	-- for now in sim, if too slow rewrite to raylib

-- TODO: less magic numbers (colors, constants, ...), more config
-- TODO: make the monos faster

-- TODO: check that theres no memory leak - especially in the C wrapper

-- TODO: different colored hard hats - they all have a meaning
	-- white = engineer, yellow = worker, ...

-- TODO: random skin colors

-- TODO: better camera controls - first person, but with flying?

-- TODO: make the final chase faster

-- TODO: make the world state switching depend on something else than time

-- TODO: more names

--[[

# loops

## building

### mono
find material - (timer, look around?)
|
go to
|
|- be lazy - timer
|
mine - timer
|
|- be lazy - timer
|
go back
|
|- be lazy - timer
|
build - timer
|
|- be lazy - timer
|
repeat


### architect
randomly chosen
|- walk around - timer
|- make speach - timer
|- plan (animation) - timer
	|- shape of monument
	|- destroy part of monument


## election

### monos
gather near monument
|
|- what to do when some are too far
|
debate - timer
|
cast votes - timer


### architect
once elected

make an acceptance speech - timer
|
talk about plans - timer
|
yell at monos to go to work! - timer (short)


## dethroning

### monos
go to architect
|
attack - animation, fighting
	- use held material
|
claim kill


### architect
run away!
|
if far away from monument
	hide until next cycle
	|
	return when new architect elected




# systems to write
timers
fighting
speech making - proc gen speeches? - adlib
(exiled architect)
animations

--]]

local vector = require'vector'
local timer = require'timer'
local names = require'names'

local M = {}

M.default_config = {
	population = 100,
	materials = {
		{name='empty', colors = {0, 0, 0, 0}, chance = 75},
		{name='stone', colors = {136, 140, 141, 255}, chance = 1},
		{name='wood', colors = {218, 109, 66, 255}, chance = 2},
		{name='leaf', colors = {0, 255, 0, 255}, chance=0},
	},
	resource_amount = 10,
	monument_space = vector(5, 5),
	update_wait_time = 0.1,
	election_time = 5,
	building_time=20,
	monument_growth_mult = 0.01
}

local function copy_table(t)
	if type(t) ~= 'table' then
		return t
	end
	local new = {}
	for k, v in pairs(t) do
		new[k] = copy_table(v)
	end
	return setmetatable(new, getmetatable(t))
end

local function replace_table(p, t)
	for k, v in pairs(p) do
		if t[k] then
			if type(v) == 'table' then
				replace_table(v, t[k])
			else
				t[k] = v
			end
		end
	end
end

function M.generate_world(config)
	if type(config) ~= 'table' then config = {} end

	local world = {}

	world.config = copy_table(M.default_config)
	replace_table(config, world.config)

	world.seed = math.random(-2^16, 2^16)	-- TODO: where is this even used?

	world.state = 'election'
	world.architect = nil

	world.monument = {
		size = 0
	}

	world.chunks = {}

	world.monos = {}
	for i=1, world.config.population do
		world.monos[i] = {
			id=i,
			position = vector(math.random()*5+1, 0):rotate(math.random()*1000000*math.pi),
			state = 'idle',
			carrying = 'empty',
			target = nil,
			timer = 0,
			-- TODO: more animations - split "lazy" into separate animations
			-- standing, moving, mining, lazy, building, ...
			animation = 'standing',
			can_break=true, -- if the mono can take a break now
			name=names[math.random(#names)],
		}
	end

	world.time = 0
	world.timer = nil

	world.materials_array = {}
	world.materials_sum = 0
	world.materials_colors = {}
	world.materials_dict = {}

	for _, material in ipairs(world.config.materials) do
		local name = material.name
		table.insert(world.materials_array, name)
		world.materials_sum = world.materials_sum + material.chance
		world.materials_colors[name] = raylib.create_color(
			material.colors[1],
			material.colors[2],
			material.colors[3],
			material.colors[4]
		)
		world.materials_dict[name] = material
	end

	return world
end

local function noise(x, y)
	return raylib.perlin2d(x/math.pi, y/math.pi, 10, 4)
end

local function pick_random_material(world, position)
	-- TODO: more complex generation
	-- local n = noise(position.x, position.y) * world.materials_sum
	local n = math.random(world.materials_sum)	-- TODO: noise, but actually good
	for _, m in ipairs(world.materials_array) do
		local c = world.materials_dict[m].chance
		if n <= c then
			return m
		end
		n = n - c
	end
	return 'empty'
end

function M.generate_chunk(world, position)
	local chunk = {}
	chunk.material = 'empty'
	chunk.amount = 0

	if not position:in_bounds(-world.config.monument_space, world.config.monument_space) then
		chunk.material = pick_random_material(world, position)
		chunk.amount = math.ceil(noise(position.x, position.y)*world.config.resource_amount)
	end

	return chunk
end

function M.get_chunk(world, position)
	local index = position.x..','..position.y
	if not world.chunks[index] then
		world.chunks[index] = M.generate_chunk(world, position)
	end
	return world.chunks[index]
end



local function change_state(new_state)
	return function(_, mono)
		mono.state = new_state
	end
end


-- https://math.stackexchange.com/a/5123144
local function getSpiral(i)
	local n = math.floor(1 + math.sqrt(i + 0.25))
	local x = math.floor(n/2)
	local y = -x
	i = i - n*n + n
	if i < 0 then
		x = x + i
	else
		y = y + i
	end
	if n%2 == 1 then
		return x, y
	else
		return -x, -y
	end
end

local function find_resource(world, mono)
	local eligible = {}

	local p = vector(math.floor(mono.position.x), math.floor(mono.position.y))

	local i = 0

	while #eligible < 10 do
		local pos = vector(getSpiral(i)) + p
		local chunk = M.get_chunk(world, pos)
		if chunk.material ~= 'empty' then
			table.insert(eligible, pos)
		end
		i = i + 1
	end

	return eligible[math.random(#eligible)]
end

local function move_towards(mono, target, speed)
	mono.animation = 'moving'
	mono.position = mono.position + (target - mono.position):normalized()*speed
end

-- TODO: denest this
-- TODO: clean it up, and prepare for the monos being lazy
M.mono_ai = {
	building = {
		-- TODO: rewrite using mono.state
		active = function(world, mono)
			-- TODO: check that the monos dont get stuck anymore
			if mono.timer > 0 then
				mono.timer = mono.timer - world.config.update_wait_time
				return
			end

			local target_dist
			if mono.target then target_dist = (mono.position - mono.target):magnitude() end

			if (mono.carrying == 'empty' and mono.target and M.get_chunk(world, mono.target).material == 'empty')
				or (mono.target == nil and mono.carrying == 'empty' and mono.can_break == true) then
				-- find material and be lazy
				mono.animation = 'lazy'
				mono.timer = 2
				mono.can_break = false
				mono.target = find_resource(world, mono)

			elseif mono.target and target_dist >= 0.5 and mono.carrying == 'empty' then
				-- go to target
				move_towards(mono, mono.target, world.config.update_wait_time)
				mono.can_break = true

			elseif mono.can_break and mono.target and target_dist < 0.5 and mono.carrying == 'empty' then
				-- be lazy
				mono.animation = 'lazy'
				mono.timer = 2
				mono.can_break = false

			elseif mono.can_break == false and mono.target and target_dist < 0.5 then
				-- mine
				mono.animation = 'mining'
				mono.timer = 2
				mono.can_break = true

				local chunk = M.get_chunk(world, mono.target)
				mono.carrying = chunk.material
				chunk.amount = chunk.amount - 1
				if chunk.amount <= 0 then
					chunk.material = 'empty'
				end

			elseif mono.can_break == true and mono.target and target_dist < 0.5 then
				-- be lazy
				mono.animation = 'lazy'
				mono.timer = 2
				mono.can_break = false
				mono.target = nil

			elseif mono.target == nil and mono.position:magnitude() >= 0.5 and mono.carrying ~= 'empty' then
				-- go back
				move_towards(mono, vector(0, 0), world.config.update_wait_time)
				mono.can_break = true

			elseif mono.can_break == true and mono.position:magnitude() < 0.5 and mono.target == nil and mono.carrying ~= 'empty' then
				-- be lazy
				mono.animation = 'lazy'
				mono.timer = 2
				mono.can_break = false

			elseif mono.position:magnitude() < 0.5 and mono.target == nil and mono.carrying ~= 'empty' then
				-- build
				mono.animation = 'building'
				mono.timer = 2
				mono.can_break = true

				world.monument.size = world.monument.size + world.config.monument_growth_mult
				mono.carrying = 'empty'

			else
				mono.can_break = true;

			end
		end,
		idle = change_state('active')	-- TODO: do some idling
	},
	election = {
		-- TODO: more complicated?
		-- TODO: group up? - look into how boids operate
		active = function(world, mono)
			if mono.carrying == 'empty' then
				mono.target = nil
			end
			if mono.position:magnitude() <= world.monument.size+1 then
				move_towards(mono, mono.position*2, world.config.update_wait_time)	-- move away from the center
			elseif mono.position:magnitude() > world.monument.size+10 then
				move_towards(mono, vector(0, 0), world.config.update_wait_time)
			else
				mono.animation = 'standing'
			end
		end,
		idle = change_state('active')
	},
	dethroning = {
		active = function(world, mono)
			move_towards(mono, world.architect.position, world.config.update_wait_time)
		end,
		idle = change_state('active')
	}
}

M.architect_ai = {
	building = function(world)
		local a = world.architect
		-- if a.target then
		-- 	a.target = world.architect.position + vector(1, 0):rotate(world.time)
		-- else
		-- 	a.target = world.architect.position + vector(1, 0)
		-- end
		if a.target then
			if (a.position - a.target):magnitude() < 0.5 then
				a.animation = 'standing'
				a.target = nil
			else
				move_towards(a, a.target, world.config.update_wait_time)
			end
		else
			a.target = vector(math.random(2, world.monument.size + 2), 0):rotate(math.random(0,2000*math.pi))
		end
	end,
	election = function(world)
		-- there's no architect
		-- TODO: once architect has been elected, let them do a little speech?
	end,
	dethroning = function(world)
		move_towards(world.architect, world.architect.position*2, world.config.update_wait_time*0.9)	-- run away as far as possible
		-- local nearest
		-- local arch_pos = world.architect.position
		-- for _, mono in ipairs(world.monos) do
		-- 	if mono ~= world.architect then
		-- 		if (not nearest) or (mono.position - arch_pos):magnitude() < (nearest.position - arch_pos):magnitude() then
		-- 			nearest = mono
		-- 		end
		-- 	end
		-- end
		-- world.architect.target = world.architect.position + (world.architect.position - nearest.position)
		-- move_towards(
		-- 	world.architect,
		-- 	world.architect.target,
		-- 	world.config.update_wait_time * 0.9
		-- )
	end
}

M.world_ai = {
	building = function(world)
		if world.timer then
			if world.timer < 0 then
				world.timer = nil
				world.state = 'dethroning'
			else
				world.timer = world.timer - world.config.update_wait_time
			end
		else
			world.timer = world.config.building_time
		end
	end,
	election = function(world)
		if world.timer then
			if world.timer < 0 then
				world.architect = world.monos[math.random(#world.monos)]
				world.architect.carrying = 'empty'
				world.state = 'building'
				world.timer = nil
			else
				world.timer = world.timer - world.config.update_wait_time
			end
		else
			local all_near = true
			for _, mono in ipairs(world.monos) do
				if mono.position:magnitude() > world.monument.size + 10 then
					all_near = false
					break
				end
			end
			if all_near then
				world.timer = world.config.election_time
			end
		end
	end,
	dethroning = function(world)
		local architect_index = 0
		local dead = false
		for i, mono in ipairs(world.monos) do
			if mono == world.architect then
				architect_index = i
			elseif (mono.position - world.architect.position):magnitude() < 1 then
				dead = true
			end
		end
		if dead then
			table.remove(world.monos, architect_index)
			world.architect = nil
			world.state = 'election'
		end
	end
}

function M.update(world, dt)
	world.time = world.time + dt
	if world.time < world.config.update_wait_time then return end
	world.time = world.time - world.config.update_wait_time

	M.world_ai[world.state](world)

	for _, mono in ipairs(world.monos) do
		if mono == world.architect then
			M.architect_ai[world.state](world)
		else
			M.mono_ai[world.state][mono.state](world, mono)
		end
	end
end

-- TODO: prettier resource sites
local function draw_chunk(world, x, y)
	local pos = vector(x, y)
	local chunk = M.get_chunk(world, pos)
	if chunk.material ~= 'empty' then
		local size = chunk.amount / world.config.resource_amount

		if chunk.material == 'stone' then
			raylib.draw_cube(
				{x, size/2, y},
				1,1.1,1,
				world.materials_colors[chunk.material])
			raylib.draw_cube(
				{x, size/2, y},
				size*3, size, size*3,
				world.materials_colors[chunk.material])

		elseif chunk.material == 'wood' then
			raylib.draw_cube(
				{x, size*1.5, y},
				0.2, size*3+2, 0.2,
				world.materials_colors[chunk.material])

			raylib.draw_cube(
				{x, size*3+3, y},
				0.5, 1, 0.5,
				world.materials_colors['leaf'])
			raylib.draw_cube(
				{x, size*3+2, y},
				1, 1, 1,
				world.materials_colors['leaf'])
			raylib.draw_cube(
				{x, size*3+1, y},
				1.5, 1, 1.5,
				world.materials_colors['leaf'])
		end
	end
end

local function draw_mono(world, mono)
	local anglev
	if world.state ~= 'dethroning' then
		anglev = (mono.target or vector(0, 0)) - mono.position
	else
		local target = mono == world.architect and 2*world.architect.position or world.architect.position
		anglev = target - mono.position
	end
	local angler = anglev:angle()%(2*math.pi)
	local anglea = 180*angler/math.pi

	local mono_timer = world.time + mono.id*100

	raylib.rlPushMatrix()
	raylib.rlTranslatef(mono.position.x, 0, mono.position.y)
	if mono.animation == 'moving' then
		raylib.rlTranslatef(
			0,
			math.sin(20*mono_timer + math.pi/2)/60,
			0
		)
	end
	raylib.rlRotatef(anglea, 0, 1, 0)

	local mcolor = raylib.create_color(168, 192, 144, 255)
	local forward = vector(1, 0)
	local side = vector(0, 1)

	raylib.draw_cube(	-- draw body
		{0, 1, 0},
		1, 1, 1,
		mcolor
	)

	for m=-1, 1, 2 do

		raylib.rlPushMatrix()
		raylib.rlTranslatef(m*side.x/4, 0.5, m*side.y/4)
		if mono.animation == 'moving' then
			raylib.rlRotatef(m*40*math.sin(10*mono_timer), 0, 0, 1)
		end
		raylib.draw_cube(	-- legs
			{0,-0.25,0},
			0.1, 0.5, 0.1,
			mcolor
		)
		raylib.draw_cube(
			{0.05,-0.45,0},
			0.2,0.1,0.1,
			mcolor
		)
		raylib.rlPopMatrix()

		raylib.rlPushMatrix()
		raylib.rlTranslatef(m*side.x/2, 1, m*side.y/2)
		if mono.carrying ~= 'empty' then
			raylib.rlRotatef(180, 0, 0, 1)
		elseif mono.animation == 'moving' then
			if world.state == 'dethroning' then
				if mono == world.architect then
					raylib.rlRotatef(135 + 15*math.sin(20*mono_timer), 0, 0, 1)
				else
					raylib.rlRotatef(500*mono_timer + m*90, 0, 0, 1)
				end
			else
				raylib.rlRotatef(-m*30*math.sin(10*mono_timer), 0, 0, 1)
			end
		end
		raylib.draw_cube(	-- arms
			{0, -0.5, 0},
			0.1, 1, 0.1,
			mcolor
		)
		raylib.rlPopMatrix()

		local eye_color
		if world.state == 'dethroning' then
			if mono == world.architect then
				eye_color = raylib.create_color(0, 0, 255, 255)
			else
				eye_color = raylib.create_color(255, 0, 0, 255)
			end
		else
			eye_color = raylib.create_color(0, 0, 0, 255)
		end
		raylib.draw_cube(	-- eyes
			{forward.x/2 + m*side.x/3, 1, forward.y/2 + m*side.y/3},
			0.2, 0.2, 0.2,
			eye_color
		)
		if world.state == 'dethroning' then
			raylib.rlPushMatrix()
			raylib.rlTranslatef(forward.x/1.9 + m*side.x/3, 1.1, forward.y/1.9 + m*side.y/3)
			raylib.rlRotatef(mono == world.architect and -m*30 or m*30, 1, 0, 0)
			raylib.draw_cube(
				{0, 0, 0},
				0.3, 0.1, 0.3,
				raylib.create_color(0, 0, 0, 255)
			)
			raylib.rlPopMatrix()
		end
	end

	raylib.draw_cube(	-- mouth
		{forward.x/2, 0.7, forward.y/2},
		0.1, 0.1,
		(world.state == 'dethroning' and mono == world.architect) and 0.1 or 0.6,
		raylib.create_color(0, 0, 0, 255)
	)

	if mono.carrying ~= 'empty' then
		raylib.draw_cube(	-- the material cube
			{0, 1.5, 0},
			0.9, 0.9, 0.9,
			world.materials_colors[mono.carrying]
		)
	end
	local hat_color
	if world.architect == mono then
		hat_color = raylib.create_color(255, 255, 255, 255)
	else
		hat_color = raylib.create_color(255, 238, 0, 255)
	end
	raylib.draw_cube(
		{0, 1.35, 0},
		1.2, 0.4, 1.2,
		hat_color
	)
	raylib.draw_cube(
		{forward.x/2, 1.2, forward.y/2},
		0.6, 0.1, 1.15,
		hat_color
	)

	raylib.rlPushMatrix()
	raylib.rlRotatef(-90, 1, 0, 0)
	raylib.rlRotatef(90, 0, 0, 1)
	raylib.draw_text3d(mono.name, {-0.5, 0, -2.5}, 0.25, raylib.create_color(0, 0, 0, 255))
	raylib.rlPopMatrix()

	raylib.rlPopMatrix()

	-- debugging information
	-- TODO: delete for final build
	local color
	if mono.animation == 'moving' then
		color = raylib.create_color(0, 255, 0, 255)
	elseif mono.animation == 'standing' then
		color = raylib.create_color(0, 0, 255, 255)
	elseif mono.animation == 'mining' then
		color = raylib.create_color(255, 0, 0, 255)
	elseif mono.animation == 'lazy' then
		color = raylib.create_color(255, 255, 255, 255)
	elseif mono.animation == 'building' then
		color = raylib.create_color(0, 0, 0, 255)
	end
	raylib.draw_cube(
		{mono.position.x, 2, mono.position.y},
		0.2, 0.2, 0.2,
		color
	)

	local endp = mono.position + vector(1, 0):rotate(angler)
	raylib.draw_line(
		mono.position.x, 1.5, mono.position.y,
		endp.x, 1.5, endp.y,
		raylib.create_color(0, 0, 0, 255)
	)
	if mono.target then
		raylib.draw_cube(
			{mono.target.x, 1.5, mono.target.y},
			0.1, 0.1, 0.1,
			raylib.create_color(255, 255, 255, 255)
		)
	end
end

-- TODO: look into some optimizations for graphics
-- TODO: culling? - how? - pass down whole camera struct?
local materials_offset = 75
function M.draw(world, cx, cy)
	world.camera = vector(cx, cy)

	for x=math.floor(cx)-materials_offset, math.ceil(cx)+materials_offset do
		for y=math.floor(cy)-materials_offset, math.ceil(cy)+materials_offset do
			draw_chunk(world, x, y)
		end
	end

	for _, mono in ipairs(world.monos) do
		draw_mono(world, mono)
	end

	raylib.draw_cube(
		{0, world.monument.size/2, 0},
		world.monument.size,
		world.monument.size,
		world.monument.size,
		raylib.create_color(0, 0, 0, 255)
	)
end

function M.draw2d(world, width, height)
	local info =
		string.format('X: %d Y: %d', world.camera.x, world.camera.y) ..'\n'
		..world.state..'\n'
		..(world.timer and string.format('Time: %.3f', world.timer) or 'nil')..'\n'
		..tostring(#world.monos)

	local line_count = 0
	local widest = 0
	for line in info:gmatch('[^\n\r]+') do
		line_count = line_count+1
		widest = math.max(widest, #line*13)
	end

	raylib.draw_rectangle(
		0, 0,
		widest, line_count*20+5,
		raylib.create_color(255, 255, 255, 255)
	)
	raylib.draw_text(
		info,
		0,
		0,
		20, raylib.create_color(0, 0, 0, 255)
	)

	-- TODO: news reel
	raylib.draw_rectangle(
		0, height-25,
		width, 25,
		raylib.create_color(255, 255, 255, 255)
	)
	local s = 'monument to monos '
	local sw = #s*14-4*14
	raylib.draw_text(
		string.rep(s, width/#s/7),
		-sw - world.time*100%math.ceil(sw),
		height-20,
		20, raylib.create_color(0, 0, 0, 255)
	)
end

return M
