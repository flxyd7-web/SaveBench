local SaveBench = require("../SaveBench")
local store = SaveBench.new({ checkpoint = 1 })

-- The player reached gate 2. The save committed but the reply never arrived.
local acknowledged = store.update(function(save)
	save.checkpoint = 2
	return save
end, "lost_ack")
assert(not acknowledged)

-- Gate 3 exists only in this server's working copy when the server stops.
local working = store.read()
working.checkpoint = 3
local recovered = store.restart()
assert(recovered.read().checkpoint == 2)
print("Restart: recovered gate 2, discarded unsaved progress at gate 3")
