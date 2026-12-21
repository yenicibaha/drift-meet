# Drift Meet (Roblox / Rojo 7)

[![DriftMeet CI](https://github.com/yenicibaha/drift-meet/actions/workflows/ci.yml/badge.svg)](https://github.com/yenicibaha/drift-meet/actions/workflows/ci.yml)

Blur × Porsche temalı gece neon drift ve yarış oyunu.

## Özellikler
- **Gece Neon Pist Aydınlatması & Anında Açılan Showroom:** 6 pistin tamamında (`IstanbulPark`, `Interlagos`, `TheThermalClub`, `RedBullRing`, `NurburgringGP`, `UtahMotorsports`) neon kemerler ve çift renkli kenar rayları; ana menüde 0. karede yanan showroom ışıkları ve `GetBoundingBox()` ile podyuma sıfır oturan 3D önizleme.
- **Sabit, Temiz Çift Far & 4 Taraflı Alt Neon:** Burunda sabit çift `SpotLight` (`HeadlightLampL/R`, kırık/titreşen `Beam` yok), 4 barlı neon alt aydınlatma.
- **Gerçekçi Yay-Sönümleyici Drift & Fren Fiziği:** Hafif açılarla (`az az`) yanlama, karşı açıya doğal geri tepme (`~22%` whip-back recoil), modele/fiyata göre kademeli frenleme (`38..99`), drift atarken vites yükseltme (`power-shift`), sınırsız vites (`1..∞`, her viteste `%5` max devir düşüşü) ve geri giderken otomatik ön kamera.
- **Çok Oyunculu & Çocuk Dostu UX:** 24 slotlu başlangıç gridi, çarpışmasızlık + iç içe geçmede devir kesici ve rastgele asimetrik yavaşlatma, varsayılan gizli aç/kapa (`💬`) Chat/Auto-Translate, canlı ilk drift ödülü (`VehicleService.applyLiveMod`), hızlı `💡 Far • 📯 Korna • 🎵 Radyo` çubuğu.

## Doğrulama & Derleme
```bash
python3 tools/verify_project.py        # Tam yerel kontrol (binary + tüm asset'ler)
python3 tools/verify_project.py --ci   # GitHub Actions CI kontrolü
rojo build default.project.json -o DriftMeet.rbxl
```

## Not
- `assets/PremadeMaps/*.rbxmx` büyük üçüncü taraf pist dosyaları (295 MB) repo boyutunu küçük tutmak için `.gitignore` kapsamındadır.
- Ayrıntılar için [KURULUM_VE_YAYINLAMA.md](KURULUM_VE_YAYINLAMA.md) dosyasına bakın.
