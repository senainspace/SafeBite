# SafeBite

Paylaşımlı alerjen kontrol istasyonu. CME4436 Basics of IoT (DEU), Grup 3: Eda Kırcı, Sena Koç, Sude Özer.

Plakaya ürün konur → Raspberry Pi telefona Bluetooth LE ile haber verir → telefon barkodun
fotoğrafını çekip Pi'ye yollar → Pi barkodu okuyup yerel veritabanında arar → uygulama aktif
kullanıcının alerjenlerine göre sonucu gösterir (Allergic / No match / Unverified).

```
pi/                     Raspberry Pi tarafı
  ble.py                BLE sunucusu: def1 ürün var/yok, def2 fotoğraf, def3 sonuç
  barkod.py             foto.jpg -> pyzbar -> SQLite -> sonuç JSON
  build_db.py           Open Food Facts'ten ürün veritabanını bir kez kurar
  barkodlar.txt         elimizdeki ürünlerin barkodları
app/                    Flutter (iOS) uygulaması
  lib/                  ekranlar, BLE, profiller
  ios_setup.sh          Mac'te bir kez: iOS klasörü + izin metinleri
tools/foto_gonder.py    Test: bilgisayardan Pi'ye JPEG gönderir (isteğe bağlı)
SafeBite_VSCode.md      proje bağlamı ve BLE protokolü
SafeBite_UI.html        ekran tasarımı
```

---

## A. Mac'te iPhone uygulamasını çalıştırma (adım adım)

### A1. Gerekli programlar (sadece ilk sefer)

1. **Xcode**'u App Store'dan kur ve bir kez açıp lisansı kabul et.
2. Terminal'i aç ve şunları sırayla çalıştır:

```bash
# Xcode komut satırı araçları
xcode-select --install
sudo xcodebuild -runFirstLaunch

# Homebrew (yoksa)
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

# Flutter ve CocoaPods
brew install --cask flutter
brew install cocoapods

# Kontrol: iOS ve Xcode satırları yeşil tik olmalı
flutter doctor
```

### A2. Projeyi GitHub'dan indir

```bash
cd ~/Desktop
git clone https://github.com/KULLANICI_ADI/SafeBite.git
cd SafeBite/app
```

### A3. iOS projesini hazırla (sadece ilk sefer)

```bash
bash ios_setup.sh
```
Bu script `ios/` klasörünü oluşturur, Bluetooth ve kamera izin metinlerini `Info.plist`'e ekler ve paketleri indirir.

### A4. İmzalama (sadece ilk sefer)

```bash
open ios/Runner.xcworkspace
```
Xcode'da:
1. Soldan **Runner** projesine, sonra **Runner** target'ına tıkla
2. **Signing & Capabilities** sekmesi → **Team**: *Add an Account* ile kendi Apple ID'nle giriş yap ve seç
3. **Bundle Identifier** hata verirse benzersiz yap, ör. `edu.deu.safebite.sena`
4. Xcode'u kapatabilirsin

### A5. iPhone'a yükle

1. iPhone'u kabloyla Mac'e bağla, "Bu bilgisayara güven" de
2. iPhone'da **Ayarlar > Gizlilik ve Güvenlik > Geliştirici Modu**'nu aç (telefon yeniden başlar)
3. Terminal'de:
```bash
flutter devices          # iPhone listede görünmeli
flutter run --release
```
4. İlk açılışta "Güvenilmeyen geliştirici" derse: iPhone'da **Ayarlar > Genel > VPN ve Cihaz Yönetimi** → Apple ID'ne → **Güven**
5. Uygulama Bluetooth ve kamera izni ister → **İzin Ver**

Ücretsiz Apple ID ile yükleme **7 gün** geçerli. Süre dolunca sadece `flutter run --release` tekrar.

### A6. Güncellemeleri almak (her seferinde)

```bash
cd ~/Desktop/SafeBite
git pull
cd app
flutter pub get
flutter run --release
```

---

## B. Raspberry Pi istasyonu

### B1. Kurulum (bir kez)

```bash
cd ~
git clone https://github.com/KULLANICI_ADI/SafeBite.git
sudo apt install -y libzbar0
~/ble/bin/pip install pyzbar pillow
```
(`~/ble` venv'i zaten var: `python3 -m venv --system-site-packages ~/ble`, içinde `bless` kurulu.)

### B2. Ürün veritabanı (internet varken bir kez)

`~/SafeBite/pi/barkodlar.txt` dosyasına ürünlerin barkodlarını yaz (her satıra bir tane), sonra:
```bash
~/ble/bin/python ~/SafeBite/pi/build_db.py
```
Her ürün için ad, alerjenler ve iz bilgisi yazdırılır. `alerjen verisi bos` uyarısı çıkan ürünler
ve bulunamayan ürünler uygulamada **Unverified** görünür (güvenlik kuralı).

### B3. İstasyonu çalıştır

```bash
sudo rfkill unblock bluetooth
~/ble/bin/python ~/SafeBite/pi/ble.py
```
Beklenen: `SafeBite yayinda`. Fotoğraf gelince sırayla `Foto alindi`, `Barkod: ...`, `Sonuc: {...}`.

Barkod okumayı BLE'siz denemek için:
```bash
~/ble/bin/python ~/SafeBite/pi/barkod.py ~/foto.jpg
```

Güncelleme: `cd ~/SafeBite && git pull`

---

## C. Uçtan uca test

1. Pi'de `ble.py` çalışıyor
2. Uygulama → Welcome → Create profile → isim + alerjen → spice → Start now
3. Station ekranı SafeBite'ı bulup bağlanır → Home ("Station connected")
4. Plakaya ürün koy (buton) → telefonda **Item detected**
5. Open camera → barkodun fotoğrafı → **Checking** ekranında yüzde ilerler
6. Pi terminalinde sonuç satırı, telefonda Allergic / No match / Unverified

## Güvenlik kuralı
Barkod okunamazsa, ürün bulunamazsa, alerjen listesi boşsa, istasyon cevap vermezse veya
tanınmayan alerjen etiketi varsa sonuç **Unverified** olur. Uygulama hiçbir zaman "Safe" demez.
