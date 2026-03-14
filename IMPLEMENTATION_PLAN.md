# Horror Game Implementation Plan

## Goal
Build a playable survival horror vertical slice that proves the game loop end-to-end:

1. Player starts a new game
2. Player explores a small environment
3. Player finds items and documents
4. Player opens inventory and uses a key item
5. Player progresses an objective chain
6. Player encounters a threat
7. Player reaches a fail state or completion state
8. Progress can be saved and loaded

This plan is based on the current repo state: strong client-side controls and UI already exist, while server gameplay systems, persistence, interactions, and progression are still mostly missing.

## Current State Summary

### Already Implemented
- React-based menu and in-game UI
- Main menu, settings, loading, credits, episode select, pause menu
- HUD visual shell
- Inventory UI with drag, rotate, select, tabs, and item detail panel
- Client controllers for movement, flashlight, camera mode, viewmodel, and procedural animation
- Shared inventory type definition
- Rojo/Wally-based project structure

### Missing or Incomplete
- Server services
- Shared networking contracts
- Real game state source of truth
- Interaction system
- Objective and progression system
- Inventory backend and item authority
- Save/load persistence
- Threat/enemy prototype
- Playable level slice logic

## Delivery Strategy
Implement in layers. Do not build features in isolation.

1. Shared contracts
2. Server state and services
3. Client-to-server integration
4. Playable progression chain
5. Threat and fail state
6. Persistence
7. Polish and balancing

## Target Architecture

### Client Responsibilities
- Input collection
- Camera, movement, flashlight, viewmodel, procedural feel
- UI rendering
- Local presentation of objectives, inventory, prompts, and feedback
- Sending interaction or inventory requests to server

### Server Responsibilities
- Authoritative player state
- Inventory ownership and item usage
- Objective progression
- Interaction validation
- Save/load
- Threat and damage authority
- World progression flags

### Shared Responsibilities
- Type definitions
- constants and IDs
- remote definitions
- lightweight utility modules

## Recommended Folder Expansion

### `src/server/services`
- `GameStateService.luau`
- `InteractionService.luau`
- `ObjectiveService.luau`
- `InventoryService.luau`
- `SaveService.luau`
- `ThreatService.luau`
- `PlayerStateService.luau`

### `src/server/components`
- `Interactables/`
- `Doors/`
- `Pickups/`
- `Triggers/`
- `Enemies/`

### `src/shared/types`
- `InventoryTypes.luau` existing
- `ObjectiveTypes.luau`
- `InteractionTypes.luau`
- `PlayerStateTypes.luau`
- `SaveTypes.luau`
- `ThreatTypes.luau`

### `src/shared/constants`
- `ItemIds.luau`
- `ObjectiveIds.luau`
- `InteractionIds.luau`
- `GameFlags.luau`

### `src/shared/network`
- `Remotes.luau`
- `RemoteNames.luau`

### `src/shared/utils`
- `Signal.luau` if needed
- `TableUtils.luau`
- `Validation.luau`

## Phase 1: Shared Contracts and Runtime Skeleton

### Objective
Create a stable foundation so the client UI can stop using mock state.

### Deliverables
- Shared type modules for objectives, interactions, player state, and save payloads
- Remote registry module
- Server bootstrap that starts services in a clear order

### Implementation Tasks
1. Create `src/shared/network/RemoteNames.luau`
   Define names for:
   - `RequestInteract`
   - `RequestUseItem`
   - `RequestMoveItem`
   - `RequestRotateItem`
   - `RequestLoadSlot`
   - `RequestSave`
   - `PlayerStateUpdated`
   - `ObjectiveUpdated`
   - `InventoryUpdated`
   - `InteractionPromptUpdated`

2. Create `src/shared/network/Remotes.luau`
   Export helper functions to get or create remotes in `ReplicatedStorage`.

3. Create `src/shared/types/PlayerStateTypes.luau`
   Include:
   - `Health`
   - `Stamina`
   - `Battery`
   - `IsDead`
   - `CurrentObjectiveId`
   - `CurrentPrompt`
   - `Flags`

4. Create `src/shared/types/ObjectiveTypes.luau`
   Include:
   - objective ID
   - title
   - description
   - status
   - required flags
   - completion outputs

5. Create `src/shared/types/InteractionTypes.luau`
   Include:
   - interaction type
   - interactable ID
   - prompt text
   - required item
   - cooldown
   - result payload

6. Replace `src/server/init.server.luau`
   Server bootstrap should initialize remotes and services, not just print.

### Definition of Done
- Every future gameplay system can import shared IDs and remote names
- Server startup order is explicit and deterministic

## Phase 2: Authoritative Player State

### Objective
Create one server-owned source of truth for each player.

### Service
`src/server/services/PlayerStateService.luau`

### Responsibilities
- Create default state when player joins
- Store runtime values such as health, stamina, battery, active objective, and flags
- Expose getters and update methods
- Replicate sanitized state to client UI

### Required API
- `Init()`
- `CreatePlayerState(player)`
- `GetState(player)`
- `UpdateState(player, partialState)`
- `SetFlag(player, flagName, value)`
- `GetFlag(player, flagName)`
- `PushStateToClient(player)`

### Client Integration
Update HUD and inventory objective banner to consume replicated player state instead of hardcoded values.

### Definition of Done
- HUD health/stamina/battery/objective read from server state
- No major UI panel depends on mock gameplay values

## Phase 3: Interaction System

### Objective
Enable all core survival horror interactions through one unified flow.

### Service
`src/server/services/InteractionService.luau`

### Supported Interactions
- door open
- locked door use
- pickup item
- inspect note
- activate switch
- trigger checkpoint
- trigger ending volume

### World Pattern
Each interactable world object should define attributes such as:
- `InteractionType`
- `InteractionId`
- `PromptText`
- `RequiredItemId`
- `ObjectiveGate`
- `OneShot`

### Server Flow
1. Client detects candidate target
2. Client sends `RequestInteract`
3. Server validates target, distance, cooldown, objective gate, and required item
4. Server applies result
5. Server updates objective, inventory, flags, and client prompt/state

### Client Work
Add a lightweight interact controller:
- raycast from camera center or proximity selection
- display current prompt in HUD
- send interaction requests on key/button press

### File Recommendations
- `src/client/controllers/InteractionController.luau`
- `src/server/services/InteractionService.luau`
- optional helpers under `src/server/components/Interactables`

### Definition of Done
- Player can target an object
- Prompt appears
- Pressing interact triggers validated behavior

## Phase 4: Inventory as Real Gameplay System

### Objective
Turn inventory from local UI state into server-backed gameplay state.

### Service
`src/server/services/InventoryService.luau`

### Responsibilities
- Create default inventory
- Add/remove items
- move item
- rotate item
- validate fit and collision
- use item
- consume item
- determine whether an item satisfies an interaction gate

### Data Rules
- Server owns item list and item positions
- Client requests mutations
- Server validates and then replicates updated inventory

### Item Categories
- key items
- consumables
- equipment
- documents
- ammo

### Immediate Scope
Implement only what vertical slice needs:
- flashlight
- rusty key
- fuse
- one healing item
- one document

### Client Integration
Refactor `InventoryScreen` so:
- item list comes from server state
- use/discard/inspect call remotes
- objective text comes from live state
- files tab is populated from collected documents

### Definition of Done
- Player can pick up item from world
- Item appears in inventory
- Using key item can unlock progression
- Inventory survives menu open/close

## Phase 5: Objective and Progression System

### Objective
Create a simple progression chain that drives the entire slice.

### Service
`src/server/services/ObjectiveService.luau`

### Recommended Vertical Slice Chain
1. `OBJ_FIND_FLASHLIGHT`
2. `OBJ_FIND_RUSTY_KEY`
3. `OBJ_UNLOCK_STORAGE`
4. `OBJ_GET_FUSE`
5. `OBJ_RESTORE_POWER`
6. `OBJ_ESCAPE_HALL`

### Progression Flags
- `HasFlashlight`
- `StorageUnlocked`
- `HasFuse`
- `PowerRestored`
- `ThreatReleased`
- `SliceCompleted`

### Responsibilities
- register objectives
- set current objective
- check completion conditions
- advance to next objective
- notify HUD and inventory overlay

### Integration Rules
- Objective completion should be event-driven
- Interaction service and inventory service should notify objective service when important actions happen

### Definition of Done
- HUD objective text changes during play
- Progression cannot skip required sequence unless explicitly designed

## Phase 6: Level Slice and World Wiring

### Objective
Build one small, testable environment that uses the systems above.

### Recommended Layout
- safe spawn room
- main hall
- locked storage room
- generator room
- exit hall

### Required World Objects
- one flashlight pickup
- one key pickup
- one locked door
- one fuse pickup
- one generator switch
- one lore document
- one checkpoint
- one ending trigger

### Implementation Notes
- Keep geometry small and readable
- Use darkness and audio tension, not map size, to create fear
- Avoid large empty spaces

### Definition of Done
- A new player can complete the full slice in under 10 minutes

## Phase 7: Threat Prototype

### Objective
Introduce danger and failure without overbuilding AI.

### Service
`src/server/services/ThreatService.luau`

### Initial Enemy Behavior
- idle or hidden until `PowerRestored` or door event
- patrol short route
- detect player by radius and line of sight
- chase player
- damage or kill player
- disengage after timeout or safe zone entry

### Minimal State Machine
- `Dormant`
- `Patrol`
- `Alert`
- `Chase`
- `Attack`
- `Reset`

### Scope Discipline
Do not build advanced combat yet.
The enemy exists to create:
- pressure
- route decision making
- flashlight and movement tension

### Definition of Done
- One enemy can create a real fail state in the slice

## Phase 8: Save and Load

### Objective
Persist player progress for the slice.

### Service
`src/server/services/SaveService.luau`

### Persistence Scope
- active slot
- objective ID
- flags
- inventory contents
- battery/health where appropriate
- checkpoint or room marker
- collected documents

### Backing Dependency
Use `ProfileService` already declared in `wally.toml`.

### Required Features
- default profile creation
- load profile on player join or slot selection
- save on important progression milestones
- safe release on player leave

### UI Integration
Current load menu is visual only. Connect it to real slot metadata:
- empty slot
- occupied slot
- last save timestamp
- location label

### Definition of Done
- Player can quit and return to a valid saved state

## Phase 9: UI Integration Pass

### Objective
Connect existing UI shells to live systems.

### Screens To Update
- `MainMenu`
- `LoadGame`
- `HUD`
- `InventoryScreen`
- `PauseMenu`

### Required UI Changes
- remove hardcoded objective and status values
- show real interaction prompt
- display save slot info from backend
- show actual inventory, files, and map state
- add death/retry flow

### Definition of Done
- No critical in-game UI depends on mock data

## Phase 10: Polish and Balancing

### Objective
Make the slice tense, readable, and stable.

### Polish Checklist
- tune movement speed and stamina drain
- tune flashlight battery drain
- improve prompt timing and readability
- add sound stingers for pickups and objective updates
- reduce debug overlays for production builds
- verify pause/inventory/input locking states
- test mobile prompt layout if mobile is still a target

### Accessibility Baseline
- maintain strong contrast on dark UI
- avoid critical information by color alone
- keep motion restrained and optional where possible
- ensure objective and interact text remain readable under pressure

## Suggested Build Order by Week

### Week 1
- shared types
- remotes
- server bootstrap
- player state service
- HUD reads live data

### Week 2
- interaction system
- interact controller
- world prompt flow

### Week 3
- inventory service
- inventory replication
- item pickup and key use

### Week 4
- objective service
- progression chain
- first playable slice

### Week 5
- threat prototype
- death/fail handling

### Week 6
- save/load
- load slot integration
- polish and bug fixing

## Critical Dependencies
- `PlayerStateService` should exist before HUD integration
- `InventoryService` should exist before key-door gating
- `InteractionService` should be in place before objective-driven world logic
- `ObjectiveService` should sit above interactions and inventory events
- `SaveService` should be added after runtime state structures stabilize

## Risks

### Risk: UI stays ahead of gameplay
Mitigation:
- Always wire real data before adding more screens

### Risk: Too many item systems too early
Mitigation:
- Limit slice inventory to essential items only

### Risk: Enemy AI scope explosion
Mitigation:
- Keep single enemy, short patrol, simple chase logic

### Risk: Save system complexity
Mitigation:
- Save only slice-relevant data first

## Definition of Done for the Vertical Slice
- Start game from main menu
- Spawn into level successfully
- Explore and interact with world objects
- Pick up at least three meaningful items
- Use inventory to progress
- Complete multi-step objective chain
- Trigger and survive or fail against one threat
- Reach ending trigger
- Save and load progress successfully

## Recommended Immediate Next Task
Implement `Phase 1` and `Phase 2` first:

1. shared types
2. remotes
3. server bootstrap
4. `PlayerStateService`
5. live HUD integration

Until those exist, the rest of the systems will keep depending on placeholder UI state and progress will remain misleading.
