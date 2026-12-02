-- Cheapest: the cheapest route through a profession at the prices Craftbound knows, as a guide of
-- its own ("Cheapest", a custom guide: panel, tracker, shopping list and Buy work as for any guide).
--
-- What it picks from: every recipe a trainer teaches (its cost counted once, unless learned), the
-- recipes the character has learned, and (ns.db.cheapestBuy, on by default) recipes to buy: from a
-- vendor at its price, or on the auction house at the scanned price.
-- What it keeps from the profession's Tried & Tested guide: training, tools (Runed Rods, the
-- hammer) and disenchanting, at the same skill. A recipe that needs a tool is used only once the
-- route has it. The route is found without caps, then its steps are cut at each rank's cap (a
-- train step's "before"), so a recipe is learned once and no step crosses a cap.
--
-- The cost of a craft at skill s is its reagents divided by the skill-up chance:
--   orange (below yellow) 1, yellow and green (gray - s) / (gray - yellow), gray 0.
-- A dynamic program over the skill finds the cheapest chain of recipes. Reagent prices are for the
-- whole amount the route needs (price(id, qty) walks the listed offers, so a thin auction house
-- counts), worked out again three times as the amounts settle.
-- A recipe with a reagent nobody has a price for is left out (counted in result.unpriced).
-- Known limit: each recipe run pays its learning cost, so going back to a recipe learned earlier
-- (A, then B, then A again) is priced as learning A twice. Tracking every set of learned recipes
-- would grow without bound; the miss is one learning cost, in rare routes.
--
-- C.Build(opts) has no WoW API in it (tested directly):
--   opts.recipes   ns.Recipes[profession]
--   opts.base      the Tried & Tested guide of the profession
--   opts.price     function(itemID, qty) -> copper for qty, or nil when unknown
--   opts.known     function(recipeName) -> true when learned
--   opts.names     [itemID] = name
-- Returns { steps, total (copper), learn (copper), unpriced (recipes), missing (route reagents
-- without a price, tools' only: left out of total), stuck (skill or nil), from, to }.
local _, ns = ...

local C = {}
ns.Cheapest = C

local ceil, max, min, sqrt, huge = math.ceil, math.max, math.min, math.sqrt, math.huge

function C.Chance(c, s)
	if s < c[1] or s >= c[4] then return 0 end
	if s < c[2] then return 1 end
	return (c[4] - s) / (c[4] - c[2])
end
local chance = C.Chance

-- the skill a fixed step sits at, and its order among steps at that skill
local ORDER = { train = 1, tool = 2, disenchant = 3, craft = 4 }
local function pos(s)
	if s.kind == "train" then return s.reqSkill or 0 end
	if s.kind == "tool" then return s.buy and 0 or ((s.colors and s.colors[1]) or s.from or 0) end
	return s.from or 0
end

-- a step's source: where the recipe comes from
local SOURCE = {
	known = function() return { kind = "known" } end,
	trainer = function(k) return { kind = "trainer", cost = k.learn } end,
	vendor = function(k)
		local list = {}
		for _, v in ipairs(k.r.vs or {}) do list[#list + 1] = v end
		return { kind = "vendor", cost = k.learn, vendors = #list > 0 and list or nil }
	end,
	auction = function(k) return { kind = "drop", cost = k.learn } end,
}

local function copy(t)
	if type(t) ~= "table" then return t end
	local o = {}
	for k, v in pairs(t) do o[k] = copy(v) end
	return o
end

function C.Build(opts)
	local base = opts.base
	local from, to = base.from or 1, base.to or 300
	local known = opts.known or function() return false end
	local fixed, toolAt, breaks, de = {}, {}, {}, {}
	for _, s in ipairs(base.steps) do
		if s.kind ~= "craft" then fixed[#fixed + 1] = copy(s) end
		if s.kind == "tool" and s.recipe then toolAt[s.recipe] = min(toolAt[s.recipe] or huge, pos(s)) end
		if s.kind == "train" and s.before then breaks[#breaks + 1] = s.before end
		if s.kind == "disenchant" then de[#de + 1] = s end
		-- a tool crafted at its skill gives that point itself (its reagents are counted with it)
		if s.kind == "tool" and not s.buy and s.colors then de[#de + 1] = { from = pos(s), to = pos(s) + 1 } end
	end
	table.sort(breaks)
	local function nextBreak(s)
		for _, b in ipairs(breaks) do if b > s then return b end end
		return huge
	end

	-- the recipes that may be used, from which skill, at what learning cost; with opts.buy also the
	-- recipes sold by vendors (their price) or on the auction house (price(ri, 1)), the cheaper
	local cands = {}
	for _, r in ipairs(opts.recipes or {}) do
		local learned = known(r.n)
		local buyCost, buyHow
		if opts.buy and not r.t and not learned and not r.rep then
			local ah = r.ri and opts.price(r.ri, 1)
			-- a vendor on the character's side (opts.side; a vendor list without sides counts)
			local vend, reach = r.v, nil
			if vend and r.vs then
				reach = {}
				for _, v in ipairs(r.vs) do
					if not v.side or not opts.side or v.side == opts.side then reach[#reach + 1] = v end
				end
				if #reach == 0 then vend = nil else vend = reach[1].cost or vend end
			end
			r = reach and setmetatable({ vs = reach }, { __index = r }) or r
			if vend and (not ah or vend <= ah) then buyCost, buyHow = vend, "vendor"
			elseif ah then buyCost, buyHow = ah, "auction" end
		end
		if r.t or learned or buyCost then
			local lo, ok = r.c[1], true
			for _, tool in ipairs(r.tl or {}) do
				if toolAt[tool] then lo = max(lo, toolAt[tool]) else ok = false end
			end
			if ok and lo < r.c[4] then
				cands[#cands + 1] = { r = r, lo = lo, learn = learned and 0 or (buyCost or r.t or 0),
					how = learned and "known" or (r.t and "trainer") or buyHow }
			end
		end
	end

	-- P[x]: the expected crafts from the recipe's first usable skill to x (no prices in it)
	for _, k in ipairs(cands) do
		local P, acc = {}, 0
		P[k.lo] = 0
		for x = k.lo, k.r.c[4] - 1 do
			acc = acc + 1 / chance(k.r.c, x)
			P[x + 1] = acc
		end
		k.P = P
	end

	local need = {} -- [itemID] = pieces the route uses (the last pass)
	local est = {}  -- [itemID] = the most pieces any pass used: prices settle instead of flip-flopping
	local unit = {} -- [itemID] = copper per piece at that amount
	local function priceEach(id)
		local q = max(1, est[id] or 1)
		local p = opts.price(id, q)
		return p and p / q or nil
	end

	local result
	for _ = 1, 3 do
		for id in pairs(unit) do unit[id] = nil end
		local unpriced = 0
		for _, k in ipairs(cands) do
			local cost = 0
			for _, m in ipairs(k.r.m) do
				local id, q = m[1], m[2]
				if unit[id] == nil then unit[id] = priceEach(id) or false end
				if unit[id] == false then cost = nil break end
				cost = cost + unit[id] * q
			end
			k.cost = cost
			if not cost then unpriced = unpriced + 1 end
		end

		-- best[s]: the least copper to reach skill s; via[s]: how. A run of recipe k from s to e
		-- costs learn + cost * (P[e] - P[s]), P the running sum of 1 / chance; so for each k it is
		-- enough to keep the least best[s] - cost * P[s] seen so far (k.M, at k.Ms): one pass.
		local best, via = {}, {}
		for s = from, to do best[s] = huge end
		best[from] = 0
		for _, k in ipairs(cands) do k.M, k.Ms = huge, nil end
		for e = from + 1, to do
			local s = e - 1
			local here = best[s]
			if here < huge then
				for _, d in ipairs(de) do
					local t = min(d.to, to)
					if s >= d.from and s < d.to and here < best[t] then best[t], via[t] = here, { s = s } end
				end
			end
			for _, k in ipairs(cands) do
				if k.cost and s >= k.lo and e <= k.r.c[4] then
					if here < huge then
						local v = here - k.cost * k.P[s]
						if v < k.M then k.M, k.Ms = v, s end
					end
					if k.M < huge then
						local v = k.M + k.learn + k.cost * k.P[e]
						if v < best[e] then best[e], via[e] = v, { s = k.Ms, k = k } end
					end
				end
			end
		end

		-- walk back from the end (or from the highest skill reached)
		local top = to
		while top > from and best[top] == huge do top = top - 1 end
		local segs = {}
		local e = top
		while e > from and via[e] do
			local v = via[e]
			table.insert(segs, 1, { from = v.s, to = e, k = v.k })
			e = v.s
		end
		-- one step per recipe run (two runs of the same recipe in a row become one), then cut at
		-- each rank cap: the route trains there, so no step crosses it
		local runs = {}
		for _, g in ipairs(segs) do
			local last = runs[#runs]
			if last and g.k and last.k == g.k and last.to == g.from then last.to = g.to
			else runs[#runs + 1] = g end
		end
		local merged = {}
		for _, g in ipairs(runs) do
			local a = g.from
			while g.k and nextBreak(a) < g.to do
				local b = nextBreak(a)
				merged[#merged + 1] = { from = a, to = b, k = g.k }
				a = b
			end
			merged[#merged + 1] = { from = a, to = g.to, k = g.k }
		end

		for id in pairs(need) do need[id] = nil end
		local steps, learn, seenLearn = {}, 0, {}
		for _, g in ipairs(merged) do
			if g.k then
				local r, E, V = g.k.r, 0, 0
				for s = g.from, g.to - 1 do
					local p = chance(r.c, s)
					E, V = E + 1 / p, V + (1 - p) / (p * p)
				end
				local expected = ceil(E - 1e-9)
				local mats = {}
				for _, m in ipairs(r.m) do
					mats[#mats + 1] = { name = (opts.names and opts.names[m[1]]) or ("Item " .. m[1]), id = m[1], qty = m[2] }
					need[m[1]] = (need[m[1]] or 0) + m[2] * expected
				end
				if g.k.learn > 0 and not seenLearn[r.n] then
					seenLearn[r.n] = true
					learn = learn + g.k.learn
				end
				steps[#steps + 1] = { kind = "craft", from = g.from, to = g.to, recipe = r.n, colors = copy(r.c),
					expected = expected, safe = ceil(E + 1.28 * sqrt(V) - 1e-9), tools = r.tl and copy(r.tl) or nil,
					station = r.st, item = r.it, mats = mats,
					source = SOURCE[g.k.how](g.k), note = g.k.how == "auction"
						and ("Buy the recipe at the auction house (about %s)."):format(opts.money and opts.money(g.k.learn) or (g.k.learn .. "c")) or nil }
			end
		end
		for _, s in ipairs(fixed) do
			-- a tool's recipe to learn counts once, like the crafts' (not when learned already)
			local fee = s.kind == "tool" and pos(s) <= top and s.source and s.source.kind == "trainer" and s.source.cost
			if fee and fee > 0 and not known(s.recipe) and not seenLearn[s.recipe] then
				seenLearn[s.recipe] = true
				learn = learn + fee
			end
			if s.kind == "tool" and s.mats and pos(s) <= top then
				for _, m in ipairs(s.mats) do
					if m.id then need[m.id] = (need[m.id] or 0) + (m.qty or 1) * (s.safe or 1) end
				end
			end
			if pos(s) <= top then steps[#steps + 1] = copy(s) end
		end
		table.sort(steps, function(a, b)
			local pa, pb = pos(a), pos(b)
			if pa ~= pb then return pa < pb end
			return ORDER[a.kind] < ORDER[b.kind]
		end)

		local total, missing = learn, 0
		for id, q in pairs(need) do
			local p = opts.price(id, q)
			if not p then missing = missing + 1 end
			total = total + (p or 0)
			est[id] = max(est[id] or 0, q)
		end
		result = { steps = steps, total = total, learn = learn, unpriced = unpriced, missing = missing,
			stuck = top < to and top or nil, from = from, to = to }
	end
	return result
end

-- What a guide's crafts cost at the same prices (expected counts, every recipe learned once),
-- to compare with Tried & Tested. Steps without item IDs are priced by name when known.
function C.RouteCost(guide, price, idOf)
	local need, learn, seen = {}, 0, {}
	for _, s in ipairs(guide.steps) do
		if s.kind == "craft" or s.kind == "tool" then
			local n = s.expected or s.safe or 1
			for _, m in ipairs(s.mats or {}) do
				local id = m.id or (idOf and idOf(m))
				if id then need[id] = (need[id] or 0) + (m.qty or 1) * n end
			end
			local cost = s.source and s.source.kind == "trainer" and s.source.cost
			if cost and not seen[s.recipe] then seen[s.recipe] = true; learn = learn + cost end
		end
	end
	local total, unpriced = learn, 0
	for id, q in pairs(need) do
		local p = price(id, q)
		if p then total = total + p else unpriced = unpriced + 1 end
	end
	return total, unpriced
end

-- In the game -----------------------------------------------------------------------------

-- Copper for qty pieces: vendors at their price; a scan walks its saved offers (more than are
-- listed: the rest at the dearest listed price); else the unit price Prices knows.
function C.Price(id, qty)
	local v = ns.db.vendorPrices[id] or (ns.VendorPrices and ns.VendorPrices[id])
	if v then return v * qty end
	local scan = ns.db.prices[id]
	local u, src = ns.Prices.Unit({ id = id })
	-- the saved offers only while our scan is the newest price (else Auctionator's unit price)
	if src == "scan" and scan and scan.rows and #scan.rows > 0 then
		local left, cost, dear = qty, 0, 0
		for _, r in ipairs(scan.rows) do
			local take = min(left, r[2])
			cost, left, dear = cost + take * r[1], left - take, r[1]
			if left <= 0 then break end
		end
		return cost + max(0, left) * dear
	end
	return u and u * qty or nil
end

-- the profession's built-in guide (Tried & Tested), not a custom one
local function baseGuide(profession)
	for _, g in ipairs(ns.Planner.ForProfession(profession)) do
		if not g.custom then return g end
	end
end
C.BaseGuide = baseGuide

-- every reagent the candidate recipes use (for the reagent scan): { id, name } list
function C.Reagents(profession)
	local list, seen = {}, {}
	for _, r in ipairs(ns.Recipes[profession] or {}) do
		local learned = ns.char and ns.char.known[r.n]
		if r.ri and not r.t and not learned and ns.db.cheapestBuy ~= false and not seen[r.ri] then
			seen[r.ri] = true -- the recipe itself, for sale on the auction house
			list[#list + 1] = { id = r.ri, name = ns.RecipeItems[r.ri] }
		end
		if r.t or learned or (ns.db.cheapestBuy ~= false and (r.v or r.ri)) then
			for _, m in ipairs(r.m) do
				if not seen[m[1]] then
					seen[m[1]] = true
					list[#list + 1] = { id = m[1], name = ns.RecipeItems[m[1]] }
				end
			end
		end
	end
	return list
end

-- Build the cheapest route of a profession and save it as its "Cheapest" guide (replacing the last).
-- Returns the guide and a line for chat, or nil and why.
function C.Make(profession)
	local base = baseGuide(profession)
	if not base or not ns.Recipes[profession] then return nil, ("no recipes for %s"):format(tostring(profession)) end
	local r = C.Build({
		recipes = ns.Recipes[profession], base = base, price = C.Price, names = ns.RecipeItems,
		buy = ns.db.cheapestBuy ~= false, money = ns.Money,
		side = UnitFactionGroup and UnitFactionGroup("player") or nil,
		known = function(name) return ns.char and ns.char.known[name] or false end,
	})
	if not r.steps[1] or (r.stuck or r.to) <= r.from then
		return nil, "no recipe has prices yet: scan the reagents at the auction house"
	end
	local day = date and date("%d %b") or ""
	local g = { profession = profession, from = r.from, to = r.stuck or r.to, steps = r.steps,
		name = ("Cheapest (%s)"):format(day),
		note = ("Built from your prices: %s for the whole route."):format(ns.Money(r.total)) }
	-- check the new guide before the old one goes
	local clean, why = ns.Share.Sanitize(g)
	if not clean then return nil, ("the route has no steps past skill %d (%s)"):format(r.from, tostring(why)) end
	ns.db.cheapest = ns.db.cheapest or {}
	local old = ns.db.cheapest[profession]
	if old and ns.Planner.Find(old) then ns.Custom.Delete(old) end
	local saved, err = ns.Custom.Add(clean)
	if not saved then return nil, err end
	ns.db.cheapest[profession] = saved.key
	local baseCost = C.RouteCost(base, C.Price, ns.ItemID)
	local line = ("Cheapest %s route: %s (Tried & Tested at the same prices: %s)."):format(
		profession, ns.Money(r.total), ns.Money(baseCost))
	if r.stuck then line = line .. (" It stops at %d: no priced recipe goes further."):format(r.stuck) end
	if r.unpriced > 0 then line = line .. (" %d recipes left out for want of a price."):format(r.unpriced) end
	if r.missing > 0 then line = line .. (" %d reagents of the tools have no price: the total leaves them out."):format(r.missing) end
	return saved, line
end
