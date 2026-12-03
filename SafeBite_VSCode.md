# SafeBite: VS Code asistanı için proje bağlamı

## Çalışma şekli
- Benimle Türkçe konuş. Kod adım adım ilerlesin, her adımı test edelim.
- **Şu anki görev: sadece barkod akışı.** YOLO, tarif ve acı uyarısına henüz geçme.

## Proje
CME4436 Basics of IoT (DEU), Grup 3: Eda Kırcı, Sena Koç, Sude Özer.
Paylaşımlı alerjen kontrol istasyonu: plakaya ürün konur, Raspberry Pi telefona haber verir,
telefon fotoğraf çeker ve BLE ile Pi'ye yollar, Pi ürünü yerel veritabanında arar,
uygulama aktif kullanıcıya göre sonucu gösterir.

Sonraki aşamalar: YOLO ile yemek ve görünen malzeme tanıma, tarif verisi,
acılı Türk yemekleri listesi ve acı toleransı uyarısı.
Çıkarılanlar: OCR, QR, son kullanma tarihi, envanter, Pi kamerası, load cell, IR sensör, MQTT.

## Ortam
- Pi 4 (2 GB), Raspberry Pi OS 64-bit, `sena@SafeBite`, erişim: Raspberry Pi Connect
- Pi ile telefon arası yalnızca Bluetooth LE (dahili)
- Kod Windows'ta (VS Code) yazılacak. iOS derlemesi Mac'te: git pull, flutter pub get, flutter run --release
- Test telefonu: iPhone. Ücretsiz Apple ID ile yükleme 7 gün geçerli

## Donanım (çalışıyor)
- 3 buton paralel, 10 kΩ üzerinden GPIO5 (pin 29), diğer uçlar GND (pin 39)
- Kırmızı LED: GPIO20 (pin 38), 1 kΩ, GND
- Dahili pull-up. Direnç değerleri renk kodundan tahmin, ölçülmedi

## Durum
- Çalışıyor: butonlar, LED, BLE sunucusu, iPhone bağlantısı (nRF Connect'te 0x31 / 0x30)
- Yazılmadı veya test edilmedi: Flutter uygulaması, fotoğraf aktarımı, barkod, ürün veritabanı

## BLE protokolü
Cihaz adı: `SafeBite`. Servis: `12345678-1234-5678-1234-56789abcdef0`

| Karakteristik (son hane) | Yön | Özellik | İçerik |
|---|---|---|---|
| ...def1 (var) | Pi → telefon | read, notify | "1" ürün var, "0" yok |
| ...def2 (eklenecek) | telefon → Pi | write | önce "S<bayt sayısı>", sonra JPEG parçaları |
| ...def3 (eklenecek) | Pi → telefon | read, notify | sonuç JSON, en fazla yaklaşık 180 bayt |

Sonuç örneği: `{"s":"ok","n":"Ürün adı","a":["milk","gluten"],"t":["nuts"]}`
`s`: `ok`, `no_barcode`, `not_found`, `unverified`

## Mevcut Pi kodu (~/ble.py, çalışıyor)
```python
import asyncio
from gpiozero import Button, LED
from bless import (BlessServer, GATTCharacteristicProperties as P,
                   GATTAttributePermissions as A)

SERVICE = "12345678-1234-5678-1234-56789abcdef0"
CHAR    = "12345678-1234-5678-1234-56789abcdef1"

async def main():
    buton, led = Button(5), LED(20)
    server = BlessServer(name="SafeBite")
    server.read_request_func = lambda c, **kw: c.value
    await server.add_new_service(SERVICE)
    await server.add_new_characteristic(
        SERVICE, CHAR, P.read | P.notify, bytearray(b"0"), A.readable)
    await server.start()
    print("SafeBite yayinda")

    onceki = None
    while True:
        var = buton.is_pressed
        if var != onceki:
            led.value = var
            server.get_characteristic(CHAR).value = bytearray(b"1" if var else b"0")
            server.update_value(SERVICE, CHAR)
            print("Urun var" if var else "Urun yok")
            onceki = var
        await asyncio.sleep(0.2)

asyncio.run(main())
```
Çalıştırma:
```bash
sudo rfkill unblock bluetooth
~/ble/bin/python ~/ble.py
```
venv: `python3 -m venv --system-site-packages ~/ble`, paket: `bless`

## Barkod görevi (sırayla)

### 1. Pi: fotoğraf alma
`await server.start()` öncesine (test edilmedi):
```python
    buf, boyut = bytearray(), [0]
    def yaz(c, value, **kw):
        if value[:1] == b"S" and value[1:].isdigit():
            boyut[0] = int(value[1:]); buf.clear(); return
        buf.extend(value)
        if boyut[0] and len(buf) >= boyut[0]:
            open("foto.jpg", "wb").write(buf)
            print("Foto alindi", len(buf)); boyut[0] = 0
    server.write_request_func = yaz
    await server.add_new_characteristic(
        SERVICE, CHAR[:-1] + "2", P.write, None, A.writeable)
```

### 2. Pi: ürün veritabanı (SQLite, offline)
- Tablo: `products(code TEXT PRIMARY KEY, name TEXT, allergens TEXT, traces TEXT)`
- `build_db.py`: elimizdeki ürünlerin barkod listesini internet varken bir kez çeker:
  `https://world.openfoodfacts.org/api/v2/product/<barkod>.json?fields=product_name,allergens_tags,traces_tags`
  (açıklayıcı bir User-Agent gönder)
- Çalışma anında internet kullanılmaz

### 3. Pi: barkod okuma
- `sudo apt install libzbar0` ve `~/ble/bin/pip install pyzbar pillow`
- foto.jpg → pyzbar → SQLite → sonucu ...def3'e yaz ve notify et
- Okuma ve sorguyu BLE callback'ini bloklamadan ana döngüde yap

### 4. Flutter uygulaması
- `flutter create safebite`, `flutter pub add flutter_blue_plus:1.35.5 image_picker`
- iOS Info.plist: `NSBluetoothAlwaysUsageDescription`, `NSCameraUsageDescription`
- Akış: SafeBite'ı servis UUID ile tara → bağlan → def1 ve def3 notify aç →
  "1" gelince kamerayı aç (maxWidth 800, quality 60) → "S<n>" ve parçaları
  (mtu-3, en fazla 180) def2'ye yaz, ilerleme göster → sonucu göster
- Aynı anda ikinci kamera açılmasın
- Alerji profili: kullanıcı ekle, alerjen seç, aktif kullanıcıyı seç (telefonda saklanır)
- Sonuç: aktif kullanıcının alerjenleri ile `a` ve `t` karşılaştırılır

## Güvenlik kuralı
Barkod okunamazsa, ürün bulunamazsa veya alerjen verisi boş/eksikse sonuç **"doğrulanamadı"** olur.
Asla "güvenli" gösterme. Boş alerjen listesi güvenli demek değildir.

## Test sırası
1. Küçük bir metin/dosya BLE ile Pi'ye ulaşıyor mu
2. Fotoğraf eksiksiz geliyor mu (boyut aynı mı)
3. foto.jpg'den barkod okunuyor mu
4. Veritabanı sorgusu ve uygulamadaki sonuç

Fotoğraf aktarımı çok yavaş veya güvenilmez çıkarsa yedek seçenek: barkodu telefonda okuyup
Pi'ye yalnızca numarayı göndermek. Bu mimariyi değiştirir, önce bana sor.

## UI tasarımı (arayüz dili İngilizce)
Referans dosya: **SafeBite_UI.html** (aynı klasörde). Ekranları Flutter'da buna göre kur; HTML'i kopyalama, widget olarak yaz.

- Tarz (güncel): yeşil gradyan başlık + üstüne binen beyaz panel (üst köşe 32), tabak çizimi, ikonlu satırlar
- Renkler: ana #1F7A5C, gradyan #25825F→#17684D, açık yeşil #E3F6EE, metin #1D2B4F, ikincil #51627A, kenarlık #E4EFEA
- Durum: alerjik başlık #A8261A, eşleşme yok yeşil gradyan, doğrulanamadı #8A5A00→#6E4700 (şerit #FFE8A8)
- Vurgu: turuncu #E89B45, teal #4FA98A, mercan #E0766F, kırmızı #E0605A
- Font: Poppins (`google_fonts`), ikonlar `flutter_svg` ile
- Buton: hap şekli, yükseklik 54, büyük harf; satır köşesi 18, ikon kutusu 42 (köşe 16)
- Alt menü: ikonlar, aktif olanın yanında yazı (Home, Profiles, Station)
- Ortak widget'lar (app/lib/widgets.dart): SheetScreen, PrimaryButton, ListRow, RadioDot, StatusStrip, BottomNav, Pill

| Sıra | Ekran | Geçiş |
|---|---|---|
| 1 | Welcome | Create profile → Allergens; Continue as guest → Station |
| 2 | Allergens (adım 1) | Next → Spice |
| 3 | Spice (adım 2) | Start now → Station |
| 4 | Station | bağlanınca Home |
| 5 | Home | def1 = "1" gelince Item detected; Take photo yedek buton |
| 6 | Item detected | Open camera → kamera; Cancel → Home |
| 7 | Sending photo | sonuç gelince otomatik (Show result yalnızca tasarımda) |
| 8-10 | Allergic / No match / Unverified | Done veya Back → Home |
| 11 | Profiles | aktif profili seç, Add profile → Allergens |
| 12 | Camera | Capture → Sending photo (gerçekte iOS kamerası image_picker ile açılır) |
| 13 | Result: meal | yemek adı, fotoğrafta görülenler, tariften gelenler, alerjen ve acı uyarısı (YOLO aşaması, şimdilik sahte veri) |

Giriş/kayıt yok, profiller telefonda saklanır. "Safe" kelimesini sonuç olarak kullanma.
Önce ekranları sahte veriyle kur, sonra BLE'yi bağla. Spice ayarı şimdilik yalnızca saklanır.
