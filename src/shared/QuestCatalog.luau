--!strict
-- QuestCatalog.luau: Gunluk gorevler ve Sezon 1 Midnight Battle Pass odulleri

local QuestCatalog = {}

QuestCatalog.DAILY_QUESTS = {
	{
		id = "q_drift_score_15k",
		title = "Tek Komboda 15.000 Skor",
		description = "Kesintisiz bir drift kombosuyla 15.000 puana ulas.",
		target = 15000,
		metric = "bestCombo",
		rewardCash = 3500,
		rewardTrophies = 2,
		rewardXP = 140,
	},
	{
		id = "q_tandem_5",
		title = "Tandem Ustasi",
		description = "Baska bir aracla yakin drift yaparak 5 Tandem tick'i topla.",
		target = 5,
		metric = "tandemCount",
		rewardCash = 4000,
		rewardTrophies = 3,
		rewardXP = 160,
	},
	{
		id = "q_apex_3",
		title = "Dag Gecidi Apex Avcisi",
		description = "Neon Touge virajlarindaki 3 Apex bolgesinden driftle gec.",
		target = 3,
		metric = "apexHits",
		rewardCash = 3000,
		rewardTrophies = 2,
		rewardXP = 130,
	},
	{
		id = "q_photo_2",
		title = "TikTok Kareleri",
		description = "Fotograf Modunu acip 2 kare yakala.",
		target = 2,
		metric = "photosTaken",
		rewardCash = 2000,
		rewardTrophies = 1,
		rewardXP = 100,
	},
	{
		id = "q_meet_vote",
		title = "Street Meet Jurisi",
		description = "Aktif bir Street Meet oylamasinda oy kullan.",
		target = 1,
		metric = "meetVotes",
		rewardCash = 2500,
		rewardTrophies = 3,
		rewardXP = 120,
	},
}

-- Sezon 1: Midnight Battle Pass (15 kademe)
QuestCatalog.SEASON_TIERS = {
	{ tier = 1, xp = 100, free = { kind = "cash", amount = 2000, label = "$2,000" }, premium = { kind = "paint", id = "paint_acid_cyan", label = "Asit Camgobegi" } },
	{ tier = 2, xp = 250, free = { kind = "trophy", amount = 2, label = "2 Kupa" }, premium = { kind = "cash", amount = 6000, label = "$6,000" } },
	{ tier = 3, xp = 450, free = { kind = "cash", amount = 3500, label = "$3,500" }, premium = { kind = "smoke", id = "smoke_pink", label = "Sakura Duman" } },
	{ tier = 4, xp = 700, free = { kind = "cash", amount = 4500, label = "$4,500" }, premium = { kind = "rim", id = "rim_cyber_cyan", label = "Siber Neon Jant" } },
	{ tier = 5, xp = 1000, free = { kind = "trophy", amount = 4, label = "4 Kupa" }, premium = { kind = "smoke", id = "smoke_violet", label = "Mor Sis Duman" } },
	{ tier = 6, xp = 1350, free = { kind = "cash", amount = 6000, label = "$6,000" }, premium = { kind = "paint", id = "paint_hyper_magenta", label = "Hiper Magenta" } },
	{ tier = 7, xp = 1750, free = { kind = "trophy", amount = 5, label = "5 Kupa" }, premium = { kind = "cash", amount = 12000, label = "$12,000" } },
	{ tier = 8, xp = 2200, free = { kind = "cash", amount = 8500, label = "$8,500" }, premium = { kind = "flame", id = "flame_violet", label = "Plazma Mor Alev" } },
	{ tier = 9, xp = 2700, free = { kind = "trophy", amount = 6, label = "6 Kupa" }, premium = { kind = "paint", id = "paint_gold_chrome", label = "Altin Krom" } },
	{ tier = 10, xp = 3300, free = { kind = "cash", amount = 12000, label = "$12,000" }, premium = { kind = "spoiler", id = "wing_neon_halo", label = "Neon Halo Kanat" } },
	{ tier = 11, xp = 3950, free = { kind = "trophy", amount = 8, label = "8 Kupa" }, premium = { kind = "smoke", id = "smoke_rainbow", label = "Gokkusagi Duman" } },
	{ tier = 12, xp = 4650, free = { kind = "cash", amount = 16000, label = "$16,000" }, premium = { kind = "paint", id = "paint_midnight_aurora", label = "Midnight Aurora" } },
	{ tier = 13, xp = 5400, free = { kind = "trophy", amount = 10, label = "10 Kupa" }, premium = { kind = "rim", id = "rim_rainbow_glow", label = "Aurora RGB Jant" } },
	{ tier = 14, xp = 6200, free = { kind = "cash", amount = 22000, label = "$22,000" }, premium = { kind = "paint", id = "paint_cyber_grid", label = "Siber Izgara" } },
	{ tier = 15, xp = 7200, free = { kind = "trophy", amount = 18, label = "18 Kupa" }, premium = { kind = "car", id = "Weissach918", label = "918 Weissach Hyper!" } },
}

return QuestCatalog
