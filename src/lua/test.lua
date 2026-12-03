function getSpiral(i)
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
