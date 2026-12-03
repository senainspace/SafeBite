#!/bin/bash
# Mac'te bir kez calistir: iOS klasorunu olusturur ve izin metinlerini ekler.
#   cd app && bash ios_setup.sh
set -e
cd "$(dirname "$0")"

if [ ! -d ios ]; then
  # Mevcut lib/ ve pubspec.yaml'a dokunmaz, sadece eksik dosyalari olusturur.
  flutter create . --project-name safebite --org edu.deu.safebite --platforms ios
fi

# flutter create'in urettigi ornek test, bizim main.dart ile derlenmez.
if [ -f test/widget_test.dart ] && grep -q "MyApp" test/widget_test.dart; then
  rm test/widget_test.dart
fi

PLIST=ios/Runner/Info.plist
plutil -replace NSBluetoothAlwaysUsageDescription -string \
  "SafeBite connects to the allergen station over Bluetooth." "$PLIST"
plutil -replace NSCameraUsageDescription -string \
  "SafeBite takes a photo of the product barcode." "$PLIST"
plutil -replace NSPhotoLibraryUsageDescription -string \
  "SafeBite only uses the camera; no photos are read from your library." "$PLIST"

flutter pub get
echo
echo "Hazir. Simdi: open ios/Runner.xcworkspace -> Runner -> Signing & Capabilities -> Team sec."
echo "Sonra iPhone takiliyken: flutter run --release"
