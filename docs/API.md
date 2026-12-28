# SaveBench API

[Quick start](../README.md) · [Recovery tests](../recovery_tests.luau)

Call functions with a dot. Each store represents a single existing save.
The module exports the Luau types `Save`, `Store`, `Transform` and `Outcome`.

## SaveBench.retryCases(seed, transform)

Pass a seed table and a function that takes a save and returns a save.
The function returns three independent final snapshots keyed by scenario.

| Field | First attempt | Recovery | Second attempt |
| --- | --- | --- | --- |
| `direct` | Saved and acknowledged | None | None |
| `afterReject` | Rejected | Restart from seed | Saved and acknowledged |
| `afterLostAck` | Saved without acknowledgement | Restart from first result | Saved and acknowledged |

The helper invokes the same transform five times across the three scenarios.
State held in a closure survives calls. Keep mutable state in the save, supply
the same operation ID for every retry and avoid external side effects. An error
in any scenario stops the run and propagates to the caller.

Assert your own invariants. Equal balances alone could hide missing inventory
items or a missing receipt. Check both the expected result and the absence of
duplicate effects. See [the reward example](../examples/reward.luau).

## SaveBench.new(seed) → Store

Copies the seed immediately. Mutating the input later has no effect on the
store. Use a new store for each independent scenario.

## store.read() → Save

Returns a deep copy of the last committed save. Editing it never writes back.
A read during a suspended update sees the previous committed state.

## store.update(transform, outcome?) → boolean

The transform receives a private copy and may return that copy or a new table.
SaveBench validates and copies the result even for a rejected write.

| Outcome | Transform runs | Result committed | Acknowledged |
| --- | --- | --- | --- |
| `"ok"` or omitted | Yes | Yes | `true` |
| `"reject"` | Yes | No | `false` |
| `"lost_ack"` | Yes | Yes | `false` |

A false return leaves the caller uncertain whether the save changed. Use
`read()` from the test to check the actual state. The store never retries
automatically. Unknown outcomes and overlapping writes raise errors.
If the transform throws or returns invalid data, the error propagates and
the old save remains intact. A later update can still succeed.

## store.restart() → Store

Returns a fresh handle to the last committed state and retires the original.
Reassign the handle before continuing.

```luau
local SaveBench = require("./SaveBench")
local store = SaveBench.new({ level = 1 })
local draft = store.read()
draft.level = 2
store = store.restart()
assert(store.read().level == 1)
```

Reads, updates and further restarts on a retired handle raise an error.
A transform suspended during restart cannot commit on resume. The harness
does not kill coroutines, clear your variables or undo external side effects.
Discard any stale drafts yourself. See [the checkpoint example](../examples/restart.luau).

## Limits

- Use plain acyclic tables with string or numeric keys. Leaves must be finite
  numbers, booleans or strings. Metatables and unsupported values raise errors.
  Shared branches become independent copies.
- This model does not check Roblox serialization, key restrictions, data size,
  request budgets, networking, cross-server conflicts or session locks.
- All records live only in memory. A restart is a controlled test boundary.
  A real process exit destroys the fixture.
- Use small synthetic saves. Never copy player records into bug reports.
