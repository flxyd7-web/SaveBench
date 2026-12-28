# SaveBench

A dependency-free Luau test harness for Roblox player saves. Reproduce a
duplicate reward when a write succeeds but the server never receives the reply.
All data stays in memory. Use synthetic fixtures.

## Try it

With the [Luau CLI](https://github.com/luau-lang/luau/releases) on your PATH,
run these commands from the repository root:

```sh
luau tests.luau
luau examples/reward.luau
luau examples/migration.luau
```

The reward example first reproduces a duplicate, then checks that recording the
quest receipt alongside the item prevents it. The migration example moves gold
into a wallet and verifies that a failed write and a replay preserve the balance.

## Roblox Studio

Paste SaveBench.luau into a ModuleScript named SaveBench. Create a sibling
server Script, paste either example and replace its first line with
`local SaveBench = require(script.Parent.SaveBench)`. Run the scene and check
Output. No API access is needed.

## Write a test

```luau
local SaveBench = require("./SaveBench")
local store = SaveBench.new({ coins = 0 })

local function grant(save)
    save.coins += 5
    return save
end

assert(not store.update(grant, "lost_ack"))
assert(store.read().coins == 5) -- retrying blindly would grant another five
```

Each store holds one save. Use dot calls. Both the initial fixture and every
read are deep copies. The transform receives a private copy and must return
a save table. A thrown error or invalid return leaves the stored save unchanged
and propagates an error to the test.

| Outcome | Transform runs | Stored value changes to result | Return |
| --- | --- | --- | --- |
| `ok` (default) | yes | yes | true |
| `reject` | yes | no | false |
| `lost_ack` | yes | yes | false |

Keep transforms free of external side effects. A rejected write cannot undo
changes outside the store. Test retries explicitly using the same operation ID.

## Scope

Use plain acyclic tables with string or numeric keys and finite numbers,
strings or booleans as leaves. Shared branches become independent copies.
Overlapping updates are rejected. This is a deterministic model for testing
save logic. It does not emulate Roblox serialization, networking, concurrency,
request budgets or persistent storage.

## Contributing

Include a minimal synthetic fixture and a regression assertion for each bug.
Run all three commands above before submitting changes. Never include player data.

MIT licensed. See [LICENSE](LICENSE).
