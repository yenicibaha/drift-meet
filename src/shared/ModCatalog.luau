--!strict
-- ModCatalog.luau: Boya (18), Bodykit (12), Spoiler (14), Jant (16), Neon, Duman, Alev, Ses ve %100 Kasa Oranlari

local ModCatalog = {}

-- 18+ Boya & Kaplama
ModCatalog.PAINTS = {
	{ id = "paint_obsidian", name = "Obsidyen Siyah", tier = "Street", price = 0, color = Color3.fromRGB(22, 24, 30), material = "SmoothPlastic", reflectance = 0.15 },
	{ id = "paint_pearl_white", name = "Inci Beyazi", tier = "Street", price = 0, color = Color3.fromRGB(240, 243, 248), material = "SmoothPlastic", reflectance = 0.2 },
	{ id = "paint_crimson", name = "Kizil Sokak", tier = "Street", price = 500, color = Color3.fromRGB(225, 38, 60), material = "SmoothPlastic", reflectance = 0.2 },
	{ id = "paint_cobalt", name = "Kobalt Mavi", tier = "Street", price = 500, color = Color3.fromRGB(36, 108, 240), material = "SmoothPlastic", reflectance = 0.22 },
	{ id = "paint_sunburst", name = "Gunes Turuncusu", tier = "Street", price = 600, color = Color3.fromRGB(255, 130, 32), material = "SmoothPlastic", reflectance = 0.2 },
	{ id = "paint_emerald", name = "Zumrut Yesil", tier = "Street", price = 600, color = Color3.fromRGB(26, 185, 118), material = "SmoothPlastic", reflectance = 0.2 },
	{ id = "paint_matte_slate", name = "Mat Fume", tier = "Tuner", price = 1500, color = Color3.fromRGB(64, 72, 86), material = "SmoothPlastic", reflectance = 0.0 },
	{ id = "paint_sakura", name = "Sakura Sedef", tier = "Tuner", price = 1800, color = Color3.fromRGB(255, 128, 188), material = "Metal", reflectance = 0.35 },
	{ id = "paint_acid_cyan", name = "Asit Camgobegi", tier = "Tuner", price = 2000, color = Color3.fromRGB(32, 232, 245), material = "Metal", reflectance = 0.35 },
	{ id = "paint_royal_violet", name = "Gece Moru", tier = "Tuner", price = 2200, color = Color3.fromRGB(132, 62, 248), material = "Metal", reflectance = 0.4 },
	{ id = "paint_sunset_gold", name = "Gunbatimi Altin", tier = "Pro", price = 4500, color = Color3.fromRGB(255, 194, 52), material = "Metal", reflectance = 0.55 },
	{ id = "paint_hyper_magenta", name = "Hiper Magenta", tier = "Pro", price = 5000, color = Color3.fromRGB(255, 42, 160), material = "Metal", reflectance = 0.5 },
	{ id = "paint_toxic_lime", name = "Toksik Limon", tier = "Pro", price = 5000, color = Color3.fromRGB(152, 255, 42), material = "Metal", reflectance = 0.45 },
	{ id = "paint_chrome_silver", name = "Ayna Krom", tier = "CarbonMaster", price = 12000, color = Color3.fromRGB(220, 228, 242), material = "Metal", reflectance = 0.9 },
	{ id = "paint_gold_chrome", name = "Altin Krom", tier = "CarbonMaster", price = 16000, color = Color3.fromRGB(255, 206, 84), material = "Metal", reflectance = 0.92 },
	{ id = "paint_carbon_fiber", name = "Karbon Fiber", tier = "CarbonMaster", price = 14000, color = Color3.fromRGB(32, 34, 40), material = "DiamondPlate", reflectance = 0.25 },
	{ id = "paint_midnight_aurora", name = "Midnight Aurora", tier = "MidnightSecret", price = 0, color = Color3.fromRGB(92, 48, 255), material = "Neon", reflectance = 0.3, animated = "aurora", crateOrWrap = true },
	{ id = "paint_cyber_grid", name = "Siber Izgara", tier = "MidnightSecret", price = 0, color = Color3.fromRGB(0, 238, 255), material = "Neon", reflectance = 0.35, animated = "cyber", crateOrWrap = true },
}

-- 12 Bodykit
ModCatalog.BODYKITS = {
	{ id = "kit_stock", name = "Fabrika", tier = "Street", price = 0, flare = 0, lip = 0.2, skirt = 0.1 },
	{ id = "kit_street_lip", name = "Street Lip", tier = "Street", price = 1200, flare = 0.08, lip = 0.55, skirt = 0.25 },
	{ id = "kit_touge_aero", name = "Touge Aero", tier = "Street", price = 1800, flare = 0.12, lip = 0.7, skirt = 0.3 },
	{ id = "kit_drift_spec", name = "Drift Spec", tier = "Tuner", price = 3200, flare = 0.22, lip = 0.85, skirt = 0.4 },
	{ id = "kit_night_blade", name = "Night Blade", tier = "Tuner", price = 4200, flare = 0.28, lip = 0.95, skirt = 0.48 },
	{ id = "kit_vertex_flow", name = "Apex Flow", tier = "Pro", price = 7500, flare = 0.35, lip = 1.05, skirt = 0.55 },
	{ id = "kit_wide_rocket", name = "Rocket Wide", tier = "Pro", price = 9500, flare = 0.58, lip = 1.15, skirt = 0.65, requiresPass = "ProBodykitStance" },
	{ id = "kit_wide_oni", name = "Oni Widebody", tier = "CarbonMaster", price = 14000, flare = 0.72, lip = 1.3, skirt = 0.75, requiresPass = "ProBodykitStance" },
	{ id = "kit_gt3_track", name = "GT3 Track Wide", tier = "CarbonMaster", price = 18000, flare = 0.82, lip = 1.45, skirt = 0.82, requiresPass = "ProBodykitStance" },
	{ id = "kit_carbon_aero", name = "Carbon Aero Kit", tier = "CarbonMaster", price = 20000, flare = 0.68, lip = 1.35, skirt = 0.78, carbonTrim = true, requiresPass = "ProBodykitStance" },
	{ id = "kit_bosozoku", name = "Neon Silhouette", tier = "MidnightSecret", price = 25000, flare = 0.92, lip = 1.65, skirt = 0.9, neonTrim = true, requiresPass = "ProBodykitStance" },
	{ id = "kit_cyber_hyper", name = "Cyber Hyper Wide", tier = "MidnightSecret", price = 30000, flare = 0.88, lip = 1.55, skirt = 0.88, neonTrim = true, carbonTrim = true, requiresPass = "ProBodykitStance" },
}

-- 14 Spoiler
ModCatalog.SPOILERS = {
	{ id = "wing_none", name = "Spoyler Yok", tier = "Street", price = 0, style = "none" },
	{ id = "wing_lip", name = "Ince Dudak", tier = "Street", price = 600, style = "lip", height = 0.3, width = 0.92 },
	{ id = "wing_ducktail", name = "Ducktail", tier = "Street", price = 1100, style = "ducktail", height = 0.75, width = 1.0 },
	{ id = "wing_oem_arch", name = "Klasik Kemer", tier = "Street", price = 1400, style = "gt", height = 1.15, width = 0.94 },
	{ id = "wing_low_gt", name = "Alcak GT", tier = "Tuner", price = 2400, style = "gt", height = 1.45, width = 1.06 },
	{ id = "wing_drag_flat", name = "Drag Blade", tier = "Tuner", price = 3000, style = "lip", height = 1.0, width = 1.12 },
	{ id = "wing_big_country", name = "High Drift GT", tier = "Pro", price = 5200, style = "gt", height = 2.1, width = 1.24 },
	{ id = "wing_chassis_mount", name = "Chassis Mount", tier = "Pro", price = 6800, style = "chassis", height = 2.45, width = 1.32 },
	{ id = "wing_twin_blade", name = "Cift Katli Kanat", tier = "Pro", price = 7800, style = "twin", height = 2.25, width = 1.26 },
	{ id = "wing_carbon_swan", name = "Carbon Swan-Neck", tier = "CarbonMaster", price = 11500, style = "gt", height = 2.3, width = 1.30, carbon = true },
	{ id = "wing_oni_horn", name = "Oni Split Wing", tier = "CarbonMaster", price = 13500, style = "split", height = 2.0, width = 1.35 },
	{ id = "wing_mega_timeattack", name = "Time Attack Dev", tier = "CarbonMaster", price = 16000, style = "chassis", height = 2.75, width = 1.42, carbon = true },
	{ id = "wing_neon_halo", name = "Neon Halo Kanat", tier = "MidnightSecret", price = 22000, style = "gt", height = 2.2, width = 1.34, neon = true },
	{ id = "wing_cyber_fin", name = "Siber Aero Fin", tier = "MidnightSecret", price = 25000, style = "twin", height = 2.55, width = 1.38, neon = true, carbon = true },
}

-- 16 Jant (Rims)
ModCatalog.RIMS = {
	{ id = "rim_stock", name = "Fabrika 5-Kol", tier = "Street", price = 0, spokes = 5, color = Color3.fromRGB(190, 196, 206), dish = 0.1 },
	{ id = "rim_mesh_silver", name = "Klasik Mesh", tier = "Street", price = 500, spokes = 8, color = Color3.fromRGB(220, 224, 232), dish = 0.2 },
	{ id = "rim_matte_black", name = "Mat Siyah 6-Kol", tier = "Street", price = 700, spokes = 6, color = Color3.fromRGB(34, 36, 42), dish = 0.15 },
	{ id = "rim_gunmetal", name = "Gunmetal Sport", tier = "Street", price = 850, spokes = 5, color = Color3.fromRGB(88, 96, 110), dish = 0.22 },
	{ id = "rim_6spoke_gold", name = "Altin 6-Kollu Jant", tier = "Tuner", price = 1600, spokes = 6, color = Color3.fromRGB(242, 190, 58), dish = 0.28 },
	{ id = "rim_white_drift", name = "Beyaz Rally", tier = "Tuner", price = 1800, spokes = 5, color = Color3.fromRGB(244, 246, 250), dish = 0.24 },
	{ id = "rim_bronze_deep", name = "Bronz Deep Dish", tier = "Tuner", price = 2200, spokes = 6, color = Color3.fromRGB(168, 114, 62), dish = 0.36 },
	{ id = "rim_crimson_lip", name = "Kirmizi Lip", tier = "Tuner", price = 2400, spokes = 7, color = Color3.fromRGB(232, 42, 68), dish = 0.32 },
	{ id = "rim_turbofan", name = "Turbofan Disk", tier = "Pro", price = 4200, spokes = 12, color = Color3.fromRGB(232, 238, 248), dish = 0.12 },
	{ id = "rim_chrome_dish", name = "Krom Deep Dish", tier = "Pro", price = 5000, spokes = 5, color = Color3.fromRGB(240, 245, 255), dish = 0.42 },
	{ id = "rim_cyber_cyan", name = "Siber Neon Jant", tier = "Pro", price = 5800, spokes = 6, color = Color3.fromRGB(22, 238, 255), dish = 0.3, neon = true },
	{ id = "rim_sakura_star", name = "Sakura Yildiz", tier = "CarbonMaster", price = 9500, spokes = 5, color = Color3.fromRGB(255, 112, 192), dish = 0.34, neon = true },
	{ id = "rim_carbon_aero", name = "Karbon Aero", tier = "CarbonMaster", price = 11000, spokes = 8, color = Color3.fromRGB(40, 44, 54), dish = 0.26 },
	{ id = "rim_royal_gold", name = "Kraliyet Altin", tier = "CarbonMaster", price = 12500, spokes = 10, color = Color3.fromRGB(255, 212, 82), dish = 0.40 },
	{ id = "rim_void_violet", name = "Void Mor Neon", tier = "MidnightSecret", price = 16500, spokes = 6, color = Color3.fromRGB(168, 62, 255), dish = 0.38, neon = true },
	{ id = "rim_rainbow_glow", name = "Aurora RGB Jant", tier = "MidnightSecret", price = 20000, spokes = 8, color = Color3.fromRGB(0, 255, 215), dish = 0.42, neon = true },
}

-- Alt Neon / Far / Cam Filmi
ModCatalog.NEONS = {
	{ id = "neon_off", name = "Kapali", price = 0, color = Color3.fromRGB(0, 0, 0), enabled = false },
	{ id = "neon_cyan", name = "Siber Camgobegi", price = 800, color = Color3.fromRGB(0, 232, 255), enabled = true },
	{ id = "neon_pink", name = "Sakura Pembe", price = 800, color = Color3.fromRGB(255, 58, 178), enabled = true },
	{ id = "neon_violet", name = "Mor Neon", price = 900, color = Color3.fromRGB(162, 52, 255), enabled = true },
	{ id = "neon_crimson", name = "Kizil Lazer", price = 900, color = Color3.fromRGB(255, 36, 58), enabled = true },
	{ id = "neon_lime", name = "Toksik Yesil", price = 900, color = Color3.fromRGB(115, 255, 42), enabled = true },
	{ id = "neon_gold", name = "Altin Isik", price = 1200, color = Color3.fromRGB(255, 200, 48), enabled = true },
	{ id = "neon_white", name = "Buz Beyazi", price = 800, color = Color3.fromRGB(235, 245, 255), enabled = true },
	{ id = "neon_rgb", name = "RGB Dalga", price = 3500, color = Color3.fromRGB(255, 80, 200), enabled = true, rgb = true },
}

-- Cam Filmi
ModCatalog.TINTS = {
	{ id = "tint_clear", name = "Acik Cam", price = 0, transparency = 0.55, color = Color3.fromRGB(120, 155, 190) },
	{ id = "tint_smoke", name = "Dumanli", price = 400, transparency = 0.35, color = Color3.fromRGB(35, 42, 56) },
	{ id = "tint_limo", name = "Limo Siyah", price = 800, transparency = 0.14, color = Color3.fromRGB(10, 12, 18), requiresPass = "CustomPlateTint" },
	{ id = "tint_cyan", name = "Buz Camgobegi", price = 1000, transparency = 0.25, color = Color3.fromRGB(20, 165, 210), requiresPass = "CustomPlateTint" },
	{ id = "tint_pink", name = "Neon Pembe", price = 1000, transparency = 0.25, color = Color3.fromRGB(210, 42, 145), requiresPass = "CustomPlateTint" },
	{ id = "tint_gold", name = "Altin Ayna", price = 1200, transparency = 0.2, color = Color3.fromRGB(215, 165, 42), requiresPass = "CustomPlateTint" },
}

-- 8 Lastik Dumani
ModCatalog.TIRE_SMOKES = {
	{ id = "smoke_white", name = "Klasik Beyaz", tier = "Street", price = 0, color = Color3.fromRGB(238, 240, 246) },
	{ id = "smoke_pink", name = "Sakura Pembe", tier = "Tuner", price = 1800, color = Color3.fromRGB(255, 92, 192) },
	{ id = "smoke_cyan", name = "Siber Camgobegi", tier = "Tuner", price = 1800, color = Color3.fromRGB(48, 238, 255) },
	{ id = "smoke_violet", name = "Mor Sis", tier = "Pro", price = 3500, color = Color3.fromRGB(172, 72, 255) },
	{ id = "smoke_gold", name = "Altin Duman", tier = "Pro", price = 4200, color = Color3.fromRGB(255, 206, 72) },
	{ id = "smoke_lime", name = "Toksik Yesil", tier = "Pro", price = 3800, color = Color3.fromRGB(132, 255, 62) },
	{ id = "smoke_crimson", name = "Kizil Alev", tier = "CarbonMaster", price = 7500, color = Color3.fromRGB(255, 48, 62) },
	{ id = "smoke_rainbow", name = "Gokkusagi Duman", tier = "MidnightSecret", price = 0, color = Color3.fromRGB(255, 255, 255), rainbow = true, crateOrWrap = true },
}

-- 6 Egzoz Alevi
ModCatalog.EXHAUST_FLAMES = {
	{ id = "flame_orange", name = "Klasik Turuncu", tier = "Street", price = 0, color1 = Color3.fromRGB(255, 196, 62), color2 = Color3.fromRGB(255, 64, 18) },
	{ id = "flame_cyber_blue", name = "Mavi Turbo Alev", tier = "Tuner", price = 2000, color1 = Color3.fromRGB(120, 240, 255), color2 = Color3.fromRGB(28, 92, 255) },
	{ id = "flame_pink", name = "Sakura Alev", tier = "Pro", price = 4000, color1 = Color3.fromRGB(255, 158, 232), color2 = Color3.fromRGB(255, 28, 138), requiresPass = "ExhaustSoundFlame" },
	{ id = "flame_violet", name = "Plazma Mor", tier = "Pro", price = 4500, color1 = Color3.fromRGB(218, 128, 255), color2 = Color3.fromRGB(110, 22, 255), requiresPass = "ExhaustSoundFlame" },
	{ id = "flame_toxic", name = "Asit Yesil", tier = "CarbonMaster", price = 7000, color1 = Color3.fromRGB(205, 255, 110), color2 = Color3.fromRGB(28, 220, 62), requiresPass = "ExhaustSoundFlame" },
	{ id = "flame_gold", name = "Altin Anti-Lag", tier = "MidnightSecret", price = 11000, color1 = Color3.fromRGB(255, 248, 185), color2 = Color3.fromRGB(255, 162, 18), requiresPass = "ExhaustSoundFlame" },
}

-- 5 Gercek Kayitli Cok-Katmanli Porsche Motor Ses Ailesi (A-Chassis 1.7 Crossfade Mimarisi!)
-- Not: "snd_inline4" seciliyken her Porsche otomatik kendi fabrika motor ailesini (992 GT3 RS / Hava Sogutmali Flat-6 / 911 Turbo S / Carrera GT V10) calar;
-- Diger profiller istendigi araca baska bir Porsche motor swap'i yapmayi saglar!
-- 6 Birbirinden Tamamen Farkli Karakterde Porsche Motor Ses Ailesi (A-Chassis Crossfade Mimarisi!)
ModCatalog.PORSCHE_SOUND_BANKS = {
	gt3_flat6 = {
		startupId = "rbxassetid://106364995636851",
		idleId    = "rbxassetid://124884081325402",
		lowMidId  = "rbxassetid://88321923419414",
		highId    = "rbxassetid://133080401225561",
		redlineId = "rbxassetid://96554832700055",
		offloadId = "rbxassetid://70991059569743",
		pitchScale = 1.04,
		lowEq = 1, midEq = 3, highEq = 4,
	},
	aircooled_flat6 = {
		startupId = "rbxassetid://91877876805400",
		idleId    = "rbxassetid://121964767818229",
		lowMidId  = "rbxassetid://91466488581733",
		highId    = "rbxassetid://91839736703129",
		redlineId = "rbxassetid://84564919455988",
		offloadId = "rbxassetid://91466488581733",
		pitchScale = 0.96,
		lowEq = 4, midEq = 2, highEq = 0,
	},
	turbo_modern = {
		startupId = "rbxassetid://129687950080902",
		idleId    = "rbxassetid://134438723401054",
		lowMidId  = "rbxassetid://82889029251745",
		highId    = "rbxassetid://73047597788670",
		redlineId = "rbxassetid://82889029251745",
		offloadId = "rbxassetid://134438723401054",
		pitchScale = 0.90,
		lowEq = 6, midEq = 1, highEq = -2,
	},
	v10_carrera_gt = {
		startupId = "rbxassetid://72735892803812",
		idleId    = "rbxassetid://90647915937622",
		lowMidId  = "rbxassetid://101246225551309",
		highId    = "rbxassetid://101246225551309",
		redlineId = "rbxassetid://101246225551309",
		offloadId = "rbxassetid://90647915937622",
		pitchScale = 1.14,
		lowEq = -2, midEq = 4, highEq = 6,
	},
	front_v8_transaxle = {
		startupId = "rbxassetid://129687950080902",
		idleId    = "rbxassetid://134438723401054",
		lowMidId  = "rbxassetid://91466488581733",
		highId    = "rbxassetid://82889029251745",
		redlineId = "rbxassetid://73047597788670",
		offloadId = "rbxassetid://121964767818229",
		pitchScale = 0.80,
		lowEq = 8, midEq = 0, highEq = -4,
	},
	taycan_ev = {
		startupId = "rbxassetid://123158775634633",
		idleId    = "rbxassetid://123158775634633",
		lowMidId  = "rbxassetid://123158775634633",
		highId    = "rbxassetid://123158775634633",
		redlineId = "rbxassetid://123158775634633",
		offloadId = "rbxassetid://123158775634633",
		pitchScale = 1.28,
		lowEq = -3, midEq = 3, highEq = 5,
	},
}

ModCatalog.EXHAUST_SOUNDS = {
	{ id = "snd_inline4", name = "Fabrika Orijinal Porsche Motoru", price = 0, familyOverride = nil, basePitch = 1.0, popVolume = 0.04, soundId = "rbxassetid://88321923419414" },
	{ id = "snd_rotary", name = "992 GT3 RS 9.000 RPM Flat-6 Swap", price = 2500, familyOverride = "gt3_flat6", basePitch = 1.02, popVolume = 0.05, soundId = "rbxassetid://73047597788670" },
	{ id = "snd_v6", name = "Klasik Hava Sogutmali 964/930 Flat-6", price = 3500, familyOverride = "aircooled_flat6", basePitch = 0.98, popVolume = 0.05, requiresPass = "ExhaustSoundFlame", soundId = "rbxassetid://91839736703129" },
	{ id = "snd_v8", name = "911 Turbo S Twin-Turbo Spool", price = 5000, familyOverride = "turbo_modern", basePitch = 0.95, popVolume = 0.05, requiresPass = "ExhaustSoundFlame", soundId = "rbxassetid://82889029251745" },
	{ id = "snd_antilag", name = "Carrera GT 5.7L V10 F1 Senfonisi", price = 7500, familyOverride = "v10_carrera_gt", basePitch = 1.05, popVolume = 0.06, requiresPass = "ExhaustSoundFlame", soundId = "rbxassetid://101246225551309" },
}

-- Stance / Fitment Limitleri
ModCatalog.STANCE_LIMITS = {
	rideHeightMin = -0.55,
	rideHeightMax = 0.30,
	camberFreeMax = 6, -- 0..-6 ucretsiz, -7..-14 ProBodykitStance gamepass
	camberProMax = 14,
	wheelOffsetMin = 0.0,
	wheelOffsetMax = 0.45,
}

-- Boya & Duman Kasasi Olasilik Tablosu (TOPLAM TAM %100.0)
ModCatalog.CRATE_ODDS = {
	{ tier = "Street", chance = 50.0, items = {
		{ kind = "paint", id = "paint_crimson" },
		{ kind = "paint", id = "paint_cobalt" },
		{ kind = "paint", id = "paint_sunburst" },
		{ kind = "paint", id = "paint_emerald" },
	}},
	{ tier = "Tuner", chance = 28.0, items = {
		{ kind = "paint", id = "paint_sakura" },
		{ kind = "paint", id = "paint_acid_cyan" },
		{ kind = "smoke", id = "smoke_pink" },
		{ kind = "smoke", id = "smoke_cyan" },
	}},
	{ tier = "Pro", chance = 14.0, items = {
		{ kind = "paint", id = "paint_sunset_gold" },
		{ kind = "paint", id = "paint_hyper_magenta" },
		{ kind = "smoke", id = "smoke_violet" },
		{ kind = "smoke", id = "smoke_gold" },
	}},
	{ tier = "CarbonMaster", chance = 6.2, items = {
		{ kind = "paint", id = "paint_chrome_silver" },
		{ kind = "paint", id = "paint_gold_chrome" },
		{ kind = "smoke", id = "smoke_crimson" },
	}},
	{ tier = "MidnightSecret", chance = 1.8, items = {
		{ kind = "paint", id = "paint_midnight_aurora" },
		{ kind = "paint", id = "paint_cyber_grid" },
		{ kind = "smoke", id = "smoke_rainbow" },
	}},
}

ModCatalog.DIRECT_FALLBACK_PRICE = 25000 -- PolicyService kisitli ulkeler icin dogrudan fiyat

-- Hizli erisim indeksleri
local function indexById(list)
	local map = {}
	for _, item in ipairs(list) do
		map[item.id] = item
	end
	return map
end

ModCatalog.PAINTS_BY_ID = indexById(ModCatalog.PAINTS)
ModCatalog.BODYKITS_BY_ID = indexById(ModCatalog.BODYKITS)
ModCatalog.SPOILERS_BY_ID = indexById(ModCatalog.SPOILERS)
ModCatalog.RIMS_BY_ID = indexById(ModCatalog.RIMS)
ModCatalog.NEONS_BY_ID = indexById(ModCatalog.NEONS)
ModCatalog.TINTS_BY_ID = indexById(ModCatalog.TINTS)
ModCatalog.SMOKES_BY_ID = indexById(ModCatalog.TIRE_SMOKES)
ModCatalog.FLAMES_BY_ID = indexById(ModCatalog.EXHAUST_FLAMES)
ModCatalog.SOUNDS_BY_ID = indexById(ModCatalog.EXHAUST_SOUNDS)

function ModCatalog.getDefaultMods()
	return {
		paint = "paint_crimson",
		bodykit = "kit_stock",
		spoiler = "wing_none",
		rim = "rim_stock",
		neon = "neon_cyan",
		tint = "tint_smoke",
		smoke = "smoke_white",
		flame = "flame_orange",
		sound = "snd_inline4",
		plate = "DRIFT",
		rideHeight = 0,
		camber = 0,
		wheelOffset = 0.08,
	}
end

function ModCatalog.getListByKind(kind: string): ({ any }?, { [string]: any }?)
	if kind == "paint" then return ModCatalog.PAINTS, ModCatalog.PAINTS_BY_ID
	elseif kind == "bodykit" then return ModCatalog.BODYKITS, ModCatalog.BODYKITS_BY_ID
	elseif kind == "spoiler" then return ModCatalog.SPOILERS, ModCatalog.SPOILERS_BY_ID
	elseif kind == "rim" then return ModCatalog.RIMS, ModCatalog.RIMS_BY_ID
	elseif kind == "neon" then return ModCatalog.NEONS, ModCatalog.NEONS_BY_ID
	elseif kind == "tint" then return ModCatalog.TINTS, ModCatalog.TINTS_BY_ID
	elseif kind == "smoke" then return ModCatalog.TIRE_SMOKES, ModCatalog.SMOKES_BY_ID
	elseif kind == "flame" then return ModCatalog.EXHAUST_FLAMES, ModCatalog.FLAMES_BY_ID
	elseif kind == "sound" then return ModCatalog.EXHAUST_SOUNDS, ModCatalog.SOUNDS_BY_ID
	end
	return nil, nil
end

return ModCatalog
