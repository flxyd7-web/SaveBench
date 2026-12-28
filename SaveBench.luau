--!strict
local SaveBench = {}

export type Outcome = "ok" | "reject" | "lost_ack"
export type Save = { [string]: any }
export type Transform = (Save) -> Save
export type Store = {
	read: () -> Save,
	update: (Transform, Outcome?) -> boolean,
	restart: () -> Store,
}

-- Copy every branch so even a failed transform cannot mutate stored data.
local function copy(value: any, path: {[any]: boolean}): any
	if type(value) == "table" then
		assert(getmetatable(value) == nil, "expected a plain table")
		assert(not path[value], "cyclic save")
		path[value] = true
		local result = {} :: {[any]: any}
		for key, child in pairs(value) do
			assert(type(key) == "string" or type(key) == "number", "invalid key")
			result[key] = copy(child, path)
		end
		path[value] = nil
		return result
	end
	if type(value) == "number" then
		assert(math.abs(value) < math.huge, "expected a finite number")
	else
		assert(type(value) == "string" or type(value) == "boolean", "unsupported save value")
	end
	return value
end

local function snapshot(save: Save): Save
	assert(type(save) == "table", "expected a save table")
	return copy(save, {})
end

local function open(stored: Save): Store
	local busy = false
	local retired = false

	local function ensureActive()
		assert(not retired, "store retired by restart")
	end

	local function read(): Save
		ensureActive()
		return snapshot(stored)
	end

	local function update(transform: Transform, outcome: Outcome?): boolean
		ensureActive()
		assert(not busy, "overlapping updates are unsupported")
		assert(outcome == nil or outcome == "ok" or outcome == "reject" or outcome == "lost_ack",
			"unknown outcome")
		busy = true
		local success, candidate = pcall(function()
			return snapshot(transform(read()))
		end)
		busy = false
		if not success then
			error(candidate, 0)
		end
		-- A transform may have yielded while the test restarted the store.
		ensureActive()
		if outcome ~= "reject" then
			stored = candidate
		end
		-- Callers cannot distinguish a rejected write from a lost reply.
		return outcome == nil or outcome == "ok"
	end

	local function restart(): Store
		ensureActive()
		retired = true
		return open(stored)
	end

	return { read = read, update = update, restart = restart }
end

function SaveBench.new(seed: Save): Store
	return open(snapshot(seed))
end

function SaveBench.retryCases(seed: Save, transform: Transform)
	local function run(failure: Outcome?): Save
		local store = SaveBench.new(seed)
		if failure then
			store.update(transform, failure)
			store = store.restart()
		end
		store.update(transform)
		return store.read()
	end

	return {
		direct = run(nil),
		afterReject = run("reject"),
		afterLostAck = run("lost_ack"),
	}
end

return SaveBench
