describe("Phrases", function()
	local Phrases

	before_each(function()
		Phrases = LoadAddonFile("src/Phrases.lua").Phrases
	end)

	local KEYS = { "general", "combat", "flight", "raid" }

	it("has the four lists", function()
		local keys = {}
		for key in pairs(Phrases.lists) do
			keys[#keys + 1] = key
		end
		table.sort(keys)
		assert.same({ "combat", "flight", "general", "raid" }, keys)
	end)

	for _, key in ipairs(KEYS) do
		it("has a non-empty, unique, short " .. key .. " list", function()
			local list = Phrases.lists[key]
			assert.is_table(list)
			assert.is_true(#list > 0, key .. " is empty")
			local seen = {}
			for i, phrase in ipairs(list) do
				assert.is_string(phrase)
				assert.is_nil(seen[phrase], key .. ": duplicate phrase at " .. i)
				assert.is_true(#phrase > 0 and #phrase <= 70, key .. ": phrase " .. i .. " is too long")
				seen[phrase] = true
			end
		end)
	end

	it("mentions nothing that isn't in Forever", function()
		local banned = {
			"fish feast", "pandaren", "arena", "flying mount", "northrend",
			"shattrath", "not prepared", "bonestorm", "mag'har",
		}
		for key, list in pairs(Phrases.lists) do
			for i, phrase in ipairs(list) do
				local lower = phrase:lower()
				for _, word in ipairs(banned) do
					assert.is_nil(lower:find(word, 1, true),
						key .. " phrase " .. i .. " mentions " .. word)
				end
			end
		end
	end)

	it("PRD.md section 5 names every list key", function()
		local file = assert(io.open("PRD.md", "r"))
		local prd = file:read("*a")
		file:close()
		local section = prd:match("## 5%. Phrases(.-)\n## ")
		assert.is_string(section)
		for _, key in ipairs(KEYS) do
			assert.is_truthy(section:find("`" .. key .. "`", 1, true), "PRD section 5 lacks " .. key)
		end
	end)

	it("never repeats the previous phrase back-to-back", function()
		local pick = Phrases.newPicker()
		local previous = pick()
		for _ = 1, 2000 do
			local current = pick()
			assert.are_not.equal(previous, current)
			previous = current
		end
	end)

	it("steps over the last index when the roll lands on or after it", function()
		local rolls = { 3, 3, 1, 2 }
		local rand = function(n)
			local r = table.remove(rolls, 1)
			assert.is_true(r >= 1 and r <= n)
			return r
		end
		local pick = Phrases.newPicker(rand, { "a", "b", "c", "d" })
		assert.are.equal("c", pick()) -- first pick: any of 4
		assert.are.equal("d", pick()) -- 3 of the other 3 -> skips c
		assert.are.equal("a", pick()) -- 1 is before d, unchanged
		assert.are.equal("c", pick()) -- 2 is on/after a -> 3
	end)

	it("can reach every phrase", function()
		local pick = Phrases.newPicker()
		local seen, count = {}, 0
		for _ = 1, 5000 do
			local p = pick()
			if not seen[p] then
				seen[p] = true
				count = count + 1
			end
		end
		assert.are.equal(#Phrases.lists.general, count)
	end)

	it("works with a one-phrase list", function()
		local pick = Phrases.newPicker(nil, { "only" })
		assert.are.equal("only", pick())
		assert.are.equal("only", pick())
	end)
end)
