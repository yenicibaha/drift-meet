# Drift Meet (Roblox / Rojo 7)

[![DriftMeet CI](https://github.com/yenicibaha/drift-meet/actions/workflows/ci.yml/badge.svg)](https://github.com/yenicibaha/drift-meet/actions/workflows/ci.yml)

Blur × Porsche temalı gece neon drift ve yarış oyunu.

## Özellikler
- **Bariyer Neonları & Yükleme Ekranı:** 10 pistin tamamında (`IstanbulPark`, `Interlagos`, `TheThermalClub`, `RedBullRing`, `NurburgringGP`, `UtahMotorsports`, `CircuitoDeJerez`, `SuzukaCircuit`, **`EbisuDriftArena`**, **`TougeDriftPass`**) yalnızca gerçek yol bariyerlerine oturan güçlü neon ışık şeritleri; ışıklar/dokular yüklenmeden açılmayan animasyonlu yükleme ekranı (`ContentProvider:PreloadAsync`); lobide sürekli dönen ve serbestçe zoom yapılabilen (`➕/➖`, tekerlek, pinch) 3D showroom.
- **16 Tamamen Farklı Araç Modeli + LED Fener Far + Stop Işığı + Neon Alt LED:** Her Porsche modeli kendi özgün gövde, far, kanat ve egzoz anatomisiyle görünür; burunda sabit çift odaklanmış LED fener farı (`Angle = 46`, `Brightness = 3.4`), frende parlayan kırmızı arka `SpotLight` stop ışığı (`0.65 → 3.4`), 4 taraflı alt neon LED şerit + yere yansıyan `SurfaceLight`.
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
