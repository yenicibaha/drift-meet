# 🚗 Drift Meet — Kurulum, Test ve Yayınlama Rehberi

Bu proje **hem doğrudan Roblox Studio (`DriftMeet.rbxlx`) hem de Rojo 7 (`default.project.json`)** ile tam uyumludur.

---

## 0. Kurulu Ortam (`/Volumes/Dev` Diski)

Dahili diski doldurmamak için tüm Roblox araçları ve önbellekleri **`/Volumes/Dev`** diskinde kuruludur:
- **Roblox Studio:** `/Volumes/Dev/Applications/RobloxStudio.app` *(Spotlight linki: `~/Applications/RobloxStudio.app`)*
- **Roblox Player:** `/Volumes/Dev/Applications/Roblox.app` *(Spotlight linki: `~/Applications/Roblox.app`)*
- **Rojo CLI (v7.8.1) & Luau CLI (0.751):** `/Volumes/Dev/Roblox/bin/` *(`~/.local/bin` ve `$PATH`'e eklendi)*
- **Rojo Studio Eklentisi:** `/Volumes/Dev/Roblox/Plugins/Rojo.rbxm` *(`~/Documents/Roblox/Plugins` sembolik linki ile aktif)*
- **Önbellekler:** `/Volumes/Dev/Roblox/Caches.Studio` & `Caches.Player`

---

## 1. Hızlı Başlangıç (Tek Tıkla Test)

1. **`/Users/baha/roblox studio/DriftMeet/DriftMeet.rbxl`** dosyasını **Roblox Studio**'da aç.
2. Yukarıdaki **Play (F5)** tuşuna bas.
3. Açılışta otomatik olarak **BLUR × Porsche 3D Holografik Lobi Garajında** başlarsın (Hazır Roblox `MainMenuTemplate` + `HUDKitTemplate` arayüz şablonlarıyla):
   - Döner podyumda seçili Porsche modelinin canlı 3D önizlemesini, **Hız (`208..336 KM/H`)**, **Motor/Şanzıman (`PDK / Manuel • 9.0k RPM`)** ve **Drift Oranı (`%36..%82`)** çubuklarını görürsün.
   - **`🚗 Araç Seç`** ve **`🔧 Modifiye`** menüleri sağ kenarda açılır; ekranın ortasındaki 3D Porsche'yi **fareyle sürükleyerek 360° çevirebilir**, tekerlekle yakınlaşıp uzaklaşabilir veya `Ön / Yan / Arka / Üst` butonlarıyla her açıdan inceleyebilirsin.
   - **`🗺️ Pist Seç`** butonuyla **10 gerçek 3D gece neon pistinden** (*İstanbul Park*, *Interlagos*, *The Thermal Club*, *Red Bull Ring*, *Nürburgring GP*, *Utah Motorsports*, *Circuito de Jerez*, *Suzuka Circuit*, **Ebisu Drift Park**, **Midnight Touge Drift**) istediğini seç (`OYNA!` butonuna basınca oyuna girer!).
   - Tüm pistlerde **sadece gerçek bariyerlere takılı güçlü neon şeritler**, **yükleme ekranı (`Işıklar & Dokular Yükleniyor...`)**, **16 tamamen farklı Porsche gövdesi**, **odaklı LED fener farlar**, **parlak kırmızı LED stop ışıkları**, **4 taraflı alt neon LED**, **duvara çarpma efekti + anında hız sıfırlama + etki-tepki geri savrulma**, **BLUR 3'lü Holografik Güç Şeritleri** ve **24 slotlu çok oyunculu başlangıç gridi** yer alır.
   - Oyun kurucusuna (`GameConfig.isOwner` — Studio'da sen ve yayınlandığında `game.CreatorId` / `baha`) özel **👑 SINIRSIZ PARA & KUPA** otomatik tanımlıdır; normal oyuncular ise standart ekonomiyle oynar.

### Kontroller & NFS Yol Mıknatısı (Road Magnet)
| Aksiyon | PC | Mobil |
| :--- | :---: | :---: |
| Gaz / Güçlü Seramik Fren & Geri Vites (Geri viteste ileri giderken tam fren yapar!) | `W / S` | `GAZ / FREN` |
| Direksiyon (Otomatik kontra + %100 Spin-Out koruması) | `A / D` | `◀ / ▶` |
| El Freni (Arabadan zıplatmaz, %100 drift el freni!) / Clutch-Kick | `Space` / `C` | `DRIFT` |
| Arabadan İn / Tekrar Bin | `R` *(yakında `E`)* | `ARACA BİN` / `⚙️ → İn` |
| Kulakçık Vites Büyüt / Ara Gazlı (Rev-Match) Vites Küçült (**Sınırsız vites `1..∞`**, her vites +%5 daha düşük max devir ve gittikçe zorlaşan vites geçişi) | `E` / `Q` | `VITES + / VITES -` |
| Şanzıman Modu (Otomatik PDK ↔ Tam Manuel) | `M` *(veya `⚙️` menüsü)* | `⚙️` Menüsü |
| Nitro | `Shift` | `NITRO` |
| Kamera (4 Mod: NFS Dinamik Drift / Yakın / Kaput / Porsche Kokpit) | `V` | `⚙️ → Kamera (V)` |
| Canlı ECU & Yol Mıknatısı Ayarı | `T` | `⚙️` Menüsü |
| BLUR Power-Up Kullan (`SURGE`, `SHUNT`, `BARGE`, `SHIELD`) | `F` / `1` / `2` / `3` / `Sol Alt` | `⚡ BLUR` |
| **2× Uzun Far** • Korna • Radyo (Hızlı Butonlar hız göstergesinin üstünde!) • Sinyal / 4'lü • Aracı Düzelt • Sohbet/Translate Aç-Kapa | `L` • `G` • `Radyo Butonu` • `Z/X/B` • `H` • `💬` | `💡 Far / 📯 Korna / 🎵 Radyo / 💬` |

### Roblox Studio AI Assistant (`StudioMCP`) Bağlantısı
`~/.gemini/config/mcp_config.json` içine **`Roblox_Studio`** MCP sunucusu (`/Volumes/Dev/Applications/RobloxStudio.app/Contents/MacOS/StudioMCP`) otomatik eklendi. Canlı bağlanmak için Roblox Studio'da:
1. Sağ üstteki **AI Assistant** panelini aç.
2. **`...`** menüsünden **Manage MCP Servers** → **Enable Studio as MCP server** anahtarını aç.
3. Bundan sonra AI doğrudan açık Studio sahnesini inceleyebilir, düzenleyebilir ve test çalıştırabilir!

---

## 2. Studio'da Tüm Satın Almaları Test Etme

`src/shared/MonetizationConfig.luau` içinde `ALLOW_STUDIO_SANDBOX_PURCHASES = true` olduğu için, Studio'da Play modundayken **Mağaza** çekmecesindeki tüm Gamepass'leri, Developer Product'ları ve **Sezon 1 Midnight Pass**'i tek tıkla ücretsiz simüle edip test edebilirsin.

**Street Meet Hızlı Testi:** Alt menüden **Meet → ŞİMDİ BAŞLAT (TEST)** butonuna bas; 3 otoparktan biri açılır, oylama ve podyum ödülleri anında çalışır.

---

## 3. Canlı Yayına Geçiş Kontrol Listesi

1. **Oyunu Yayınla:** Studio → `File → Publish to Roblox`.
2. **DataStore & API Aç:** `Game Settings → Security → Enable Studio Access to API Services` (açık).
3. **Gerçek Gamepass & Product ID'lerini Gir:**
   - Creator Dashboard'da 7 Gamepass ve 7 Developer Product + Sezon Pass oluştur.
   - `ReplicatedStorage → Shared → MonetizationConfig` modülündeki `id = 0` satırlarını gerçek ID'lerle değiştir.
   - Canlıda `ALLOW_STUDIO_SANDBOX_PURCHASES = false` yap.
4. **Özel Motor Sesleri (İsteğe Bağlı):** `ModCatalog.EXHAUST_SOUNDS` içindeki `soundId` alanlarına yüklediğin telifsiz motor/egzoz seslerini yaz.
5. **Private Server Aç:** Creator Dashboard → Monetization → Private Servers = **99 R$/ay**.
6. **100 Engaged 16+ Oyuncu Testi:** [Yol_Haritasi_Drift_Meet.md](../Yol_Haritasi_Drift_Meet.md) dosyasındaki lansman ve 8 haftalık canlı operasyon takvimini izle.

---

## 4. Rojo 7 ile Çalışmak (İsteğe Bağlı)

```bash
cd "/Users/baha/roblox studio/DriftMeet"
rojo serve
```

Studio'da Rojo eklentisinden bağlanarak doğrudan `src/` altındaki `.luau` dosyalarını canlı düzenleyebilirsin. Değişiklik sonrası `DriftMeet.rbxlx` güncellemek için:

```bash
## 5. Multiplayer Test Etme (Studio 2 Oyuncu & Canlı Sunucu)

- **Roblox Studio içinde 2–4 oyuncuyla test:** Üst menüden **`Test → Clients and Servers → 2 Players → Start`** seçeneğine bas; iki ayrı oyuncu penceresi açılır. Bir oyuncu **`🏁 Yarış`** menüsünden veya yoldaki yeşil/pembe **Multiplayer Yarış Grid** alanına girerek yarış başlattığında diğer oyuncunun ekranında üstte **`KATIL`** butonu çıkar ve **8'li Neon Başlangıç Grid'inde** yan yana `3 - 2 - 1 - BAŞLA!` geri sayımıyla yarışırlar!
- **Canlı arkadaşlarla oynama:** `File → Publish to Roblox` yapıp oyun ayarlarından `Permissions → Public / Friends` açtığında arkadaşlarınla aynı sunucuda yarış, tandem, makas ve Street Meet oynayabilirsin.
