# Shoot and Weapon Feature Implementation Plan

> **For agentic workers:** REQUIRED: Use superpowers:subagent-driven-development (if subagents available) or superpowers:executing-plans to implement this plan. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add a playable firearm loop with equipping, aiming, firing, hit detection, ammo tracking, reload behavior, and visible feedback integrated into the current horror prototype.

**Architecture:** Keep weapon authority on the server and treat the client as input, animation, and feedback only. Reuse the existing aim flow in `MovementController` and `ViewmodelController`, then layer in weapon state, fire requests, hit validation, UI ammo display, and procedural test targets.

**Tech Stack:** Luau, Roblox, Rojo, Wally, React Lua, React Roblox

---

## Scope Check

This is one subsystem, not multiple unrelated features. The plan covers only a minimal handgun-style implementation for the current prototype. Do not include weapon swapping, multiple gun archetypes, ballistic simulation, attachments, recoil patterns, inventory magazines, or networked PvP in this iteration.

## Current Context

Relevant existing code:

- `src/client/controllers/MovementController.luau`
  - already binds RMB aim behavior
  - already creates a placeholder gun on character
- `src/client/controllers/ViewmodelController.luau`
  - already supports aim weighting and procedural first-person arms
- `src/client/components/screens/HUD.luau`
  - already renders equipment cluster and status UI
- `src/server/services/PlayerStateService.luau`
  - already replicates runtime state
- `src/server/services/InventoryService.luau`
  - already owns inventory state and item presence
- `src/server/services/ThreatService.luau`
  - currently empty and available to receive damage later

This means the first version of shooting should be built around:

1. a single equipped handgun
2. a single ammo pool
3. server-side fire validation
4. procedural dummy targets for testing
5. visible HUD + toast feedback

## Design Constraints

- DRY: one weapon state model, one fire request path, one validation path
- YAGNI: only handgun behavior now
- TDD where feasible: pure weapon math and ammo rules should be testable without Studio
- frequent commits after each task
- keep files focused, not giant controller files

## File Structure Map

### Existing files to modify

- Modify: `src/shared/network/RemoteNames.luau`
  - add weapon/fire/reload remote names
- Modify: `src/shared/network/Remotes.luau`
  - ensure weapon remotes exist
- Modify: `src/shared/types/PlayerStateTypes.luau`
  - include equipped weapon, current ammo, reserve ammo, reload state
- Modify: `src/shared/types/InventoryTypes.luau`
  - ensure weapon and ammo categories are explicit
- Modify: `src/shared/constants/ItemIds.luau`
  - add handgun and ammo IDs
- Modify: `src/client/controllers/MovementController.luau`
  - stop owning placeholder gun creation directly
- Modify: `src/client/controllers/ViewmodelController.luau`
  - add fire/reload viewmodel feedback hooks
- Modify: `src/client/components/screens/HUD.luau`
  - render weapon/ammo state and shooting feedback
- Modify: `src/server/services/PlayerStateService.luau`
  - replicate weapon state
- Modify: `src/server/services/InventoryService.luau`
  - support handgun and ammo items
- Modify: `src/server/services/ProceduralTestWorldService.luau`
  - spawn shooting test targets and ammo pickups
- Modify: `src/server/services/ThreatService.luau`
  - receive damage hooks or target damage integration

### New shared files

- Create: `src/shared/constants/WeaponIds.luau`
- Create: `src/shared/types/WeaponTypes.luau`

### New client files

- Create: `src/client/controllers/WeaponController.luau`
- Create: `src/client/controllers/WeaponViewController.luau`

### New server files

- Create: `src/server/services/WeaponService.luau`
- Create: `src/server/components/Targets/ProceduralTargetService.luau`

### Optional test files

- Create: `src/shared/tests/WeaponRules.spec.luau`
- Create: `src/shared/tests/FireValidation.spec.luau`

## Feature Definition

The minimal weapon loop is complete when:

1. Player owns a handgun item.
2. HUD shows active weapon and ammo.
3. RMB still aims.
4. LMB fires when a round is chambered/available.
5. Server validates shot requests.
6. Ammo decreases on fire.
7. Reload restores magazine ammo from reserve.
8. Shots hit procedural targets using server raycast.
9. Hit targets react visibly and can be destroyed or marked dead.
10. Toasts and UI communicate empty mag, reload, hit, and acquired ammo.

## Weapon Model for This Iteration

Only one weapon archetype:

- `WEAPON_HANDGUN`

Suggested properties:

- magazine size: 8
- reserve ammo start: 24
- fire mode: semi-auto
- reload time: 1.4 seconds
- effective range: 120 studs
- damage: 25
- fire cooldown: 0.18 seconds

Suggested items:

- `ITEM_HANDGUN`
- `ITEM_HANDGUN_AMMO`

## Chunk 1: Shared Contracts and Runtime State

### Task 1: Add Weapon IDs, Types, and Remote Contracts

**Files:**
- Create: `src/shared/constants/WeaponIds.luau`
- Create: `src/shared/types/WeaponTypes.luau`
- Modify: `src/shared/constants/ItemIds.luau`
- Modify: `src/shared/network/RemoteNames.luau`
- Modify: `src/shared/network/Remotes.luau`
- Modify: `src/shared/types/PlayerStateTypes.luau`
- Modify: `src/shared/types/InventoryTypes.luau`
- Test: `src/shared/tests/WeaponRules.spec.luau`

- [ ] **Step 1: Write the planned failing spec skeleton**

Create `src/shared/tests/WeaponRules.spec.luau` with placeholder expectations for:

```lua
-- Planned spec placeholder.
-- Expected cases:
-- 1. default handgun state starts with magazine + reserve values
-- 2. firing reduces magazine ammo by 1
-- 3. reload moves ammo from reserve into magazine
```

- [ ] **Step 2: Add weapon and ammo item IDs**

Extend `src/shared/constants/ItemIds.luau` with:
- `HANDGUN = "ITEM_HANDGUN"`
- `HANDGUN_AMMO = "ITEM_HANDGUN_AMMO"`

- [ ] **Step 3: Add weapon IDs**

Create `src/shared/constants/WeaponIds.luau` with:
- `HANDGUN = "WEAPON_HANDGUN"`

- [ ] **Step 4: Add weapon shared types**

Create `src/shared/types/WeaponTypes.luau` including:
- `WeaponDefinition`
- `EquippedWeaponState`
- `ShotRequest`
- `ShotResult`

Include fields:
- `WeaponId`
- `MagazineSize`
- `AmmoInMagazine`
- `ReserveAmmo`
- `ReloadDuration`
- `FireCooldown`
- `Range`
- `Damage`
- `IsReloading`
- `LastFireTime`

- [ ] **Step 5: Expand remote names**

Add to `src/shared/network/RemoteNames.luau`:
- `RequestFireWeapon`
- `RequestReloadWeapon`
- `WeaponStateUpdated`
- `WeaponHitConfirmed`

- [ ] **Step 6: Ensure remotes are created**

Update `src/shared/network/Remotes.luau` so the new weapon remotes are created automatically.

- [ ] **Step 7: Expand player runtime state**

Modify `src/shared/types/PlayerStateTypes.luau` to include:
- `EquippedWeaponId`
- `AmmoInMagazine`
- `ReserveAmmo`
- `IsReloading`

- [ ] **Step 8: Expand inventory item category support**

Ensure `InventoryTypes.InventoryItem` supports:
- `Category = "weapon" | "ammo" | "consumable" | "key" | "document" | "equipment"`

- [ ] **Step 9: Run validation**

Run:

```bash
rojo build -o "Horror Game.rbxlx"
```

Expected:
- build succeeds

- [ ] **Step 10: Commit**

```bash
git add src/shared/constants src/shared/network src/shared/types src/shared/tests/WeaponRules.spec.luau
git commit -m "feat: add shared weapon contracts and runtime state fields"
```

### Task 2: Add Weapon Runtime State to Player State Service

**Files:**
- Modify: `src/server/services/PlayerStateService.luau`
- Modify: `src/shared/types/PlayerStateTypes.luau`
- Test: `src/shared/tests/WeaponRules.spec.luau`

- [ ] **Step 1: Define default weapon runtime values**

Default expected state:
- `EquippedWeaponId = nil`
- `AmmoInMagazine = 0`
- `ReserveAmmo = 0`
- `IsReloading = false`

- [ ] **Step 2: Add update helpers**

Extend `PlayerStateService` with focused helpers:
- `SetEquippedWeapon(player, weaponId, ammoInMagazine, reserveAmmo)`
- `SetReloading(player, isReloading)`
- `SetAmmoState(player, ammoInMagazine, reserveAmmo)`

- [ ] **Step 3: Ensure runtime replication includes these fields**

Verify `PushStateToClient` sends full updated weapon state.

- [ ] **Step 4: Run validation**

Run:

```bash
rojo build -o "Horror Game.rbxlx"
```

Expected:
- client still mounts
- no runtime state serialization errors

- [ ] **Step 5: Commit**

```bash
git add src/server/services/PlayerStateService.luau src/shared/types/PlayerStateTypes.luau
git commit -m "feat: add weapon fields to replicated player runtime state"
```

## Chunk 2: Server-Authoritative Weapon Service

### Task 3: Implement Weapon Definitions and Ammo Rules

**Files:**
- Create: `src/server/services/WeaponService.luau`
- Create: `src/shared/types/WeaponTypes.luau`
- Test: `src/shared/tests/WeaponRules.spec.luau`

- [ ] **Step 1: Write the failing rules comments/examples**

Document expected pure behaviors in the spec placeholder:
- firing with ammo succeeds
- firing with empty mag fails
- reload transfers ammo correctly
- reload with no reserve fails

- [ ] **Step 2: Create weapon definition table**

In `WeaponService.luau`, define:

```lua
local WEAPON_DEFINITIONS = {
	WEAPON_HANDGUN = {
		MagazineSize = 8,
		ReloadDuration = 1.4,
		FireCooldown = 0.18,
		Range = 120,
		Damage = 25,
	},
}
```

- [ ] **Step 3: Implement pure rules helpers**

Add small pure helpers:
- `CanFire(state, now)`
- `CanReload(state, definition)`
- `ApplyFire(state, now)`
- `ApplyReload(state, definition)`

- [ ] **Step 4: Expose lookup helper**

Add:
- `GetWeaponDefinition(weaponId)`

- [ ] **Step 5: Run validation**

Run:

```bash
rojo build -o "Horror Game.rbxlx"
```

- [ ] **Step 6: Commit**

```bash
git add src/server/services/WeaponService.luau src/shared/types/WeaponTypes.luau
git commit -m "feat: add core weapon definitions and ammo rules"
```

### Task 4: Wire Equip State From Inventory

**Files:**
- Modify: `src/server/services/InventoryService.luau`
- Modify: `src/server/services/WeaponService.luau`
- Modify: `src/server/services/PlayerStateService.luau`
- Test: manual Studio verification

- [ ] **Step 1: Add handgun and ammo to inventory library**

Extend `InventoryService` item library with:
- handgun
- handgun ammo

- [ ] **Step 2: Ensure prototype players get the handgun**

For this prototype, default inventory should include:
- handgun
- handgun ammo reserve item or direct reserve ammo
- herb

- [ ] **Step 3: Set initial equipped weapon state**

On player initialization, if handgun is present:
- equip handgun automatically
- set `AmmoInMagazine = 8`
- set `ReserveAmmo = 24`

- [ ] **Step 4: Add ammo pickup support**

When `ITEM_HANDGUN_AMMO` is picked up:
- increase reserve ammo
- show toast `Acquired Handgun Ammo`

- [ ] **Step 5: Run manual verification**

Expected:
- player spawns with handgun state visible
- reserve ammo exists

- [ ] **Step 6: Commit**

```bash
git add src/server/services/InventoryService.luau src/server/services/WeaponService.luau src/server/services/PlayerStateService.luau
git commit -m "feat: initialize equipped handgun and reserve ammo"
```

### Task 5: Add Fire and Reload Request Handling

**Files:**
- Modify: `src/server/services/WeaponService.luau`
- Modify: `src/shared/network/RemoteNames.luau`
- Modify: `src/shared/network/Remotes.luau`
- Test: manual Studio verification

- [ ] **Step 1: Register fire and reload remotes**

Use:
- `RequestFireWeapon`
- `RequestReloadWeapon`
- `WeaponHitConfirmed`

- [ ] **Step 2: Implement `Init()` in `WeaponService`**

Connect:
- fire request event
- reload request event

- [ ] **Step 3: Implement fire validation**

Reject fire if:
- no equipped weapon
- reloading
- ammo empty
- fire cooldown not elapsed

- [ ] **Step 4: Implement reload validation**

Reject reload if:
- weapon not equipped
- already reloading
- magazine full
- reserve ammo empty

- [ ] **Step 5: Apply successful reload**

Use delayed completion:
- mark reloading true immediately
- after reload duration, fill mag from reserve
- mark reloading false

- [ ] **Step 6: Push runtime state and toast feedback**

Examples:
- `Reloading...`
- `Magazine empty`
- `Reload complete`

- [ ] **Step 7: Run validation**

Run:

```bash
rojo build -o "Horror Game.rbxlx"
```

- [ ] **Step 8: Commit**

```bash
git add src/server/services/WeaponService.luau src/shared/network/RemoteNames.luau src/shared/network/Remotes.luau
git commit -m "feat: add fire and reload request handling"
```

## Chunk 3: Client Input, Viewmodel Feedback, and HUD

### Task 6: Create Client Weapon Controller

**Files:**
- Create: `src/client/controllers/WeaponController.luau`
- Modify: `src/client/init.client.luau`
- Test: manual Studio verification

- [ ] **Step 1: Create controller skeleton**

Responsibilities:
- subscribe to runtime state weapon fields
- bind fire input
- bind reload input
- expose current weapon state to UI

- [ ] **Step 2: Bind inputs**

Use:
- `MouseButton1` for fire
- `R` for reload
- optional mobile fire button later

- [ ] **Step 3: Send fire/reload requests**

Fire:
- send camera origin
- send camera look vector
- send timestamp if needed

Reload:
- send simple reload request

- [ ] **Step 4: Start controller in client init**

Modify `src/client/init.client.luau` so `WeaponController.Start()` is called after runtime state is ready.

- [ ] **Step 5: Run manual verification**

Expected:
- clicking sends fire requests without client crashes
- `R` sends reload request

- [ ] **Step 6: Commit**

```bash
git add src/client/controllers/WeaponController.luau src/client/init.client.luau
git commit -m "feat: add client weapon input controller"
```

### Task 7: Add Viewmodel Fire and Reload Feedback

**Files:**
- Create: `src/client/controllers/WeaponViewController.luau`
- Modify: `src/client/controllers/ViewmodelController.luau`
- Modify: `src/client/controllers/MovementController.luau`
- Test: manual Studio verification

- [ ] **Step 1: Remove placeholder gun ownership from movement controller**

`MovementController` should not be responsible for weapon visuals long-term.

- [ ] **Step 2: Add fire feedback hooks to viewmodel**

Expose functions like:
- `PlayFireFeedback()`
- `PlayReloadFeedback()`

Minimal behavior:
- small kickback offset
- brief bob/recovery

- [ ] **Step 3: Add first-person procedural recoil**

Only minimal:
- camera punch is optional and small
- right arm/viewmodel shifts back briefly

- [ ] **Step 4: Add reload placeholder feedback**

Even without full animation:
- toast + arm dip
- lock firing during reload

- [ ] **Step 5: Wire client weapon controller to view feedback**

When fire is accepted locally:
- play fire feedback
When reload starts:
- play reload feedback

- [ ] **Step 6: Run manual verification**

Expected:
- weapon visibly reacts when fired
- reload visibly reacts

- [ ] **Step 7: Commit**

```bash
git add src/client/controllers/WeaponViewController.luau src/client/controllers/ViewmodelController.luau src/client/controllers/MovementController.luau
git commit -m "feat: add weapon view feedback and recoil hooks"
```

### Task 8: Add HUD Weapon and Ammo Display

**Files:**
- Modify: `src/client/components/screens/HUD.luau`
- Modify: `src/client/controllers/RuntimeStateController.luau`
- Test: manual Studio verification

- [ ] **Step 1: Decide minimal display**

Show:
- weapon label
- ammo in mag
- reserve ammo
- reload indicator

- [ ] **Step 2: Update equipment cluster**

Replace placeholder text-only weapon presentation with:
- `HANDGUN`
- `8 / 24`
- `RELOADING...` when active

- [ ] **Step 3: Add empty magazine feedback**

If player clicks empty:
- HUD should not silently fail
- show toast `Magazine empty`

- [ ] **Step 4: Keep UI horror-appropriate**

No arcade neon counters. Keep visual language aligned to the current HUD style.

- [ ] **Step 5: Run manual verification**

Expected:
- HUD ammo changes when firing
- ammo updates after reload

- [ ] **Step 6: Commit**

```bash
git add src/client/components/screens/HUD.luau src/client/controllers/RuntimeStateController.luau
git commit -m "feat: render handgun ammo and reload status in hud"
```

## Chunk 4: Hitscan Validation and Procedural Targets

### Task 9: Add Server Hitscan and Target Damage

**Files:**
- Modify: `src/server/services/WeaponService.luau`
- Modify: `src/server/services/ThreatService.luau`
- Create: `src/server/components/Targets/ProceduralTargetService.luau`
- Test: manual Studio verification

- [ ] **Step 1: Define shot payload**

Use:
- origin
- direction
- weapon ID

- [ ] **Step 2: Implement server raycast**

On approved fire request:
- raycast from camera origin along direction
- ignore shooter character
- clamp by weapon range

- [ ] **Step 3: Apply target damage**

For prototype targets:
- use attributes like `Health`
- decrement health
- destroy or mark target when health <= 0

- [ ] **Step 4: Add hit confirmation**

Send `WeaponHitConfirmed` to client with:
- hit position
- target type
- didKill boolean

- [ ] **Step 5: Prepare threat hook**

If later shooting should affect enemies, route damage through `ThreatService.ApplyDamage(target, damage)` if target is registered.

- [ ] **Step 6: Run manual verification**

Expected:
- firing at target changes target state
- hit confirmation arrives

- [ ] **Step 7: Commit**

```bash
git add src/server/services/WeaponService.luau src/server/services/ThreatService.luau src/server/components/Targets/ProceduralTargetService.luau
git commit -m "feat: add server hitscan validation and target damage"
```

### Task 10: Spawn Procedural Test Targets and Ammo Pickups

**Files:**
- Modify: `src/server/services/ProceduralTestWorldService.luau`
- Create: `src/server/components/Targets/ProceduralTargetService.luau`
- Test: manual Studio verification

- [ ] **Step 1: Add a few range targets**

Spawn:
- one close static target
- one medium target
- one durable target with more health

- [ ] **Step 2: Add ammo pickups**

Add interactables:
- `AmmoPickup01`
- `AmmoPickup02`

These should grant `ITEM_HANDGUN_AMMO`.

- [ ] **Step 3: Make target feedback obvious**

Minimal options:
- flash red on hit
- change color on death
- disappear on destruction

- [ ] **Step 4: Place targets near current procedural test strip**

Do not require a final level to test shooting.

- [ ] **Step 5: Run manual verification**

Expected:
- player can fire at targets immediately in prototype map
- ammo pickups increase reserve ammo

- [ ] **Step 6: Commit**

```bash
git add src/server/services/ProceduralTestWorldService.luau src/server/components/Targets/ProceduralTargetService.luau
git commit -m "feat: add procedural shooting targets and ammo pickups"
```

## Chunk 5: Polish, Failure Cases, and Documentation

### Task 11: Add Failure Feedback and Edge Cases

**Files:**
- Modify: `src/server/services/WeaponService.luau`
- Modify: `src/client/controllers/WeaponController.luau`
- Modify: `src/client/components/screens/HUD.luau`
- Test: manual Studio verification

- [ ] **Step 1: Handle edge cases**

Cover:
- firing while reloading
- reloading with full magazine
- reloading with zero reserve
- firing with no equipped handgun

- [ ] **Step 2: Add toasts**

Examples:
- `Reloading...`
- `Magazine full`
- `No reserve ammo`
- `No weapon equipped`

- [ ] **Step 3: Prevent input spam**

Client should avoid obvious spam, but server remains authoritative.

- [ ] **Step 4: Run manual verification**

Expected:
- all common failure cases produce readable feedback

- [ ] **Step 5: Commit**

```bash
git add src/server/services/WeaponService.luau src/client/controllers/WeaponController.luau src/client/components/screens/HUD.luau
git commit -m "feat: handle weapon edge cases and player feedback"
```

### Task 12: Update Docs and Validation Notes

**Files:**
- Modify: `README.md`
- Modify: `AGENTS.md`
- Modify: `IMPLEMENTATION_PLAN.md`
- Test: manual build validation

- [ ] **Step 1: Update repository docs**

Document:
- current weapon prototype scope
- fire/reload inputs
- procedural shooting test objects

- [ ] **Step 2: Update contributor guidance**

Mention affected files and validation flow:
- `rojo build -o "Horror Game.rbxlx"`
- `rojo serve`

- [ ] **Step 3: Run final validation**

Run:

```bash
rojo build -o "Horror Game.rbxlx"
```

Expected:
- build succeeds after full weapon integration

- [ ] **Step 4: Commit**

```bash
git add README.md AGENTS.md IMPLEMENTATION_PLAN.md
git commit -m "docs: document handgun and shooting prototype workflow"
```

## Manual Test Script

After implementation, verify in Studio:

1. Start game.
2. Confirm handgun state is visible in HUD.
3. Aim with RMB.
4. Fire with LMB.
5. Confirm ammo decreases.
6. Empty the magazine.
7. Confirm empty-mag feedback appears.
8. Reload with `R`.
9. Confirm ammo refills.
10. Shoot procedural targets.
11. Pick up handgun ammo.
12. Confirm reserve ammo increases.

## Out of Scope

- multiple weapons
- shotgun or melee
- enemy AI combat reactions beyond simple damage hooks
- weapon swapping wheel
- client-predicted bullets
- animation polish beyond placeholder recoil/reload feedback
- permanent persistence of weapon ammo in save system

## Handoff

Plan complete and saved to `docs/superpowers/plans/2026-03-14-shoot-and-weapon-feature.md`. Ready to execute?
