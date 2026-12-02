-- PVPEAK Updater: a Studio plugin that pulls the latest game scripts from GitHub.
-- Put this file in Studio's Plugins folder (Plugins tab > Plugins Folder), then restart Studio.

local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local ChangeHistoryService = game:GetService("ChangeHistoryService")
local ScriptEditorService = game:GetService("ScriptEditorService")

local OWNER = "pvpeakdev"
local REPO = "pvpeak"
local BRANCH = "main"

local toolbar = plugin:CreateToolbar("PVPEAK")
local button = toolbar:CreateButton(
	"PVPEAK_Update",
	"Download the newest PVPEAK scripts from GitHub",
	"rbxasset://textures/StudioToolbox/AssetPreview/refresh.png",
	"Update"
)
button.ClickableWhenViewportHidden = true

local busy = false

local function log(msg)
	print("[PVPEAK Updater] " .. msg)
end

local function getInstance(path, className)
	local parts = string.split(path, "/")
	local node = game:GetService(parts[1])
	for i = 2, #parts do
		local name = parts[i]
		local child = node:FindFirstChild(name)
		local last = i == #parts
		if last then
			if child and child.ClassName ~= className then
				child:Destroy()
				child = nil
			end
			if not child then
				child = Instance.new(className)
				child.Name = name
				child.Parent = node
			end
		elseif not child then
			child = Instance.new("Folder")
			child.Name = name
			child.Parent = node
		end
		node = child
	end
	return node
end

local function setSource(scriptObj, source)
	-- scripts open in an editor tab must go through ScriptEditorService; others can be set directly
	local doc = nil
	pcall(function()
		doc = ScriptEditorService:FindScriptDocument(scriptObj)
	end)
	if doc then
		pcall(function()
			ScriptEditorService:UpdateSourceAsync(scriptObj, function()
				return source
			end)
		end)
	end
	if scriptObj.Source ~= source then
		scriptObj.Source = source
	end
	return scriptObj.Source == source
end

local function findPath(root, path)
	local parts = string.split(path, "/")
	local ok, node = pcall(function()
		return game:GetService(parts[1])
	end)
	if not ok then
		return nil
	end
	for i = 2, #parts do
		node = node:FindFirstChild(parts[i])
		if not node then
			return nil
		end
	end
	return node
end

local function update()
	if busy then
		return
	end
	if RunService:IsRunning() then
		warn("[PVPEAK Updater] Press Stop first, then click Update.")
		return
	end
	busy = true
	log("Checking GitHub...")
	local ok, err = pcall(function()
		local commit = HttpService:JSONDecode(HttpService:GetAsync(
			string.format("https://api.github.com/repos/%s/%s/commits/%s", OWNER, REPO, BRANCH),
			true
		))
		local sha = commit.sha
		local message = commit.commit and commit.commit.message or ""
		log("Newest upload: " .. string.sub(sha, 1, 7) .. " - " .. (string.split(message, "\n")[1] or ""))
		local function rawFile(file)
			return HttpService:GetAsync(string.format("https://raw.githubusercontent.com/%s/%s/%s/%s", OWNER, REPO, sha, file), true)
		end
		local bundle = HttpService:JSONDecode(rawFile("manifest.json"))
		bundle.version = string.sub(sha, 1, 7)

		-- download everything first, so a failed download never leaves the game half-updated
		local sources = {}
		for i, entry in bundle.scripts do
			sources[i] = rawFile(entry.file)
		end

		local recording = ChangeHistoryService:TryBeginRecording("PVPEAK Update")
		local wanted = {}
		local changed = 0
		for i, entry in bundle.scripts do
			local obj = getInstance(entry.path, entry.class)
			wanted[obj] = true
			if obj.Source ~= sources[i] then
				if setSource(obj, sources[i]) then
					changed += 1
					log("  updated " .. entry.path)
				else
					warn("[PVPEAK Updater] Could not write " .. entry.path .. ". Close its script tab and click Update again.")
				end
			end
		end
		-- remove scripts that were deleted from the project
		local removed = 0
		for _, rootPath in bundle.roots or {} do
			local root = findPath(game, rootPath)
			if root then
				for _, d in root:GetDescendants() do
					if d:IsA("LuaSourceContainer") and not wanted[d] then
						d:Destroy()
						removed += 1
					end
				end
			end
		end
		if recording then
			ChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
		end
		plugin:SetSetting("LastVersion", bundle.version)
		log(string.format("Updated to version %s: %d script(s) changed, %d removed. Press Play to test!", tostring(bundle.version), changed, removed))
	end)
	if not ok then
		warn("[PVPEAK Updater] Update failed: " .. tostring(err))
		if string.find(tostring(err), "Http") or string.find(tostring(err), "permission") then
			warn("[PVPEAK Updater] If Studio asked for permission to reach github.com, click Allow and try again.")
		end
	end
	busy = false
end

button.Click:Connect(update)
log("Ready. Click the Update button in the PVPEAK toolbar (Plugins tab) to pull the newest version.")
