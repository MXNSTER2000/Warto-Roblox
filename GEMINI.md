# Horror Game (Warto)

## Project Overview
This is a Roblox horror game project named "Warto" (working title: Horror Game). It is developed using **Luau** and managed with a standard external toolchain involving **Rokit**, **Rojo**, and **Wally**.

The game features a **React-based UI** architecture on the client and likely a service-based architecture on the server.

## Key Technologies
- **Language:** [Luau](https://luau-lang.org/)
- **UI Framework:** [React Lua](https://github.com/jsdotlua/react-lua) (`jsdotlua/react`, `jsdotlua/react-roblox`)
- **Package Manager:** [Wally](https://wally.run/)
- **Toolchain Manager:** [Rokit](https://github.com/rojo-rbx/rokit)
- **Sync Tool:** [Rojo](https://rojo.space/)
- **Data Management:** [ProfileService](https://madstudioroblox.github.io/ProfileService/)
- **Async:** `evaera/promise`

## Architecture

### Directory Structure
- `src/client`: Client-side code (StarterPlayerScripts).
  - `init.client.luau`: Entry point. Mounts the React UI root.
  - `components/`: React UI components (Screens, UI elements).
  - `controllers/`: Client-side game logic (Camera, Flashlight, Viewmodel).
- `src/server`: Server-side code (ServerScriptService).
  - `init.server.luau`: Server entry point.
  - `services/`: Server-side game logic (Data, Game Loop, etc.).
- `src/shared`: Replicated code (ReplicatedStorage).
  - `Assets`, `constants`, `network`, `types`, `utils`.

### UI Architecture
The UI is built entirely in React.
- **Root:** `src/client/init.client.luau` creates the React root in `PlayerGui` -> `ReactRoot`.
- **Preloader:** An immediate `AppPreloader` ScreenGui is used to prevent World Flash before React hydrates.
- **Navigation:** State-based navigation within `MainMenu.luau` (handling `Splash`, `Menu`, `Settings`, `LoadGame`, `Credits`, `HUD`, `PauseMenu`).

## Development Workflow

### Prerequisites
Ensure you have [Rokit](https://github.com/rojo-rbx/rokit) installed to manage tools.

### Setup
1.  **Install Tools:**
    ```bash
    rokit install
    ```
2.  **Install Dependencies:**
    ```bash
    wally install
    ```

### Building & Running
1.  **Build Place File:**
    ```bash
    rojo build -o "Horror Game.rbxlx"
    ```
2.  **Sync with Studio:**
    Open `Horror Game.rbxlx` in Roblox Studio, then run:
    ```bash
    rojo serve
    ```

## Coding Conventions
- **Components:** Functional React components using Hooks (`useState`, `useEffect`).
- **Styling:** Inline styles (UDim2, Color3) or shared UI components (`MenuButton`, `MenuStyledText`).
- **State Management:** Local component state for UI; likely standard Roblox replication for game state.
- **Services/Controllers:** Singleton pattern likely used for game logic modules.
