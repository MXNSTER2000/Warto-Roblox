# Repository Guidelines

## Project Structure & Module Organization
`src/client` contains client runtime code loaded into `StarterPlayerScripts`, including `controllers/` for gameplay systems and `components/` for React UI. `src/server` maps to `ServerScriptService` and should hold server-only bootstrapping and services. `src/shared` is replicated through `ReplicatedStorage/Shared` for cross-context modules such as `types/`. Third-party packages are installed into `Packages/` and `ServerPackages/` via Wally. Static reference assets live under `assets/`.

## Build, Test, and Development Commands
Run `rokit install` to install pinned tool versions from `rokit.toml`. Run `wally install` after changing `wally.toml` to refresh dependencies. Use `rojo build -o "Horror Game.rbxlx"` to generate a Studio place file, then open it in Roblox Studio. Use `rojo serve` during development to sync filesystem changes into Studio. For static checks, run `selene src` if Selene is installed locally.

## Coding Style & Naming Conventions
Use tabs for indentation, matching the existing Luau files. Name modules in `PascalCase` (`MovementController.luau`, `InventoryGrid.luau`) and expose clear module-level APIs such as `Start()`. Use `camelCase` for local variables and function parameters. Keep shared type definitions in `src/shared/types`. Prefer small focused modules over large mixed-responsibility scripts. Prefer `Signal` over manual callback arrays for local runtime events, `Trove` for connection or instance ownership, and `Ripple` only for restrained feedback motion.

## Testing Guidelines
There is no formal automated test suite checked in yet. Treat `.story.luau` files such as `src/client/components/ui/Inventory/InventoryGrid.story.luau` as UI verification fixtures. Before opening a PR, validate client flows in Studio through `rojo serve`, exercise server startup, and lint changed Luau files with Selene when available. Name any future automated tests with a `.spec.luau` or `.test.luau` suffix and keep them close to the code they verify. For files/documents work, verify one document can be collected, opened from `FILES`, and restored correctly after loading a save slot.

## Commit & Pull Request Guidelines
Recent history follows short Conventional Commit prefixes such as `feat:`. Continue using `feat:`, `fix:`, `refactor:`, `test:`, and `docs:` with an imperative summary. PRs should include a brief gameplay or UI impact note, list touched systems, and attach screenshots or short clips for visible client changes. Link any related task or issue, and note required Studio verification steps.

## Configuration Notes
Do not hand-edit generated package contents in `Packages/` or `ServerPackages/`. Update source in `src/`, then rebuild through Wally and Rojo. Keep `default.project.json` aligned with any new top-level source folders. Persistent save slot logic should live in `src/server/services/SaveService.luau` and serialize through shared helpers instead of ad-hoc UI data.

## Weapon Prototype Notes
Current weapon work touches `src/server/services/WeaponService.luau`, `src/client/controllers/WeaponController.luau`, `src/client/controllers/WeaponFeedbackController.luau`, and `src/server/components/Targets/`. When changing combat behavior, validate both `rojo build -o "Horror Game.rbxlx"` and the procedural Studio test lane.

## Document Notes
Document copy belongs in `src/shared/data/DocumentRegistry.luau`, not in UI components. When adding or changing a file entry, keep the inventory item data and the replicated registry in sync and verify the reader after a save/load round trip.
