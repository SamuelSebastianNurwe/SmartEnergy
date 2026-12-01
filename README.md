# smart_energy
pw: Samuelsebastiannurwe081290400753
A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

# SmartEnergy - folder lib

Folder ini berisi lima file sumber Flutter:
- `main.dart`
- `startup_page.dart`
- `auth_page.dart`
- `energy_repository.dart`
- `home_shell.dart`

## Dependensi
Tambahkan dependensi berikut pada `pubspec.yaml` project Flutter:
```yaml
dependencies:
  flutter:
    sdk: flutter
  supabase_flutter: ^2.0.0
```
Kemudian jalankan `flutter pub get`.

## Konfigurasi Supabase
Buat file `supabase.json` di root project (jangan masukkan ke folder `lib`) dengan format:
```json
{
  "SUPABASE_URL": "https://PROJECT_ID.supabase.co",
  "SUPABASE_KEY": "SUPABASE_PUBLISHABLE_KEY"
}
```
Jalankan:
```bash
flutter run --dart-define-from-file=supabase.json
```
Sesuaikan versi package Supabase dengan project yang digunakan. Jangan unggah file konfigurasi berisi key rahasia ke repositori publik.
