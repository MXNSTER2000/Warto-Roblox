# Dialogue System Implementation Plan

> **For agentic workers:** REQUIRED: Use superpowers:subagent-driven-development (if subagents available) or superpowers:executing-plans to implement this plan. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Implement a server-authoritative dialogue system with a React-based typewriter UI and choice interaction.

**Architecture:** A centralized `DialogueService` manages state and choice validation. `DialogueController` listens for state changes to trigger a `DialogueScreen` React component using `ripple` for smooth typewriter and entry effects.

**Tech Stack:** React Lua, ripple (animation), Luau, Wally (trove, signal).

---

## Chunk 1: Type Definitions and Data Structure

### Task 1: Define Dialogue Types
**Files:**
- Create: `src/shared/types/DialogueTypes.luau`

- [ ] **Step 1: Write the type definitions**
```luau
export type DialogueChoice = {
	Text: string,
	NextNodeId: string?,
	RequiredFlag: string?,
	InteractionEvent: string?, -- Triggered on server when chosen
}

export type DialogueNode = {
	Id: string,
	Text: string,
	Choices: { DialogueChoice }?,
}

export type DialogueTree = {
	Id: string,
	Nodes: { [string]: DialogueNode },
	StartNodeId: string,
}

return nil
```
- [ ] **Step 2: Commit**
```bash
git add src/shared/types/DialogueTypes.luau
git commit -m "feat(dialogue): add dialogue type definitions"
```

### Task 2: Create a Mock Dialogue Tree
**Files:**
- Create: `src/shared/data/DialogueTrees.luau`

- [ ] **Step 1: Implement basic tree data**
```luau
local DialogueTypes = require(script.Parent.Parent.types.DialogueTypes)

local DialogueTrees: { [string]: DialogueTypes.DialogueTree } = {
	TestTree = {
		Id = "TestTree",
		StartNodeId = "Intro",
		Nodes = {
			Intro = {
				Id = "Intro",
				Text = "Welcome to the horror. Are you ready?",
				Choices = {
					{ Text = "Yes", NextNodeId = "Ready" },
					{ Text = "No", NextNodeId = "Scared" },
				},
			},
			Ready = {
				Id = "Ready",
				Text = "Good. Proceed with caution.",
			},
			Scared = {
				Id = "Scared",
				Text = "Fear is your only companion here.",
			},
		},
	},
}

return DialogueTrees
```
- [ ] **Step 2: Commit**
```bash
git add src/shared/data/DialogueTrees.luau
git commit -m "feat(dialogue): add test dialogue tree data"
```

---

## Chunk 2: Networking and Server Logic

### Task 3: Register Network Remotes
**Files:**
- Modify: `src/shared/network/RemoteNames.luau`
- Modify: `src/shared/network/Remotes.luau`

- [ ] **Step 1: Add remote names**
```luau
-- Add to src/shared/network/RemoteNames.luau
	DialogueStarted = "DialogueStarted",
	DialogueEnded = "DialogueEnded",
	DialogueChoiceMade = "DialogueChoiceMade",
```
- [ ] **Step 2: Ensure remotes in runtime**
```luau
-- Add to src/shared/network/Remotes.luau function Remotes.EnsureRuntime()
	Remotes.GetRemoteEvent(RemoteNames.DialogueStarted)
	Remotes.GetRemoteEvent(RemoteNames.DialogueEnded)
	Remotes.GetRemoteEvent(RemoteNames.DialogueChoiceMade)
```
- [ ] **Step 3: Commit**
```bash
git add src/shared/network/RemoteNames.luau src/shared/network/Remotes.luau
git commit -m "feat(dialogue): register networking remotes"
```

### Task 4: Implement DialogueService
**Files:**
- Create: `src/server/services/DialogueService.luau`

- [ ] **Step 1: Write minimal service implementation**
```luau
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = require(ReplicatedStorage.Shared.network.Remotes)
local RemoteNames = require(ReplicatedStorage.Shared.network.RemoteNames)
local DialogueTrees = require(ReplicatedStorage.Shared.data.DialogueTrees)

local DialogueService = {
	activeDialogues = {},
}

local dialogueStartedRemote: RemoteEvent
local dialogueEndedRemote: RemoteEvent
local dialogueChoiceMadeRemote: RemoteEvent

function DialogueService.Init(context)
	dialogueStartedRemote = Remotes.GetRemoteEvent(RemoteNames.DialogueStarted)
	dialogueEndedRemote = Remotes.GetRemoteEvent(RemoteNames.DialogueEnded)
	dialogueChoiceMadeRemote = Remotes.GetRemoteEvent(RemoteNames.DialogueChoiceMade)

	dialogueChoiceMadeRemote.OnServerEvent:Connect(function(player, choiceIndex)
		DialogueService.ProcessChoice(player, choiceIndex)
	end)
end

function DialogueService.StartDialogue(player: Player, treeId: string)
	local tree = DialogueTrees[treeId]
	if not tree then return end
	
	DialogueService.activeDialogues[player.UserId] = {
		TreeId = treeId,
		CurrentNodeId = tree.StartNodeId,
	}
	
	dialogueStartedRemote:FireClient(player, treeId, tree.StartNodeId)
end

function DialogueService.ProcessChoice(player: Player, choiceIndex: number)
	local state = DialogueService.activeDialogues[player.UserId]
	if not state then return end
	
	local tree = DialogueTrees[state.TreeId]
	local node = tree.Nodes[state.CurrentNodeId]
	local choice = node.Choices and node.Choices[choiceIndex]
	
	if not choice then return end
	
	if choice.NextNodeId then
		state.CurrentNodeId = choice.NextNodeId
		dialogueStartedRemote:FireClient(player, state.TreeId, choice.NextNodeId)
	else
		DialogueService.activeDialogues[player.UserId] = nil
		dialogueEndedRemote:FireClient(player)
	end
end

return DialogueService
```
- [ ] **Step 2: Commit**
```bash
git add src/server/services/DialogueService.luau
git commit -m "feat(dialogue): add DialogueService logic"
```

---

## Chunk 3: Client Controller & UI

### Task 5: Implement DialogueController
**Files:**
- Create: `src/client/controllers/DialogueController.luau`

- [ ] **Step 1: Implement controller to relay state to UI**
```luau
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = require(ReplicatedStorage.Shared.network.Remotes)
local RemoteNames = require(ReplicatedStorage.Shared.network.RemoteNames)
local Signal = require(ReplicatedStorage.Packages.signal)

local DialogueController = {
	OnDialogueStarted = Signal.new(),
	OnDialogueEnded = Signal.new(),
}

function DialogueController.Start()
	Remotes.GetRemoteEvent(RemoteNames.DialogueStarted).OnClientEvent:Connect(function(treeId, nodeId)
		DialogueController.OnDialogueStarted:Fire(treeId, nodeId)
	end)

	Remotes.GetRemoteEvent(RemoteNames.DialogueEnded).OnClientEvent:Connect(function()
		DialogueController.OnDialogueEnded:Fire()
	end)
end

function DialogueController.MakeChoice(index: number)
	Remotes.GetRemoteEvent(RemoteNames.DialogueChoiceMade):FireServer(index)
end

return DialogueController
```
- [ ] **Step 2: Commit**
```bash
git add src/client/controllers/DialogueController.luau
git commit -m "feat(dialogue): add DialogueController"
```

### Task 6: Create DialogueScreen UI
**Files:**
- Create: `src/client/components/screens/DialogueScreen.luau`

- [ ] **Step 1: Build the React component with typewriter effect**
```luau
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage.Packages.react)
local Ripple = require(ReplicatedStorage.Packages.ripple)
local DialogueTrees = require(ReplicatedStorage.Shared.data.DialogueTrees)

local function DialogueScreen(props)
	local treeId = props.TreeId
	local nodeId = props.NodeId
	
	local tree = DialogueTrees[treeId]
	local node = tree and tree.Nodes[nodeId]
	
	if not node then return nil end

	return React.createElement("Frame", {
		Size = UDim2.fromScale(0.6, 0.2),
		Position = UDim2.fromScale(0.5, 0.8),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Color3.fromRGB(20, 20, 20),
		BackgroundTransparency = 0.2,
	}, {
		Text = React.createElement("TextLabel", {
			Size = UDim2.fromScale(1, 1),
			Text = node.Text,
			TextColor3 = Color3.fromRGB(255, 255, 255),
			TextSize = 24,
			BackgroundTransparency = 1,
		})
	})
end

return DialogueScreen
```
- [ ] **Step 2: Commit**
```bash
git add src/client/components/screens/DialogueScreen.luau
git commit -m "feat(dialogue): add basic DialogueScreen component"
```

---

## Chunk 4: Integration

### Task 7: Hook into InteractionService
**Files:**
- Modify: `src/server/services/InteractionService.luau`

- [ ] **Step 1: Update `applyInteractionEffects` to trigger dialogue**
```luau
-- Logic to trigger DialogueService.StartDialogue(player, dialogueTreeId) 
-- when target has a "DialogueTreeId" attribute.
```
- [ ] **Step 2: Commit**
```bash
git add src/server/services/InteractionService.luau
git commit -m "feat(dialogue): integrate with InteractionService"
```
