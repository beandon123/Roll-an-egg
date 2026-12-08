-- The leaderboard boards beside the start zone (Config/Leaderboards): Top Stamina, Top Collectors and Top Earners.
--
-- Each board ranks the best players across every server, from its own global OrderedDataStore. Players in this
-- server are merged in with their live score, so a change shows up without waiting for the store (Logic/Rankings).
-- Where a store cannot be reached (Studio without API access, an outage), a board ranks the players in this server.
--
-- The boards themselves are built from parts by Map/LeaderboardModels (an arcade-style hall of fame: a framed screen
-- with marquee bulbs, banded pillars and a big egg on top bearing the board's emblem). Each player's own score and
-- rank go on a strip under the screen, drawn by their own device (LeaderboardController) from attributes kept on their
-- Player.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local Leaderboards = require(Shared.Config.Leaderboards)

local Hatchery = require(script.Parent.Parent.Logic.Hatchery)
local Rankings = require(script.Parent.Parent.Logic.Rankings)
local Stats = require(script.Parent.Parent.Logic.Stats)
local LeaderboardModels = require(script.Parent.Parent.Map.LeaderboardModels)

local DataService = require(script.Parent.DataService)
local InventoryService = require(script.Parent.InventoryService)

type Row = LeaderboardModels.Row

type BoardState = {
	info: Leaderboards.Board,
	store: OrderedDataStore?,
	-- userId -> score, from the last successful read of the store.
	globalScores: { [number]: number },
	-- What each player's score was when last written to the store.
	lastWritten: { [Player]: number },
	rows: { Row },
	empty: TextLabel?,
}

local LeaderboardService = {}

local boards: { BoardState } = {}
local names: { [number]: string } = {}

-- Each board's score for a player, from their saved data.
local SCORES: { [string]: (Player, any) -> number } = {
	Stamina = function(_player, data)
		return Stats.maxStamina(data)
	end,
	Collectors = function(_player, data)
		return Hatchery.discoveredCount(data)
	end,
	Earners = function(player, _data)
		return InventoryService.GetIncome(player)
	end,
	EggClaimers = function(_player, data)
		return data.Stats.EggsClaimed or 0
	end,
}

local function scoreOf(board: BoardState, player: Player): number?
	local data = DataService.GetData(player)
	local score = SCORES[board.info.id]
	if data == nil or score == nil then
		return nil
	end
	return math.floor(score(player, data))
end

-- A player's username (without asking Roblox again once known).
local function usernameOf(userId: number): string
	local player = Players:GetPlayerByUserId(userId)
	if player then
		return player.Name
	end
	local cached = names[userId]
	if cached then
		return cached
	end
	local ok, name = pcall(function()
		return Players:GetNameFromUserIdAsync(userId)
	end)
	names[userId] = if ok and typeof(name) == "string" then name else "Player"
	return names[userId]
end

----------------------------------------------------------------------------------------------------------------
-- Scores

local function liveScores(state: BoardState): { [number]: number }
	local live = {}
	for _, player in Players:GetPlayers() do
		local score = scoreOf(state, player)
		if score then
			live[player.UserId] = score
		end
	end
	return live
end

local function draw(state: BoardState)
	local ranking = Rankings.rank(state.globalScores, liveScores(state))
	if state.empty then
		state.empty.Visible = #ranking == 0
	end
	for index, row in state.rows do
		local entry = ranking[index]
		row.frame.Visible = entry ~= nil
		if entry then
			local player = Players:GetPlayerByUserId(entry.userId)
			local username = usernameOf(entry.userId)
			row.name.Text = if player and player.DisplayName ~= "" then player.DisplayName else username
			row.handle.Text = "@" .. username
			row.score.Text = Leaderboards.formatScore(state.info, entry.score)
			row.face.Image = `rbxthumb://type=AvatarHeadShot&id={entry.userId}&w=150&h=150`
		end
	end
	-- Each player's own score and place, for the strip under the board on their device.
	for _, player in Players:GetPlayers() do
		local score = scoreOf(state, player)
		if score then
			player:SetAttribute(Leaderboards.scoreAttribute(state.info), score)
			player:SetAttribute(Leaderboards.rankAttribute(state.info), Rankings.rankOf(ranking, player.UserId))
		end
	end
end

-- Writes changed scores of players in this server, then reads the board's global top list.
local function fetch(state: BoardState)
	local store = state.store
	if store == nil then
		return
	end
	for _, player in Players:GetPlayers() do
		local score = scoreOf(state, player)
		if score and Rankings.stored(score) ~= state.lastWritten[player] then
			local value = Rankings.stored(score)
			local ok = pcall(function()
				store:SetAsync(tostring(player.UserId), value)
			end)
			if ok then
				state.lastWritten[player] = value
			end
		end
	end

	local ok, page = pcall(function()
		return store:GetSortedAsync(false, Leaderboards.RANKED):GetCurrentPage()
	end)
	if ok and typeof(page) == "table" then
		local scores = {}
		for _, entry in page do
			local userId = tonumber(entry.key)
			if userId and typeof(entry.value) == "number" then
				scores[userId] = entry.value
			end
		end
		state.globalScores = scores
	end
end

-- Redraws every board now (other services and tests can call this after a score changes).
function LeaderboardService.Refresh()
	for _, state in boards do
		draw(state)
	end
end

function LeaderboardService.Init()
	local map = Workspace:FindFirstChild("Map") or Workspace
	local folder = Instance.new("Folder")
	folder.Name = "Leaderboards"
	folder.Parent = map

	for index, info in Leaderboards.active() do
		local ok, result = pcall(function()
			return DataStoreService:GetOrderedDataStore(info.store)
		end)
		local state: BoardState = {
			info = info,
			store = if ok then result else nil,
			globalScores = {},
			lastWritten = {},
			rows = {},
			empty = nil,
		}
		local built = LeaderboardModels.build(folder, index, info)
		state.rows, state.empty = built.rows, built.empty
		table.insert(boards, state)
	end

	Players.PlayerRemoving:Connect(function(player)
		for _, state in boards do
			state.lastWritten[player] = nil
		end
	end)
	LeaderboardService.Refresh()
end

function LeaderboardService.Start()
	local sinceFetch = math.huge
	while true do
		if sinceFetch >= Leaderboards.FETCH_INTERVAL then
			sinceFetch = 0
			for _, state in boards do
				fetch(state)
			end
		end
		LeaderboardService.Refresh()
		task.wait(Leaderboards.REDRAW_INTERVAL)
		sinceFetch += Leaderboards.REDRAW_INTERVAL
	end
end

return LeaderboardService
