# pocket-kit

Контракт модуля для [Pocket](https://github.com/maksym-hrytsenko/pocket), мого iPhone-хабу особистих застосунків.
Це **єдина** залежність, яку застосунок-модуль може мати від хабу.

| Тип | Призначення |
| --- | --- |
| `HubModule` | Точка входу модуля: `manifest` + `makeRootView(context:)` |
| `ModuleManifest`, `ModuleIcon`, `ModulePresentation` | Назва, опис, іконка, спосіб показу, налаштування |
| `ModuleSetting` | Декларативні налаштування, які хаб сам малює на екрані налаштувань модуля |
| `ModulePermission` | Системні дозволи (значення для `permissions` у `pocket-module.json`) |
| `ModuleContext` | Сервіси від хабу: власний `UserDefaults`, тека для файлів, сповіщення, вихід у хаб |
| `ModuleNotifier` | Єдиний спосіб надіслати сповіщення: ізоляція за id модуля, назва застосунку в заголовку, іконка-вкладення, група за застосунком, посилання на екран (`route`) |
| `ModuleLink` | Глибоке посилання `pockethub://<id>/<route>`; модуль отримує `route` через `ModuleContext.onOpenRoute` |
| `PocketContract.version` | Версія контракту (дублюється у файлі `CONTRACT_VERSION`) |

Повний опис контракту й архітектури — у [docs/ARCHITECTURE.md хабу](https://github.com/maksym-hrytsenko/pocket/blob/main/docs/ARCHITECTURE.md).

## Версіонування

Хаб і модулі підключають kit за відносним шляхом `../pocket-kit`: хаб кладе його поруч із модулями в `.modules/`.
Несумісна зміна API означає +1 у `PocketContract.version` і `CONTRACT_VERSION`. Хаб не збере модуль, у якого в `pocket-module.json` інший `contract`.
Сумісні доповнення (нові методи, параметри зі значенням за замовчуванням) версію не змінюють.

## Розробка

```bash
swift test
```
