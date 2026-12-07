# SneakShop

Проект для iOS Development на основе присланного архива. Во вкладке New arrivals загружаются кроссовки через DummyJSON, в Sneakers находятся шесть исходных моделей с локальными фотографиями. Доступны избранное, корзина, профиль, заметки и фотодневник. При первом запуске можно создать свою учётную запись или нажать Browse as guest.

## Запуск через VS Code на Windows

1. Распакуйте ZIP. Откройте в VS Code папку, где лежат `pubspec.yaml`, `android/` и `lib/`. Команда PowerShell `Test-Path .\pubspec.yaml` должна вернуть `True`.
2. Установите расширения Flutter и Dart. Проверенная версия — Flutter 3.50.1 с Dart 3.14.0. Проверьте `flutter doctor -v`. Для Android нужны Android SDK и platform-tools.
3. Запустите эмулятор через Android Studio Device Manager либо подключите телефон и разрешите USB debugging. В терминале VS Code выполните:

```powershell
flutter pub get
flutter devices
flutter run -d DEVICE_ID
```

Подставьте ID из списка. Например, если телефон отображается как `a894623`, используйте `flutter run -d a894623`. Через VS Code также можно выбрать устройство внизу справа и нажать F5.

## Запуск iOS

На Mac с Xcode, iOS Simulator и настроенным Flutter выполните:

```bash
open -a Simulator
flutter doctor -v
flutter pub get
flutter devices
flutter run -d SIMULATOR_UDID
```

Для физического iPhone откройте `ios/Runner.xcworkspace`, выберите Team в Signing & Capabilities, затем запустите Runner на телефоне.

## Документы

- `RUBRIC_RU.md` — исходное состояние, доработки и предварительные баллы за каждый критерий FINAL.docx.
- `TESTING_RU.md` — результаты проверок и порядок испытаний на устройстве.
- `DEFENSE_RU.md` — трёхминутная демонстрация, пути к методам и ответы на вопросы.
- `CHANGES.txt` в ZIP — список добавленных, изменённых и удалённых файлов.
- `history.bundle` в ZIP — история Git для восстановления без подключения к GitHub.

## Повторная генерация оформления

Нативные файлы уже сгенерированы. После изменения изображений в `assets/brand/` выполните из корня проекта:

```bash
dart pub global activate flutter_launcher_icons 0.14.4
dart pub global run flutter_launcher_icons:flutter_launcher_icons -f flutter_launcher_icons.yaml
dart pub global activate flutter_native_splash 2.4.8
dart pub global run flutter_native_splash:create --path=flutter_native_splash.yaml
```

## История и публикация

```bash
git clone -b session/sneakshop history.bundle ../SneakShop-history
git -C ../SneakShop-history log --oneline -15
```

История унаследована от beka5995/IOS-Sneakers, приложение в восстановленном репозитории находится в SneakShop/. Для отправки ветки из каталога SneakShop-history после авторизации используйте:

```bash
git remote add publish https://github.com/beka5995/IOS-Sneakers.git
git push publish HEAD:refs/heads/session/sneakshop
```
