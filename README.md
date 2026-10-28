# Money-Management-App

> **Hisab — Personal Money Manager**  
> *Every Taka, Accounted For.*

A complete, privacy-first, offline personal finance management application built with **Flutter & Dart**.

---

## 🌟 Key Features

- **100% Offline & Privacy-First**: Zero registration, no phone/email verification, no cloud sync, no tracking. All financial data stays strictly on your local device.
- **Precision Accounting**: Exact minor-unit (Paisa) arithmetic without floating-point rounding errors.
- **Income & Expense Tracking**: Categorized cash inflows and outflows with custom icons, date/time pickers, and notes.
- **Dual-Direction Debt Ledger (Lending & Borrowing)**:
  - Track money lent to others and money borrowed from others.
  - Receivables and payables for the same contact are maintained independently without dangerous auto-netting.
  - Partial repayments and running balances.
- **Reports & Analytics**: Visual breakdown of expenses by category, net cash flow, and monthly trends.
- **Local Backup & Restore**: Encrypted/readable JSON export and import for seamless data migration between devices.
- **Theme Preferences**: Sleek Dark Mode, clean Light Mode, and System Default.
- **Cross-Platform**: Release-ready for Android devices and runnable on modern Web browsers.

---

## 🚀 Tech Stack

- **Framework**: Flutter (Channel stable, Dart 3)
- **State Management**: Riverpod (Notifier pattern)
- **Local Database**: SQLite (`sqflite` on Android, `sqflite_common_ffi_web` with WebAssembly on Web)
- **Design System**: Material 3 with tailored HSL palettes, smooth cards, and responsive 2x2 action grids.

---

## 📱 Getting Started

### Prerequisites

- Flutter SDK (v3.24+)
- Android SDK (API 34+ recommended)
- Java 17+

### Run Locally (Mobile / Emulator)

```bash
flutter pub get
flutter run
```

### Run Locally (Web Browser)

```bash
flutter run -d chrome
```

---

## 📦 Building Releases

### Android Universal & Split APKs

```bash
# Universal APK (all CPU architectures)
flutter build apk --release

# Split APKs (optimized size ~20MB)
flutter build apk --release --split-per-abi
```

Generated APKs will be located in `build/app/outputs/flutter-apk/`.

### Web Release

```bash
flutter build web --release
```

Generated static web assets will be in `build/web/`.

---

## 🧪 Testing

Run automated unit and integration tests:

```bash
flutter test
```

---

## 📄 License

This project is open source and available under the [MIT License](LICENSE).
