local SaveBench = require("../SaveBench")

local function run(grant)
	local store = SaveBench.new({ items = {}, receipts = {} })
	if not store.update(grant, "lost_ack") then
		assert(store.update(grant))
	end
	return #store.read().items
end

local function unsafe(save)
	table.insert(save.items, "Compass")
	return save
end

local function safe(save)
	if not save.receipts.quest42 then
		unsafe(save)
		save.receipts.quest42 = true
	end
	return save
end

assert(run(unsafe) == 2, "expected to reproduce the duplicate")
assert(run(safe) == 1, "retry duplicated a reward")
print("Reward retry: two compasses without a receipt, one with a receipt")
