local names = [[
Ivan
Ivana
Ada
Adam
Lenka
Daniel
David
Max
Klára
Jitka

Marko
Marek
Martin
Helena

Sofie
Michal
Lilian
Filip
Maxim
Vít
Jan
Elias
Lucie
Nikola
Šimon
Vojtěch
Ondra
Rubén
Nils

Láďa
Mirek
Pepa
Honza
Zpytihněv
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
