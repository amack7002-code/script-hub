print("ran")

--REMEMBER TO ADD THE SCRIPT LOADSTRING TO THE QUEUE ON TELEPORT

local CoreGui = game:GetService("CoreGui")

--========================================================
-- helpers
--========================================================

local function getContainers()
	local containers = {}

	pcall(function()
		local ui = gethui()
		if ui then
			table.insert(containers, ui)
		end
	end)

	table.insert(containers, CoreGui)

	local robloxGui = CoreGui:FindFirstChild("RobloxGui")
	if robloxGui then
		table.insert(containers, robloxGui)
	end

	return containers
end

-- find every interface the library left behind
local function findInterfaces()
	local found = {}

	for _, container in ipairs(getContainers()) do
		for _, child in ipairs(container:GetChildren()) do
			if child.Name == "Rayfield" or child.Name == "Rayfield-Old" then
				table.insert(found, child)
			end
		end
	end

	return found
end

-- fire Rayfield's own teardown event (so the old copy stops its
-- heartbeat loops and cleans up), then remove the interface
local function destroyInterface(interface)
	pcall(function()
		local teardown = interface:FindFirstChild("RayfieldTeardown")
		if teardown and teardown:IsA("BindableEvent") then
			teardown:Fire()
		end
	end)

	task.wait(0.2)

	pcall(function()
		interface:Destroy()
	end)
end

local function destroyOldInterfaces()
	for _, interface in ipairs(findInterfaces()) do
		destroyInterface(interface)
	end
end

-- the interface the library just parented
local function findCurrentInterface()
	local current

	for _, container in ipairs(getContainers()) do
		for _, child in ipairs(container:GetChildren()) do
			if child.Name == "Rayfield" then
				current = child
			end
		end
	end

	return current
end

-- verifies the interface asset actually has the template children
-- that CreateTab / Notify / every element creation needs
local function checkInterface(interface)
	if not interface then
		return false, "interface not found"
	end

	local buildValue = "none"
	local buildChild = interface:FindFirstChild("Build")

	if buildChild then
		buildValue = tostring(buildChild.Value)
	end

	local main = interface:FindFirstChild("Main")
	local tabList = main and main:FindFirstChild("TabList")
	local elements = main and main:FindFirstChild("Elements")
	local notifications = interface:FindFirstChild("Notifications")

	local missing = {}

	if not main then
		table.insert(missing, "Main")
	else
		if not tabList then
			table.insert(missing, "Main.TabList")
		elseif not tabList:FindFirstChild("Template") then
			table.insert(missing, "Main.TabList.Template")
		end

		if not elements then
			table.insert(missing, "Main.Elements")
		elseif not elements:FindFirstChild("Template") then
			table.insert(missing, "Main.Elements.Template")
		end
	end

	if not notifications then
		table.insert(missing, "Notifications")
	elseif not notifications:FindFirstChild("Template") then
		table.insert(missing, "Notifications.Template")
	end

	if #missing > 0 then
		return false, ("interface build '%s' is missing: %s"):format(
			buildValue,
			table.concat(missing, ", ")
		)
	end

	return true, ("asset build '%s' verified"):format(buildValue)
end

--========================================================
-- Rayfield UI Setup
--========================================================

destroyOldInterfaces()

getgenv().RAYFIELD_SECURE = false

-- sirius.menu and the official repo serve the same file;
-- the second link is a fallback for download hiccups
local SOURCE_URLS = {
	"https://sirius.menu/rayfield",
	"https://raw.githubusercontent.com/SiriusSoftwareLtd/Rayfield/main/source.lua"
}

local Rayfield
local interfaceInfo
local usedUrl

for attempt = 1, 3 do
	local source

	for _, url in ipairs(SOURCE_URLS) do
		local ok, result = pcall(function()
			return game:HttpGet(url)
		end)

		if ok and type(result) == "string" and #result > 1000
			and result:find("RayfieldLibrary", 1, true) then
			source = result
			usedUrl = url
			break
		end
	end

	if not source then
		warn("[loader] attempt " .. attempt .. ": could not download the Rayfield source")
	elseif not loadstring(source) then
		warn("[loader] attempt " .. attempt .. ": Rayfield source failed to compile")
	else
		destroyOldInterfaces()

		local fn = loadstring(source)
		local okRun, result = pcall(fn)

		if not okRun then
			warn("[loader] attempt " .. attempt .. ": Rayfield failed to load: " .. tostring(result))
		elseif type(result) ~= "table" then
			warn("[loader] attempt " .. attempt .. ": Rayfield did not return its library")
		else
			Rayfield = result

			local interface = findCurrentInterface()
			local healthy, info = checkInterface(interface)

			if healthy then
				interfaceInfo = info
				break
			end

			warn("[loader] attempt " .. attempt .. ": " .. info .. " - retrying")

			destroyInterface(interface)
			Rayfield = nil
		end
	end

	if not Rayfield then
		task.wait(1)
	end
end

if not Rayfield then
	warn("[loader] Rayfield interface stayed broken after 3 attempts")
	warn("[loader] your executor is loading a stale/broken Rayfield asset (rbxassetid://10804731440)")
	warn("[loader] try: fully restart your executor and rejoin, update your executor, or clear its cache")
	return
end

print("[loader] Rayfield loaded (" .. tostring(interfaceInfo) .. ") from " .. tostring(usedUrl))

local Window = Rayfield:CreateWindow({
	Name = "Universal script hub",
	Icon = 0,
	LoadingTitle = "Game Hub",
	LoadingSubtitle = "by amack",
	ShowText = "Rayfield",
	Theme = "Default",
	ToggleUIKeybind = "K",
	DisableRayfieldPrompts = false,
	DisableBuildWarnings = true, -- we verified the interface build ourselves above

	Heartbeat = "https://www.sentivel.com/api/heartbeat/9WPQX4J8",

	ConfigurationSaving = {
		Enabled = true,
		FolderName = "universal script hub",
		FileName = "Hub"
	},

	Discord = {
		Enabled = true,
		Invite = "rVQPFjjJ",
		RememberJoins = false
	},

	KeySystem = false,
	KeySettings = {
		Title = "Untitled",
		Subtitle = "Key System",
		Note = "The key is Hello",
		FileName = "Key",
		SaveKey = true,
		GrabKeyFromSite = false,
		Key = {"Hello"}
	}
})

local HomeTab = Window:CreateTab("Home", "home")
HomeTab:CreateLabel("ALWAYS USE ALT ACCOUNT")
HomeTab:CreateLabel("if there is nothing that appears then the game is not supported")

-- Inf Yield
HomeTab:CreateButton({
	Name = "Inf Yield",
	Callback = function()
		loadstring(game:HttpGet("https://raw.githubusercontent.com/EdgeIY/infiniteyield/master/source"))()
	end
})

-- Dex
HomeTab:CreateButton({
	Name = "Dex",
	Callback = function()
		loadstring(game:HttpGet("https://raw.githubusercontent.com/infyiff/backup/main/dex.lua"))()
	end
})

-- Simple Spy Lite (Fixed formatting)
HomeTab:CreateButton({
	Name = "Remote Spy/Simple Spy for bad executors",
	Callback = function()
		local settings = {
			SaveDecompileLogs = true,
			SaveScanLogs = true,
			ScanForNewInstance = true,
			InterceptUntilRan = true,
			CursorOffset = -15,
			PathToDump = {game.Players.LocalPlayer, game:GetService('ReplicatedStorage')}
		}
		_G.data = settings
		loadstring(game:HttpGet('https://raw.githubusercontent.com/ScriptSkiddie69/RemoteHook/refs/heads/main/SimpleSpyLite.lua'))()
	end
})

-- Simple Spy Beta
HomeTab:CreateButton({
	Name = "Remote Spy",
	Callback = function()
		loadstring(game:HttpGetAsync("https://raw.githubusercontent.com/78n/SimpleSpy/main/SimpleSpyBeta.lua"))()
	end
})

-- JasonSpy (FIXED: Removed invalid CurrentValue property)
HomeTab:CreateButton({
	Name = "JasonSpy",
	Callback = function()
		loadstring(game:HttpGet("https://pastebin.com/raw/8Pa2QRY8"))()
	end
})

HomeTab:CreateDivider()

-- Copy Place Id
HomeTab:CreateButton({
	Name = "Copy Place Id",
	Callback = function()
		setclipboard(tostring(game.PlaceId))
	end
})

-- Copy Job Id
HomeTab:CreateButton({
	Name = "Copy Job Id",
	Callback = function()
		setclipboard(tostring(game.JobId))
	end
})

-- some executors keep getgenv() and _G separate; set both so
-- games.lua (getgenv) and games2.lua (_G) both find the window
_G.RayfieldWindow = Window
_G.RayfieldLib = Rayfield
getgenv().RayfieldWindow = Window
getgenv().RayfieldLib = Rayfield

-- Then your download function
local function downloadGame(url)
	url = url or "https://raw.githubusercontent.com/amack7002-code/script-hub/refs/heads/main/games/games.lua"

	local ok, res = pcall(function()
		return game:HttpGet(url)
	end)

	if not ok or not res or res == "" then
		pcall(function()
			Rayfield:Notify({
				Title = "Download",
				Content = "Failed to download games.lua",
				Duration = 4,
			})
		end)
		return false
	end

	local fn, loadErr = loadstring(res)
	if not fn then
		pcall(function()
			Rayfield:Notify({
				Title = "Download",
				Content = "Loadstring error: " .. tostring(loadErr),
				Duration = 4,
			})
		end)
		return false
	end

	-- Execute the downloaded script
	local success, runErr = pcall(fn)
	if not success then
		pcall(function()
			Rayfield:Notify({
				Title = "Download",
				Content = "Runtime error: " .. tostring(runErr),
				Duration = 4,
			})
		end)
		return false
	end

	pcall(function()
		Rayfield:Notify({
			Title = "Download",
			Content = "games.lua loaded successfully",
			Duration = 3,
		})
	end)

	return true
end

pcall(function()
	downloadGame()
end)

--ts script is more quanity than quallity