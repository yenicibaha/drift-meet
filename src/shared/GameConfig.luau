--!strict
-- GameConfig.luau: Drift Meet merkezi oyun sabitleri ve denge ayarlari

local RunService = game:GetService("RunService")

local GameConfig = {}

GameConfig.GAME_NAME = "Drift Meet"
GameConfig.GAME_VERSION = "1.2.0"

-- KURUCU / OYUN SAHIBI OZEL SINIRSIZ PARA YETKISI
-- Yayinlandiginda oyun kurucusunu (game.CreatorId) ve Studio testinde seni otomatik tanir.
-- Ekstra Roblox UserId veya kullanici adi eklemek istersen asagidaki tablolara yazabilirsin:
GameConfig.OWNER_CASH = 999999999
GameConfig.OWNER_TROPHIES = 999999
GameConfig.OWNER_USER_IDS = {} :: { [number]: boolean }
GameConfig.OWNER_USERNAMES = {
	baha = true,
} :: { [string]: boolean }

function GameConfig.isOwner(player: Player?): boolean
	if not player then
		return false
	end
	if GameConfig.OWNER_USER_IDS[player.UserId] == true then
		return true
	end
	local uname = string.lower(player.Name or "")
	if GameConfig.OWNER_USERNAMES[uname] == true then
		return true
	end
	if game.CreatorType == Enum.CreatorType.User and game.CreatorId > 0 and player.UserId == game.CreatorId then
		return true
	end
	if game.CreatorType == Enum.CreatorType.Group and game.CreatorId > 0 then
		local ok, rank = pcall(function()
			return player:GetRankInGroup(game.CreatorId)
		end)
		if ok and type(rank) == "number" and rank >= 254 then
			return true
		end
	end
	-- Roblox Studio icinde tekli Play (F5) veya Player1 her zaman oyun kurucusudur!
	if RunService:IsStudio() and player.Name ~= "Player2" and player.Name ~= "Player3" and player.Name ~= "Player4" then
		return true
	end
	return false
end

-- Studio Toolbox'tan baska bir hazir Formula Drift haritasi kullanmak istersen:
-- Haritayi Workspace icine atip adini "CustomFDMap" yapman VEYA buraya Asset ID yazman yeterli (0 = Yerlesik 3 Resmi FD Pisti aktif)
GameConfig.CUSTOM_TOOLBOX_MAP_ASSET_ID = 0

-- Ekonomi
GameConfig.STARTING_CASH = 2500
GameConfig.STARTING_TROPHIES = 0
GameConfig.BASE_GARAGE_SLOTS = 4
GameConfig.EXTRA_GARAGE_SLOTS_PASS = 10
GameConfig.MAX_CLONED_SLOTS = 20

-- Drift matematigi (Yariya indirilmis tok hiz ve -%30 azaltilmis kontrollu drift oranina gore kalibre edildi)
GameConfig.MIN_DRIFT_SPEED = 14 -- studs/s
GameConfig.MIN_DRIFT_ANGLE_DEG = 11
GameConfig.MAX_DRIFT_ANGLE_DEG = 58
GameConfig.COMBO_GRACE_TIME = 2.6 -- sn
GameConfig.WALL_HIT_IMPULSE = 22 -- bu hiz dususu combo kirar
GameConfig.SCORE_TO_CASH_RATIO = 0.11 -- 1000 skor ~= $110 temel nakit
GameConfig.SCORE_TO_XP_RATIO = 0.03 -- 1000 skor ~= 30 Sezon XP
GameConfig.MAX_COMBO_MULTIPLIER = 10

-- Gelismis Coklu Para Kazanma Sistemi (Driving Empire / Car Dealership Tycoon modeli)
GameConfig.DRIVE_STUDS_PER_KM = 1000 -- her 1.000 stud = 1.0 KM surus odulu
GameConfig.DRIVE_CASH_PER_KM = 650   -- 1 KM basina temel surus parasi (arac driveMult ile carpilir!)
GameConfig.NEAR_MISS_DISTANCE = 15   -- makas mesafesi (studs)
GameConfig.NEAR_MISS_MIN_SPEED = 42  -- min hiz (studs/s)
GameConfig.NEAR_MISS_REWARD = 180    -- yakin makas nakit odulu
GameConfig.NEAR_MISS_COOLDOWN = 2.2  -- ayni araca makas suresi
GameConfig.DEALERSHIP_PAYOUT_SEC = 60 -- her 60 saniyede bir sahip olunan tum Porsche'lerden Galeri Kira Geliri!
GameConfig.SPEED_TRAP_COOLDOWN_SEC = 12

-- Oynama Suresi Maas Sandiklari (Playtime Milestones)
GameConfig.PLAYTIME_REWARDS = {
	{ id = 1, minutes = 3, cash = 1500, trophies = 1, label = "3 Dk: $1.500 + 1 Kupa" },
	{ id = 2, minutes = 8, cash = 3500, trophies = 2, label = "8 Dk: $3.500 + 2 Kupa" },
	{ id = 3, minutes = 15, cash = 7500, trophies = 4, label = "15 Dk: $7.500 + 4 Kupa" },
	{ id = 4, minutes = 25, cash = 15000, trophies = 8, label = "25 Dk: $15.000 + 8 Kupa" },
	{ id = 5, minutes = 40, cash = 30000, trophies = 15, label = "40 Dk: $30.000 + 15 Kupa" },
}

-- Multiplayer Yaris Odulleri
GameConfig.RACE_LOBBY_WAIT_SEC = 14
GameConfig.RACE_COUNTDOWN_SEC = 3
GameConfig.RACE_MAX_TIME_SEC = 165
GameConfig.RACE_REWARDS = {
	[1] = { cash = 8500, trophies = 15, xp = 320 },
	[2] = { cash = 5200, trophies = 9, xp = 210 },
	[3] = { cash = 3400, trophies = 5, xp = 140 },
	default = { cash = 1600, trophies = 2, xp = 80 },
}

GameConfig.MULTIPLIER_THRESHOLDS = {
	{ score = 0, mult = 1 },
	{ score = 1200, mult = 2 },
	{ score = 3000, mult = 3 },
	{ score = 6000, mult = 4 },
	{ score = 10500, mult = 5 },
	{ score = 16500, mult = 6 },
	{ score = 24000, mult = 7 },
	{ score = 33000, mult = 8 },
	{ score = 45000, mult = 9 },
	{ score = 60000, mult = 10 },
}

-- Tandem ayarlari
GameConfig.TANDEM_DISTANCE = 35 -- studs
GameConfig.TANDEM_HEADING_MAX_DIFF_DEG = 55
GameConfig.TANDEM_MAX_MULTIPLIER = 10
GameConfig.TANDEM_STEP_SECONDS = 1.6

-- Nitro
GameConfig.NITRO_MAX = 100
GameConfig.NITRO_DRAIN_PER_SEC = 28
GameConfig.NITRO_REGEN_IDLE = 6
GameConfig.NITRO_REGEN_DRIFT = 22
GameConfig.NITRO_FORCE_MULT = 1.48

-- Street Meet (30 dk = 1800 sn)
GameConfig.MEET_INTERVAL_SEC = 1800
GameConfig.MEET_GATHER_SEC = 40
GameConfig.MEET_VOTING_SEC = 120
GameConfig.MEET_RESULTS_SEC = 18
GameConfig.MEET_VOTE_PARTICIPATION_CASH = 750
GameConfig.MEET_VOTE_PARTICIPATION_TROPHIES = 2
GameConfig.MEET_PODIUM_REWARDS = {
	[1] = { cash = 8000, trophies = 25, xp = 300 },
	[2] = { cash = 4500, trophies = 14, xp = 180 },
	[3] = { cash = 2500, trophies = 8, xp = 110 },
}

GameConfig.MEET_LOCATIONS = {
	{
		id = "SummitOverlook",
		name = "Weissach Zirve Terasi",
		description = "Neon isikli panoramik dag zirvesi",
		center = Vector3.new(0, 62.0, -722),
		slots = 8,
	},
	{
		id = "NeonDocks",
		name = "Neon Liman Rihtimi",
		description = "Konteyner ve vincler arasi genis drift sahasi",
		center = Vector3.new(612, 2.5, 205),
		slots = 8,
	},
	{
		id = "UndergroundMeet",
		name = "Yeralti Neon Otoparki",
		description = "Mor neon kolonlu kapali meet alani",
		center = Vector3.new(-578, 2.5, 180),
		slots = 8,
	},
}

-- FTUE (Ilk 60 Saniye)
GameConfig.FTUE_FIRST_DRIFT_TARGET = 1200
GameConfig.FTUE_FIRST_DRIFT_BONUS_CASH = 1200
GameConfig.FTUE_FREE_MOD_CHOICES = {
	{ id = "gold_rim", label = "Altin 6-Kollu Jant", kind = "rim", itemId = "rim_6spoke_gold" },
	{ id = "blue_flame", label = "Mavi Turbo Alev", kind = "flame", itemId = "flame_cyber_blue" },
}

-- Apex Clipping Zones (Dag gecidi gorev/bonus)
GameConfig.APEX_BONUS_CASH = 350
GameConfig.APEX_COOLDOWN_SEC = 10

-- Hava & Sunucu Eventleri
GameConfig.WEATHER_CYCLE_SEC = 240
GameConfig.RAINY_MEET_EVENT_DURATION = 900 -- 15 dk
GameConfig.RAINY_MEET_CASH_MULT = 2.0
GameConfig.CASH_BOOST_DURATION = 3600 -- 1 saat
GameConfig.CASH_BOOST_MULT = 2.0
GameConfig.VIP_CASH_MULT = 2.0

-- Anti-Exploit tavanlari (Sinirsiz vites ve yuksek hiz denemeleri icin genis tavan!)
GameConfig.MAX_ALLOWED_SPEED = 2000
GameConfig.MAX_SCORE_PER_TICK = 4500
GameConfig.DRIFT_TICK_MIN_INTERVAL = 0.35
GameConfig.CHAT_COOLDOWN_SEC = 2.0
GameConfig.PLATE_MAX_LENGTH = 8

-- 7 Gunluk Giris Serisi
GameConfig.DAILY_LOGIN_REWARDS = {
	{ day = 1, cash = 1500, trophies = 0, xp = 80, label = "$1,500" },
	{ day = 2, cash = 2500, trophies = 2, xp = 100, label = "$2,500 + 2 Kupa" },
	{ day = 3, cash = 4000, trophies = 3, xp = 120, label = "$4,000 + 3 Kupa" },
	{ day = 4, cash = 6000, trophies = 5, xp = 160, label = "$6,000 + 5 Kupa" },
	{ day = 5, cash = 8500, trophies = 7, xp = 200, label = "$8,500 + 7 Kupa" },
	{ day = 6, cash = 12000, trophies = 10, xp = 260, label = "$12,000 + 10 Kupa" },
	{ day = 7, cash = 20000, trophies = 20, xp = 400, label = "$20,000 + 20 Kupa + Kasa!" },
}

-- Nadirlik renkleri
GameConfig.TIER_COLORS = {
	Street = Color3.fromRGB(160, 178, 200),
	Tuner = Color3.fromRGB(64, 212, 255),
	Pro = Color3.fromRGB(190, 95, 255),
	CarbonMaster = Color3.fromRGB(255, 196, 61),
	MidnightSecret = Color3.fromRGB(255, 65, 175),
}

GameConfig.TIER_LABELS = {
	Street = "Street",
	Tuner = "Tuner",
	Pro = "Pro",
	CarbonMaster = "Carbon Master",
	MidnightSecret = "Midnight Secret",
}

return GameConfig
