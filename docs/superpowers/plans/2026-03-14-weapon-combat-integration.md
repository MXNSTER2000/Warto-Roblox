# Weapon Combat Integration Implementation Plan

> **For agentic workers:** REQUIRED: Use superpowers:subagent-driven-development (if subagents available) or superpowers:executing-plans to implement this plan. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Turn the current handgun prototype into a usable survival-horror combat loop with proper feedback, enemy damage hooks, save-ready state boundaries, and documented test coverage.

**Architecture:** Keep combat authority on the server: `WeaponService` owns ammo, cooldowns, hitscan validation, and damage routing. The client should only collect input and render feedback through dedicated controllers and HUD/viewmodel layers. Build on the existing baseline instead of replacing it: preserve the current `PlayerStateService`, `InventoryService`, and procedural test world, then add focused modules for impact feedback and threat integration.

**Tech Stack:** Luau, Roblox, Rojo, Wally, React Lua, React Roblox

---

## Scope Check

This plan covers one subsystem: finishing the current handgun loop so it behaves like a real survival-horror weapon feature. It does not include multiple gun classes, PvP, advanced ballistics, melee, weapon swapping, or full animation authoring.

## Current Baseline

Already implemented in repo:

- server-authoritative handgun state in `src/server/services/WeaponService.luau`
- weapon fields replicated through `src/server/services/PlayerStateService.luau`
- client fire/reload input in `src/client/controllers/WeaponController.luau`
- handgun/ammo inventory support in `src/server/services/InventoryService.luau`
- procedural ammo pickups and static weapon targets in `src/server/services/ProceduralTestWorldService.luau`
- HUD ammo readout in `src/client/components/screens/HUD.luau`

Still missing or weak:

- no dedicated visual feedback layer for fire, reload, recoil, or hit flash
- no clean damage hook into `ThreatService`
- no save/load contract for weapon ammo state
- no automated weapon rule tests
- no updated docs that explain combat validation flow

## File Structure Map

### Existing files to modify

- Modify: `src/server/services/WeaponService.luau`
  - split pure weapon rules from request handling, add damage routing and clearer failure feedback
- Modify: `src/server/services/ThreatService.luau`
  - accept weapon damage requests for registered threats
- Modify: `src/server/services/SaveService.luau`
  - persist and restore weapon ammo/runtime state boundaries
- Modify: `src/server/services/ProceduralTestWorldService.luau`
  - swap simple part mutations for helper-based targets and a more readable test lane
- Modify: `src/server/services/ServiceRegistry.luau`
  - register procedural target service and preserve deterministic init order
- Modify: `src/server/services/PlayerStateService.luau`
  - expose small ammo/reload helpers instead of one catch-all weapon setter only
- Modify: `src/client/controllers/WeaponController.luau`
  - separate input handling from view feedback and prevent obvious client spam
- Modify: `src/client/controllers/ViewmodelController.luau`
  - add fire/reload feedback hooks
- Modify: `src/client/components/screens/HUD.luau`
  - improve ammo/readiness states and failure clarity
- Modify: `src/client/init.client.luau`
  - start any new weapon feedback controller
- Modify: `README.md`
  - document fire/reload flow and Studio test lane
- Modify: `IMPLEMENTATION_PLAN.md`
  - reflect completed baseline and new combat workstream

### New files

- Create: `src/shared/utils/WeaponRules.luau`
  - pure fire/reload math shared by tests and `WeaponService`
- Create: `src/shared/tests/WeaponRules.spec.luau`
  - pure rules coverage for fire/reload math and edge cases
- Create: `src/server/components/Targets/ProceduralTargetService.luau`
  - own creation, registration, hit flash, and death state for non-enemy targets
- Create: `src/client/controllers/WeaponFeedbackController.luau`
  - local-only muzzle flash, recoil kick, hit marker, and reload feedback orchestration

## Chunk 1: Stabilize Weapon Rules and Damage Routing

### Task 1: Add pure weapon rule coverage

**Files:**
- Create: `src/shared/utils/WeaponRules.luau`
- Create: `src/shared/tests/WeaponRules.spec.luau`
- Modify: `src/server/services/WeaponService.luau`

- [ ] **Step 1: Write the failing rule spec**

Create `src/shared/tests/WeaponRules.spec.luau` with these exact cases:

```lua
-- Expected cases:
-- 1. CanFire returns false when magazine is empty.
-- 2. ApplyFire reduces AmmoInMagazine by 1 and records LastFiredAt.
-- 3. CanReload returns false when reserve ammo is 0.
-- 4. ApplyReload fills up to MagazineSize and subtracts from ReserveAmmo.
-- 5. ApplyReload leaves extra reserve ammo untouched.
```

- [ ] **Step 2: Create a pure shared rules module**

Create `src/shared/utils/WeaponRules.luau` so the spec can require it directly:

```lua
local WeaponRules = {}

function WeaponRules.CanFire(state, weaponDefinition, now)
	return state.AmmoInMagazine > 0
		and state.IsReloading ~= true
		and (now - state.LastFiredAt) >= weaponDefinition.FireCooldown
end

function WeaponRules.ApplyFire(state, now)
	local nextState = table.clone(state)
	nextState.AmmoInMagazine -= 1
	nextState.LastFiredAt = now
	return nextState
end

return WeaponRules
```

- [ ] **Step 3: Add reload helpers to the same module**

In `src/shared/utils/WeaponRules.luau`, implement:

```lua
function WeaponRules.CanReload(state, weaponDefinition)
	return state.IsReloading ~= true
		and state.AmmoInMagazine < weaponDefinition.MagazineSize
		and state.ReserveAmmo > 0
end

function WeaponRules.ApplyReload(state, weaponDefinition)
	local nextState = table.clone(state)
	local missing = weaponDefinition.MagazineSize - nextState.AmmoInMagazine
	local transferred = math.min(missing, nextState.ReserveAmmo)
	nextState.AmmoInMagazine += transferred
	nextState.ReserveAmmo -= transferred
	return nextState
end
```

- [ ] **Step 4: Make weapon service consume the shared rules**

Update `src/server/services/WeaponService.luau` so `Fire()` and `Reload()` use `WeaponRules.CanFire`, `WeaponRules.ApplyFire`, `WeaponRules.CanReload`, and `WeaponRules.ApplyReload`. Do not duplicate ammo math inside request handlers.

- [ ] **Step 5: Stage executable test validation**

If a Luau test runner is available in-repo, run the spec directly. If no runner exists yet, document this explicitly at the top of `src/shared/tests/WeaponRules.spec.luau`:

```lua
-- This spec is staged for the future Luau test runner.
-- Validate behavior for now by requiring WeaponRules from Studio command bar or a temporary server script.
```

Expected:
- spec file is executable by a future runner because it targets `src/shared/utils/WeaponRules.luau`
- no step depends on inaccessible local functions

- [ ] **Step 6: Run build validation**

Run:

```bash
rojo build -o "Horror Game.rbxlx"
```

Expected:
- build succeeds

- [ ] **Step 7: Commit**

```bash
git add src/shared/utils/WeaponRules.luau src/shared/tests/WeaponRules.spec.luau src/server/services/WeaponService.luau
git commit -m "test: cover pure weapon fire and reload rules"
```

### Task 2: Route damage through target and threat boundaries

**Files:**
- Create: `src/server/components/Targets/ProceduralTargetService.luau`
- Modify: `src/server/services/WeaponService.luau`
- Modify: `src/server/services/ThreatService.luau`
- Modify: `src/server/services/ProceduralTestWorldService.luau`
- Modify: `src/server/services/ServiceRegistry.luau`

- [ ] **Step 1: Move procedural target behavior into its own helper**

Create `src/server/components/Targets/ProceduralTargetService.luau` with a focused API:

```lua
local ProceduralTargetService = {}

function ProceduralTargetService.CreateTarget(parent, config)
	-- create part, set Health, set WeaponTarget, set MaxHealth
end

function ProceduralTargetService.IsRegisteredTarget(instance)
	-- resolve a hit part or ancestor back to a registered target part
end

function ProceduralTargetService.ApplyDamage(targetPart, damage)
	-- decrement Health, flash red, mark destroyed or dead state
end

return ProceduralTargetService
```

- [ ] **Step 2: Make weapon service delegate target hits**

Replace direct target mutation in `src/server/services/WeaponService.luau` with:

```lua
local proceduralTargetService = services and services.ProceduralTargetService
local targetPart = proceduralTargetService and proceduralTargetService.IsRegisteredTarget(instance)
if targetPart then
	return proceduralTargetService.ApplyDamage(targetPart, weaponDefinition.Damage)
end
```

- [ ] **Step 3: Add a clean enemy damage hook**

In `src/server/services/ThreatService.luau`, add:

```lua
function ThreatService.ApplyDamage(targetInstance: Instance, damage: number)
	-- resolve registered threat, reduce health, return result payload
end
```

Return a table like:

```lua
{
	DidHit = true,
	DidKill = false,
	TargetType = "Threat",
}
```

- [ ] **Step 4: Let weapon service prefer threat routing before generic target routing**

Check `ThreatService.ApplyDamage()` first. If it returns a hit result, use it. Only fall back to procedural targets when no threat handled the hit.

- [ ] **Step 5: Update procedural world creation**

In `src/server/services/ProceduralTestWorldService.luau`, replace inline target part construction with helper calls:

```lua
proceduralTargetService.CreateTarget(folder, {
	Name = "WeaponTarget01",
	Position = Vector3.new(0, 3, -28),
	Health = 100,
	Color = Color3.fromRGB(110, 110, 110),
})
```

- [ ] **Step 6: Register the new service**

In `src/server/services/ServiceRegistry.luau`, require and initialize `ProceduralTargetService` before `ProceduralTestWorldService` so both `WeaponService` and the world builder can access it through `services`.

- [ ] **Step 7: Run manual verification**

Expected:
- target hit flashes
- destroyed targets enter a readable dead state
- weapon service no longer owns target-specific visuals

- [ ] **Step 8: Commit**

```bash
git add src/server/components/Targets/ProceduralTargetService.luau src/server/services/WeaponService.luau src/server/services/ThreatService.luau src/server/services/ProceduralTestWorldService.luau src/server/services/ServiceRegistry.luau
git commit -m "feat: route weapon damage through target and threat services"
```

## Chunk 2: Client Feedback, Persistence, and Documentation

### Task 3: Add a dedicated weapon feedback controller

**Files:**
- Create: `src/client/controllers/WeaponFeedbackController.luau`
- Modify: `src/client/controllers/WeaponController.luau`
- Modify: `src/client/controllers/ViewmodelController.luau`
- Modify: `src/client/init.client.luau`

- [ ] **Step 1: Create local-only feedback controller**

Create `src/client/controllers/WeaponFeedbackController.luau` with this shape:

```lua
local WeaponFeedbackController = {}

function WeaponFeedbackController.Start()
	-- subscribe to weapon hit confirmed, runtime state changes, and local fire requests
end

function WeaponFeedbackController.PlayFireFeedback()
	-- trigger recoil, muzzle flash, and short crosshair pulse
end

function WeaponFeedbackController.PlayReloadFeedback()
	-- trigger reload dip or arm settle
end
```

- [ ] **Step 2: Add an explicit local event bridge from weapon input**

In `src/client/controllers/WeaponController.luau`, expose a tiny subscription API:

```lua
function WeaponController.SubscribeLocalEvents(listener)
	-- listener receives tables like { Type = "FireRequested" } or { Type = "ReloadRequested" }
end
```

Use it only for local feedback timing, never authority.

- [ ] **Step 3: Remove view-feedback work from weapon input controller**

`src/client/controllers/WeaponController.luau` should stay responsible for:
- input binding
- request sending
- local spam gating

It should not create parts or directly mutate HUD visuals.

- [ ] **Step 4: Add focused hooks to viewmodel controller**

Expose minimal public functions in `src/client/controllers/ViewmodelController.luau`:

```lua
function ViewmodelController.PlayWeaponKick()
	-- small backward offset + recovery
end

function ViewmodelController.PlayReloadDip()
	-- brief lower/settle motion
end
```

- [ ] **Step 5: Start the new controller**

In `src/client/init.client.luau`, call `WeaponFeedbackController.Start()` after `WeaponController.Start()`.

- [ ] **Step 6: Run manual verification**

Expected:
- LMB produces visible kick
- reload shows readable motion
- hit confirmations create feedback without server-owned visual clutter

- [ ] **Step 7: Commit**

```bash
git add src/client/controllers/WeaponFeedbackController.luau src/client/controllers/WeaponController.luau src/client/controllers/ViewmodelController.luau src/client/init.client.luau
git commit -m "feat: add dedicated weapon feedback controller"
```

### Task 4: Improve HUD combat clarity and failure messaging

**Files:**
- Modify: `src/client/components/screens/HUD.luau`
- Modify: `src/client/controllers/WeaponController.luau`
- Modify: `src/server/services/WeaponService.luau`

- [ ] **Step 1: Add readable ready states to HUD**

In `src/client/components/screens/HUD.luau`, extend the weapon panel to show:
- `HANDGUN`
- current mag and reserve ammo
- `READY`, `RELOADING`, or `EMPTY`

Use logic like:

```lua
local weaponStatus = "READY"
if runtimeState.IsReloading then
	weaponStatus = "RELOADING"
elseif runtimeState.EquippedWeaponId and runtimeState.AmmoInMagazine <= 0 then
	weaponStatus = "EMPTY"
end
```

- [ ] **Step 2: Avoid duplicate empty-mag spam**

In `src/client/controllers/WeaponController.luau`, add a tiny local cooldown for repeated dry-fire requests. Do not block the first request; only suppress rapid spam inside a very short window.

- [ ] **Step 3: Standardize server toasts**

In `src/server/services/WeaponService.luau`, use one message for each failure path:
- `Empty magazine`
- `No reserve ammo`
- `Magazine full`
- `Reloaded handgun`
- `No weapon equipped`

- [ ] **Step 4: Run manual verification**

Expected:
- HUD changes between `READY`, `EMPTY`, and `RELOADING`
- holding click on an empty magazine does not flood toasts

- [ ] **Step 5: Commit**

```bash
git add src/client/components/screens/HUD.luau src/client/controllers/WeaponController.luau src/server/services/WeaponService.luau
git commit -m "feat: improve handgun hud states and combat feedback"
```

### Task 5: Persist weapon runtime boundaries in saves

**Files:**
- Modify: `src/shared/types/SaveTypes.luau`
- Modify: `src/server/services/SaveService.luau`
- Modify: `src/server/services/WeaponService.luau`
- Modify: `src/server/services/PlayerStateService.luau`

- [ ] **Step 1: Extend save payload**

In `src/shared/types/SaveTypes.luau`, add a weapon payload:

```lua
Weapon = {
	EquippedWeaponId = "WEAPON_HANDGUN",
	AmmoInMagazine = 6,
	ReserveAmmo = 18,
	IsReloading = false,
}
```

- [ ] **Step 2: Add serialization helper to weapon service**

Implement:

```lua
function WeaponService.SerializePlayerState(player: Player)
	-- return save-safe ammo and equipped weapon fields
end
```

and:

```lua
function WeaponService.LoadPlayerState(player: Player, savedWeaponState)
	-- restore ammo/equipped weapon and push replicated runtime state
end
```

- [ ] **Step 3: Wire save service**

`src/server/services/SaveService.luau` should include weapon payload when saving runtime progress and pass it back to `WeaponService.LoadPlayerState()` when loading.

- [ ] **Step 4: Keep reload state sane on load**

Never restore an in-progress reload timer. Force `IsReloading = false` on load.

- [ ] **Step 5: Run manual verification**

Expected:
- save after firing
- reload session or slot
- ammo state returns correctly

- [ ] **Step 6: Commit**

```bash
git add src/shared/types/SaveTypes.luau src/server/services/SaveService.luau src/server/services/WeaponService.luau src/server/services/PlayerStateService.luau
git commit -m "feat: persist handgun runtime state in saves"
```

### Task 6: Update repository docs for combat workflow

**Files:**
- Modify: `README.md`
- Modify: `AGENTS.md`
- Modify: `IMPLEMENTATION_PLAN.md`

- [ ] **Step 1: Update README**

Document:
- current handgun scope
- `LMB` fire
- `R` reload
- procedural ammo pickups
- procedural target lane

- [ ] **Step 2: Update contributor guidance**

In `AGENTS.md`, add one short note that weapon work touches:
- `src/server/services/WeaponService.luau`
- `src/client/controllers/WeaponController.luau`
- `src/client/controllers/WeaponFeedbackController.luau`
- `src/server/components/Targets/`

- [ ] **Step 3: Sync implementation plan**

In `IMPLEMENTATION_PLAN.md`, add a brief status note that the repo now has a prototype handgun loop. If this plan has been executed already, mark threat damage integration, feedback polish, and save/load ammo persistence as completed or in-progress instead of leaving them listed as remaining.

- [ ] **Step 4: Run final validation**

Run:

```bash
rojo build -o "Horror Game.rbxlx"
```

Expected:
- build succeeds

- [ ] **Step 5: Commit**

```bash
git add README.md AGENTS.md IMPLEMENTATION_PLAN.md
git commit -m "docs: document handgun combat workflow"
```

## Manual Test Script

1. Start the place from Studio.
2. Confirm HUD shows handgun and ammo.
3. Fire until the magazine is empty.
4. Confirm `EMPTY` state and a single readable failure toast.
5. Reload with `R`.
6. Confirm reload feedback plays and ammo refills from reserve.
7. Pick up ammo and confirm reserve increases.
8. Shoot the procedural targets and confirm hit flash / dead state.
9. Trigger a save after partially emptying the magazine.
10. Reload the saved state and confirm ammo values are restored.

## Out of Scope

- multi-weapon inventory management
- ballistic projectiles
- melee or dodge combat
- enemy stagger animation trees
- permanent combat balancing
- console/controller remapping

## Handoff

Plan complete and saved to `docs/superpowers/plans/2026-03-14-weapon-combat-integration.md`. Ready to execute?
