local SaveBench = require("../SaveBench")
local store = SaveBench.new({ version = 1, gold = 75 })

local function migrate(save)
	if save.version == 1 then
		save.wallet = { coins = save.gold }
		save.gold = nil
		save.version = 2
	end
	return save
end

assert(not store.update(migrate, "reject"))
assert(store.read().gold == 75)
assert(store.update(migrate))
assert(store.update(migrate))
local result = store.read()
assert(result.version == 2 and result.gold == nil and result.wallet.coins == 75)
print("Migration: 75 coins preserved after rejection and replay")
