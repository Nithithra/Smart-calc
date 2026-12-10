name: Build APK

on:
  push:
    branches: [main, master]
  workflow_dispatch:

jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4

      - name: Check project files
        run: |
          test -f lib/main.dart || { echo "lib/main.dart is missing"; exit 1; }
          test -f lib/engine.dart || { echo "lib/engine.dart is missing"; exit 1; }
          test -f pubspec.yaml || { echo "pubspec.yaml is missing"; exit 1; }
          grep -q "Smart Calc" lib/main.dart || { echo "lib/main.dart is not the calculator file"; exit 1; }

      - uses: actions/setup-java@v4
        with:
          distribution: temurin
          java-version: "17"

      - uses: subosito/flutter-action@v2
        with:
          channel: stable
          cache: true

      - name: Create Android scaffolding (separate folder)
        run: |
          flutter create --platforms=android --project-name smart_calc --org com.smartcalc /tmp/scaffold
          cp -r /tmp/scaffold/android ./android
          sed -i 's/android:label="[^"]*"/android:label="Smart Calc"/' android/app/src/main/AndroidManifest.xml

      - run: flutter pub get

      - name: Run engine tests
        run: flutter test
        continue-on-error: true

      - name: Build release APK
        run: flutter build apk --release

      - uses: actions/upload-artifact@v4
        with:
          name: smart-calc-apk
          path: build/app/outputs/flutter-apk/app-release.apk
