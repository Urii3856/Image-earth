# Дискові зображення Землі (NASA EPIC)

iOS-додаток на SwiftUI (MVVM, data layer, iOS 17+): знімки Землі за датами,
власний календар, екран деталей, улюблені та поширення.

## Файли
- `Models.swift` — моделі, помилки, API-ключ
- `Service.swift` — мережеві запити та збереження улюблених
- `ViewModel.swift` — стан і логіка
- `ContentView.swift` — інтерфейс

## Де додати API-ключ
1. Отримайте безкоштовний ключ на https://api.nasa.gov
2. Відкрийте `Models.swift` і знайдіть на початку файлу:

```swift
enum APIConfig
{
    static let key = "DEMO_KEY"
}
```

3. Замініть `DEMO_KEY` на свій ключ, залишивши лапки.

**Не завантажуйте справжній ключ у публічний репозиторій:** перед комітом поверніть `DEMO_KEY`.

## Запуск
1. Xcode → New Project → iOS → App, Interface: SwiftUI.
2. Minimum Deployments: iOS 17.0 або новіша.
3. Видаліть стандартний `ContentView.swift` і додайте усі .swift-файли з цього репозиторію.
4. Натисніть ⌘R.
