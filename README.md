# Drift Meet (Roblox / Rojo 7)

Blur × Porsche temalı gece neon drift ve yarış oyunu.

## Özellikler
- **Gece Neon Pist Aydınlatması:** 6 pistin tamamında (`IstanbulPark`, `Interlagos`, `TheThermalClub`, `RedBullRing`, `NurburgringGP`, `UtahMotorsports`) dengeli gece yarışı atmosferi, neon kemerler ve çift renkli kenar rayları.
- **Sabit, Titreşimsiz Araç Farları & 4 Taraflı Alt Neon:** Tek merkez `SpotLight` + uzun menzilli saydam `Beam` ışık konileri (`~105 stud`), 4 barlı neon alt aydınlatma.
- **Gerçekçi Yay-Sönümleyici Drift Fiziği:** Hafif açılarla (`az az`) yanlama, karşı açıya doğal geri tepme (whip-back recoil), sınırsız vites (`1..∞`, her viteste `%5` max devir düşüşü).
- **Çok Oyunculu Optimizasyonu:** 24 slotlu başlangıç gridi, araç çarpışmasızlık + iç içe geçmede devir kesici ve rastgele asimetrik yavaşlatma, önbellekli görsel güncellemeler ve 10 Hz checkpoint taraması.

## Kurulum & Derleme
1. `assets/PremadeMaps/*.rbxmx` büyük üçüncü taraf pist dosyaları (295 MB) repo dışında tutulmuştur.
2. `rojo build default.project.json -o DriftMeet.rbxl` ile binary proje üretilir.
3. Ayrıntılar için [KURULUM_VE_YAYINLAMA.md](KURULUM_VE_YAYINLAMA.md) dosyasına bakın.
