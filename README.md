# vulyk-kit

Контракт модуля для [Вулика](https://github.com/maksym-hrytsenko/vulyk), мого iPhone-хабу особистих застосунків.
Це **єдина** залежність, яку застосунок-модуль може мати від хабу.

| Тип | Призначення |
| --- | --- |
| `HubModule` | Точка входу модуля: `manifest` + `makeRootView(context:)` |
| `ModuleManifest`, `ModuleIcon`, `ModulePresentation` | Назва, опис, іконка, спосіб показу, налаштування |
| `ModuleSetting` | Декларативні налаштування, які хаб сам малює на екрані налаштувань модуля |
| `ModulePermission` | Системні дозволи (значення для `permissions` у `vulyk-module.json`) |
| `ModuleContext` | Сервіси від хабу: власний `UserDefaults`, тека для файлів, сповіщення, вихід у хаб |
| `ModuleNotifier` | Локальні сповіщення з ізоляцією за id модуля |
| `VulykContract.version` | Версія контракту (дублюється у файлі `CONTRACT_VERSION`) |

Повний опис контракту й архітектури — у [docs/ARCHITECTURE.md хабу](https://github.com/maksym-hrytsenko/vulyk/blob/main/docs/ARCHITECTURE.md).

## Версіонування

Хаб і модулі підключають kit за відносним шляхом `../vulyk-kit`: хаб кладе його поруч із модулями в `.modules/`.
Несумісна зміна API означає +1 у `VulykContract.version` і `CONTRACT_VERSION`. Хаб не збере модуль, у якого в `vulyk-module.json` інший `contract`.
Сумісні доповнення (нові методи, параметри зі значенням за замовчуванням) версію не змінюють.

## Розробка

```bash
swift test
```
