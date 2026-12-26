# MedCabinet (`Source-Code/`)

Flutter application for managing household medicines, expiry dates, stock levels, first-aid kits, and safe medicine disposal reminders.

See [ARCHITECTURE.md](ARCHITECTURE.md) for the full architecture, screens, data model, navigation, and tech stack.

## Run Commands

```powershell
cd C:\Users\hp\app\Common-Template\Source-Code

# Generate platform folders (android / web) if not present yet
flutter create . --project-name medcabinet --org com.medcabinet --platforms=android,web

# Fetch packages, run tests, and launch
flutter pub get
flutter test
flutter run -d chrome --web-port=8080
flutter run            # Android device / emulator
flutter build apk --release
```
