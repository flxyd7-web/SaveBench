<img src="docs/mark.svg" width="72" height="72" alt="">

# SaveBench

[![Luau tests](https://github.com/flxyd7-web/SaveBench/actions/workflows/test.yml/badge.svg?branch=main)](https://github.com/flxyd7-web/SaveBench/actions/workflows/test.yml)
[![Release](https://img.shields.io/github/v/release/flxyd7-web/SaveBench)](https://github.com/flxyd7-web/SaveBench/releases/latest)

Test Roblox save logic in plain Luau. Run a reward, purchase or migration
against three write outcomes and inspect the save a new server would load.
One file, no dependencies, no live player data.

[API reference](docs/API.md) · [Examples](examples) · [Contributing](CONTRIBUTING.md) · [Roadmap](ROADMAP.md)

## Can a player claim the same reward twice?

A server grants a compass. The write succeeds, but the reply never arrives.
The next server retries the reward. Run [reward.luau](examples/reward.luau)
to compare the bug with a version that records the grant in the same save.

| What happened before the retry? | Always grant | Check the receipt first |
| --- | ---: | ---: |
| First attempt succeeded, no retry | 1 compass | 1 compass |
| Write rejected | 1 compass | 1 compass |
| Write saved, reply lost | **2 compasses** | 1 compass |

## Quick start

Download [SaveBench.luau](https://github.com/flxyd7-web/SaveBench/releases/download/v1.0.0/SaveBench.luau)
and place it beside your test. With the [Luau CLI](https://github.com/luau-lang/luau/releases),
save the following as `demo.luau` and run `luau demo.luau`.

```luau
local SaveBench = require("./SaveBench")
local seed = { coins = 0, receipts = {} }

local function grant(save)
    if not save.receipts.quest42 then
        save.coins += 5
        save.receipts.quest42 = true
    end
    return save
end

for case, save in pairs(SaveBench.retryCases(seed, grant)) do
    assert(save.coins == 5, case .. " paid " .. save.coins .. " coins")
end
print("All three cases paid exactly five coins")
```

Try removing the receipt check and granting five coins unconditionally.
The assertion will report `afterLostAck paid 10 coins`. For real rewards,
choose a stable ID for each distinct grant and store it alongside the reward.

### Roblox Studio

1. Create a ModuleScript named `SaveBench` in ServerScriptService and paste in
   [the module](SaveBench.luau).
2. Add a sibling Script and paste the quick start or an example.
3. Replace its first line with `local SaveBench = require(script.Parent.SaveBench)`.
4. Run the scene and inspect Output. The examples need no API access.

## Choose a test

| Question | Example | API |
| --- | --- | --- |
| Can replay duplicate an inventory item? | [Reward](examples/reward.luau) | `retryCases` |
| Does upgrading a legacy wallet preserve its balance? | [Migration](examples/migration.luau) | `update` |
| What survives when a server stops? | [Checkpoint](examples/restart.luau) | `restart` |

SaveBench models a single in-memory record. It does not connect to DataStoreService,
simulate concurrent servers or persist anything after the test process exits.
Use synthetic fixtures and side-effect-free transforms. See the [API limits](docs/API.md#limits)
before applying results to a live game.

[MIT license](LICENSE)
