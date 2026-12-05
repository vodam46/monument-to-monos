local names = [[
Ivan
Ivana
Adam
Lenka
Daniel
David
Max
Klára

Láďa
Mirek
Pepa
Honza
Zpytihněv

Marko
Marek
Martin
Helena

George
Julius
Caesar
Tor
Azor
Zeus
]]

local names_arr = {}
for name in names:gmatch('[^\r\n]+') do
	table.insert(names_arr, name)
end

return names_arr
