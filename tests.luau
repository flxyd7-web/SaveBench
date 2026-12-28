local SaveBench = require("./SaveBench")
local seed = { bag = { coins = 10 } }
local store = SaveBench.new(seed)
seed.bag.coins = 0
store.read().bag.coins = 1
assert(store.read().bag.coins == 10)

local function add(save)
	save.bag.coins += 1
	return save
end

assert(not store.update(add, "reject"))
assert(store.read().bag.coins == 10)
assert(not store.update(add, "lost_ack"))
assert(store.read().bag.coins == 11)
assert(store.update(add, "ok"))
assert(store.read().bag.coins == 12)

local function fails(callback, message)
	local ok, err = pcall(callback)
	assert(not ok and string.find(tostring(err), message, 1, true), tostring(err))
	assert(store.read().bag.coins == 12)
end

fails(function()
	store.update(function(save)
		add(save)
		error("migration failed")
	end)
end, "migration failed")
fails(function() store.update(add, "typo") end, "unknown outcome")
fails(function() store.update(function() return nil end) end, "expected a save table")
fails(function() store.update(function() return store.update(add) end) end, "overlapping")
local cycle = {}
cycle.self = cycle
fails(function() SaveBench.new(cycle) end, "cyclic")
fails(function() SaveBench.new({ callback = add }) end, "unsupported")
fails(function() SaveBench.new({ coins = 0/0 }) end, "finite")
fails(function() SaveBench.new(setmetatable({}, {})) end, "plain table")
fails(function() SaveBench.new({ [true] = 1 }) end, "invalid key")

local replacement = { bag = { coins = 20 } }
assert(store.update(function() return replacement end))
replacement.bag.coins = 99
assert(store.read().bag.coins == 20)
print("SaveBench: isolation, write outcomes, validation and recovery passed")
