# Gameplay Service Validation

This repository does not have a formal Luau test runner configured yet.

## Current Baseline

- Static validation: `selene src`
- Build validation: `rojo build -o "Horror Game.rbxlx"`
- Runtime validation: `rojo serve` and verify behavior in Roblox Studio

## Manual Verification Targets

Use Studio to confirm:

1. Server services initialize without errors.
2. Remotes are created under `ReplicatedStorage/Remotes`.
3. Client UI still mounts successfully.
4. No startup regressions occur in menu, HUD, or inventory screens.

## Planned Automated Tests

When a Luau test runner is added, start with:

- `PlayerStateService.spec.luau`
- `InventoryRules.spec.luau`
- `ObjectiveFlow.spec.luau`
