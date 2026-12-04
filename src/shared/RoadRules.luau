-- Pure road maths: the route is a chain of straight chunks with small heading changes. Same seed, same road, on server and client.
local R = {}
local UP = Vector3.new(0, 1, 0)

function R.build(cfg)
	local pts, dirs = {}, {}
	local p = Vector3.new(0, 0, -cfg.Chunk * cfg.Chunks / 2)
	local th = 0
	local rng = Random.new(cfg.Seed)
	local p1, p2 = rng:NextNumber(0, 6.28), rng:NextNumber(0, 6.28)
	for i = 1, cfg.Chunks do
		if i > cfg.StartChunks and i <= cfg.Chunks - cfg.CityChunks then
			th = math.clamp(th + 0.045 * math.sin(i * 0.115 + p1) + 0.025 * math.sin(i * 0.037 + p2), -0.9, 0.9)
		end
		local dir = Vector3.new(math.sin(th), 0, math.cos(th))
		pts[i], dirs[i] = p, dir
		p += dir * cfg.Chunk
	end
	pts[cfg.Chunks + 1] = p
	return { pts = pts, dirs = dirs, cfg = cfg, total = cfg.Chunk * cfg.Chunks }
end

function R.right(dir)
	return dir:Cross(UP)
end

-- distance along the route, signed lateral offset (+ = right of travel), chunk index
function R.project(route, pos)
	local c = route.cfg.Chunk
	local best, bi, bt, bl = math.huge, 0, 0, 0
	for i = 1, #route.dirs do
		local rel = pos - route.pts[i]
		local t = rel:Dot(route.dirs[i])
		if t >= -3 and t < c + 3 then
			local l = rel:Dot(R.right(route.dirs[i]))
			if math.abs(l) < best then
				best, bi, bt, bl = math.abs(l), i, t, l
			end
		end
	end
	if bi == 0 then
		local nd = math.huge
		for i = 1, #route.dirs do
			local d = (pos - route.pts[i]).Magnitude
			if d < nd then
				nd, bi = d, i
			end
		end
		local rel = pos - route.pts[bi]
		bt, bl = rel:Dot(route.dirs[bi]), rel:Dot(R.right(route.dirs[bi]))
	end
	return (bi - 1) * c + bt, bl, bi
end

function R.pointAt(route, s, lat)
	local c = route.cfg.Chunk
	local i = math.clamp(math.floor(s / c) + 1, 1, #route.dirs)
	local d = route.dirs[i]
	return route.pts[i] + d * (s - (i - 1) * c) + R.right(d) * (lat or 0), d
end

function R.zone(route, i)
	local cfg = route.cfg
	if i > cfg.Chunks - cfg.CityChunks then
		return "city"
	elseif i <= cfg.StartChunks then
		return "start"
	end
	return "corn"
end

-- what sits on chunk i: { kind, t (studs into the chunk), lat, n }
function R.placements(route, i)
	local cfg = route.cfg
	local out = {}
	local z = R.zone(route, i)
	local rng = Random.new(cfg.Seed * 1000 + i)
	if z == "city" then
		return out
	end
	if i % 6 == 2 then
		table.insert(out, { kind = "billboard", t = 60, lat = (i % 12 == 2) and 34 or -34, n = (i // 6) % #cfg.Billboards + 1 })
	end
	if i % 17 == 9 then
		table.insert(out, { kind = "barn", t = 40, lat = (rng:NextNumber() < 0.5 and -1 or 1) * rng:NextNumber(90, 150) })
	end
	if z == "start" then
		return out
	end
	local f = i / cfg.Chunks
	if i % cfg.GasEvery == 12 then
		table.insert(out, { kind = "gas", t = 60, lat = ({ -7, 0, 7 })[rng:NextInteger(1, 3)] })
	end
	local r = rng:NextNumber()
	if r < 0.24 + 0.12 * f then
		local lat = rng:NextNumber(-11, 11)
		table.insert(out, { kind = "cow", t = rng:NextNumber(15, 100), lat = lat })
		if f > 0.3 and rng:NextNumber() < 0.5 then
			table.insert(out, { kind = "cow", t = rng:NextNumber(15, 100), lat = math.clamp(lat + (rng:NextNumber() < 0.5 and -9 or 9), -12, 12) })
		end
	elseif r < 0.42 + 0.16 * f then
		table.insert(out, { kind = "bale", t = rng:NextNumber(15, 100), lat = rng:NextNumber(-10, 10) })
	end
	return out
end

return R
