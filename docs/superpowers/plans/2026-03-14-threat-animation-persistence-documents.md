# Threat, Weapon Animation, Save Persistence, and Documents Implementation Plan

> **For agentic workers:** REQUIRED: Use superpowers:subagent-driven-development (if subagents available) or superpowers:executing-plans to implement this plan. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the next complete survival-horror loop layer by adding a real threat/fail state, authored weapon animation integration, persistent save slots, and a usable document/files system.

**Architecture:** Keep the current client-controller and server-service architecture. Add the threat as a server-authoritative runtime with a minimal state machine, treat authored fire/reload animation as an optional layer on top of the existing procedural/recoil controllers, replace in-memory saves with ProfileService-backed persistence, and implement documents as inventory-backed data with a dedicated reader state. Avoid framework migration and avoid redesigning existing UI shells.

**Tech Stack:** Luau, Roblox, Rojo, Wally, React Lua, React Roblox, ProfileService, existing `Signal`/`Trove`/`Ripple` utilities

---

## Scope Check

This plan spans four features, but they are not independent subsystems in this repo. They all feed the same playable loop:

1. threat creates pressure and fail state
2. weapon animation makes combat readable
3. save persistence makes the loop meaningful
4. documents feed progression and exploration

Because they depend on the same runtime state, inventory, UI, and world interactions, they stay in one plan but are separated into chunks that can ship one by one.

## File Structure Map

### Existing files to modify

- Modify: `src/server/services/ThreatService.luau`
  - replace stub with runtime registration, simple state machine, and player damage/death hooks
- Modify: `src/server/services/PlayerStateService.luau`
  - add death, retry-safe reset helpers, and threat-readable player runtime fields
- Modify: `src/server/services/InteractionService.luau`
  - trigger threat release and document collection events from world interactions
- Modify: `src/server/services/ObjectiveService.luau`
  - add threat-aware objective transitions and terminal fail/complete handling
- Modify: `src/server/services/SaveService.luau`
  - replace in-memory slot data with ProfileService-backed persistence and slot summaries
- Modify: `src/server/services/InventoryService.luau`
  - support documents as real collected items and include them in saved payloads
- Modify: `src/server/services/WeaponService.luau`
  - expose fire/reload notifications cleanly to authored animation bridge if needed
- Modify: `src/server/services/ProceduralTestWorldService.luau`
  - add one spawned threat path, one safe reset/test area, and document pickups for manual verification
- Modify: `src/client/controllers/ViewmodelController.luau`
  - add authored animation bridge and blending gates
- Modify: `src/client/controllers/WeaponFeedbackController.luau`
  - coordinate procedural recoil with authored fire/reload animation
- Modify: `src/client/controllers/RuntimeStateController.luau`
  - surface death, document reader, and save metadata changes to UI
- Modify: `src/client/controllers/InventoryController.luau`
  - expose document inspect/read requests and live files updates
- Modify: `src/client/components/screens/HUD.luau`
  - show death/fail state and retry prompt cleanly
- Modify: `src/client/components/screens/LoadGame.luau`
  - show persistent save slot metadata from backend
- Modify: `src/client/components/ui/Inventory/InventoryScreen.luau`
  - wire `FILES` tab to collected docs and open reader overlay instead of placeholder list entries
- Modify: `README.md`
  - document test flow for threat, saves, and documents
- Modify: `AGENTS.md`
  - update contributor guidance for ProfileService-backed saves and authored animation expectations

### New files to create

- Create: `src/shared/constants/ThreatIds.luau`
  - central threat IDs for world/config wiring
- Create: `src/shared/constants/DocumentIds.luau`
  - central document IDs
- Create: `src/shared/types/ThreatTypes.luau`
  - threat state and config shape
- Create: `src/shared/types/DocumentTypes.luau`
  - document payload and reader state shape
- Create: `src/shared/utils/ThreatRules.luau`
  - pure helpers for minimal threat state transitions and detection checks
- Create: `src/shared/utils/SaveSlotSerializer.luau`
  - pure save payload assembly/parsing helpers for TDD
- Create: `src/shared/utils/WeaponAnimationConfig.luau`
  - declarative authored animation names, timing gates, and fallback rules
- Create: `src/shared/tests/ThreatRules.spec.luau`
  - pure spec coverage for threat transitions
- Create: `src/shared/tests/SaveSlotSerializer.spec.luau`
  - pure spec coverage for save payload assembly/parsing
- Create: `src/shared/tests/WeaponAnimationConfig.spec.luau`
  - pure spec coverage for authored animation config behavior
- Create: `src/client/controllers/DocumentController.luau`
  - local reader state and inspect/open/close flow
- Create: `src/client/components/ui/Documents/DocumentReader.luau`
  - full-screen document viewer matching the existing horror UI language
- Create: `src/shared/data/DocumentRegistry.luau`
  - document title/body metadata keyed by `DocumentIds`, replicated for reader UI
- Create: `src/server/data/ThreatRegistry.luau`
  - threat stat/config metadata keyed by `ThreatIds`

### Existing files to inspect before implementation

- Check: `src/server/services/ThreatService.luau`
- Check: `src/server/services/SaveService.luau`
- Check: `src/server/services/PlayerStateService.luau`
- Check: `src/server/services/ObjectiveService.luau`
- Check: `src/server/services/InteractionService.luau`
- Check: `src/server/services/WeaponService.luau`
- Check: `src/client/controllers/ViewmodelController.luau`
- Check: `src/client/components/ui/Inventory/InventoryScreen.luau`
- Check: `src/client/components/screens/HUD.luau`

## Chunk 1: Threat Runtime and Fail State

### Task 1: Add pure threat rules before touching runtime

**Files:**
- Create: `src/shared/utils/ThreatRules.luau`
- Create: `src/shared/types/ThreatTypes.luau`
- Create: `src/shared/constants/ThreatIds.luau`
- Create: `src/shared/tests/ThreatRules.spec.luau`
- Create: `src/shared/tests/SpecRunner.luau`

- [ ] **Step 1: Write the failing spec for state transitions**

```lua
return {
	{
		name = "dormant threat becomes patrol when released",
		run = function(ThreatRules)
			local nextState = ThreatRules.advanceState("Dormant", {
				Released = true,
				CanSeePlayer = false,
				InAttackRange = false,
			})
			assert(nextState == "Patrol", "expected Patrol")
		end,
	},
	{
		name = "chasing threat becomes attack in range",
		run = function(ThreatRules)
			local nextState = ThreatRules.advanceState("Chase", {
				Released = true,
				CanSeePlayer = true,
				InAttackRange = true,
			})
			assert(nextState == "Attack", "expected Attack")
		end,
	},
}
```

- [ ] **Step 2: Add one more failing spec for disengage/reset**

```lua
{
	name = "alert threat resets when player is lost long enough",
	run = function(ThreatRules)
		local nextState = ThreatRules.advanceState("Alert", {
			Released = true,
			CanSeePlayer = false,
			InAttackRange = false,
			LostSightDuration = 6,
			ResetAfter = 5,
		})
		assert(nextState == "Reset", "expected Reset")
	end,
}
```

- [ ] **Step 3: Implement minimal `ThreatTypes.luau`**

```lua
export type ThreatStateName = "Dormant" | "Patrol" | "Alert" | "Chase" | "Attack" | "Reset" | "Dead"

export type ThreatSenseSnapshot = {
	Released: boolean,
	CanSeePlayer: boolean,
	InAttackRange: boolean,
	LostSightDuration: number?,
	ResetAfter: number?,
}
```

- [ ] **Step 4: Implement minimal `ThreatIds.luau`**

```lua
return table.freeze({
	ProceduralStalker = "THREAT_PROCEDURAL_STALKER",
})
```

- [ ] **Step 5: Implement minimal `ThreatRules.luau`**

```lua
local ThreatRules = {}

function ThreatRules.advanceState(currentState, sense)
	if currentState == "Dead" then
		return "Dead"
	end
	if not sense.Released then
		return "Dormant"
	end
	if sense.InAttackRange then
		return "Attack"
	end
	if sense.CanSeePlayer then
		if currentState == "Dormant" then
			return "Alert"
		end
		return "Chase"
	end
	if (sense.LostSightDuration or 0) >= (sense.ResetAfter or 5) then
		return "Reset"
	end
	if currentState == "Dormant" then
		return "Patrol"
	end
	return currentState
end

return ThreatRules
```

- [ ] **Step 6: Create a minimal pure spec runner**

Implement `src/shared/tests/SpecRunner.luau` with one helper:

```lua
local SpecRunner = {}

function SpecRunner.run(specModule, dependency)
	for _, case in ipairs(require(specModule)) do
		case.run(dependency)
	end
	return true
end

return SpecRunner
```

- [ ] **Step 7: Run the pure spec in Studio Command Bar**

Run in Studio Command Bar:

```lua
local Shared = game:GetService("ReplicatedStorage").Shared
local SpecRunner = require(Shared.tests.SpecRunner)
local ThreatRules = require(Shared.utils.ThreatRules)
local ThreatSpec = Shared.tests["ThreatRules.spec"]
SpecRunner.run(ThreatSpec, ThreatRules)
```

Expected:
- no errors in output
- threat rule cases execute before runtime work starts

- [ ] **Step 8: Run build validation**

Run:

```bash
rojo build -o "Horror Game.rbxlx"
```

Expected:
- build succeeds
- spec runner and spec modules are syntactically valid

- [ ] **Step 9: Commit**

```bash
git add src/shared/utils/ThreatRules.luau src/shared/types/ThreatTypes.luau src/shared/constants/ThreatIds.luau src/shared/tests/ThreatRules.spec.luau src/shared/tests/SpecRunner.luau
git commit -m "test: add pure threat rules coverage"
```

### Task 2: Implement a minimal server-authoritative threat runtime

**Files:**
- Create: `src/server/data/ThreatRegistry.luau`
- Modify: `src/server/services/ThreatService.luau`
- Modify: `src/server/services/ProceduralTestWorldService.luau`

- [ ] **Step 1: Define one threat config in `ThreatRegistry.luau`**

Include:
- `ThreatId`
- `MaxHealth`
- `DetectionRadius`
- `AttackRange`
- `WalkSpeed`
- `ChaseSpeed`
- `ResetAfter`
- `Damage`

- [ ] **Step 2: Add threat registration API to `ThreatService.luau`**

Required API:

```lua
function ThreatService.RegisterThreat(model: Model, threatId: string)
function ThreatService.ReleaseThreat(threatId: string)
function ThreatService.GetThreatState(model: Model)
```

- [ ] **Step 3: Add heartbeat-driven update loop**

Implement only:
- acquire nearest living player
- compute distance and line-of-sight
- advance state via `ThreatRules`
- move toward target during `Chase`
- stop movement in `Dormant` / `Dead`

- [ ] **Step 4: Add damage-to-player path**

When state is `Attack` and cooldown is open:
- reduce player health via `PlayerStateService.UpdateState`
- if health reaches zero, mark `IsDead = true`

- [ ] **Step 5: Spawn one procedural stalker in `ProceduralTestWorldService.luau`**

Place it:
- dormant before generator restore
- released when `PowerRestored` or `ThreatReleased` flag flips

- [ ] **Step 6: Run validation**

Run:

```bash
rojo build -o "Horror Game.rbxlx"
```

Expected:
- build succeeds

- [ ] **Step 7: Manual verification**

In Studio:
1. start the game
2. progress until generator restore
3. confirm the threat activates
4. approach the threat
5. confirm it chases and damages the player

Expected:
- one real hostile runtime exists
- damage is server-authoritative

- [ ] **Step 8: Commit**

```bash
git add src/server/data/ThreatRegistry.luau src/server/services/ThreatService.luau src/server/services/ProceduralTestWorldService.luau
git commit -m "feat: add procedural threat runtime"
```

### Task 3: Add death, fail overlay, and retry-safe reset

**Files:**
- Modify: `src/server/services/PlayerStateService.luau`
- Modify: `src/server/services/ThreatService.luau`
- Modify: `src/server/services/ObjectiveService.luau`
- Modify: `src/server/services/InteractionService.luau`
- Modify: `src/shared/network/RemoteNames.luau`
- Modify: `src/shared/network/Remotes.luau`
- Modify: `src/shared/types/PlayerStateTypes.luau`
- Modify: `src/client/controllers/RuntimeStateController.luau`
- Modify: `src/client/controllers/SaveSlotsController.luau`
- Modify: `src/client/components/screens/HUD.luau`

- [ ] **Step 1: Add resettable runtime fields to player state**

Add:
- `IsDead`
- `LastCheckpointId`
- `DeathReason`
- `CanRetry`

Update both:
- `PlayerStateService.luau`
- `PlayerStateTypes.luau`

- [ ] **Step 2: Add `PlayerStateService.ResetForRetry(player)`**

Reset:
- health/stamina/battery to current slice defaults
- `IsDead = false`
- `CanRetry = false`
- clear active prompt
- teleport the character to the saved checkpoint part or fallback spawn

- [ ] **Step 3: Record checkpoints through interactions**

In `InteractionService.luau`:
- when a checkpoint/save point is used, set `LastCheckpointId`
- keep this value available for both retry and save serialization

- [ ] **Step 4: Add a dedicated retry remote**

Add:
- `RequestRetry`

Implement remote wiring in:
- `src/shared/network/RemoteNames.luau`
- `src/shared/network/Remotes.luau`

- [ ] **Step 5: Add fail-state awareness to `ObjectiveService.luau`**

If player dies:
- keep objective chain intact
- do not mark slice complete
- set `DeathReason = "ThreatKill"` or equivalent explicit value for HUD copy

- [ ] **Step 6: Define the client death state path in `RuntimeStateController.luau`**

Ensure the replicated client state exposes:
- `IsDead`
- `DeathReason`
- `CanRetry`
- `LastCheckpointId`

Add one exact subscription example in the module comment or implementation notes so HUD can consume it deterministically.

- [ ] **Step 7: Add death overlay and retry affordance in `HUD.luau`**

Show:
- `YOU DIED`
- retry hint such as `[R] RETRY`
- fallback hint to open save management if retry is unavailable

- [ ] **Step 8: Wire retry request from client to server**

Behavior:
- when dead and `CanRetry == true`, pressing `R` sends `RequestRetry`
- server calls `PlayerStateService.ResetForRetry(player)`

- [ ] **Step 9: Wire death-state save manager fallback**

Use:
- `SaveSlotsController` or the existing save-manager open path

Behavior:
- when dead and retry is unavailable, HUD action opens the existing save management screen
- do not duplicate save-manager logic inside HUD

- [ ] **Step 10: Reset threat runtime during retry**

In `ThreatService.luau`:
- clear active chase target
- move the threat back to its spawn pivot or patrol origin
- reset temporary attack cooldowns
- preserve permanent damage only if explicitly desired for the slice; otherwise restore current threat health to default for now

- [ ] **Step 11: Manual verification**

In Studio:
1. trigger enemy damage until death
2. confirm HUD overlays fail state cleanly
3. press retry
4. confirm the player returns to checkpoint safely
5. confirm the threat no longer remains mid-attack on the corpse
6. test the fallback path through save management after death

Expected:
- fail state is readable
- no normal HUD clutter sits on top of death overlay
- retry returns the player to a valid playable state

- [ ] **Step 12: Commit**

```bash
git add src/server/services/PlayerStateService.luau src/server/services/ThreatService.luau src/server/services/ObjectiveService.luau src/server/services/InteractionService.luau src/shared/network/RemoteNames.luau src/shared/network/Remotes.luau src/shared/types/PlayerStateTypes.luau src/client/controllers/RuntimeStateController.luau src/client/controllers/SaveSlotsController.luau src/client/components/screens/HUD.luau
git commit -m "feat: add death state and fail overlay"
```

## Chunk 2: Authored Weapon Animation Bridge

### Task 4: Create a pure authored animation config layer

**Files:**
- Create: `src/shared/utils/WeaponAnimationConfig.luau`
- Create: `src/shared/tests/WeaponAnimationConfig.spec.luau`

- [ ] **Step 1: Write failing spec for fallback behavior**

```lua
return {
	{
		name = "missing fire animation falls back to procedural",
		run = function(Config)
			local result = Config.resolveAction("Handgun", "Fire", {})
			assert(result.UseProcedural == true, "expected procedural fallback")
		end,
	},
}
```

- [ ] **Step 2: Add one more failing spec for authored track lookup**

```lua
{
	name = "configured reload animation is returned when present",
	run = function(Config)
		local result = Config.resolveAction("Handgun", "Reload", {
			Handgun_Reload = true,
		})
		assert(result.TrackName == "Handgun_Reload", "expected authored track")
	end,
}
```

- [ ] **Step 3: Implement minimal `WeaponAnimationConfig.luau`**

Include:
- weapon IDs
- action names
- preferred track names
- fallback flags

- [ ] **Step 4: Run build validation**

Run:

```bash
rojo build -o "Horror Game.rbxlx"
```

Expected:
- build succeeds

- [ ] **Step 5: Commit**

```bash
git add src/shared/utils/WeaponAnimationConfig.luau src/shared/tests/WeaponAnimationConfig.spec.luau
git commit -m "test: add weapon animation config coverage"
```

### Task 5: Bridge authored animations into `ViewmodelController`

**Files:**
- Modify: `src/client/controllers/ViewmodelController.luau`
- Modify: `src/client/controllers/WeaponFeedbackController.luau`
- Modify: `src/client/controllers/WeaponController.luau`
- Modify: `src/client/utils/Signals/WeaponSignals.luau`

- [ ] **Step 1: Audit existing viewmodel asset expectations**

Confirm the viewmodel can contain:
- `Animation` instances named for weapon actions
- `Animator`
- optional `Muzzle` part

- [ ] **Step 2: Add authored action loader**

In `ViewmodelController.luau`:
- clear the previous authored track cache when rebuilding the viewmodel
- load named tracks into a table keyed by track name
- reset the current authored action marker when the rig is rebuilt

- [ ] **Step 3: Thread `weaponId` through the local fire/reload event path**

In:
- `src/client/controllers/WeaponController.luau`
- `src/client/utils/Signals/WeaponSignals.luau`

Ensure fire/reload events carry:
- `WeaponId`
- `ActionName`

- [ ] **Step 4: Add `PlayWeaponAction(weaponId, actionName)`**

Behavior:
- resolve authored track using `WeaponAnimationConfig`
- if found, play it and return `{ PlayedAuthored = true, UsedProceduralFallback = false }`
- if not found, return `{ PlayedAuthored = false, UsedProceduralFallback = true }`

- [ ] **Step 5: Call authored fire/reload from `WeaponFeedbackController.luau`**

Exact behavior:
- `ViewmodelController` owns the authored-vs-fallback decision
- fire: if authored played, still add procedural kick as additive enhancement
- fire: if authored missing, use the existing full procedural path
- reload: if authored played, apply reduced-strength settle such as `PlayReloadDip(0.6)`
- reload: if authored missing, use the existing full procedural reload dip

- [ ] **Step 6: Add one exact restart guard**

In `ViewmodelController.luau`:
- keep `lastAuthoredActionAt`
- if the same fire action is requested again within `0.08` seconds, do not restart the authored track
- still allow the procedural kick to fire every shot

- [ ] **Step 7: Manual verification**

In Studio:
1. test with no authored tracks
2. confirm procedural fallback still works
3. add one fire animation to the viewmodel asset
4. confirm authored track plays and recoil still layers on top
5. add one reload animation and confirm the authored reload path works
6. remove reload track and confirm fallback path still works
7. spam fire within `0.08` seconds and confirm the authored track does not hard-restart every shot while procedural kick still fires

Expected:
- authored animation is optional, not required
- fallback path remains intact

- [ ] **Step 8: Commit**

```bash
git add src/client/controllers/ViewmodelController.luau src/client/controllers/WeaponFeedbackController.luau src/client/controllers/WeaponController.luau src/client/utils/Signals/WeaponSignals.luau
git commit -m "feat: bridge authored weapon animations into viewmodel runtime"
```

## Chunk 3: Real Save Persistence

### Task 6: Add a pure serializer so save logic is testable

**Files:**
- Create: `src/shared/utils/SaveSlotSerializer.luau`
- Create: `src/shared/tests/SaveSlotSerializer.spec.luau`
- Modify: `src/shared/types/SaveTypes.luau`

- [ ] **Step 1: Write failing serializer spec for full payload coverage**

```lua
return {
	{
		name = "serializer keeps objective flags inventory weapon vitals checkpoint and documents",
		run = function(Serializer)
			local payload = Serializer.serialize({
				CurrentObjectiveId = "OBJ_GET_FUSE",
				Flags = { PowerRestored = true },
				Inventory = { { Id = "DOC_TEST", Category = "document" } },
				Weapon = { WeaponId = "Handgun", AmmoInMagazine = 5, ReserveAmmo = 18 },
				Health = 72,
				Battery = 40,
				LastCheckpointId = "checkpoint_hall_1",
				Documents = { "DOC_TEST" },
			})
			assert(payload.CurrentObjectiveId == "OBJ_GET_FUSE")
			assert(payload.Flags.PowerRestored == true)
			assert(payload.Weapon.AmmoInMagazine == 5)
			assert(payload.Health == 72)
			assert(payload.LastCheckpointId == "checkpoint_hall_1")
			assert(payload.Documents[1] == "DOC_TEST")
		end,
	},
}
```

- [ ] **Step 2: Add a round-trip deserialize spec**

```lua
{
	name = "deserialize restores saved runtime fields",
	run = function(Serializer)
		local restored = Serializer.deserialize({
			CurrentObjectiveId = "OBJ_ESCAPE_HALL",
			Flags = { ThreatReleased = true },
			Inventory = { { Id = "KEY_1" } },
			Weapon = { WeaponId = "Handgun", AmmoInMagazine = 3, ReserveAmmo = 9 },
			Health = 55,
			Battery = 25,
			LastCheckpointId = "checkpoint_exit",
			Documents = { "DOC_EXIT_MEMO" },
		})
		assert(restored.Health == 55)
		assert(restored.Weapon.ReserveAmmo == 9)
		assert(restored.Documents[1] == "DOC_EXIT_MEMO")
	end,
}
```

- [ ] **Step 3: Expand `SaveTypes.luau` first**

Ensure the canonical shared schema includes:
- slot summary metadata
- serialized inventory
- serialized weapon runtime
- vitals
- checkpoint ID
- documents list

- [ ] **Step 4: Implement minimal serializer**

Include:
- objective ID
- flags
- inventory items
- weapon payload
- battery/health
- collected documents
- checkpoint ID

- [ ] **Step 5: Run build validation**

Run:

```bash
rojo build -o "Horror Game.rbxlx"
```

Expected:
- build succeeds

- [ ] **Step 6: Commit**

```bash
git add src/shared/utils/SaveSlotSerializer.luau src/shared/tests/SaveSlotSerializer.spec.luau src/shared/types/SaveTypes.luau
git commit -m "test: add save slot serializer coverage"
```

### Task 7: Replace in-memory slots with ProfileService-backed data

**Files:**
- Modify: `src/server/services/SaveService.luau`
- Modify: `src/server/services/InventoryService.luau`
- Modify: `src/server/services/PlayerStateService.luau`
- Modify: `src/server/services/WeaponService.luau`
- Modify: `src/client/components/screens/LoadGame.luau`
- Modify: `src/shared/types/SaveTypes.luau`
- Modify: `wally.toml`

- [ ] **Step 1: Add profile template inside `SaveService.luau`**

Include three slots:
- `slot_1`
- `slot_2`
- `slot_3`

Each slot stores:
- serialized payload
- location label
- last updated timestamp

- [ ] **Step 2: Preflight ProfileService availability**

Check:
- `wally.toml` contains `madstudioroblox/profileservice`
- the package is installed and available to server runtime

If not, add the dependency and run:

```bash
wally install
```

- [ ] **Step 3: Name and preserve concrete save service entrypoints**

The refactor must still expose:
- `SaveService.SaveSlot(player, slotId)`
- `SaveService.LoadSlot(player, slotId)`
- `SaveService.GetSlotSummaries(player)` or equivalent summary helper used by the existing remotes

- [ ] **Step 4: Initialize ProfileService session on player join**

On join:
- load profile
- reconcile defaults
- cache profile by user ID

- [ ] **Step 5: Add explicit failure and release handling**

Behavior:
- if profile load fails, kick with a save-data message
- if the profile is released while the player is still connected, kick to prevent session-lock corruption
- release the profile cleanly on `PlayerRemoving`

- [ ] **Step 6: Save slot through `SaveSlotSerializer`**

Replace current raw table writes with serializer output.

- [ ] **Step 7: Add `InventoryService.HydrateInventory(player, savedInventory, savedDocuments)`**

This step should be implemented before load orchestration so save restore is atomic and named.

- [ ] **Step 8: Add `WeaponService.LoadPlayerState(player, savedWeaponState)` verification pass**

Confirm this API can be reused without side effects for slot hydration.

- [ ] **Step 9: Split runtime hydration into explicit orchestration steps**

In `SaveService.luau`:
- hydrate player state and vitals through `PlayerStateService`
- restore saved progression flags through the authoritative runtime state service before objective/UI refresh
- hydrate inventory/documents through `InventoryService.HydrateInventory`
- hydrate weapon runtime through `WeaponService.LoadPlayerState`
- restore current objective and checkpoint fields after service hydration, not before

- [ ] **Step 10: Update slot summaries in `LoadGame.luau`**

Display real:
- last updated
- location label
- empty vs occupied state

- [ ] **Step 11: Manual verification**

In Studio:
0. enable Studio API access / DataStore access for persistence testing
1. progress the slice
2. save to slot 1
3. change inventory/objective state
4. load slot 1
5. confirm restored state matches saved run
6. stop playtest and restart
7. confirm slot summary still exists

Expected:
- save survives session restart
- inventory/objective/documents restore coherently

- [ ] **Step 12: Commit**

```bash
git add src/server/services/SaveService.luau src/server/services/InventoryService.luau src/server/services/PlayerStateService.luau src/server/services/WeaponService.luau src/client/components/screens/LoadGame.luau src/shared/types/SaveTypes.luau wally.toml
git commit -m "feat: persist save slots with profileservice"
```

## Chunk 4: Documents and Files Reader

### Task 8: Define document IDs and replicated registry

**Files:**
- Create: `src/shared/constants/DocumentIds.luau`
- Create: `src/shared/types/DocumentTypes.luau`
- Create: `src/shared/data/DocumentRegistry.luau`

- [ ] **Step 1: Add shared document IDs**

Start with:
- `DOC_MAINTENANCE_NOTE`
- `DOC_STALKER_WARNING`
- `DOC_EXIT_MEMO`

- [ ] **Step 2: Add shared document payload type**

Include:
- `DocumentId`
- `Title`
- `Body`
- `Category`
- `Subtitle`
- `LocationLabel`

- [ ] **Step 3: Add replicated registry text**

Each entry should include:
- title
- readable body text
- optional subtitle/location

- [ ] **Step 4: Run build validation**

Run:

```bash
rojo build -o "Horror Game.rbxlx"
```

Expected:
- build succeeds

- [ ] **Step 5: Commit**

```bash
git add src/shared/constants/DocumentIds.luau src/shared/types/DocumentTypes.luau src/shared/data/DocumentRegistry.luau
git commit -m "feat: add document registry and shared types"
```

### Task 9: Make documents collectible, savable, and readable

**Files:**
- Create: `src/client/controllers/DocumentController.luau`
- Create: `src/client/components/ui/Documents/DocumentReader.luau`
- Modify: `src/server/services/InventoryService.luau`
- Modify: `src/server/services/InteractionService.luau`
- Modify: `src/server/services/SaveService.luau`
- Modify: `src/client/controllers/InventoryController.luau`
- Modify: `src/client/controllers/RuntimeStateController.luau`
- Modify: `src/client/components/ui/Inventory/InventoryScreen.luau`
- Modify: `src/server/services/ProceduralTestWorldService.luau`
- Modify: `src/shared/data/DocumentRegistry.luau`

- [ ] **Step 1: Add document items to inventory schema**

Each document item should carry:
- `DocumentId`
- `Category = "document"`

- [ ] **Step 2: Add a real document pickup in procedural world**

Use world attributes like:
- `GrantedItemId`
- `GrantedDocumentId`
- `PromptText = "Read note"`

- [ ] **Step 3: Persist collected documents in save payload**

Do not rely only on slot inventory positions. Save the collected document list explicitly.

- [ ] **Step 4: Add explicit document hydration on slot load**

On load:
- restore collected document IDs back into inventory/runtime state
- repopulate the `FILES` tab source before the inventory UI opens

- [ ] **Step 5: Add data exposure path before reader UI**

Because `DocumentReader` is client-side:
- use `src/shared/data/DocumentRegistry.luau` as the replicated document source
- do not require a client read from `server/data`

- [ ] **Step 6: Add `DocumentController` open/close API**

Required API:

```lua
function DocumentController.OpenDocument(documentId: string)
function DocumentController.CloseDocument()
function DocumentController.GetReaderState()
function DocumentController.Subscribe(listener)
```

- [ ] **Step 7: Define ownership between `DocumentController` and `RuntimeStateController`**

Use:
- `DocumentController` for local open/close reader state
- `RuntimeStateController` for the collected document list that survives save/load and feeds UI

- [ ] **Step 8: Add exact registry lookup path**

When a document entry is selected:
- `InventoryController` or `DocumentController` resolves `DocumentId`
- it looks up the payload from `DocumentRegistry`
- `DocumentReader` receives resolved title/body/subtitle/location data, not raw inventory data

- [ ] **Step 9: Create `DocumentReader.luau`**

Show:
- title
- subtitle/location if present
- scrollable body
- close hint matching existing horror UI

- [ ] **Step 10: Wire `FILES` tab to open the reader**

In `InventoryScreen.luau`:
- clicking a document entry opens `DocumentReader`
- selected file name highlights
- empty state remains honest when none are collected

- [ ] **Step 11: Manual verification**

In Studio:
1. collect one document
2. open inventory with `B`
3. go to `FILES`
4. open the document reader
5. save the game
6. reload the slot
7. confirm file remains collected and readable

Expected:
- files tab is no longer decorative
- documents survive save/load

- [ ] **Step 12: Commit**

```bash
git add src/client/controllers/DocumentController.luau src/client/components/ui/Documents/DocumentReader.luau src/server/services/InventoryService.luau src/server/services/InteractionService.luau src/server/services/SaveService.luau src/client/controllers/InventoryController.luau src/client/controllers/RuntimeStateController.luau src/client/components/ui/Inventory/InventoryScreen.luau src/server/services/ProceduralTestWorldService.luau src/shared/data/DocumentRegistry.luau
git commit -m "feat: add collectible and readable documents"
```

### Task 10: Document the new validation flow

**Files:**
- Modify: `README.md`
- Modify: `AGENTS.md`

- [ ] **Step 1: Update README verification section**

Document manual checks for:
- files tab population
- document reader open/close
- post-load restore of collected files

- [ ] **Step 2: Update contributor guide**

Add short rules:
- document text should live in `DocumentRegistry.luau`, not inline UI code
- `FILES` tab changes must be verified with a collected document and a post-load restore check

- [ ] **Step 3: Run final validation**

Run:

```bash
rojo build -o "Horror Game.rbxlx"
```

Expected:
- build succeeds after all chunks

- [ ] **Step 4: Commit**

```bash
git add README.md AGENTS.md
git commit -m "docs: document files validation flow"
```

## Manual Test Script

1. Start the game in Studio.
2. Progress the slice until the threat is released.
3. Confirm the threat patrols or chases and can kill the player.
4. Confirm the death overlay appears cleanly.
5. Test fire/reload with and without authored viewmodel tracks present.
6. Use the save point to open save management and save to a slot.
7. Stop and restart Studio play mode, then confirm the save summary still exists.
8. Load the saved slot and confirm objective, inventory, weapon ammo, and files restore.
9. Collect a document, open it in `FILES`, and confirm the reader works.
10. Save and reload again to confirm the document remains collected.

## Out of Scope

- advanced combat systems beyond current handgun loop
- multiple enemy archetypes
- fully authored enemy animation sets
- replacing ProfileService with another package during this plan
- map system implementation beyond current placeholder
- full narrative content pass for all documents

## Handoff

Plan complete and saved to `docs/superpowers/plans/2026-03-14-threat-animation-persistence-documents.md`. Ready to execute?
