# Roadmap

The current scope is deterministic testing of a single save in memory.

## Next validation

- Run all examples in a clean Roblox Studio place and record the results.
- Collect small, synthetic migration failures from developers using different save formats.

## Ideas to evaluate

- A helper that compares selected fields across retry cases and names the first
  divergent field. Start with a fixture where the balance matches but an item disappears.
- A bounded sequence of multiple lost replies. Check whether a reward still
  appears exactly once after three retries.

These are proposals. Share a reproducible case in
[Issues](https://github.com/flxyd7-web/SaveBench/issues) to help choose priorities.
