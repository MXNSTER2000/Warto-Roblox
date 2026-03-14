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
- Create: `src/server/data/DocumentRegistry.luau`
  - document title/body metadata keyed by `DocumentIds`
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

- [ ] **Step 6: Run the pure spec manually**

Run:

```bash
rojo build -o "Horror Game.rbxlx"
```

Expected:
- build succeeds
- spec file is syntactically valid and ready for later runner integration

- [ ] **Step 7: Commit**

```bash
git add src/shared/utils/ThreatRules.luau src/shared/types/ThreatTypes.luau src/shared/constants/ThreatIds.luau src/shared/tests/ThreatRules.spec.luau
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
- Modify: `src/server/services/ObjectiveService.luau`
- Modify: `src/client/controllers/RuntimeStateController.luau`
- Modify: `src/client/components/screens/HUD.luau`

- [ ] **Step 1: Add resettable runtime fields to player state**

Add:
- `IsDead`
- `LastCheckpointId`
- `DeathReason`

- [ ] **Step 2: Add `PlayerStateService.ResetForRetry(player)`**

Reset:
- health/stamina/battery to current slice defaults
- `IsDead = false`
- clear active prompt

- [ ] **Step 3: Add fail-state awareness to `ObjectiveService.luau`**

If player dies:
- keep objective chain intact
- do not mark slice complete

- [ ] **Step 4: Add death overlay in `HUD.luau`**

Show:
- `YOU DIED`
- small hint to load or retry

- [ ] **Step 5: Manual verification**

In Studio:
1. trigger enemy damage until death
2. confirm HUD overlays fail state cleanly
3. open save management or retry path after death

Expected:
- fail state is readable
- no normal HUD clutter sits on top of death overlay

- [ ] **Step 6: Commit**

```bash
git add src/server/services/PlayerStateService.luau src/server/services/ObjectiveService.luau src/client/controllers/RuntimeStateController.luau src/client/components/screens/HUD.luau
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

- [ ] **Step 1: Audit existing viewmodel asset expectations**

Confirm the viewmodel can contain:
- `Animation` instances named for weapon actions
- `Animator`
- optional `Muzzle` part

- [ ] **Step 2: Add authored action loader**

In `ViewmodelController.luau`, load named tracks into a table keyed by track name.

- [ ] **Step 3: Add `PlayWeaponAction(actionName)`**

Behavior:
- resolve authored track using `WeaponAnimationConfig`
- if found, play it
- if not found, keep existing procedural path

- [ ] **Step 4: Call authored fire/reload from `WeaponFeedbackController.luau`**

Exact behavior:
- fire: play authored action first, keep procedural kick as additive enhancement
- reload: play authored reload first, keep reload dip lighter than today

- [ ] **Step 5: Add one timing guard**

Do not let repeated fire restart the same authored track every frame if semiauto spam is too fast. Clamp restart logic to a short threshold.

- [ ] **Step 6: Manual verification**

In Studio:
1. test with no authored tracks
2. confirm procedural fallback still works
3. add one fire animation to the viewmodel asset
4. confirm authored track plays and recoil still layers on top
5. test reload once

Expected:
- authored animation is optional, not required
- fallback path remains intact

- [ ] **Step 7: Commit**

```bash
git add src/client/controllers/ViewmodelController.luau src/client/controllers/WeaponFeedbackController.luau
git commit -m "feat: bridge authored weapon animations into viewmodel runtime"
```

## Chunk 3: Real Save Persistence

### Task 6: Add a pure serializer so save logic is testable

**Files:**
- Create: `src/shared/utils/SaveSlotSerializer.luau`
- Create: `src/shared/tests/SaveSlotSerializer.spec.luau`

- [ ] **Step 1: Write failing serializer spec**

```lua
return {
	{
		name = "serializer keeps objective flags inventory and documents",
		run = function(Serializer)
			local payload = Serializer.serialize({
				CurrentObjectiveId = "OBJ_GET_FUSE",
				Flags = { PowerRestored = true },
				Inventory = { { Id = "DOC_TEST" } },
				Documents = { "DOC_TEST" },
			})
			assert(payload.CurrentObjectiveId == "OBJ_GET_FUSE")
			assert(payload.Flags.PowerRestored == true)
			assert(payload.Documents[1] == "DOC_TEST")
		end,
	},
}
```

- [ ] **Step 2: Implement minimal serializer**

Include:
- objective ID
- flags
- inventory items
- weapon payload
- battery/health
- collected documents
- checkpoint ID

- [ ] **Step 3: Run build validation**

Run:

```bash
rojo build -o "Horror Game.rbxlx"
```

Expected:
- build succeeds

- [ ] **Step 4: Commit**

```bash
git add src/shared/utils/SaveSlotSerializer.luau src/shared/tests/SaveSlotSerializer.spec.luau
git commit -m "test: add save slot serializer coverage"
```

### Task 7: Replace in-memory slots with ProfileService-backed data

**Files:**
- Modify: `src/server/services/SaveService.luau`
- Modify: `src/server/services/InventoryService.luau`
- Modify: `src/server/services/PlayerStateService.luau`
- Modify: `src/client/components/screens/LoadGame.luau`

- [ ] **Step 1: Add profile template inside `SaveService.luau`**

Include three slots:
- `slot_1`
- `slot_2`
- `slot_3`

Each slot stores:
- serialized payload
- location label
- last updated timestamp

- [ ] **Step 2: Initialize ProfileService session on player join**

On join:
- load profile
- reconcile defaults
- cache profile by user ID

- [ ] **Step 3: Save slot through `SaveSlotSerializer`**

Replace current raw table writes with serializer output.

- [ ] **Step 4: Load slot back into runtime**

Restore:
- player state
- inventory contents
- weapon runtime state
- collected documents
- current objective

- [ ] **Step 5: Update slot summaries in `LoadGame.luau`**

Display real:
- last updated
- location label
- empty vs occupied state

- [ ] **Step 6: Add safe profile release on player leave**

Do not leave profile locks hanging after disconnect.

- [ ] **Step 7: Manual verification**

In Studio:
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

- [ ] **Step 8: Commit**

```bash
git add src/server/services/SaveService.luau src/server/services/InventoryService.luau src/server/services/PlayerStateService.luau src/client/components/screens/LoadGame.luau
git commit -m "feat: persist save slots with profileservice"
```

## Chunk 4: Documents and Files Reader

### Task 8: Define document IDs and registry

**Files:**
- Create: `src/shared/constants/DocumentIds.luau`
- Create: `src/shared/types/DocumentTypes.luau`
- Create: `src/server/data/DocumentRegistry.luau`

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

- [ ] **Step 3: Add server registry text**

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
git add src/shared/constants/DocumentIds.luau src/shared/types/DocumentTypes.luau src/server/data/DocumentRegistry.luau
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
- Modify: `src/client/components/ui/Inventory/InventoryScreen.luau`
- Modify: `src/server/services/ProceduralTestWorldService.luau`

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

- [ ] **Step 4: Add `DocumentController` open/close API**

Required API:

```lua
function DocumentController.OpenDocument(documentId: string)
function DocumentController.CloseDocument()
function DocumentController.GetReaderState()
function DocumentController.Subscribe(listener)
```

- [ ] **Step 5: Create `DocumentReader.luau`**

Show:
- title
- subtitle/location if present
- scrollable body
- close hint matching existing horror UI

- [ ] **Step 6: Wire `FILES` tab to open the reader**

In `InventoryScreen.luau`:
- clicking a document entry opens `DocumentReader`
- selected file name highlights
- empty state remains honest when none are collected

- [ ] **Step 7: Manual verification**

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

- [ ] **Step 8: Commit**

```bash
git add src/client/controllers/DocumentController.luau src/client/components/ui/Documents/DocumentReader.luau src/server/services/InventoryService.luau src/server/services/InteractionService.luau src/server/services/SaveService.luau src/client/controllers/InventoryController.luau src/client/components/ui/Inventory/InventoryScreen.luau src/server/services/ProceduralTestWorldService.luau
git commit -m "feat: add collectible and readable documents"
```

### Task 10: Document the new validation flow

**Files:**
- Modify: `README.md`
- Modify: `AGENTS.md`

- [ ] **Step 1: Update README verification section**

Document manual checks for:
- threat chase and death
- authored animation fallback
- persistent slot saves
- files tab and document reader

- [ ] **Step 2: Update contributor guide**

Add short rules:
- threat changes must be verified in Studio with the procedural stalker
- save changes must be verified across restart
- document text should live in `DocumentRegistry.luau`, not inline UI code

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
git commit -m "docs: document threat save and files validation flow"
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
