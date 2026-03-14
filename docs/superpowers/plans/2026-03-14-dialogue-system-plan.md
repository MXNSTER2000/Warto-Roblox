### # Implementation Plan: Dialogue System

### ## Approach
- **Why this solution**: This solution leverages the existing React Lua framework for rendering UI efficiently and hooks directly into the current `InteractionService` and `InteractionController`. By keeping dialogue state server-authoritative and rendering purely on the client via `DialogueController` and React, we ensure that dialogue choices are secure and can reliably trigger server-side events (like giving items or updating objectives).
- **Recommended Packages**: 
  - **`littensy/ripple@0.8.1`**: Highly recommended for the typewriter text effect and smooth transitions for the dialogue UI components (choices fading in, dialogue box sliding).
  - **Custom Data Structure**: For the dialogue logic itself (the trees/nodes), it is best to use pure Luau tables defined in a ModuleScript (e.g., `src/shared/DialogueTrees.luau`). Most Wally "dialogue" packages include built-in Roact or Vanilla UI which will conflict with your React Lua setup.
- **Alternatives considered**: 
  - *Full Client-Side Dialogue*: Easier to implement but lacks security, making it harder to synchronize rewards or global objective updates reliably. 
  - *c-p-p-r/dialogue package*: A logic-only Wally package for node traversal, but building a custom Luau table runner is often lighter and easier to integrate with server-authoritative checks.

### ## Steps

1. **Install Dependencies** (5 min)
   - Add `ripple = "littensy/ripple@0.8.1"` to `wally.toml` under `[dependencies]`.
   - Run `wally install`.

2. **Core Implementation (Data & Network)** (15 min)
   - Files to create: `src/shared/types/DialogueTypes.luau`, `src/shared/data/DialogueTrees.luau`
   - Files to modify: `src/shared/network/RemoteNames.luau`, `src/shared/network/Remotes.luau`
   ```luau
   -- src/shared/network/RemoteNames.luau (snippet)
   return {
       -- Existing remotes...
       DialogueStarted = "DialogueStarted",
       DialogueEnded = "DialogueEnded",
       DialogueChoiceMade = "DialogueChoiceMade",
   }
   ```

3. **Server Implementation (Logic)** (30 min)
   - Files to create: `src/server/services/DialogueService.luau`
   - Files to modify: `src/server/services/InteractionService.luau`
   - Hook into interactions to trigger dialogue sequences based on target attributes.
   ```luau
   -- src/server/services/DialogueService.luau (snippet)
   local DialogueService = {}
   function DialogueService.StartDialogue(player, dialogueTreeId)
       -- Logic to fetch tree and send initial node to client
   end
   return DialogueService
   ```

4. **Client Implementation (UI & Controllers)** (45 min)
   - Files to create: `src/client/controllers/DialogueController.luau`, `src/client/components/screens/DialogueScreen.luau`
   - Files to modify: `src/client/components/screens/HUD.luau`, `src/client/init.client.luau`
   - `DialogueScreen` will handle a typewriter effect (using `ripple`) and render choices when applicable.
   ```luau
   -- src/client/components/screens/DialogueScreen.luau (snippet)
   local React = require(Packages.react)
   local Ripple = require(Packages.ripple)
   
   local function DialogueScreen(props)
       -- Render dialogue text (with Ripple for typewriter animation) and ChoiceRow components
       return React.createElement("Frame", { ... }, ...)
   end
   return DialogueScreen
   ```

5. **Testing & Integration** (20 min)
   - Test files to create: `src/shared/tests/DialogueService.spec.luau`
   - Coverage requirements: Test dialogue node progression, choice selection validation, and interaction triggering.

### ## Timeline
| Phase | Duration |
|-------|----------|
| Dependencies | 5 min |
| Core Implementation | 15 min |
| Server Logic | 30 min |
| Client UI & Controllers | 45 min |
| Testing & Integration | 20 min |
| **Total** | **1 hour 55 min** |

### ## Rollback Plan
1. Revert `wally.toml` and run `wally install`.
2. Revert changes to `InteractionService.luau` and `HUD.luau` to disconnect the dialogue system.
3. Remove the added remotes from `RemoteNames.luau` and `Remotes.luau`.
4. Delete the newly created Dialogue files (`DialogueTrees`, `DialogueService`, `DialogueController`, `DialogueScreen`, `DialogueTypes`).
5. Re-run `rojo build` to ensure the project compiles without the dialogue system.

### ## Security Checklist
- [x] Input validation (Server validates if the selected dialogue choice is valid for the current node)
- [x] Auth checks (Server verifies player identity when processing `DialogueChoiceMade`)
- [x] Rate limiting (Prevent rapid-fire choice submissions from the client)
- [x] Error handling (Fallback UI or end dialogue gracefully if a dialogue tree is missing)
