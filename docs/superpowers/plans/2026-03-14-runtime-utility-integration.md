# Runtime Utility Integration Implementation Plan

> **For agentic workers:** REQUIRED: Use superpowers:subagent-driven-development (if subagents available) or superpowers:executing-plans to implement this plan. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Integrate `trove`, `signal`, and `ripple` into the current Roblox horror prototype to improve cleanup, local event flow, and UI/feedback motion without changing the core gameplay architecture.

**Architecture:** Keep the existing service/controller architecture and adopt the new packages surgically. Use `trove` for lifecycle cleanup in long-lived controllers, `signal` to replace ad-hoc local listener tables, and `ripple` only for visible feedback layers where smooth motion adds value. Do not refactor the whole repo into a new framework.

**Tech Stack:** Luau, Roblox, Rojo, Wally, React Lua, React Roblox, `sleitnick/trove`, `sleitnick/signal`, `littensy/ripple`

---

## Scope Check

This plan is one subsystem: utility package adoption for runtime quality. It does not include gameplay feature expansion, save-schema redesign, AI, or architecture migration to Knit/component systems.

## Current Context

The repo already has:

- controller/service architecture via `src/client/controllers` and `src/server/services`
- local listener arrays in some controllers
- several long-lived connections and ephemeral visual effects
- save manager UI and weapon feedback loops that can benefit from cleanup and motion

Newly installed packages in `wally.toml`:

- `sleitnick/trove`
- `sleitnick/signal`
- `littensy/ripple`

## File Structure Map

### Existing files to modify

- Modify: `src/client/controllers/WeaponController.luau`
  - replace manual local listener table with `Signal`
- Modify: `src/client/controllers/WeaponFeedbackController.luau`
  - use `Trove` for remote subscriptions and temporary effect cleanup, add `Ripple` for muzzle/hit feedback timing
- Modify: `src/client/controllers/SaveSlotsController.luau`
  - replace manual listener tables with `Signal`
- Modify: `src/client/components/screens/LoadGame.luau`
  - use `Ripple` motion values for slot/action emphasis
- Modify: `README.md`
  - document package usage conventions
- Modify: `AGENTS.md`
  - add contributor guidance for these utilities

### New files

- Create: `src/client/utils/Signals/WeaponSignals.luau`
  - central local-only combat signals
- Create: `src/client/utils/Signals/UISignals.luau`
  - local UI event hub for save manager open/close if needed

## Chunk 1: Cleanup and Event Boundaries

### Task 1: Replace ad-hoc local listener arrays with `Signal`

**Files:**
- Create: `src/client/utils/Signals/WeaponSignals.luau`
- Create: `src/client/utils/Signals/UISignals.luau`
- Modify: `src/client/controllers/WeaponController.luau`
- Modify: `src/client/controllers/SaveSlotsController.luau`

- [ ] **Step 1: Confirm current manual listener call sites**

Run these exact searches before refactor:

```bash
rg -n "WeaponController\\.SubscribeLocalEvents\\(" src/client
rg -n "SaveSlotsController\\.SubscribeOpenManager\\(|SaveSlotsController\\.Subscribe\\(" src/client
```

Expected:
- `WeaponController.luau` contains the legacy method definition and `WeaponFeedbackController.luau` contains the consumer call site
- `SaveSlotsController.luau` contains the legacy method definitions and `MainMenu.luau` / `LoadGame.luau` contain the consumer call sites

- [ ] **Step 2: Create `WeaponSignals.luau`**

Implement:

```lua
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Signal = require(ReplicatedStorage.Packages.signal)

return {
	FireRequested = Signal.new(),
	ReloadRequested = Signal.new(),
}
```

- [ ] **Step 3: Create `UISignals.luau`**

Implement:

```lua
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Signal = require(ReplicatedStorage.Packages.signal)

return {
	OpenSaveManager = Signal.new(),
}
```

- [ ] **Step 4: Refactor `WeaponController.luau`**

Remove the manual `localEventListeners` table and `SubscribeLocalEvents()` implementation. Replace it with:

```lua
local WeaponSignals = require(script.Parent.Parent.utils.Signals.WeaponSignals)

WeaponSignals.FireRequested:Fire({
	Origin = origin,
	Direction = lookVector,
})
```

- [ ] **Step 5: Update all known weapon event consumers**

Change [WeaponFeedbackController.luau](C:/Users/Malik%20Mauludie/Desktop/Roblox%20Development%20Environment/Roblox%20Project/Horror%20Game/src/client/controllers/WeaponFeedbackController.luau) to connect directly to `WeaponSignals.FireRequested` and `WeaponSignals.ReloadRequested`.

Do not leave a compatibility wrapper in `WeaponController.luau` after the call site is updated.

- [ ] **Step 6: Refactor `SaveSlotsController.luau`**

Remove both manual listener tables, `openManagerListeners` and `listeners`.

Use `UISignals.OpenSaveManager` for save-manager open requests and expose one exact public signal for slot list updates:

```lua
SaveSlotsController.SlotsUpdated = Signal.new()
```

When slot data changes:

```lua
SaveSlotsController.SlotsUpdated:Fire(currentSlots)
```

Use `UISignals.OpenSaveManager` like this:

```lua
local UISignals = require(script.Parent.Parent.utils.Signals.UISignals)
UISignals.OpenSaveManager:Fire()
```

- [ ] **Step 7: Update all known save-slot consumers**

Change:
- [MainMenu.luau](C:/Users/Malik%20Mauludie/Desktop/Roblox%20Development%20Environment/Roblox%20Project/Horror%20Game/src/client/components/screens/MainMenu.luau) to connect to `UISignals.OpenSaveManager`
- [LoadGame.luau](C:/Users/Malik%20Mauludie/Desktop/Roblox%20Development%20Environment/Roblox%20Project/Horror%20Game/src/client/components/screens/LoadGame.luau) to connect directly to `SaveSlotsController.SlotsUpdated`

Do not leave compatibility wrappers after both call sites are migrated.

- [ ] **Step 8: Run validation**

Run:

```bash
rojo build -o "Horror Game.rbxlx"
```

Expected:
- build succeeds
- no controller loses its event path

- [ ] **Step 9: Run manual verification**

In Studio:
1. boot into the game
2. fire the handgun once
3. confirm recoil/muzzle feedback still plays
4. use the save point
5. confirm the save manager opens
6. close and reopen the save manager twice
7. confirm it opens once per interaction and does not duplicate reactions

Expected:
- weapon feedback still triggers once per fire
- save manager open event does not duplicate

- [ ] **Step 10: Commit**

```bash
git add src/client/utils/Signals src/client/controllers/WeaponController.luau src/client/controllers/SaveSlotsController.luau src/client/controllers/WeaponFeedbackController.luau src/client/components/screens/MainMenu.luau src/client/components/screens/LoadGame.luau
git commit -m "refactor: use signals for local runtime event flow"
```

### Task 2: Adopt `Trove` for controller cleanup

**Files:**
- Modify: `src/client/controllers/WeaponFeedbackController.luau`
- Modify: `src/client/controllers/SaveSlotsController.luau`
- Modify: `src/client/controllers/ViewmodelController.luau`
- Modify: `src/client/controllers/InteractionController.luau`

- [ ] **Step 1: Add `Trove` to each long-lived controller**

Pattern:

```lua
local Trove = require(ReplicatedStorage.Packages.trove)
local trove = Trove.new()
```

- [ ] **Step 2: Replace raw connections with Trove-managed ones**

Examples:

```lua
trove:Connect(remote.OnClientEvent, function(...)
	...
end)
```

and

```lua
trove:Add(function()
	temporaryPart:Destroy()
end)
```

- [ ] **Step 3: Add explicit destroy/reset hooks where needed**

For controllers that can reinitialize or own temporary resources, add:

```lua
function Controller.Destroy()
	trove:Destroy()
end
```

Do not over-engineer full shutdown flow if the controller is singleton-only, but make cleanup ownership obvious.

- [ ] **Step 4: Use Trove for temporary visual effects**

In `WeaponFeedbackController.luau`, muzzle flash and hit marker cleanup should be owned through `Trove` or short-lived child troves rather than raw `task.delay` only.

- [ ] **Step 5: Run validation**

Run:

```bash
rojo build -o "Horror Game.rbxlx"
```

Expected:
- build succeeds

- [ ] **Step 6: Run manual verification**

In Studio:
1. start the place
2. open and close inventory three times
3. use the save point three times
4. pause and resume twice
5. fire and reload multiple times

Expected:
- no duplicated toasts
- no duplicated hit markers or muzzle flashes
- no extra save manager openings from one interact
- no obvious evidence of stacked connections

- [ ] **Step 7: Commit**

```bash
git add src/client/controllers/WeaponFeedbackController.luau src/client/controllers/SaveSlotsController.luau src/client/controllers/ViewmodelController.luau src/client/controllers/InteractionController.luau
git commit -m "refactor: manage controller lifecycles with trove"
```

## Chunk 2: Motion and UX Polish

### Task 3: Add `Ripple` to weapon feedback timing

**Files:**
- Modify: `src/client/controllers/WeaponFeedbackController.luau`
- Modify: `src/client/controllers/ViewmodelController.luau`

- [ ] **Step 1: Create a motion value for fire feedback**

In `WeaponFeedbackController.luau` or `ViewmodelController.luau`, initialize:

```lua
local Ripple = require(ReplicatedStorage.Packages.ripple)
local fireMotor = Ripple.createMotor(0)
```

- [ ] **Step 2: Animate procedural recoil through Ripple**

When firing:

```lua
fireMotor:animate(Ripple.spring(1, {
	frequency = 5,
	dampingRatio = 0.75,
}))
```

Then return to idle:

```lua
fireMotor:animate(Ripple.spring(0, {
	frequency = 4,
	dampingRatio = 0.9,
}))
```

Use motor step values to drive the existing `weaponKick`, `firePose`, or support-arm offset so authored animation can still layer on top later.

- [ ] **Step 3: Add Ripple smoothing to reload settle**

Use a second motor for reload dip recovery instead of simple linear decay.

- [ ] **Step 4: Keep scope narrow**

Do not rewrite all procedural math. Replace only the most visible snap/decay values so the change is isolated and testable.

- [ ] **Step 5: Run manual verification**

In Studio:
1. start in first-person
2. fire 5 shots in a row
3. reload once
4. fire again while moving
5. compare recoil/recovery feel before and after

Expected:
- fire feedback feels less abrupt
- reload recovery feels smoother
- no desync with muzzle flash or hit marker

- [ ] **Step 6: Commit**

```bash
git add src/client/controllers/WeaponFeedbackController.luau src/client/controllers/ViewmodelController.luau
git commit -m "feat: smooth weapon feedback using ripple"
```

### Task 4: Add `Ripple` motion to save manager UI

**Files:**
- Modify: `src/client/components/screens/LoadGame.luau`
- Modify: `src/client/controllers/SaveSlotsController.luau`

- [ ] **Step 1: Add selection or hover motion values**

Use `Ripple` motors for:
- slot emphasis when selected
- subtle action button emphasis

Do not animate everything. Keep motion restrained and in-theme.

- [ ] **Step 2: Apply motion to one card property only**

Examples:
- thumbnail brightness
- border intensity
- slight vertical lift of selected card

Use one or two properties maximum.

- [ ] **Step 3: Preserve the current EpisodeSelect-derived layout**

Do not redesign the save manager. Motion should support the existing structure, not fight it.

- [ ] **Step 4: Run manual verification**

In Studio:
1. open `LOAD GAME`
2. move focus between multiple slots
3. open `SAVE MANAGEMENT` from the save point
4. confirm selected slot emphasis is visible but restrained
5. confirm text remains readable while motion is active

Expected:
- selected slot feels intentional
- no noisy arcade animation
- menu remains readable under dark styling

- [ ] **Step 5: Commit**

```bash
git add src/client/components/screens/LoadGame.luau src/client/controllers/SaveSlotsController.luau
git commit -m "feat: add restrained ripple motion to save manager"
```

### Task 5: Document utility package conventions

**Files:**
- Modify: `README.md`
- Modify: `AGENTS.md`

- [ ] **Step 1: Update README**

Document:
- `trove` is the default cleanup utility for controllers/services with connections or temporary instances
- `signal` is preferred over manual listener arrays for local-only event flow
- `ripple` is reserved for high-value UI/feedback motion, not blanket animation

- [ ] **Step 2: Update contributor guidance**

Add short rules:
- prefer `Signal` over manual callback tables
- prefer `Trove` when a module owns connections or transient instances
- use `Ripple` sparingly and keep motion horror-appropriate

- [ ] **Step 3: Run final validation**

Run:

```bash
rojo build -o "Horror Game.rbxlx"
```

Expected:
- build succeeds after all utility integrations

- [ ] **Step 4: Commit**

```bash
git add README.md AGENTS.md
git commit -m "docs: define trove signal and ripple usage conventions"
```

## Manual Test Script

1. Start the game in Studio.
2. Fire and reload the handgun repeatedly.
3. Confirm no duplicate fire/reload feedback appears after reopening menus.
4. Use the save point to open save management.
5. Select different save slots and confirm the selected card motion is subtle and stable.
6. Reopen the save manager multiple times and confirm it does not accumulate duplicate reactions.
7. Check that muzzle flash, hit marker, and recoil still feel synchronized.

## Out of Scope

- migrating the project to Knit
- replacing React with Roact
- component framework migration
- AI or gameplay feature expansion
- full animation system rewrite

## Handoff

Plan complete and saved to `docs/superpowers/plans/2026-03-14-runtime-utility-integration.md`. Ready to execute?
