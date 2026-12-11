-- TODO: priorities
	-- better combat - make it look good
	-- improve the election world state - not just monos standing around
		-- make them discuss their opinion?
	-- some config options about the monument
		-- width, height - architect preferences
	-- more meaningful news - less "X has been hurt while mining"
		-- i guess more variation
	-- news importance

-- TODO: better chunk generation
	-- more materials
		-- make it little sticks?
		-- bricks

-- TODO: better voting

-- TODO: activities for the monos to do when theyre being lazy
		-- randomly choose from among them
	-- sleep
	-- smoke
	-- play cards
	-- just look around

-- TODO: preferences of the architect - tall, wide, spires, colors

-- TODO: guide on how to use it

-- TODO: architect speeches

-- TODO: random skin colors

-- TODO: more names

-- TODO: make them clump up less

-- TODO: corpse names?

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
animations

--]]

local vector = require'vector'
local timer = require'timer'
local names = require'names'

local M = {}

M.default_config = {
	population = 100,
	materials = {
		{name='empty',   colors = {0, 0, 0, 0},         chance = 200, like=false},
		{name='stone',   colors = {146, 150, 151, 255}, chance = 3,  like=true },
		{name='wood',    colors = {255, 165, 79, 255},  chance = 5,  like=true },
		{name='marble',  colors = {231, 233, 234, 255},  chance = 1,  like=true },
		-- TODO: more materials - dirt, uranium, typical monument materials (marble, bronze, metal, glass)
		-- TODO: generalize the rendering of it? - how
	},

	resource_amount = 10,
	monument_space = vector(10, 10),
	update_wait_time = 0.1,
	election_time = 5,
	monument_growth_mult = 0.1,
	selecting_resources = 10,
	distance_to_target = 1,

	accident_chance = 0.3,
	accident_damage = 1/3 + 1/1000,

	happiness_limit = 0.5,
	attack_cooldown = 1,
	damage = 0.1,

	news_offset = 50,
	news_speed = 150,

	graphics = {
		draw_distance = 90,
		back_camera = 10,
		colors = {
			monos = {168, 192, 144, 255},

			red = {255, 0, 0, 255},
			green = {0, 255, 0, 255},
			blue = {0, 0, 255, 255},

			white = {255, 255, 255, 255},
			black = {0, 0, 0, 255},
			grey = {200, 200, 200, 255},

			clearwhite = {255, 255, 255, 128},

			yellow = {255, 238, 0, 255},

			cup = {237,232,208, 255},
			coffee = {111,78,55, 255},
			starbucks = {0, 98, 65, 255},
			straw = {255, 0, 0, 128},
		},
		lazy_animations = {'sitting', 'standing', 'drinking'}
	}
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

local function new_news(world, text)
	table.insert(world.news.queue, text)
end

local function maybe_news(world, text, chance)
	if math.random() <= chance then
		new_news(world, text)
	end
end

function M.generate_world(config)
	if type(config) ~= 'table' then config = {} end

	local world = {}

	world.config = copy_table(M.default_config)
	replace_table(config, world.config)

	world.state = 'election'
	world.architect = nil

	world.monument = {
		tiles = {},	-- tile = {x,y,z, progress, material}
		size = 0
	}

	world.chunks = {}

	world.monos = {}
	for i=1, world.config.population do
		local mono = {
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
			happiness = 1,
			preferences = {},
			hp=1,
			attack_timer = nil,
			seen_corpse = false,
		}

		for _, material in ipairs(world.config.materials) do
			if material.like and math.random() >= 0.5 then
				table.insert(mono.preferences, material.name)
			end
		end

		world.monos[i] = mono
	end

	world.corpses = {}

	world.time = 0
	world.timer = nil
	world.tick = 0

	world.materials_array = {}
	world.materials_sum = 0
	world.colors = {}
	world.materials_dict = {}

	for _, material in ipairs(world.config.materials) do
		local name = material.name
		table.insert(world.materials_array, name)
		world.materials_sum = world.materials_sum + material.chance
		world.colors[name] = raylib.create_color(
			material.colors[1],
			material.colors[2],
			material.colors[3],
			material.colors[4]
		)
		world.materials_dict[name] = material
	end

	for name, rgb in pairs(world.config.graphics.colors) do
		world.colors[name] = raylib.create_color(
			rgb[1],
			rgb[2],
			rgb[3],
			rgb[4]
		)
	end

	world.news = {
		current = {},
		queue = {}
	}
	new_news(world, "a new world is born")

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

function M.get_chunk(world, x, y)
	local index = x..','..y
	if world.chunks[index] == nil then
		world.chunks[index] = M.generate_chunk(world, vector(x, y))
	end
	return world.chunks[index]
end


local function be_sadder(mono, mult)
	mono.happiness = mono.happiness * mult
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
	local shared = {}
	for _, name in ipairs(mono.preferences) do
		shared[name] = false
	end
	local found = false
	for _, name in ipairs(world.architect.preferences) do
		if shared[name] == false then
			found = true
			shared[name] = true
		end
	end
	if not found then
		be_sadder(mono, 0.75)
		for _, name in ipairs(world.materials_array) do
			shared[name] = true
		end
	else
		be_sadder(mono, 0.95)
	end

	local eligible = {}

	local p = vector(math.floor(mono.position.x), math.floor(mono.position.y))

	local i = 0

	while #eligible < world.config.selecting_resources do
		local pos = vector(getSpiral(i)) + p
		local chunk = M.get_chunk(world, pos.x, pos.y)
		if chunk.material ~= 'empty' then
			table.insert(eligible, pos)
		end
		i = i + 1
	end

	return eligible[math.random(#eligible)]
end

local function make_corpse(world, mono)
	-- TODO: special for architect
	new_news(world, mono.name..' has died')

	local anglev
	if mono == world.architect and world.state == 'dethroning' then
		anglev = mono.position
	elseif mono.target then
		anglev = (mono.target - mono.position)
	else
		anglev = -mono.position
	end

	local corpse = {
		position = mono.position,
		angle = 180*(anglev:angle())/math.pi,
		architect = world.architect == mono,
	}
	table.insert(world.corpses, corpse)
end

local function move_towards(mono, target, speed)
	-- TODO: make them avoid the monument
	mono.animation = 'moving'
	mono.position = mono.position + (target - mono.position):normalized()*speed
end

local function split_string(s, sep)
	local res = {}
	for k in string.gmatch(s, "[^"..sep.."]+") do
		table.insert(res, k)
	end
	return res
end

local function build_monument(world, material)
	-- TODO: rewrite to not be so weird
	local available = {}
	for _, tile in ipairs(world.monument.tiles) do
		if tile.progress < 1 and tile.material == material then
			tile.progress = math.min(1, tile.progress + world.config.monument_growth_mult)
			return
		end

		available[string.format("%d,%d,%d", tile.x, tile.y, tile.z)] = false

		if tile.y == 0 then
			for _, position in ipairs({
				{tile.x+1, tile.y, tile.z  },
				{tile.x-1, tile.y, tile.z  },
				{tile.x,   tile.y, tile.z+1},
				{tile.x,   tile.y, tile.z-1},}) do
				local x, y, z = unpack(position)
				local s = string.format("%d,%d,%d", x, y, z)
				if available[s] == nil then available[s] = true end
			end
		end


		if tile.progress >= 1 and available[string.format("%d,%d,%d", tile.x, tile.y+1, tile.z)] == nil then
			available[string.format("%d,%d,%d", tile.x,   tile.y+1, tile.z)] = true
		end
	end
	local options = {}
	for pos, val in pairs(available) do
		if val then
			local _, y, _ = unpack(split_string(pos, ","))
			table.insert(options, pos)
			if tonumber(y) > 0 then
				table.insert(options, pos)
			end
		end
	end

	if #options == 0 then
		table.insert(options, "0,0,0")
	end


	local x, y, z = unpack(split_string(options[math.random(#options)], ","))

	table.insert(world.monument.tiles, {
		x = tonumber(x),
		y = tonumber(y),
		z = tonumber(z),
		progress = world.config.monument_growth_mult,
		material = material
	})
	world.monument.size = math.max(math.sqrt(x^2 + z^2), world.monument.size)
end

local function walk_by_corpse(world, mono)
	if mono.seen_corpse then return end
	local pos = mono.position
	for _, corpse in ipairs(world.corpses) do
		if (corpse.position - pos):magnitude() < 2 then
			be_sadder(mono, 0.8)
			maybe_news(world, mono.name.." stepped in someone's blood", 0.4)
			mono.seen_corpse = true
			return
		end
	end
end

local function be_lazy(world, mono, chance)
	if math.random() > chance then
		local anims = world.config.graphics.lazy_animations
		mono.animation = anims[math.random(#anims)]
		mono.timer = 1+math.random()*2
	end
	mono.can_break = false
end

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

			if (mono.carrying == 'empty' and mono.target and M.get_chunk(world, mono.target.x, mono.target.y).material == 'empty')
				or (mono.target == nil and mono.carrying == 'empty' and mono.can_break == true) then
				-- find material and be lazy
				be_lazy(world, mono, mono.happiness-0.5)
				mono.target = find_resource(world, mono)
				mono.seen_corpse = false

			elseif mono.target and target_dist >= world.config.distance_to_target and mono.carrying == 'empty' then
				-- go to target
				walk_by_corpse(world, mono)
				move_towards(mono, mono.target, world.config.update_wait_time)
				mono.can_break = true

			elseif mono.can_break and mono.target and target_dist < world.config.distance_to_target and mono.carrying == 'empty' then
				-- be lazy
				be_lazy(world, mono, mono.happiness)

			elseif mono.can_break == false and mono.target and target_dist < world.config.distance_to_target then
				-- mine
				mono.animation = 'mining'
				mono.timer = 2
				mono.can_break = true

				local chunk = M.get_chunk(world, mono.target.x, mono.target.y)
				mono.carrying = chunk.material

			elseif mono.can_break == true and mono.target and target_dist < world.config.distance_to_target then
				if math.random() < world.config.accident_chance then
					maybe_news(world, mono.name..' was hurt while mining', 0.4)
					mono.hp = mono.hp - world.config.accident_damage
					be_sadder(mono, 0.6)
				end

				if mono.hp > 0 then
					local chunk = M.get_chunk(world, mono.target.x, mono.target.y)
					chunk.amount = chunk.amount - 1
					if chunk.amount <= 0 then
						chunk.material = 'empty'
					end

					-- be lazy
					be_lazy(world, mono, mono.happiness)
					mono.target = nil
				end


			elseif mono.target == nil and mono.position:magnitude() >= world.monument.size + world.config.distance_to_target and mono.carrying ~= 'empty' then
				-- go back
				walk_by_corpse(world, mono)
				move_towards(mono, vector(0, 0), world.config.update_wait_time)
				mono.can_break = true

			elseif mono.can_break == true and mono.position:magnitude() < world.monument.size + world.config.distance_to_target and mono.target == nil and mono.carrying ~= 'empty' then
				-- be lazy
				be_lazy(world, mono, mono.happiness)

			elseif mono.position:magnitude() < world.monument.size + world.config.distance_to_target and mono.target == nil and mono.carrying ~= 'empty' then
				-- build
				mono.animation = 'building'
				mono.timer = 2
				mono.can_break = true

				build_monument(world, mono.carrying)
				mono.carrying = 'empty'

			else
				mono.can_break = not mono.can_break;
				if mono.carrying ~= 'empty' then
					mono.target = nil
				end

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
			-- TODO: when killing the architect?
			if mono.happiness < world.config.happiness_limit then
				if mono.attack_timer == nil then
					mono.attack_timer = world.config.attack_cooldown
				end

				if mono.attack_timer <= 0 and (mono.position - world.architect.position):magnitude() >= world.config.distance_to_target then
					move_towards(mono, world.architect.position, 1.5*world.config.update_wait_time)
				end
				if mono.attack_timer > 0 then
					mono.attack_timer = mono.attack_timer - world.config.update_wait_time
				end
				if mono.attack_timer <= 0 and (mono.position - world.architect.position):magnitude() < world.config.distance_to_target then
					local before = world.architect.hp
					world.architect.hp = world.architect.hp - world.config.damage
					mono.attack_timer = world.config.attack_cooldown
					if world.architect.hp <= 0 and before > 0 then
						new_news(world, mono.name..' has killed the architect!')
					end
				end
			else
				mono.animation = 'standing'
			end
		end,
		idle = change_state('active')
	}
}

M.architect_ai = {
	building = function(world)
		local a = world.architect
		if a.target then
			if (a.position - a.target):magnitude() < world.config.distance_to_target then
				a.animation = 'standing'
				a.target = nil
			else
				move_towards(a, a.target, world.config.update_wait_time)
			end
		else
			a.target = vector(
				math.random()*(math.sqrt(world.config.monument_space:magnitude())+world.monument.size)
				+ world.monument.size,
				0
			):rotate(math.random(0,2000*math.pi))
		end
	end,
	election = function(world)
		-- there's no architect
		-- TODO: once architect has been elected, let them do a little speech?
	end,
	dethroning = function(world)
		move_towards(world.architect, world.architect.position*2, world.config.update_wait_time)	-- run away as far as possible
	end
}

M.world_ai = {
	building = function(world)
		local total_happiness = 0
		for _, mono in ipairs(world.monos) do
			if mono ~= world.architect then
				total_happiness = total_happiness + mono.happiness
			end
		end
		if #world.monos > 1 and (total_happiness/(#world.monos-1)) < world.config.happiness_limit then
			new_news(world, 'the monos have had enough')
			world.state = 'dethroning'
		end

		if #world.monos == 1 then
			if world.timer then
				world.timer = world.timer - world.config.update_wait_time
				if world.timer < 0 then
					new_news(world, "there's noone now (press CTRL-R to restart)")
					world.timer = nil
				end
			else
				world.timer = 30
			end
		end
	end,
	election = function(world)
		if world.timer then
			if world.timer < 0 then
				world.architect = world.monos[math.random(#world.monos)]
				world.architect.carrying = 'empty'
				world.state = 'building'
				world.timer = nil

				new_news(world, world.architect.name..' has been elected as the architect')

				for _, mono in ipairs(world.monos) do
					mono.happiness = 1
				end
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
				new_news(world, 'a new election has begun')
			end
		end
	end,
	dethroning = function(world)
		if world.architect == nil then
			world.state = 'election'
		end
	end
}

local function clean_up_dead(world)
	local l = 1
	for r = 1, #world.monos do
		local mono = world.monos[r]
		if mono.hp > 0 then
			if l ~= r then
				world.monos[l] = mono
				world.monos[r] = nil
			end
			l = l + 1
		else
			make_corpse(world, mono)
			world.monos[r] = nil
		end
	end

	if world.architect and world.architect.hp <= 0 then
		world.architect = nil
	end
end

local function update_news(world)
	local last = world.news.current[#world.news.current]
	if (last == nil or (last.position + world.config.news_offset + vector(raylib.measure_text_ex(last.text, 40)).x) < 1000)
		and #world.news.queue > 0 then
		table.insert(world.news.current, {
			text = table.remove(world.news.queue, 1),
			position = 1000
		})
	end

	if #world.news.current > 0 then
		local first = world.news.current[1]
		if first.position < -raylib.measure_text(first.text, 40) then
			table.remove(world.news.current, 1)
		end
	end

	for _, news in ipairs(world.news.current) do
		news.position = news.position - world.config.update_wait_time * world.config.news_speed * math.sqrt(#world.news.queue+1)
	end
end

function M.update(world, dt)
	world.time = world.time + dt
	world.tick = world.tick + dt
	while world.tick > 0 do
		world.tick = world.tick - world.config.update_wait_time

		M.world_ai[world.state](world)

		for _, mono in ipairs(world.monos) do
			if mono == world.architect then
				M.architect_ai[world.state](world)
			else
				M.mono_ai[world.state][mono.state](world, mono)
			end
		end

		clean_up_dead(world)
		update_news(world)
	end
end

-- TODO: prettier resource sites
local function draw_chunk(world, x, y)
	if math.abs(x) <= world.config.monument_space.x and math.abs(y) <= world.config.monument_space.y then return end
	local chunk = M.get_chunk(world, x, y)
	if chunk.material == 'empty' then return end
	local size = chunk.amount / world.config.resource_amount

	if chunk.material == 'stone' then
		raylib.draw_cube(
			{x, size/2, y},
			1,1.1,1,
			world.colors[chunk.material]
		)
		raylib.draw_cube(
			{x, size/2, y},
			size*3, size, size*3,
			world.colors[chunk.material]
		)

	elseif chunk.material == 'wood' then
		raylib.draw_cube(
			{x, size*1.5, y},
			0.2, size*3+2, 0.2,
			world.colors[chunk.material]
		)

		raylib.draw_cube(
			{x, size*3+3, y},
			0.5, 1, 0.5,
			world.colors.green
		)
		raylib.draw_cube(
			{x, size*3+2, y},
			1, 1, 1,
			world.colors.green
		)
		raylib.draw_cube(
			{x, size*3+1, y},
			1.5, 1, 1.5,
			world.colors.green
		)
	elseif chunk.material == 'marble' then
		raylib.draw_cube(
			{x, size/4, y},
			1, size/2, 1,
			world.colors[chunk.material]
		)
		raylib.draw_cube(
			{x, size/6, y},
			2, size/3, 2,
			world.colors[chunk.material]
		)
		-- for xo=-1,1,2 do
		-- 	for yo=-1,1,2 do
		-- 		raylib.draw_cube(
		-- 			{x+xo*0.5, size/6, y+yo*0.5},
		-- 			1, size/3, 1,
		-- 			world.colors[chunk.material]
		-- 		)
		-- 	end
		-- end
	else
		raylib.draw_cube(
			{x, 0.5, y},
			1, 1, 1,
			world.colors[chunk.material]
		)
	end
end

-- TODO: clean this up - separate into functions?
local function draw_mono(world, mono)
	local mono_timer = world.time + mono.id*100

	local anglev
	if world.state == 'election' then
		anglev = -mono.position
	elseif mono.animation == 'mining' then
		anglev = vector(1,0):rotate(-5*mono_timer)
	elseif world.state ~= 'dethroning' then
		anglev = (mono.target or vector(0, 0)) - mono.position
	elseif world.architect ~= nil then
		local target = mono == world.architect and 2*world.architect.position or world.architect.position
		anglev = target - mono.position
	else
		anglev = -mono.position
	end
	local angler = anglev:angle()%(2*math.pi)
	local anglea = 180*angler/math.pi

	raylib.rlPushMatrix()
	raylib.rlTranslatef(mono.position.x, 0, mono.position.y)
	raylib.rlRotatef(anglea, 0, 1, 0)

	if mono.animation == 'moving' then
		raylib.rlTranslatef(
			0,
			math.sin(10*mono_timer + math.pi/2)/60,
			0
		)
	end

	local mcolor = world.colors.monos
	local forward = vector(1, 0)
	local side = vector(0, 1)

	if mono.animation == 'sitting' then
		raylib.draw_cube(
			{0, 0.5, 0},
			1, 1, 1,
			mcolor
		)
	else
		raylib.draw_cube(	-- draw body
			{0, 1, 0},
			1, 1, 1,
			mcolor
		)
	end

	if mono.animation == 'drinking' then
		raylib.draw_cube(
			{0.75, 0.3, 0},
			0.2, 0.2, 0.2,
			world.colors.cup
		)
		raylib.draw_cube(
			{0.75, 0.31, 0},
			0.18, 0.2, 0.18,
			world.colors.coffee
		)
		raylib.draw_cube(
			{0.85, 0.3, 0},
			0.0125, 0.1, 0.1,
			world.colors.starbucks
		)
		raylib.rlPushMatrix()
		raylib.rlTranslatef(0.75, 0.4, 0)
		raylib.rlRotatef(-37, 0, 0, 1)
		raylib.draw_cube(
			{0, 0.2, 0},
			0.05, 0.43, 0.05,
			world.colors.straw
		)
		raylib.rlPopMatrix()

		raylib.draw_cube(
			{0.75, 0.35, 0.25},
			0.05, 0.05, 0.5,
			world.colors.cup
		)
		raylib.draw_cube(
			{0.75, 0.25, 0.25},
			0.05, 0.05, 0.5,
			world.colors.cup
		)
		raylib.draw_cube(
			{0.75, 0.3, 0.5},
			0.05, 0.15, 0.05,
			world.colors.cup
		)
	end

	for m=-1, 1, 2 do
		raylib.rlPushMatrix()
		raylib.rlTranslatef(m*side.x/4, 0.5, m*side.y/4)
		if mono.animation == 'moving' then
			raylib.rlRotatef(m*40*math.sin(5*mono_timer), 0, 0, 1)
		elseif mono.animation == 'sitting' then
			raylib.rlRotatef(-90, 0, 0, 1)
			raylib.rlTranslatef(-0.45, -0.5, 0)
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
		if mono.animation == 'drinking' then
			if m == 1 then
				raylib.rlRotatef(-45, 0, 0, 1)
			else
				if mono.animation ~= 'mining' and mono.carrying ~= 'empty' then
					raylib.rlRotatef(180, 0, 0, 1)
				end
			end
		elseif mono.animation ~= 'mining' and mono.carrying ~= 'empty' then
			if mono.animation == 'sitting' then
				raylib.rlTranslatef(0, -0.5, 0)
			end
			raylib.rlRotatef(180, 0, 0, 1)
		elseif mono.animation == 'moving' then
			if world.state == 'dethroning' then
				if mono == world.architect then
					raylib.rlRotatef(135 + 15*math.sin(10*mono_timer), 0, 0, 1)
				elseif mono.happiness < world.config.happiness_limit then
					raylib.rlRotatef(500*mono_timer + m*90, 0, 0, 1)
				end
			else
				raylib.rlRotatef(-m*30*math.sin(5*mono_timer), 0, 0, 1)
			end
		elseif mono.animation == 'sitting' then
			raylib.rlTranslatef(0, -0.5, 0)
			raylib.rlRotatef(m*60, 1, 0, 0)
		elseif mono.animation == 'building' then
			if m == 1 then
				raylib.rlRotatef(-90 + 30*math.sin(10*mono_timer), 0, 0, 1)

				raylib.draw_cube(
					{0.25, -1, 0},
					0.5, 0.1, 0.1,
					world.colors.black
				)
				raylib.draw_cube(
					{0.5, -1, 0},
					0.1, 0.3, 0.1,
					world.colors.white
				)
			end
		elseif mono.animation == 'mining' then
			raylib.rlRotatef(-90, 0, 0, 1)

			if m == 1 then
				raylib.draw_cube(
					{0, -1.05, -0.25},
					0.1, 0.1, 1.6,
					world.colors.black
				)
				raylib.draw_cube(
					{0, -1.05, 0.6},
					0.1, 0.75, 0.1,
					world.colors.white
				)
				raylib.draw_cube(
					{0, -1.2625, 0.4},
					0.1, 0.325, 0.3,
					world.colors.white
				)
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
				eye_color = world.colors.blue
			elseif mono.happiness < world.config.happiness_limit then
				eye_color = world.colors.red
			else
				eye_color = world.colors.black
			end
		else
			eye_color = world.colors.black
		end
		local eye_height = 1
		if mono.animation == 'sitting' then
			eye_height = 0.5
		end
		raylib.draw_cube(	-- eyes
			{forward.x/2 + m*side.x/3, eye_height, forward.y/2 + m*side.y/3},
			0.2, 0.2, 0.2,
			eye_color
		)

		if world.state == 'dethroning'
			and (mono == world.architect
				or mono.happiness < world.config.happiness_limit) then
			raylib.rlPushMatrix()
			raylib.rlTranslatef(forward.x/1.9 + m*side.x/3, eye_height+0.1, forward.y/1.9 + m*side.y/3)
			raylib.rlRotatef(mono == world.architect and -m*30 or m*30, 1, 0, 0)
			raylib.draw_cube(
				{0, 0, 0},
				0.3, 0.1, 0.3,
				world.colors.black
			)
			raylib.rlPopMatrix()
		end

		if world.state ~= 'dethroning' or mono ~= world.architect then
			raylib.rlPushMatrix()
			raylib.rlTranslatef(forward.x/2 + m*side.x/6, 0.2, forward.y/2 + m*side.y/6)
			if mono.animation ~= 'sitting' then raylib.rlTranslatef(0, 0.5, 0) end
			raylib.rlRotatef(m*(mono.happiness-0.5)*40, 1, 0, 0)
			raylib.rlTranslatef(0, 0, m*0.1)
			raylib.draw_cube(	-- mouth sides
				{0, 0, 0},
				0.1, 0.1, 0.2,
				world.colors.black
			)
			raylib.rlPopMatrix()
		end
	end
	raylib.draw_cube(
		{forward.x/2, mono.animation == 'sitting' and 0.2 or 0.7, forward.y/2},
		0.1, 0.1, (world.state == 'dethroning' and mono == world.architect) and 0.1 or 0.4,
		world.colors.black
	)

	if mono.animation ~= 'mining' and mono.carrying ~= 'empty' then
		raylib.rlPushMatrix()
		if mono.animation == 'sitting' then
			raylib.rlTranslatef(0, -0.5, 0)
		end
		raylib.draw_cube(	-- the material cube
			{0, 1.5, 0},
			0.9, 0.9, 0.9,
			world.colors[mono.carrying]
		)
		raylib.rlPopMatrix()
	end
	local hat_color
	if world.architect == mono then
		hat_color = world.colors.white
	else
		hat_color = world.colors.yellow
	end
	local hat_height = 1.35
	if mono.animation == 'sitting' then
		hat_height = 0.85
	end
	raylib.draw_cube(
		{0, hat_height, 0},
		1.2, 0.4, 1.2,
		hat_color
	)
	raylib.draw_cube(
		{forward.x/2, hat_height-0.15, forward.y/2},
		0.6, 0.1, 1.15,
		hat_color
	)

	raylib.rlPushMatrix()
	raylib.rlRotatef(-90, 1, 0, 0)
	raylib.rlRotatef(90, 0, 0, 1)
	raylib.draw_text3d(mono.name, {-0.5, 0, -2.5}, 0.25, world.colors.black)
	raylib.rlPopMatrix()

	if mono.hp ~= 1 then
		-- TODO: draw this a little bit better?
		raylib.draw_cube(
			{0, 2, 0.5-mono.hp/2},
			0.01, 0.1, mono.hp,
			world.colors.red
		)
		raylib.draw_cube(
			{-0.01, 2, 0},
			0.01, 0.1, 1,
			world.colors.white
		)
	end

	raylib.rlPopMatrix()
end

local function draw_corpse(world, corpse)
	raylib.rlPushMatrix()
	raylib.rlTranslatef(corpse.position.x, 0, corpse.position.y)
	raylib.rlRotatef(corpse.angle, 0, 1, 0)
	raylib.draw_cube(
		{0, 0.5, 0},
		1, 1, 1,
		world.colors.monos
	)

	for s=-1, 1, 2 do
		for m=-1, 1, 2 do
			raylib.rlPushMatrix()
			raylib.rlTranslatef(0.5, 0.5, s*1/3)
			raylib.rlRotatef(m*45, 1, 0, 0)
			raylib.draw_cube(
				{0, 0, 0},
				0.1, 0.1, 0.3,
				world.colors.black
			)
			raylib.rlPopMatrix()
		end
	end

	local hat_color
	if corpse.architect then
		hat_color = world.colors.white
	else
		hat_color = world.colors.yellow
	end
	local hat_height = 0.85
	raylib.draw_cube(
		{0, hat_height, 0},
		1.2, 0.4, 1.2,
		hat_color
	)
	raylib.draw_cube(
		{0.5, hat_height-0.15, 0},
		0.6, 0.1, 1.15,
		hat_color
	)

	raylib.draw_cube(
		{0, 0.1, 0},
		3, 0.2, 3,
		world.colors.red
	)
	raylib.rlPopMatrix()
end

local function draw_monument(world)
	for _, tile in ipairs(world.monument.tiles) do
		raylib.draw_cube(
			{tile.x, tile.y+tile.progress/2, tile.z},
			1, tile.progress, 1,
			world.colors[tile.material]
		)
	end
end


local function is_visible(alpha, lower, upper)
    return (alpha - lower) % (2*math.pi) <= (upper - lower) % (2*math.pi)
end

function M.draw(world, camera)
	world.camera = camera

	local fov = math.pi/2
	local angle = (vector(camera.dx, camera.dy) - vector(camera.x, camera.y)):angle()%(2*math.pi)
	local lower =  (angle-fov)%(2*math.pi)
	local higher = (angle+fov)%(2*math.pi)

	local cam = vector(camera.x, camera.y)

	local back = world.config.graphics.back_camera*(vector(camera.dx, camera.dy) - cam):normalized() - cam

	-- TODO: optimize - instead of skipping, instead only iterate through ones we know we have to draw
	local cx, cy= math.floor(camera.x), math.floor(camera.y)
	for xo = -world.config.graphics.draw_distance, world.config.graphics.draw_distance do
		local y_min = math.floor(math.sqrt(world.config.graphics.draw_distance^2 - xo^2))
		local y_max = math.floor(math.sqrt(world.config.graphics.draw_distance^2 - xo^2))
		for yo = -y_min, y_max do
			local x = cx + xo
			local y = cy + yo
			if is_visible(math.atan2(y+back.y, x+back.x) % (2*math.pi), lower, higher) then
				draw_chunk(world, x, y)
			end
		end
	end

	for _, mono in ipairs(world.monos) do
		if is_visible(math.atan2(mono.position.y + back.y, mono.position.x + back.x) % (2*math.pi), lower, higher) then
			draw_mono(world, mono)
		end
	end

	for _, corpse in ipairs(world.corpses) do
		if is_visible(math.atan2(corpse.position.y + back.y, corpse.position.x + back.x) % (2*math.pi), lower, higher) then
			draw_corpse(world, corpse)
		end
	end

	raylib.draw_cube(
		{0, 0.1, 0},
		2, 0.05, 2,
		world.colors.grey
	)

	draw_monument(world)
end

function M.draw2d(world)
	local width = raylib.get_screen_width()
	local height = raylib.get_screen_height()

	local wm = width/1000
	local hm = height/1000

	local font_height = 10*math.max(wm, hm)


	--[[
I met a traveller from an antique land
Who said: Two vast and trunkless legs of stone
Stand in the desert. Near them, on the sand,
Half sunk, a shattered visage lies, whose frown,
And wrinkled lip, and sneer of cold command,
Tell that its sculptor well those passions read
Which yet survive, stamped on these lifeless things,
The hand that mocked them and the heart that fed:
And on the pedestal these words appear:
"My name is Ozymandias, king of kings:
Look on my works, ye Mighty, and despair!"
Nothing beside remains. Round the decay
Of that colossal wreck, boundless and bare
The lone and level sands stretch far away.
	]]

	local story = [[
The Monos want to build a monument to their greatness
But they do not know how
So they vote for an architect
And build according to their instructions

But not everyone agrees
And soon the Monos get angry
And kill the architect
And then they vote again]]
	local dims_story = vector(raylib.measure_text_ex(story, font_height)) + vector(font_height/2, font_height/2)
	raylib.draw_rectangle(0, 0, dims_story.x+font_height/2, dims_story.y+font_height*2+font_height/2, world.colors.clearwhite)
	raylib.draw_text("Monument to Monos", 5, 5, font_height*2, world.colors.black)
	raylib.draw_text(story, 5, font_height*2+5, font_height, world.colors.black)

	-- TODO: explanation of the cycle?
	local information = [[
WASD - move around
Shift - down
Space - up
Mouse - look around

]]..string.format('Monos remaining %d/%d\n'
				..'Current state: %s'
				..(world.architect and ('\nCurrent architect: '..world.architect.name..'') or ''),
				#world.monos, world.config.population,
				world.state)
	local dims_controls = vector(raylib.measure_text_ex(information, font_height)) + vector(font_height/2, font_height/2)
	raylib.draw_rectangle(width-dims_controls.x, 0, dims_controls.x, dims_controls.y, world.colors.clearwhite)
	raylib.draw_text(information, width-dims_controls.x+font_height/5, font_height/5, font_height, world.colors.black)

	if #world.news.current ~= 0 then
		raylib.draw_rectangle(
			0, height-font_height*2,
			width, font_height*2,
			world.colors.white
		)
		raylib.draw_rectangle(
			0, height-font_height*2 - font_height/5,
			width, font_height/5,
			world.colors.red
		)
		for _, news in ipairs(world.news.current) do
			raylib.draw_text(
				news.text,
				news.position*wm,
				height-font_height*2,
				font_height*2, world.colors.black
			)
		end
	end
	-- const char* str = TextFormat("FPS: %d", GetFPS());
	-- DrawTextEx(font, str, (Vector2){0, GetScreenHeight()-70}, 20, 0, BLACK);

	-- TODO: debug information - remove?
	local s = string.format('%.1f s / %d FPS / %d - %d', world.time, raylib.getFPS(), #world.news.current, #world.news.queue)
	local v = vector(raylib.measure_text_ex(s, font_height))
	raylib.draw_text(s, width-v.x-5, height-font_height*3-font_height/5, font_height, world.colors.black)

	if world.state == 'dethroning' then
		local text = 'KILL THE ARCHITECT!'
		local dims = vector(raylib.measure_text_ex(text, font_height*5))
		raylib.draw_text(text, width/2 - dims.x/2, height/2 - dims.y/2, font_height*5, world.colors.red)
	end
end

return M
