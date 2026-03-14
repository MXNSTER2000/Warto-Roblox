# Horror Game (Warto)

## Project Overview
This project is a Roblox horror game developed in **Luau**. It uses a modern external toolchain for Roblox development, managed by **Rokit** and **Wally**, with a **React-based** user interface and organized client-server architecture.

### Key Technologies
- **Language:** [Luau](https://luau-lang.org/)
- **UI Framework:** [React Lua](https://github.com/jsdotlua/react-lua) (`jsdotlua/react`, `jsdotlua/react-roblox`)
- **Package Manager:** [Wally](https://wally.run/)
- **Toolchain Manager:** [Rokit](https://github.com/rojo-rbx/rokit)
- **Sync Tool:** [Rojo](https://rojo.space/)
- **Data Management:** [ProfileService](https://madstudioroblox.github.io/ProfileService/)
- **Async/Promises:** [evaera/promise](https://eryn.io/roblox-lua-promise/)
- **Linter:** [Selene](https://kampfkarren.github.io/selene/)

### Architecture & Directory Structure
The workspace is synced using Rojo (`default.project.json`) mapping the file system to Roblox DataModel:
- **`src/client/`**: Client-side code, mapped to `StarterPlayerScripts.Client`.
  - `init.client.luau`: Entry point that mounts the React UI root and initializes client controllers.
  - `components/`: React functional components for the UI screens (MainMenu, HUD, Inventory, etc.).
  - `controllers/`: Client-side game logic systems (Camera, Flashlight, Viewmodel, Movement, Procedural Animation).
- **`src/server/`**: Server-side code, mapped to `ServerScriptService.Server`.
  - `init.server.luau`: Server entry point.
  - `services/`: Server-side game logic modules (e.g., Data, Round logic).
- **`src/shared/`**: Replicated code, mapped to `ReplicatedStorage.Shared`.
  - Contains shared `Assets`, `constants`, `network`, `types` (e.g., InventoryTypes), and `utils`.

## Building and Running

### Prerequisites
Make sure you have [Rokit](https://github.com/rojo-rbx/rokit) installed on your system to manage the required toolchain automatically.

### Setup Instructions
1. **Install Toolchain:**
   ```bash
   rokit install
   ```
2. **Install Dependencies:**
   ```bash
   wally install
   ```

### Running the Project
1. **Build the Place File:**
   Use Rojo to build the initial place file that can be opened in Roblox Studio:
   ```bash
   rojo build -o "Horror Game.rbxlx"
   ```
2. **Start the Sync Server:**
   Open the generated `Horror Game.rbxlx` file in Roblox Studio, then start the Rojo server to sync live changes:
   ```bash
   rojo serve
   ```

## Development Conventions
- **UI Development:** The user interface is strictly built using **React Lua**. Use functional components with hooks (`useState`, `useEffect`). UI state is managed via React, while game state is managed via Roblox replication and controllers.
- **Client Controllers:** Use a singleton controller pattern for client-specific game features (e.g., `FlashlightController.Start()`).
- **Preloader:** To prevent "World Flash" or unstyled content (FOUC) while React mounts, the game utilizes a native Instance-based immediate preloader that is destroyed when the React app loads.
- **Code Quality:** Ensure code adheres to the standard `selene` "roblox" style guide (as defined in `selene.toml`).
- **Dependencies:** Never add dependencies directly. Declare them in `wally.toml` and run `wally install`.
