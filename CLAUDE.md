# CLAUDE.md

Правила для **vulyk-kit**: контракту між хабом Вулик і модулями.

- Тут живе тільки контракт і спільні сервіси, які хаб передає модулям. Жодної логіки конкретних застосунків, жодного UI хабу.
- Залежності: тільки системні фреймворки (Foundation, SwiftUI, UserNotifications, Observation). Без UIKit: пакет збирається й тестується на macOS (`swift test`).
- Код англійською, документація українською.
- Кожна публічна зміна API впливає на всі модулі. Несумісна зміна: +1 у `VulykContract.version` і `CONTRACT_VERSION`, запис у README, оновлення шаблону `Templates/Module` і `docs/ARCHITECTURE.md` у хабі. Перевага — сумісним змінам (нові члени зі значеннями за замовчуванням).
- Значення `ModulePermission` (raw values) стабільні: їх читає `tools/vulyk.py` хабу. Новий дозвіл → також мапа `PERMISSION_PLIST` у `tools/vulyk.py` і `InfoPlist.strings` хабу.
- Перед комітом: `swift test`.
