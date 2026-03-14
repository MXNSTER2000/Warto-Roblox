# Horror Game Vertical Slice Implementation Plan

> **For agentic workers:** REQUIRED: Use superpowers:subagent-driven-development (if subagents available) or superpowers:executing-plans to implement this plan. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a playable survival horror vertical slice with real player state, interactions, inventory progression, one threat, and save/load wired into the existing Roblox React UI.

**Architecture:** Keep Roblox gameplay authority on the server and treat the current client UI as a presentation layer. Add shared contracts first, then server services, then client integration, then world wiring, and only then add persistence and polish.

**Tech Stack:** Luau, Roblox, Rojo, Wally, React Lua, React Roblox, ProfileService, Selene

---

## Current Status

The repo now has a working prototype handgun loop on top of the vertical slice baseline. Completed or in-progress combat milestones include:

- completed: handgun input, server ammo authority, HUD ammo readout, ammo pickups, and procedural targets
- completed: target damage routing through `ProceduralTargetService`
- completed: local fire/reload feedback controller and viewmodel kick/reload dip hooks
- completed: weapon runtime serialization and in-memory slot save/load wiring
- remaining polish: stronger Studio verification of save/load UI flow and future threat combat reactions

## Scope Check

This spec spans multiple subsystems: networking, player state, interactions, inventory, objectives, enemy logic, persistence, and UI integration. That is large, but still acceptable as one vertical-slice plan because every subsystem contributes directly to one playable end-to-end slice. Do not expand beyond the slice described here.

## Implementation Rules

- Prefer DRY and YAGNI over speculative systems.
- Keep services focused and small.
- Do not rewrite the existing menu/UI style unless needed for data integration.
- Add automated tests where feasible and use manual Studio validation for world interactions.
- Commit after each task or subtask-sized milestone.
- Use existing files as anchors:
  - `src/client/init.client.luau`
  - `src/client/components/screens/MainMenu.luau`
  - `src/client/components/screens/HUD.luau`
  - `src/client/components/ui/Inventory/InventoryScreen.luau`
  - `src/shared/types/InventoryTypes.luau`
  - `src/server/init.server.luau`

## Vertical Slice Definition

The slice is complete when:

1. A player starts a new game from the existing menu.
2. The player spawns into a small level.
3. The player finds a flashlight or equivalent first progression item.
4. The player uses the inventory and item interactions to unlock a path.
5. The player completes a multi-step objective chain.
6. The player triggers one enemy or threat sequence.
7. The player can die or escape.
8. The progress can be saved and loaded from a slot.

## File Structure Map

### Existing files to modify

- Modify: `src/server/init.server.luau`
  - Replace placeholder server boot with service startup
- Modify: `src/client/init.client.luau`
  - Start additional client runtime controllers for state and interactions
- Modify: `src/client/components/screens/HUD.luau`
  - Replace mock state with replicated runtime state
- Modify: `src/client/components/screens/MainMenu.luau`
  - Connect new game and load flow to real runtime state
- Modify: `src/client/components/screens/LoadGame.luau`
  - Replace placeholder slot content with replicated save slot data
- Modify: `src/client/components/ui/Inventory/InventoryScreen.luau`
  - Replace mock items and placeholder actions with live inventory operations
- Modify: `src/shared/types/InventoryTypes.luau`
  - Expand types if needed for server-backed usage
- Modify: `wally.toml`
  - Add testing dependency only if a test runner is introduced

### New shared files

- Create: `src/shared/network/RemoteNames.luau`
- Create: `src/shared/network/Remotes.luau`
- Create: `src/shared/constants/ItemIds.luau`
- Create: `src/shared/constants/ObjectiveIds.luau`
- Create: `src/shared/constants/GameFlags.luau`
- Create: `src/shared/types/PlayerStateTypes.luau`
- Create: `src/shared/types/ObjectiveTypes.luau`
- Create: `src/shared/types/InteractionTypes.luau`
- Create: `src/shared/types/SaveTypes.luau`

### New server files

- Create: `src/server/services/PlayerStateService.luau`
- Create: `src/server/services/InteractionService.luau`
- Create: `src/server/services/InventoryService.luau`
- Create: `src/server/services/ObjectiveService.luau`
- Create: `src/server/services/ThreatService.luau`
- Create: `src/server/services/SaveService.luau`
- Create: `src/server/services/ServiceRegistry.luau`

### New client files

- Create: `src/client/controllers/RuntimeStateController.luau`
- Create: `src/client/controllers/InteractionController.luau`
- Create: `src/client/controllers/InventoryController.luau`
- Create: `src/client/controllers/SaveSlotsController.luau`

### Optional test files

- Create: `src/shared/tests/PlayerStateService.spec.luau`
- Create: `src/shared/tests/InventoryRules.spec.luau`
- Create: `src/shared/tests/ObjectiveFlow.spec.luau`

If a proper test harness is not added in the first task, keep these as planned files and rely on Selene plus Studio validation.

## World Slice Design

Use one compact area with these spaces:

- Spawn room
- Main hallway
- Locked storage room
- Generator room
- Escape hall

Required interactables:

- Flashlight pickup
- Rusty key pickup
- Locked door
- Fuse pickup
- Generator switch
- One lore document
- One checkpoint
- One ending trigger

Required progression:

1. Find flashlight
2. Find key
3. Unlock storage
4. Get fuse
5. Restore power
6. Trigger threat
7. Escape

## Chunk 1: Foundation and Contracts

### Task 1: Establish Test and Validation Workflow

**Files:**
- Modify: `wally.toml`
- Create: `src/shared/tests/README.md`
- Create: `src/shared/tests/PlayerStateService.spec.luau`
- Test: `selene.toml`

- [ ] **Step 1: Decide testing approach**

Choose one of:
- add a Luau test dependency such as TestEZ via `wally.toml`
- or explicitly document that automated tests are deferred and manual verification plus `selene src` is the current baseline

Expected outcome:
- the repo has a clear test story before gameplay services expand

- [ ] **Step 2: If using automated tests, write the first failing test**

```lua
return function()
	describe("PlayerStateService", function()
		it("creates a default player state", function()
			local state = PlayerStateService.CreateDefaultState()
			expect(state.Health).to.equal(100)
			expect(state.CurrentObjectiveId).to.equal("OBJ_FIND_FLASHLIGHT")
		end)
	end)
end
```

- [ ] **Step 3: Run validation**

Run:

```bash
selene src
```

Expected:
- current files lint clean, or lint failures are listed and triaged before new services are added

- [ ] **Step 4: Document the testing workflow**

Add `src/shared/tests/README.md` with:
- how to run tests if added
- how to run lint
- required manual Studio checks if tests are deferred

- [ ] **Step 5: Commit**

```bash
git add wally.toml src/shared/tests/README.md src/shared/tests/PlayerStateService.spec.luau
git commit -m "test: establish gameplay service validation workflow"
```

### Task 2: Create Shared IDs, Types, and Remotes

**Files:**
- Create: `src/shared/network/RemoteNames.luau`
- Create: `src/shared/network/Remotes.luau`
- Create: `src/shared/constants/ItemIds.luau`
- Create: `src/shared/constants/ObjectiveIds.luau`
- Create: `src/shared/constants/GameFlags.luau`
- Create: `src/shared/types/PlayerStateTypes.luau`
- Create: `src/shared/types/ObjectiveTypes.luau`
- Create: `src/shared/types/InteractionTypes.luau`
- Create: `src/shared/types/SaveTypes.luau`
- Modify: `src/shared/types/InventoryTypes.luau`
- Test: `src/shared/tests/PlayerStateService.spec.luau`

- [ ] **Step 1: Write or update the failing type-level expectations**

If tests exist, extend the spec to assert required fields:

```lua
expect(state.Flags).never.to.equal(nil)
expect(state.Battery).to.equal(100)
```

- [ ] **Step 2: Create remote name constants**

`RemoteNames.luau` should define string constants for:
- `RequestInteract`
- `RequestMoveItem`
- `RequestRotateItem`
- `RequestUseItem`
- `RequestLoadSlot`
- `RequestSaveSlot`
- `RuntimeStateUpdated`
- `InventoryUpdated`
- `SaveSlotsUpdated`

- [ ] **Step 3: Create remote helper module**

`Remotes.luau` should:
- ensure a `Remotes` folder exists in `ReplicatedStorage`
- create or find `RemoteEvent` and `RemoteFunction` instances
- export typed accessors for server and client use

- [ ] **Step 4: Create constants and shared type modules**

Define exact IDs used by the slice:
- items: `ITEM_FLASHLIGHT`, `ITEM_RUSTY_KEY`, `ITEM_FUSE`, `ITEM_HERB`, `ITEM_NOTE_01`
- objectives: `OBJ_FIND_FLASHLIGHT`, `OBJ_FIND_KEY`, `OBJ_UNLOCK_STORAGE`, `OBJ_FIND_FUSE`, `OBJ_RESTORE_POWER`, `OBJ_ESCAPE`
- flags: `HasFlashlight`, `HasRustyKey`, `StorageUnlocked`, `HasFuse`, `PowerRestored`, `ThreatReleased`, `SliceCompleted`

- [ ] **Step 5: Expand inventory types only as needed**

Add optional fields if required:
- `Category`
- `IsKeyItem`
- `Metadata`

Do not add speculative fields unrelated to the slice.

- [ ] **Step 6: Run lint and tests**

Run:

```bash
selene src
```

If automated tests exist, also run the single spec command defined in the test README.

Expected:
- no syntax or lint errors in shared modules

- [ ] **Step 7: Commit**

```bash
git add src/shared/network src/shared/constants src/shared/types
git commit -m "feat: add shared runtime contracts for vertical slice"
```

### Task 3: Add Service Bootstrap and Registry

**Files:**
- Create: `src/server/services/ServiceRegistry.luau`
- Modify: `src/server/init.server.luau`
- Test: `src/shared/tests/PlayerStateService.spec.luau`

- [ ] **Step 1: Write the failing startup expectation**

If a test harness exists, add a simple service bootstrap expectation:

```lua
it("registers all required services", function()
	local services = ServiceRegistry.GetServiceNames()
	expect(services).to.contain("PlayerStateService")
	expect(services).to.contain("ObjectiveService")
end)
```

- [ ] **Step 2: Create `ServiceRegistry.luau`**

Responsibilities:
- register service modules
- initialize in deterministic order
- expose `Get(name)` to other services if needed

Required order:
1. Remotes
2. SaveService
3. PlayerStateService
4. InventoryService
5. ObjectiveService
6. InteractionService
7. ThreatService

- [ ] **Step 3: Replace placeholder server init**

`src/server/init.server.luau` should:
- require `ServiceRegistry`
- start services
- log concise service start confirmations
- fail loudly if a required service errors

- [ ] **Step 4: Run validation**

Run:

```bash
selene src
rojo build -o "Horror Game.rbxlx"
```

Expected:
- build succeeds
- no server bootstrap syntax issues

- [ ] **Step 5: Commit**

```bash
git add src/server/init.server.luau src/server/services/ServiceRegistry.luau
git commit -m "feat: bootstrap server runtime services"
```

## Chunk 2: Runtime State, HUD, and Interactions

### Task 4: Implement `PlayerStateService`

**Files:**
- Create: `src/server/services/PlayerStateService.luau`
- Modify: `src/shared/types/PlayerStateTypes.luau`
- Test: `src/shared/tests/PlayerStateService.spec.luau`

- [ ] **Step 1: Write the failing state tests**

Cover:
- default state values
- flag set and get
- partial updates do not wipe other fields

Example:

```lua
it("updates only provided fields", function()
	local state = PlayerStateService.CreateDefaultState()
	local updated = PlayerStateService.ApplyPatch(state, { Battery = 75 })
	expect(updated.Battery).to.equal(75)
	expect(updated.Health).to.equal(100)
end)
```

- [ ] **Step 2: Implement pure helpers first**

Add functions that are testable without Roblox player instances:
- `CreateDefaultState()`
- `ApplyPatch(state, patch)`
- `SetFlagInState(state, flagName, value)`

- [ ] **Step 3: Implement Roblox runtime behavior**

Add:
- `Init()`
- `GetState(player)`
- `UpdateState(player, patch)`
- `SetFlag(player, flagName, value)`
- `PushStateToClient(player)`

Behavior:
- state is created on `PlayerAdded`
- state is cleaned on `PlayerRemoving`
- runtime updates fire a `RuntimeStateUpdated` remote

- [ ] **Step 4: Run tests and lint**

Run:

```bash
selene src
```

If test harness exists, run the PlayerState spec only.

- [ ] **Step 5: Commit**

```bash
git add src/server/services/PlayerStateService.luau src/shared/types/PlayerStateTypes.luau src/shared/tests/PlayerStateService.spec.luau
git commit -m "feat: add authoritative player runtime state service"
```

### Task 5: Add Client Runtime State Bridge

**Files:**
- Create: `src/client/controllers/RuntimeStateController.luau`
- Modify: `src/client/init.client.luau`
- Modify: `src/client/components/screens/HUD.luau`
- Modify: `src/client/components/ui/Inventory/InventoryScreen.luau`
- Test: manual Studio verification

- [ ] **Step 1: Define the client controller contract**

`RuntimeStateController.luau` should:
- subscribe to `RuntimeStateUpdated`
- store latest replicated state locally
- expose `GetState()`
- expose a way for UI to subscribe or poll safely

- [ ] **Step 2: Start the controller in client init**

Modify `src/client/init.client.luau` so `RuntimeStateController.Start()` runs before UI relies on live state.

- [ ] **Step 3: Replace HUD mock values**

In `src/client/components/screens/HUD.luau`, replace hardcoded:
- `health`
- `stamina`
- `battery`
- `objective`

with values from `RuntimeStateController`.

- [ ] **Step 4: Replace inventory objective placeholder**

In `InventoryScreen`, replace `"Head to the attic"` with objective text from runtime state.

- [ ] **Step 5: Manually verify in Studio**

Run:

```bash
rojo serve
```

Expected manual checks:
- HUD renders without errors
- objective text is no longer hardcoded
- opening inventory shows the same live objective

- [ ] **Step 6: Commit**

```bash
git add src/client/init.client.luau src/client/controllers/RuntimeStateController.luau src/client/components/screens/HUD.luau src/client/components/ui/Inventory/InventoryScreen.luau
git commit -m "feat: wire live runtime state into hud and inventory"
```

### Task 6: Implement Objective Definitions and `ObjectiveService`

**Files:**
- Create: `src/server/services/ObjectiveService.luau`
- Modify: `src/shared/types/ObjectiveTypes.luau`
- Modify: `src/shared/constants/ObjectiveIds.luau`
- Test: `src/shared/tests/ObjectiveFlow.spec.luau`

- [ ] **Step 1: Write the failing objective flow tests**

Cover:
- default objective is `OBJ_FIND_FLASHLIGHT`
- advancing after the expected event
- refusing invalid progression

Example:

```lua
it("advances to unlock storage after key pickup", function()
	local nextObjectiveId = ObjectiveService.ResolveNextObjective("OBJ_FIND_KEY", "PickedUpRustyKey")
	expect(nextObjectiveId).to.equal("OBJ_UNLOCK_STORAGE")
end)
```

- [ ] **Step 2: Implement objective definitions**

Each objective should define:
- ID
- label
- description
- completion event
- next objective ID

- [ ] **Step 3: Implement service API**

Required:
- `Init()`
- `GetCurrentObjective(player)`
- `SetCurrentObjective(player, objectiveId)`
- `HandleEvent(player, eventName, payload)`
- `PushObjectiveState(player)`

- [ ] **Step 4: Integrate with `PlayerStateService`**

When objective changes:
- update `CurrentObjectiveId`
- update any relevant text or flags
- push state to client

- [ ] **Step 5: Run lint and tests**

Run:

```bash
selene src
```

If tests exist, run the objective spec.

- [ ] **Step 6: Commit**

```bash
git add src/server/services/ObjectiveService.luau src/shared/types/ObjectiveTypes.luau src/shared/constants/ObjectiveIds.luau src/shared/tests/ObjectiveFlow.spec.luau
git commit -m "feat: add objective progression service for vertical slice"
```

### Task 7: Implement World Interaction Pipeline

**Files:**
- Create: `src/server/services/InteractionService.luau`
- Create: `src/client/controllers/InteractionController.luau`
- Modify: `src/client/init.client.luau`
- Modify: `src/client/components/screens/HUD.luau`
- Modify: `src/shared/types/InteractionTypes.luau`
- Test: manual Studio verification

- [ ] **Step 1: Define the interaction payload shape**

`InteractionTypes.luau` should support:
- target instance path or identifier
- interaction type
- prompt text
- required item ID
- distance limit

- [ ] **Step 2: Implement client detection**

`InteractionController.luau` should:
- raycast from camera center or use a simple target check
- identify the nearest valid interactable
- push prompt state to HUD
- send `RequestInteract` when the player presses `E` or taps the mobile interact button

- [ ] **Step 3: Implement server validation**

`InteractionService.luau` should:
- reject invalid or distant targets
- validate objective gates
- validate required items
- execute interaction effects

- [ ] **Step 4: Wire HUD prompt visibility**

Replace the hidden static prompt with live prompt text and visibility.

- [ ] **Step 5: Manual Studio verification**

Expected:
- standing near a test door or pickup shows a prompt
- pressing interact triggers a server-validated action
- invalid interactions fail cleanly

- [ ] **Step 6: Commit**

```bash
git add src/server/services/InteractionService.luau src/client/controllers/InteractionController.luau src/client/init.client.luau src/client/components/screens/HUD.luau src/shared/types/InteractionTypes.luau
git commit -m "feat: add client-server interaction pipeline"
```

## Chunk 3: Inventory, Threat, Persistence, and Final Wiring

### Task 8: Implement `InventoryService` and Live Inventory Replication

**Files:**
- Create: `src/server/services/InventoryService.luau`
- Create: `src/client/controllers/InventoryController.luau`
- Modify: `src/client/init.client.luau`
- Modify: `src/client/components/ui/Inventory/InventoryScreen.luau`
- Modify: `src/shared/types/InventoryTypes.luau`
- Test: `src/shared/tests/InventoryRules.spec.luau`

- [ ] **Step 1: Write failing inventory rules tests**

Cover:
- item add
- item move within bounds
- collision rejection
- rotation update
- item use removal or state effect

Example:

```lua
it("rejects an item move that collides with another item", function()
	local ok = InventoryService.CanMoveItem(items, "ITEM_FUSE", 1, 1, 0, config)
	expect(ok).to.equal(false)
end)
```

- [ ] **Step 2: Implement pure inventory rules**

Create pure helper logic first:
- bounds check
- collision check
- rotate dimensions
- add and remove rules

- [ ] **Step 3: Implement service runtime behavior**

Add:
- `CreateDefaultInventory()`
- `GetInventory(player)`
- `AddItem(player, itemData)`
- `MoveItem(player, itemId, newX, newY)`
- `RotateItem(player, itemId)`
- `UseItem(player, itemId)`
- `PushInventory(player)`

- [ ] **Step 4: Implement client controller**

`InventoryController.luau` should:
- subscribe to `InventoryUpdated`
- expose current inventory to UI
- send move, rotate, and use requests

- [ ] **Step 5: Refactor `InventoryScreen`**

Replace:
- local mock item state
- `print("Use" ...)`
- `print("Discard" ...)`
- `print("Inspect" ...)`

with real controller calls and replicated data.

- [ ] **Step 6: Integrate with objective events**

When player gets:
- flashlight
- key
- fuse

notify `ObjectiveService`.

- [ ] **Step 7: Run lint and tests**

Run:

```bash
selene src
```

If tests exist, run the inventory rules spec.

- [ ] **Step 8: Commit**

```bash
git add src/server/services/InventoryService.luau src/client/controllers/InventoryController.luau src/client/init.client.luau src/client/components/ui/Inventory/InventoryScreen.luau src/shared/types/InventoryTypes.luau src/shared/tests/InventoryRules.spec.luau
git commit -m "feat: back inventory ui with server-authoritative state"
```

### Task 9: Build the Vertical Slice Progression Chain

**Files:**
- Modify: `src/server/services/InteractionService.luau`
- Modify: `src/server/services/ObjectiveService.luau`
- Modify: `src/server/services/InventoryService.luau`
- Modify: `src/shared/constants/GameFlags.luau`
- Test: manual Studio verification

- [ ] **Step 1: Encode the exact progression events**

Required event names:
- `PickedUpFlashlight`
- `PickedUpRustyKey`
- `UnlockedStorageDoor`
- `PickedUpFuse`
- `RestoredPower`
- `ReachedEscapeTrigger`

- [ ] **Step 2: Wire event sources**

Source mapping:
- pickup interactions emit pickup events
- key door interaction emits unlock event
- generator interaction emits restore power event
- ending trigger emits escape event

- [ ] **Step 3: Gate progression with flags**

The player must not:
- open the storage door without the key
- restore power without the fuse
- finish the slice before the threat release moment

- [ ] **Step 4: Studio verification**

Expected:
- objective text changes in the right order
- skipping steps is prevented
- all step transitions are visible in HUD and inventory overlay

- [ ] **Step 5: Commit**

```bash
git add src/server/services/InteractionService.luau src/server/services/ObjectiveService.luau src/server/services/InventoryService.luau src/shared/constants/GameFlags.luau
git commit -m "feat: wire vertical slice progression chain"
```

### Task 10: Add `ThreatService` and Fail State

**Files:**
- Create: `src/server/services/ThreatService.luau`
- Modify: `src/server/services/PlayerStateService.luau`
- Modify: `src/server/services/ObjectiveService.luau`
- Modify: `src/client/components/screens/HUD.luau`
- Test: manual Studio verification

- [ ] **Step 1: Define the minimal threat state machine**

Supported states:
- `Dormant`
- `Patrol`
- `Chase`
- `Attack`
- `Reset`

- [ ] **Step 2: Implement activation trigger**

The threat should remain dormant until:
- power is restored
- or another explicit vertical-slice trigger is reached

- [ ] **Step 3: Implement player damage or death**

When attack lands:
- update player state health
- set `IsDead` if health reaches zero
- trigger retry or fail UI path

- [ ] **Step 4: Surface fail state in UI**

Do minimal UI work:
- show death or fail overlay
- allow retry or return to menu

- [ ] **Step 5: Manual Studio verification**

Expected:
- threat activates at the correct time
- player can be chased
- player can fail

- [ ] **Step 6: Commit**

```bash
git add src/server/services/ThreatService.luau src/server/services/PlayerStateService.luau src/server/services/ObjectiveService.luau src/client/components/screens/HUD.luau
git commit -m "feat: add vertical slice threat and fail state"
```

### Task 11: Implement `SaveService` and Real Load Slots

**Files:**
- Create: `src/server/services/SaveService.luau`
- Create: `src/client/controllers/SaveSlotsController.luau`
- Modify: `src/client/init.client.luau`
- Modify: `src/client/components/screens/LoadGame.luau`
- Modify: `src/client/components/screens/MainMenu.luau`
- Create: `src/shared/types/SaveTypes.luau`
- Test: manual Studio verification

- [ ] **Step 1: Define save payload**

Persist only slice-relevant data:
- slot ID
- objective ID
- flags
- inventory
- checkpoint ID
- battery
- health
- collected documents

- [ ] **Step 2: Implement `SaveService` with ProfileService**

Required behavior:
- load on slot select
- default slot creation
- save on important milestones
- release profile on player exit

- [ ] **Step 3: Implement client save-slot controller**

`SaveSlotsController.luau` should:
- receive slot metadata
- expose slot list to `LoadGame`
- trigger load requests

- [ ] **Step 4: Replace load menu placeholders**

`LoadGame.luau` should show:
- empty slot
- location label
- last played timestamp if available

- [ ] **Step 5: Wire menu actions**

`MainMenu.luau` should:
- keep `NEW GAME`
- make `LOAD GAME` call real slot flow
- allow retry or resume after save/load integration

- [ ] **Step 6: Manual Studio verification**

Expected:
- save slot metadata appears
- saving after progression updates the slot
- loading restores objective and inventory state

- [ ] **Step 7: Commit**

```bash
git add src/server/services/SaveService.luau src/client/controllers/SaveSlotsController.luau src/client/init.client.luau src/client/components/screens/LoadGame.luau src/client/components/screens/MainMenu.luau src/shared/types/SaveTypes.luau
git commit -m "feat: add save slots and persistence for vertical slice"
```

### Task 12: Final Slice Wiring, QA, and Cleanup

**Files:**
- Modify: `src/client/components/screens/HUD.luau`
- Modify: `src/client/components/ui/Inventory/InventoryScreen.luau`
- Modify: `src/client/components/screens/MainMenu.luau`
- Modify: `src/client/components/screens/LoadGame.luau`
- Modify: `README.md`
- Modify: `AGENTS.md`
- Test: full vertical-slice manual pass

- [ ] **Step 1: Remove leftover debug placeholders**

Clean up:
- debug overlay if no longer needed
- placeholder objective text
- static interaction prompt text
- fake save slot labels

- [ ] **Step 2: Update docs**

Update `README.md` and `AGENTS.md` with:
- new gameplay service architecture
- required run commands
- how to validate the slice

- [ ] **Step 3: Run final validation commands**

Run:

```bash
selene src
rojo build -o "Horror Game.rbxlx"
```

Then run:

```bash
rojo serve
```

Manual verification checklist:
- New game starts correctly
- objective chain progresses in order
- inventory updates live
- interact prompts are correct
- threat activates and can kill player
- save/load restores the slice state

- [ ] **Step 4: Final commit**

```bash
git add README.md AGENTS.md src
git commit -m "feat: complete playable survival horror vertical slice"
```

## Review Notes for Plan Executors

- Keep each service under control. If one file becomes too large, split helpers into adjacent modules rather than expanding a monolith.
- Prefer pure functions for inventory rules and objective transition logic so they can be tested without full Roblox runtime.
- Do not add combat, crafting, procedural level generation, or multiple enemy types in this plan.
- Do not expand the save schema beyond what the slice needs.
- If world-building assets are missing, stub with simple parts and attributes first, then replace with final assets later.

## Recommended Execution Order

1. Task 1
2. Task 2
3. Task 3
4. Task 4
5. Task 5
6. Task 6
7. Task 7
8. Task 8
9. Task 9
10. Task 10
11. Task 11
12. Task 12

## Commands Reference

Setup:

```bash
rokit install
wally install
```

Build:

```bash
rojo build -o "Horror Game.rbxlx"
```

Live sync:

```bash
rojo serve
```

Lint:

```bash
selene src
```

## Handoff

Plan complete and saved to `IMPLEMENTATION_PLAN.md`. Ready to execute?
