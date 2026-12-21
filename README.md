# Drift Meet (Roblox / Rojo 7)

[![DriftMeet CI](https://github.com/yenicibaha/drift-meet/actions/workflows/ci.yml/badge.svg)](https://github.com/yenicibaha/drift-meet/actions/workflows/ci.yml)

Blur × Porsche temalı gece neon drift ve yarış oyunu.

## Özellikler
- **Gece Neon Pist Aydınlatması & Anında Açılan Showroom:** 8 pistin tamamında (`IstanbulPark`, `Interlagos`, `TheThermalClub`, `RedBullRing`, `NurburgringGP`, `UtahMotorsports`, `CircuitoDeJerez`, `SuzukaCircuit`) kesintisiz çift renkli neon kenar şeritleri ve neon kemerler; ana menüde 0. karede yanan showroom ışıkları ve `GetBoundingBox()` ile podyuma sıfır oturan 3D önizleme.
- **Odaklı LED Fener Far + Gerçek Kırmızı LED Stop + Neon Alt LED:** Burunda sabit çift odaklanmış LED fener farı (`Angle = 46`, `Brightness = 3.4`), frende parlayan kırmızı arka `SpotLight` stop ışığı (`0.65 → 3.4`), 4 taraflı alt neon LED şerit + yere yansıyan `SurfaceLight`.
- **Gerçekçi Yay-Sönümleyici Drift, Çarpma & Fren Fiziği:** Hafif açılarla (`az az`) yanlama, karşı açıya geri tepme (`~22%` whip-back recoil), driftte hafif ivmelenme direnci (`%12..%28`), gaz bırakıldığında akıcı süzülme, modele/fiyata göre frenleme (`38..99`), drift atarken vites yükseltme, duvara çarpmada **anında hız sıfırlama + etki-tepki geri savrulma + kıvılcım/ses efekti**, sınırsız vites (`1..∞`, her viteste `%5` max devir düşüşü) ve geri giderken otomatik ön kamera.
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
