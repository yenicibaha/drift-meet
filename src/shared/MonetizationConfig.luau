--!strict
-- MonetizationConfig.luau: 7 Gamepass + 7 Developer Product + Season Pass + Studio Sandbox

local MonetizationConfig = {}

-- Studio icinde gercek Asset ID 0 ise tek tikla test satin almasina izin verir.
-- Canli yayinda GERCEK Gamepass / Product ID'lerinizi asagiya girin!
MonetizationConfig.ALLOW_STUDIO_SANDBOX_PURCHASES = true
MonetizationConfig.PRIVATE_SERVER_PRICE = 99

MonetizationConfig.GAMEPASSES = {
	{
		key = "VIPTuner",
		id = 0,
		name = "VIP Tuner",
		price = 399,
		description = "x2 drift nakdi, altin meet rozeti ve VIP plaka cercevesi.",
	},
	{
		key = "ProBodykitStance",
		id = 0,
		name = "Pro Bodykit & Stance",
		price = 349,
		description = "Tum widebody kitler ve -14 dereceye kadar pro camber ayari.",
	},
	{
		key = "ExhaustSoundFlame",
		id = 0,
		name = "Egzoz Sesi & Alev",
		price = 249,
		description = "Ozel pop-bang/anti-lag motor sesleri ve renkli egzoz alevleri.",
	},
	{
		key = "ProPhotoMode",
		id = 0,
		name = "Pro Fotograf Modu",
		price = 199,
		description = "Serbest drone kamera, Depth-of-Field odak ve ozel sinematik filtreler.",
	},
	{
		key = "ExtraGarageSlots",
		id = 0,
		name = "Ekstra Garaj Slotu (+10)",
		price = 299,
		description = "10 ekstra modifiye proje/preset kayit yuvasi acar.",
	},
	{
		key = "CustomPlateTint",
		id = 0,
		name = "Ozel Plaka & Cam Filmi",
		price = 149,
		description = "Tum araclarda ozel plaka metni ve premium renkli cam filmleri.",
	},
	{
		key = "VIPGarageShowroom",
		id = 0,
		name = "VIP Garaj / Cati Showroom",
		price = 249,
		description = "Merkez plazadaki neon aydinlatmali cati showroom alanina erisim.",
	},
}

MonetizationConfig.PRODUCTS = {
	{
		key = "StarterTunerPack",
		id = 0,
		name = "Baslangic Tuner Paketi",
		price = 49,
		oneTime = true,
		description = "1x 911 (992) Turbo S + 2 ozel jant + Neon boya (Tek seferlik firsat!).",
	},
	{
		key = "PaintSmokeCrate",
		id = 0,
		name = "Boya & Duman Kasasi",
		price = 79,
		oneTime = false,
		isRandom = true,
		description = "Olasiliklari acik gosterilen ozel boya veya lastik dumani kasasi.",
	},
	{
		key = "MidnightWrapPack",
		id = 0,
		name = "Midnight Kaplama Paketi",
		price = 199,
		oneTime = false,
		description = "Midnight Aurora + Siber Izgara + Gokkusagi Dumanini dogrudan acar!",
	},
	{
		key = "ExhaustHornFX",
		id = 0,
		name = "Egzoz / Korna Ozel Efekti",
		price = 99,
		oneTime = false,
		description = "Mavi Turbo Alev + Plazma Mor Alev + Ozel patlama bonusu.",
	},
	{
		key = "RainyNightMeetEvent",
		id = 0,
		name = "Yagmurlu Gece Meet Eventi",
		price = 199,
		oneTime = false,
		description = "Tum sunucuda 15 dk x2 drift nakdi + sinematik firtina atmosferi!",
	},
	{
		key = "ClonePresetSlot",
		id = 0,
		name = "Preset Slot Kopyalama (+1)",
		price = 129,
		oneTime = false,
		description = "Ekstra bir kayitli modifiye profili yuvasi ekler.",
	},
	{
		key = "CashBoost1Hr",
		id = 0,
		name = "Nakit Hizlandirma (1 Saat x2)",
		price = 69,
		oneTime = false,
		description = "Drift ve tandem nakit kazancini 60 dakika boyunca 2x yapar.",
	},
}

MonetizationConfig.SEASON_PASS = {
	key = "MidnightSeasonPass",
	seasonName = "Sezon 1: Midnight",
	price = 399,
	id = 0,
	durationDays = 40,
}

MonetizationConfig.GAMEPASSES_BY_KEY = {}
MonetizationConfig.GAMEPASSES_BY_ID = {}
for _, gp in ipairs(MonetizationConfig.GAMEPASSES) do
	MonetizationConfig.GAMEPASSES_BY_KEY[gp.key] = gp
	if gp.id > 0 then
		MonetizationConfig.GAMEPASSES_BY_ID[gp.id] = gp
	end
end

MonetizationConfig.PRODUCTS_BY_KEY = {}
MonetizationConfig.PRODUCTS_BY_ID = {}
for _, pr in ipairs(MonetizationConfig.PRODUCTS) do
	MonetizationConfig.PRODUCTS_BY_KEY[pr.key] = pr
	if pr.id > 0 then
		MonetizationConfig.PRODUCTS_BY_ID[pr.id] = pr
	end
end

return MonetizationConfig
