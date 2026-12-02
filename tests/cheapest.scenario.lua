--@moods: build thin tools gap real buy cap side
-- The cheapest route (Cheapest.lua): picks the cheapest recipe per skill range from the prices,
-- keeps training at the rank caps, needs tools first, counts a thin auction house, and runs on
-- the real recipe data of every profession.
wb.login()
local C = wb.ns.Cheapest
local m = wb.mood

local base = { from = 1, to = 100, steps = {
	{ kind = "train", rank = "Journeyman", reqSkill = 50, reqLevel = 10, before = 75, cap = 150 },
} }

local function stepFor(r, recipe)
	for _, s in ipairs(r.steps) do if s.recipe == recipe then return s end end
end

if m == "build" then
	-- A is cheap but goes gray at 60; B is dearer and lasts to 120; C costs a fortune to learn
	local recipes = {
		{ n = "Cheap A", c = { 1, 40, 50, 60 }, m = { { 1, 1 } }, t = 10 },
		{ n = "Dear B", c = { 1, 90, 105, 120 }, m = { { 2, 1 } }, t = 10 },
		{ n = "Gold C", c = { 1, 90, 105, 120 }, m = { { 1, 1 } }, t = 10000000 },
		{ n = "Drop D", c = { 1, 90, 105, 120 }, m = { { 1, 1 } } }, -- not from a trainer, not known
	}
	local r = C.Build({ recipes = recipes, base = base, price = function(id, q) return (id == 1 and 100 or 500) * q end })
	local a, b = stepFor(r, "Cheap A"), stepFor(r, "Dear B")
	wb.check(a and a.from == 1, "starts on the cheap recipe")
	local lastB
	for _, s in ipairs(r.steps) do if s.recipe == "Dear B" then lastB = s end end
	wb.check(b and b.from <= 60 and lastB.to == 100, "the dearer one where the cheap one runs out, to the end")
	wb.check(not stepFor(r, "Gold C"), "not a recipe that costs a fortune to learn")
	wb.check(not stepFor(r, "Drop D"), "not a drop recipe the character hasn't learned")
	for _, s in ipairs(r.steps) do
		if s.kind == "craft" then wb.check(not (s.from < 75 and s.to > 75), "no step crosses the cap at 75: " .. s.recipe) end
	end
	local order = {}
	for _, s in ipairs(r.steps) do order[#order + 1] = s.kind end
	wb.check(table.concat(order, " "):find("train") ~= nil, "training stays in the route")
	wb.check(a.safe >= a.expected, "safe count at least the expected count")
	wb.check(r.total > 0 and r.learn == 20, "total and learning cost (A and B, 10 each)")
	wb.expect("no gap", r.stuck, nil)
	-- a learned drop recipe counts, without a learning cost
	local r2 = C.Build({ recipes = recipes, base = base, known = function(n) return n == "Drop D" end,
		price = function(id, q) return (id == 1 and 100 or 500) * q end })
	wb.check(stepFor(r2, "Drop D") ~= nil, "a learned drop recipe is used when it is cheapest")
elseif m == "thin" then
	-- A's reagent: 10 listed at 1c, then nothing; B's at 5c in any amount. A thin market loses.
	local recipes = {
		{ n = "Thin A", c = { 1, 90, 95, 100 }, m = { { 1, 1 } }, t = 0 },
		{ n = "Deep B", c = { 1, 90, 95, 100 }, m = { { 2, 1 } }, t = 0 },
	}
	local price = function(id, q)
		if id == 2 then return 5 * q end
		return math.min(q, 10) * 1 + math.max(0, q - 10) * 50
	end
	local r = C.Build({ recipes = recipes, base = { from = 1, to = 90, steps = {} }, price = price })
	wb.check(stepFor(r, "Deep B") ~= nil, "a thin auction house: the recipe with enough supply")
elseif m == "tools" then
	local recipes = {
		{ n = "Needs Rod", c = { 1, 90, 95, 100 }, m = { { 1, 1 } }, t = 0, tl = { "Runed Copper Rod" } },
		{ n = "Plain", c = { 1, 90, 95, 100 }, m = { { 2, 1 } }, t = 0 },
	}
	local price = function(id, q) return (id == 1 and 1 or 9) * q end
	local noTool = C.Build({ recipes = recipes, base = { from = 1, to = 50, steps = {} }, price = price })
	wb.check(not stepFor(noTool, "Needs Rod"), "no tool step: the tool recipe is not used")
	local withTool = C.Build({ recipes = recipes, price = price, base = { from = 1, to = 50, steps = {
		{ kind = "tool", recipe = "Runed Copper Rod", colors = { 10, 15, 20, 25 }, safe = 1 },
	} } })
	local s = stepFor(withTool, "Needs Rod")
	wb.check(s and s.from >= 10, "the tool recipe once the rod is made (at 10)")
	local rodAt, needAt
	for i, x in ipairs(withTool.steps) do
		if x.kind == "tool" then rodAt = i end
		if x.recipe == "Needs Rod" then needAt = needAt or i end
	end
	wb.check(rodAt and needAt and rodAt < needAt, "the rod before the recipe that needs it")
	local paid = C.Build({ recipes = recipes, price = price, base = { from = 1, to = 50, steps = {
		{ kind = "tool", recipe = "Runed Copper Rod", colors = { 10, 15, 20, 25 }, safe = 1, source = { kind = "trainer", cost = 1000 } },
	} } })
	wb.expect("the rod's recipe fee counts", paid.learn, 1000)
	local rodPoint = C.Build({ recipes = recipes, price = price, base = { from = 10, to = 30, steps = {
		{ kind = "tool", recipe = "Runed Copper Rod", colors = { 10, 15, 20, 25 }, safe = 1 },
	} } })
	for _, x in ipairs(rodPoint.steps) do
		if x.kind == "craft" then wb.check(x.from >= 11, "the rod makes 10-11, no craft paid for it: " .. x.recipe .. " " .. x.from) end
	end
elseif m == "gap" then
	local recipes = { { n = "Only", c = { 1, 20, 25, 30 }, m = { { 1, 1 } }, t = 0 },
		{ n = "Unpriced", c = { 1, 90, 95, 100 }, m = { { 9, 1 } }, t = 0 } }
	local r = C.Build({ recipes = recipes, base = { from = 1, to = 100, steps = {} },
		price = function(id, q) if id == 1 then return q end end })
	wb.expect("stops where no priced recipe goes on", r.stuck, 30)
	wb.expect("one recipe without a price", r.unpriced, 1)
elseif m == "buy" then
	local recipes = {
		{ n = "Trainer", c = { 1, 90, 95, 100 }, m = { { 1, 1 } }, t = 0 },
		{ n = "Vendor V", c = { 1, 90, 95, 100 }, m = { { 2, 1 } }, v = 50, vs = { { npc = "Seller", id = 7, cost = 50 } } },
		{ n = "Scroll S", c = { 1, 90, 95, 100 }, m = { { 2, 1 } }, ri = 99 },
	}
	local function price(id, q) if id == 1 then return 100 * q elseif id == 2 then return 1 * q elseif id == 99 then return 10 end end
	local off = C.Build({ recipes = recipes, base = { from = 1, to = 80, steps = {} }, price = price })
	wb.check(stepFor(off, "Trainer") ~= nil, "buying off: only the trainer recipe")
	local on = C.Build({ recipes = recipes, base = { from = 1, to = 80, steps = {} }, price = price, buy = true })
	local s = stepFor(on, "Scroll S")
	wb.check(s ~= nil, "buying on: the recipe from the auction house, cheaper than the vendor's")
	wb.expect("an auction house recipe reads as a drop", s and s.source.kind, "drop")
	wb.expect("learning cost is the scroll", on.learn, 10)
elseif m == "cap" then
	-- A: learn 10, 1 per craft; B from 3: free, 4 per craft; a cap at 3. A all the way: 14, not 20.
	local recipes = { { n = "A", c = { 1, 90, 95, 100 }, m = { { 1, 1 } }, t = 10 },
		{ n = "B", c = { 3, 90, 95, 100 }, m = { { 2, 1 } }, t = 0 } }
	local r = C.Build({ recipes = recipes, price = function(id, q) return (id == 1 and 1 or 4) * q end,
		base = { from = 1, to = 5, steps = { { kind = "train", rank = "J", reqSkill = 2, before = 3, cap = 10 } } } })
	wb.check(not stepFor(r, "B"), "learned once: A goes on past the cap")
	wb.expect("cost", r.total, 14)
	local long = C.Build({ recipes = recipes, price = function(id, q) return (id == 1 and 1 or 4) * q end,
		base = { from = 1, to = 10, steps = { { kind = "train", rank = "J", reqSkill = 2, before = 3, cap = 10 } } } })
	wb.check(not stepFor(long, "B"), "1-10: still A throughout")
	wb.expect("1-10 cost", long.total, 19)
elseif m == "side" then
	local recipes = { { n = "Horde only", c = { 1, 90, 95, 100 }, m = { { 1, 1 } }, v = 5,
		vs = { { npc = "Wunna", id = 1, side = "Horde", cost = 5 } } },
		{ n = "Trainer", c = { 1, 90, 95, 100 }, m = { { 2, 1 } }, t = 0 } }
	local price = function(id, q) return (id == 1 and 1 or 9) * q end
	local a = C.Build({ recipes = recipes, price = price, buy = true, side = "Alliance", base = { from = 1, to = 50, steps = {} } })
	wb.check(not stepFor(a, "Horde only"), "an Alliance character can't buy from a Horde vendor")
	local h = C.Build({ recipes = recipes, price = price, buy = true, side = "Horde", base = { from = 1, to = 50, steps = {} } })
	wb.check(stepFor(h, "Horde only") ~= nil, "a Horde character can")
elseif m == "real" then
	-- every profession, real recipes, every reagent at 1 copper: a full route with no gap
	for prof, recipes in pairs(wb.ns.Recipes) do
		local g = C.BaseGuide(prof)
		wb.check(g ~= nil, prof .. ": has a Tried & Tested guide")
		if g then
			local r = C.Build({ recipes = recipes, base = g, buy = true, price = function(_, q) return q end, names = wb.ns.RecipeItems })
			wb.check(r.steps[1] ~= nil, prof .. ": a route")
			wb.check(not r.stuck or r.stuck >= 225, prof .. ": reaches at least 225 (stuck at " .. tostring(r.stuck) .. ")")
			if r.stuck then print(prof .. " stops at " .. r.stuck) end
		end
	end
	-- and as a saved guide, through the normal path
	wb.ns.db.prices[2318] = { unit = 5, at = 0, rows = { { 5, 1000 } } }
	local saved, line = C.Make("Leatherworking")
	wb.check(saved ~= nil, "saved as a guide: " .. tostring(line))
	if saved then
		wb.check(saved.name:find("^Cheapest") ~= nil, "named Cheapest")
		local again = C.Make("Leatherworking")
		local n = 0
		for _, g in ipairs(wb.ns.Guides) do if g.profession == "Leatherworking" and g.name:find("^Cheapest") then n = n + 1 end end
		wb.expect("a new build replaces the old", n, 1)
		wb.check(again ~= nil, "built again")
	end
end
