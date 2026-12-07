# pocket-kit

Swift package with the module contract for [Pocket](https://github.com/maksym-hrytsenko/pocket), an iOS hub that builds several apps into one. It is the only dependency an app has on the hub.

[Українська версія](README.uk.md)

| Type | Purpose |
|---|---|
| `HubModule` | Module entry point: `manifest` and `makeRootView(context:)` |
| `ModuleManifest`, `ModuleIcon`, `ModulePresentation` | Name, description, icon, presentation style, settings |
| `ModuleSetting` | Declarative settings that the hub draws |
| `ModulePermission` | System permissions, declared in `pocket-module.json` |
| `ModuleContext` | Hub services: own `UserDefaults`, file folder, notifications, return to the hub |
| `ModuleNotifier` | Notifications isolated by module, with a route to a screen |
| `ModuleLink` | Deep link `pockethub://<id>/<route>` |
| `PocketContract.version` | Contract version, also stored in `CONTRACT_VERSION` |

## Versioning

An incompatible API change raises the contract version. The hub refuses to build a module whose `pocket-module.json` names a different one. Compatible additions keep the version.

## Tests

```bash
swift test
```
