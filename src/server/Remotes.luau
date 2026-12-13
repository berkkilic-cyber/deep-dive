-- Creates the RemoteEvents/RemoteFunctions the client talks to.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = {}

local EVENTS = {
	"Notify", -- server -> client: (text, color?) small toast message
	"Announce", -- server -> all: ({ text, rarity, mutation }) big rare-catch banner
	"TrainBubble", -- server -> client: (id, mult) a bonus bubble popped up at your station
	"PopBubble", -- client -> server: (id) you clicked a bonus bubble
	"SetAutoTrain", -- client -> server: (on) switch the Auto Train pass on/off
	"DiveStarted", -- server -> client: (info) you went under: spawns, air, depth limit...
	"DiveAir", -- server -> client: (air, maxAir) the real air left (the bar follows it)
	"Grab", -- client -> server: (lootId) tapped a treasure or harpooned a creature
	"GrabResult", -- server -> client: (info) what that tap did
	"OutOfAir", -- server -> client: (seconds) out of air: buy an Air Refill or black out
	"DiveEnded", -- server -> client: (info) back at the surface (or blacked out)
	"Deposited", -- server -> client: ({ count, income, sold }) your net was emptied into your aquarium
	"Aquarium", -- server -> client: (snapshot) your creatures, slots, collection book
	"Purchased", -- server -> client: (text) a purchase went through: celebrate
	"DailyReward", -- server -> client: (info) daily reward popup
	"OfflineEarnings", -- server -> client: ({ amount, seconds }) welcome back popup
	"TutorialProgress", -- client -> server: (step) the tutorial step you reached
	"Rebirthed", -- server -> all: (userId, rebirths) celebration
}

local FUNCTIONS = {
	"BuyGear", -- (kind, level) -> (ok, message)
	"AquariumAction", -- (action, index) -> (ok, message)
	"ClaimDaily", -- () -> (ok, message)
	"ClaimOffline", -- () -> (ok, message)
	"Rebirth", -- () -> (ok, message)
	"ClaimGroupReward", -- () -> (ok, message)
	"RedeemCode", -- (code) -> (ok, message)
	"UsePotion", -- () -> (ok, message)
	"Travel", -- (worldId or "Hub") -> (ok, message)
	"VisitAquarium", -- (mode "random" | "top") -> snapshot or nil, message
	"LikeAquarium", -- (userId) -> (ok, message, likes)
}

function Remotes.create(): { [string]: any }
	local folder = Instance.new("Folder")
	folder.Name = "Remotes"
	local remotes = {}
	for _, name in EVENTS do
		local remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = folder
		remotes[name] = remote
	end
	for _, name in FUNCTIONS do
		local remote = Instance.new("RemoteFunction")
		remote.Name = name
		remote.Parent = folder
		remotes[name] = remote
	end
	folder.Parent = ReplicatedStorage
	return remotes
end

return Remotes
