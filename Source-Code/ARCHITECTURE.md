# MedCabinet — Architecture & Foundation Plan

## 1. Tech Stack

- **Framework:** Flutter (Dart 3, Material 3) — single codebase targeting **Android** & **Web**.
- **State Management:** Built-in `ChangeNotifier` + `InheritedNotifier` (`MedCabinetScope`) for a lightweight, zero-dependency, testable reactive core (easy to scale into Provider/Riverpod if needed).
- **Local Persistence (Stage-ready):** Abstract repository contracts in `lib/data/` currently backed by in-memory seed data; ready to plug in `shared_preferences` or `sqflite`/`drift` for offline-first persistence.
- **Scanning & Reminders (Stage-ready):** Service contracts in `lib/data/services/service_contracts.dart` ready to plug in:
  - `mobile_scanner` for barcode / QR medicine lookup
  - `flutter_local_notifications` + `timezone` for expiry, low-stock, and disposal reminders
- **Accessibility:** Material 3 high-contrast light/dark themes, icon + text + color status badges, minimum 48x48 dp touch targets, `Semantics` labels, dynamic text scaling support.

## 2. Folder Structure

```text
Source-Code/
├── lib/
│   ├── main.dart                       # App bootstrap & MedCabinetScope
│   ├── app/
│   │   ├── app.dart                    # MaterialApp, themes, routes
│   │   ├── app_routes.dart             # Named route constants
│   │   └── app_shell.dart              # 4-tab NavigationBar + Add/Scan FAB
│   ├── core/
│   │   ├── theme/                      # Colors, spacing, Material 3 themes
│   │   ├── utils/                      # Date & expiry formatting helpers
│   │   └── widgets/                    # Accessible reusable UI components
│   ├── models/                         # Immutable domain models & enums
│   ├── data/
│   │   ├── seed_data.dart              # Realistic starter family dataset
│   │   ├── med_cabinet_store.dart      # Reactive state & alert engine
│   │   └── services/                   # Scanner & notification interfaces
│   └── features/
│       ├── home/                       # Dashboard & quick actions
│       ├── inventory/                  # Medicine list, search, filters
│       ├── add_medicine/               # Scan or manual entry hub
│       ├── first_aid/                  # First-aid kit checklist
│       └── alerts/                     # Expiry, low-stock & safe disposal
└── test/
    ├── models_test.dart                # Domain & alert logic unit tests
    └── widget_test.dart                # App smoke & navigation test
```

## 3. Screens & Navigation

| Tab / Route | Screen | Purpose |
| --- | --- | --- |
| Tab 0 (`Home`) | `HomeScreen` | Health summary KPIs, urgent alerts preview, quick actions (Scan, Add, First-Aid, Disposal) |
| Tab 1 (`Cabinet`) | `InventoryScreen` | Full medicine inventory with search, status filter chips, expiry countdown, quantity controls |
| Center/Primary FAB | `AddMedicineSheet` | Accessible modal sheet choosing **Scan Barcode** or **Manual Entry**, with a quick manual add form |
| Tab 2 (`First-Aid`) | `FirstAidScreen` | Interactive checklist grouped by category, readiness progress bar, check/uncheck toggles |
| Tab 3 (`Alerts`) | `AlertsDisposalScreen` | Segmented view for **Alerts** (expiry & low-stock) and **Disposal** (safe disposal reminders & checklist) |

## 4. Core Data Model

- **`Medicine`:** `id`, `name`, `genericName`, `category`, `form`, `strength`, `quantity`, `unit`, `minStockThreshold`, `expiryDate`, `openedDate`, `storageLocation`, `assignedMemberId`, `barcode`, `batchNumber`, `notes`, `isPrescription`, `disposedAt`.
  - Computed status: `disposed`, `expired`, `outOfStock`, `expiringSoon` (<= 30 days), `lowStock` (`quantity <= minStockThreshold`), `healthy`.
- **`FirstAidItem`:** `id`, `name`, `category`, `quantity`, `targetQuantity`, `expiryDate`, `isChecked`, `notes`.
- **`DisposalReminder`:** `id`, `medicineId`, `medicineName`, `expiryDate`, `scheduledDate`, `status`, `disposalMethod`, `completedAt`.
- **`FamilyMember`:** `id`, `name`, `role`, `allergies`, `notes`.
- **`AppAlert`:** `id`, `type`, `severity`, `title`, `message`, `medicineId`, `createdAt`, `isRead`.

## 5. Run Commands (once Flutter SDK is installed)

```powershell
cd C:\Users\hp\app\Common-Template\Source-Code
flutter create . --project-name medcabinet --org com.medcabinet --platforms=android,web
flutter pub get
flutter test
flutter run -d chrome --web-port=8080
flutter run
```
