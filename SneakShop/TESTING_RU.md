# Проверка SneakShop

| Команда / проверка | Результат |
|---|---|
| flutter pub get --offline | Успешно, зависимости взяты из кеша |
| dart format . | Выполнено |
| flutter analyze --no-pub | No issues found |
| flutter test --no-pub | 64 теста прошли |
| flutter build web --no-pub --no-wasm-dry-run | Web-сборка прошла |
| Нативная сборка, физические разрешения, Keychain/Keystore | Требуют Mac с Xcode или Android SDK и устройства |
| Внешний API | Контракт, ошибки, тайм-аут и восстановление проверены с тестовым HTTP. Прямые запросы из прежней среды завершались тайм-аутом. Повторный прогон был изолирован от внешней сети |

test/lab10_test.dart проверяет сеть, Retry, галерею и размеры экранов. test/session_catalog_test.dart проверяет формат DummyJSON, восстановление фото и разделение закладок по аккаунтам. test/cart_persistence_test.dart проверяет восстановление корзины, test/lab13_test.dart — сценарии фотодневника.

## Проверить на телефоне

1. Запустить с интернетом, загрузить каталог. Открыть товар, перелистнуть фото, добавить его в закладки и изменить количество в корзине.
2. Переключить тему. Полностью завершить процесс и снова открыть приложение. На Android:

```bash
adb shell am force-stop com.example.sneaker_app
adb shell monkey -p com.example.sneaker_app 1
```

На iOS Simulator:

```bash
xcrun simctl terminate booted com.example.sneakerApp
xcrun simctl launch booted com.example.sneakerApp
```

3. Сверить тему, закладки и количество в корзине для того же аккаунта. Выключить интернет, обновить ранее открытый каталог и проверить сообщение о кеше. На чистой установке без кеша проверить ошибку и Retry. Вернуть интернет и нажать Retry.
4. Открыть ссылку после остановки приложения, повторить при работающем приложении. Затем проверить несуществующий ID. 100001 — локальная модель, доступная без сети.

```bash
adb shell am start -W -a android.intent.action.VIEW -d 'narxoz://store/product/100001' com.example.sneaker_app
xcrun simctl openurl booted 'narxoz://store/product/100001'
```

5. Проверить иконку и заставку при запуске, доступность кнопок при открытой клавиатуре и возврат Back. В Photo diary отдельно проверить камеру и отказ в доступе к геолокации.
