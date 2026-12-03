local Vector = {}
Vector.__index = Vector

--- @class vector
--- @field x number
--- @field y number

--- @param n number | vector
--- @return vector
local function number_to_vector(n)
	if type(n) == 'number' then
		return Vector.new(n, n)
	end
	return n
end

--- @class vector
--- @operator add(vector | number): vector
function Vector.__add(a, b)
	b = number_to_vector(b)
	return Vector.new(a.x+b.x, a.y+b.y)
end

--- @class vector
--- @operator sub(vector | number): vector
function Vector.__sub(a, b)
	b = number_to_vector(b)
	return Vector.new(a.x-b.x, a.y-b.y)
end

--- @class vector
--- @operator mul(vector | number): vector
function Vector.__mul(a, b)
	a = number_to_vector(a)
	b = number_to_vector(b)
	return Vector.new(a.x*b.x, a.y*b.y)
end

--- @class vector
--- @operator div(vector | number): number
function Vector.__div(a, b)
	b = number_to_vector(b)
	return Vector.new(a.x/b.x, a.y/b.y)
end

--- @class vector
--- @operator unm(vector): vector
function Vector.__unm(a)
	return Vector.new(-a.x, -a.y)
end

--- @class vector
function Vector:__tostring()
	return "vector{ x="..self.x..", y="..self.y.." }"
end

function Vector.__eq(a, b)
	a = number_to_vector(a)
	b = number_to_vector(b)
	return a.x == b.x and a.y == b.y
end

--- @class vector
--- @field magnitude fun(): number	-- maybe #{}
function Vector:magnitude()
	return math.sqrt(self.x * self.x + self.y * self.y)
end
--- @class vector
--- @field mag fun(): number
function Vector:mag()
	return self.x * self.x + self.y * self.y
end

--- @class vector
--- @field angle fun(): number
function Vector:angle()
	return math.atan2(self.y, self.x)
end

--- @class vector
--- @field rotate(number): vector
function Vector:rotate(angle)
	local c = math.cos(angle)
	local s = math.sin(angle)
	return Vector.new(
		self.x*c - self.y*s,
		self.x*s + self.y*c
	)
end

--- @class vector
--- @field normalized fun(): vector
function Vector:normalized()
	local m = self:magnitude()
	if m ~= 0 then
		return self / self:magnitude()
	end
	return self
end

--- @class vector
--- @field dot(vector): number
function Vector.dot(l, r)
	return l.x*r.x + l.y*r.y
end

--- @param x number?
--- @param y number?
--- @return vector
function Vector.new(x, y)
	if x == nil then
		x = 0
	end
	if y == nil then
		y = x
	end
	return setmetatable({x=x, y=y}, Vector)
end

--- @class vector
--- @field copy fun(): vector
--- @return vector
function Vector:copy()
	return Vector.new(self.x, self.y)
end

function Vector.__lt(l, r)
	return l.x < r.x and l.y < r.y
end

--- @class vector
--- @field in_bounds fun(): vector
--- @param topleft vector
--- @param botright vector
--- @return boolean
function Vector:in_bounds(topleft, botright)
	return topleft < self and self < botright
end


setmetatable(Vector, {__call = function(_, ...) return Vector.new(...) end})
return Vector
