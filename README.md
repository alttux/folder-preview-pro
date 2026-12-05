# Folder Preview (macOS / Swift)

Нативное приложение на Swift (SwiftUI + AppKit) и расширение **Quick Look** для быстрого просмотра содержимого папок в Finder.

## Возможности
- **Quick Look Extension** (`com.apple.quicklook.preview`): предпросмотр папок и пакетов по нажатию `Пробел` или `⌘Y` в Finder.
- **Режимы отображения**:
  - **Список** (раскрывающееся дерево вложенных папок, сортировка по имени, дате изменения/создания/добавления, размеру, типу, размерам изображений).
  - **Сетка (миниатюры)** с плавной регулировкой размера миниатюр (24–128 pt) через `QLThumbnailGenerator`.
  - **Две колонки** со встроенным предпросмотром изображений, PDF и текстовых файлов.
- **Действия с файлами**: открытие, «Открыть в…», окно свойств файла (`⌘I` и свойства Finder), перемещение в Корзину (`⌘⌫`), показать в Finder (`⌘R`), копирование файла и пути, строка пути (Path Bar) и фильтр.
- **Настройки**: внешний вид (размеры миниатюр, строк, текста, окна), поведение (скрытые файлы, папки сверху, глубина сканирования, игнорируемые папки).

## Локальная сборка
```bash
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild \
  -project FolderPreview.xcodeproj \
  -scheme FolderPreview \
  -configuration Release \
  -derivedDataPath build/DerivedData \
  CONFIGURATION_BUILD_DIR="$PWD/build/Release" \
  CODE_SIGN_IDENTITY="-" \
  CODE_SIGNING_ALLOWED=YES \
  build
```

Собранное приложение находится в `build/Release/FolderPreview.app`.

## Подключение расширения
1. Скопируйте `FolderPreview.app` в `/Applications` и запустите приложение.
2. Откройте **Системные настройки → Основные → Объекты входа и расширения → Быстрый просмотр** и включите **Folder Preview**.

## CI/CD
При каждом `push` в ветку `main` workflow [`.github/workflows/release.yml`](.github/workflows/release.yml) собирает универсальный Release-билд (`arm64` + `x86_64`), упаковывает `.dmg` и `.zip` и автоматически публикует релиз в GitHub Releases.

## Лицензия
Проект распространяется под лицензией [MIT](LICENSE).
