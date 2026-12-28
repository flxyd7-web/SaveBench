--!strict
local SaveBench = {}

export type Outcome = "ok" | "reject" | "lost_ack"
type Save = { [string]: any }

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

function SaveBench.new(seed: Save)
	local stored = snapshot(seed)
	local busy = false

	local function read(): Save
		return snapshot(stored)
	end

	local function update(transform: (Save) -> Save, outcome: Outcome?): boolean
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
		if outcome ~= "reject" then
			stored = candidate
		end
		-- Callers cannot distinguish a rejected write from a lost reply.
		return outcome == nil or outcome == "ok"
	end

	return { read = read, update = update }
end

return SaveBench
