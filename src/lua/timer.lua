local Timer = {}
Timer.__index = Timer

function Timer.new(t, f)
	return setmetatable({
		time=t,
		func=f
	})
end

-- if timer is finished - call function and return true
function Timer:update(dt)
	self.time = self.time - dt
	if self.time > 0 then
		return false
	end
	self.func()
	return true
end

setmetatable(Timer, {__call = function(_, ...) return Timer.new(...) end})
return Timer
