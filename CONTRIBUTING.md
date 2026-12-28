# Contributing to SaveBench

For a bug report, include a minimal synthetic seed, the transform, the sequence
of outcomes and the expected and observed saves. Remove usernames, real player
IDs, credentials and production data.

## Local checks

Install the [Luau CLI 0.751](https://github.com/luau-lang/luau/releases/tag/0.751)
and add the extracted binaries to your PATH. From the repository root run

```sh
luau-analyze .
luau tests.luau recovery_tests.luau
luau examples/migration.luau examples/restart.luau examples/reward.luau
```

## Pull requests

1. Reproduce the problem with a failing assertion in the closest test file.
2. Keep the module self-contained. Avoid network calls, real saves and timing-dependent tests.
3. Run the checks above. Update the [API reference](docs/API.md) if behavior changes.
4. Describe the affected scenario and the result before and after the change.

If you tested in Studio, include the steps and Output in the pull request.
Mark any untested environments explicitly.
