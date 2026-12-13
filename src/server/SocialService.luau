-- Playing together: +10% luck for every friend in the same server (up to +30%),
-- and +5% luck for members of the game's Roblox group (Config.GROUP_ID).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local PlayerState = require(script.Parent.PlayerState)

local SocialService = {}

local friendCache: { [string]: boolean } = {}

local function areFriends(a: Player, b: Player): boolean
	local key = math.min(a.UserId, b.UserId) .. "_" .. math.max(a.UserId, b.UserId)
	local cached = friendCache[key]
	if cached ~= nil then
		return cached
	end
	local ok, result = pcall(function()
		return a:IsFriendsWithAsync(b.UserId)
	end)
	local friends = ok and result == true
	friendCache[key] = friends
	return friends
end

local function refreshFriends()
	local players = Players:GetPlayers()
	for _, player in players do
		local count = 0
		for _, other in players do
			if other ~= player and areFriends(player, other) then
				count += 1
			end
		end
		local luck = math.min(count * Config.FRIEND_LUCK, Config.FRIEND_LUCK_MAX)
		if player:GetAttribute("FriendLuck") ~= luck then
			player:SetAttribute("FriendLuck", luck)
			player:SetAttribute("FriendsHere", count)
			PlayerState.sync(player)
		end
	end
end

function SocialService.onJoin(player: Player)
	if Config.GROUP_ID ~= 0 then
		local ok, inGroup = pcall(function()
			return player:IsInGroupAsync(Config.GROUP_ID)
		end)
		player:SetAttribute("InGroup", ok and inGroup == true)
	end
	task.spawn(refreshFriends)
end

function SocialService.init()
	Players.PlayerRemoving:Connect(function()
		task.defer(refreshFriends)
	end)
end

return SocialService
