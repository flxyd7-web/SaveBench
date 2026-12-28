local SaveBench = require("../SaveBench")
local seed = { items = {}, receipts = {} }

local function unsafe(save)
	table.insert(save.items, "Compass")
	return save
end

local function safe(save)
	-- Record the receipt in the same save as the item.
	if not save.receipts.quest42 then
		unsafe(save)
		save.receipts.quest42 = true
	end
	return save
end

local broken = SaveBench.retryCases(seed, unsafe)
assert(#broken.direct.items == 1)
assert(#broken.afterReject.items == 1)
assert(#broken.afterLostAck.items == 2, "expected to reproduce the duplicate")

for case, save in pairs(SaveBench.retryCases(seed, safe)) do
	assert(#save.items == 1 and save.items[1] == "Compass", case)
end
print("Reward retry: two compasses without a receipt, one with a receipt")
