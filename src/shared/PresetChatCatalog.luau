--!strict
-- PresetChatCatalog.luau: Yas dogrulama segmentasyonuna uyumlu hazir hizli mesajlar

local PresetChatCatalog = {}

PresetChatCatalog.MESSAGES = {
	{ id = "meet", text = "Meet'e Gel! 📍", color = Color3.fromRGB(0, 232, 255) },
	{ id = "tandem", text = "Tandem Yapalim! 🔥", color = Color3.fromRGB(255, 118, 48) },
	{ id = "clean", text = "Temiz Arac! ✨", color = Color3.fromRGB(255, 212, 68) },
	{ id = "convoy", text = "Konvoy Basliyor! 🚗💨", color = Color3.fromRGB(164, 92, 255) },
	{ id = "photo", text = "Fotograf Cekiyoruz! 📸", color = Color3.fromRGB(255, 86, 186) },
	{ id = "touge", text = "Dag Gecidine! ⛰️", color = Color3.fromRGB(82, 255, 168) },
	{ id = "docks", text = "Liman Sahasina! ⚓", color = Color3.fromRGB(64, 178, 255) },
	{ id = "legend", text = "Efsane Drift! 🏆", color = Color3.fromRGB(255, 198, 62) },
}

PresetChatCatalog.BY_ID = {}
for _, msg in ipairs(PresetChatCatalog.MESSAGES) do
	PresetChatCatalog.BY_ID[msg.id] = msg
end

return PresetChatCatalog
