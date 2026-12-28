local SaveBench = require("./SaveBench")

local function credit(save)
	save.balance += 5
	return save
end

local function expectError(callback, message)
	local ok, err = pcall(callback)
	assert(not ok and string.find(tostring(err), message, 1, true), tostring(err))
end

-- A crash can happen while a transform has a private, uncommitted edit.
local first = SaveBench.new({ balance = 10 })
assert(first.update(credit))
local writer = coroutine.create(function()
	first.update(function(save)
		credit(save)
		coroutine.yield()
		return save
	end)
end)
assert(coroutine.resume(writer))
assert(coroutine.status(writer) == "suspended")
assert(first.read().balance == 15)
expectError(function() first.update(credit) end, "overlapping")
local second = first.restart()
assert(second.read().balance == 15)
local ok, err = coroutine.resume(writer)
assert(not ok and string.find(tostring(err), "retired", 1, true))
expectError(first.read, "retired")
expectError(first.restart, "retired")
expectError(function() first.update(credit) end, "retired")
assert(second.update(credit))
assert(second.restart().read().balance == 20)

-- A failed acknowledgement and a rejected write look identical to a caller.
local fixture = { balance = 0, receipts = {} }
local unsafe = SaveBench.retryCases(fixture, credit)
assert(unsafe.direct.balance == 5)
assert(unsafe.afterReject.balance == 5)
assert(unsafe.afterLostAck.balance == 10)

local function grantOnce(save)
	if not save.receipts.quest42 then
		credit(save)
		save.receipts.quest42 = true
	end
	return save
end

local results = SaveBench.retryCases(fixture, grantOnce)
for name, save in pairs(results) do
	assert(save.balance == 5 and save.receipts.quest42, name)
end
results.direct.receipts.quest42 = false
assert(results.afterReject.receipts.quest42 and results.afterLostAck.receipts.quest42)
assert(fixture.balance == 0 and next(fixture.receipts) == nil)

expectError(function()
	SaveBench.retryCases(fixture, function(save)
		if save.balance > 0 then
			error("replayed")
		end
		return credit(save)
	end)
end, "replayed")
expectError(function()
	SaveBench.new(setmetatable({}, { __metatable = false }))
end, "plain table")
print("Recovery: suspended writes, retired stores, retry cases and isolation passed")
