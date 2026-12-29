# dform_core

English | [简体中文](./README.md)

A schema-driven dynamic form engine core library for Flutter. It hosts all business-agnostic form capabilities: schema parsing, component mapping, state management, field reactions, sync/async validation, and theme management.

> This library is the product of the [ecp_dform_app](https://gitee.com/kitman/ecp_dform_app) 3.0 architecture refactor (core extraction); design rules and background are in its `docs/OPTIMIZATION.md`, chapter 6.
>
> The component & theme layer now lives in [dform_mobile](https://github.com/kitman1455/dform_mobile) (the mobile implementation); starting from 2.0.0, core keeps only the engine and the protocol. Transition contracts (`DFormFeedback` / `DFormLocalizations` / container-node mapper pass-through) landed in 1.0.0-dev.7.

## Design Principles

1. **Zero second-party dependencies**: depends only on the Flutter SDK and `expressions` (the reaction expression engine) — no `ecp_*` / `dict_*` internal libraries;
2. **Composition over inheritance**: field widgets are assembled from three orthogonal parts —
   - `DFormFieldBinding<T>`: value binding & lifecycle (register / save / validate / react / transform), shared by all fields;
   - `DFormFieldScaffold`: layout skeleton (title / required marker / content slot / trailing slot / error), all styling from the theme;
   - Concrete fields: thin-shell widgets composed via `DFormFieldHost`, implementing only their own content;
3. **Unified theme management**: all default styles and strings come from `DFormThemeData` (`ThemeExtension`); constructor parameters only override per instance;
4. **Injectable interactions**: dialogs / pickers / date pickers / messages are replaceable via the `DFormInteractions` injection point; defaults are built on Flutter-native widgets.

## Quick Start

```dart
// 1. (optional) register theme & interaction implementations
MaterialApp(
  theme: ThemeData(extensions: const [DFormThemeData()]),
);

// 2. Render the form
final controller = DFormController();

DForm(
  jsonSchema: jsonSchemaString, // style JSON (Formily-style x-* protocol)
  dataSchema: dataJsonString,   // data JSON (flat name -> value pairs)
  controller: controller,
  editable: true,
);

// 3. Submit
final ok = await controller.submit(); // auto-scrolls to the first error field
final data = controller.value;
```

## Built-in Fields

| ComponentType | Widget |
|---|---|
| `Input` | `DFormTextField` |
| `InputNumber` / `ElInputNumber` | `DFormNumberField` |
| `Input.TextArea` / `remark` | `DFormTextAreaField` |
| `DatePicker` / `TimePicker` / `YiTimeDate` | `DFormDateTimeField` |
| `Radio.Group` / `Select` | `DFormSingleSelectField` |
| `Checkbox.Group` | `DFormMultiSelectField` |
| `Switch` | `DFormSwitchField` |
| `FormGrid` / `FormGrid.GridColumn` | layout containers (recursively render children) |

Component types not recognized here are taken over by upstream integration libraries through a custom `MapperFactory` (e.g. upload or member-picker components specific to ecp).

## Extension Points

| Extension point | Purpose |
|---|---|
| `MapperFactory` | Custom FormItem → Widget mapping (cascades to the default factory) |
| `FormParse` | Custom schema parsing protocol |
| `DFormThemeData` | Style & string customization (i18n-ready) |
| `DFormInteractions` | Replace confirm dialogs / pickers / date pickers / messages |
| `DFormFieldConfig<T>` | Field-level value transforms (save/parse/display) & validator injection |
| `DFormFieldScaffold` + `DFormFieldHost` | Assemble brand-new field widgets yourself |

## Formily Alignment

Full API reference (all public classes / methods / protocol keys / component list, with signatures and examples): [API_REFERENCE.md](docs/API_REFERENCE.md).
Implementation principles & architecture (render pipeline / value flow / composition & nesting / reaction engine / validation / FAQ): [WIKI.md](docs/WIKI.md).
Item-by-item comparison with Formily 2.x, gap layering and the completion roadmap (P0/P1/P2): [FORMILY_GAP_ANALYSIS.md](docs/FORMILY_GAP_ANALYSIS.md).
Protocol layer (x-validator / display-pattern / x-content / x-value) implementation & test results: [TEST_REPORT_PROTOCOL_LAYER.md](docs/TEST_REPORT_PROTOCOL_LAYER.md).
Structural alignment (FormPath / Form-model API / ReactionEngine / lifecycle Effects / array operations / warning-level validation) results: [FORMILY_ALIGNMENT_REPORT.md](docs/FORMILY_ALIGNMENT_REPORT.md).

## Example (example/)

`example/` is a fully runnable sample (Android Kotlin DSL / Gradle 8.14.5 / AGP 8.13 / compileSdk 36, Flutter 3.35.7 pinned via fvm) with four demo pages covering the engine's full capability surface:

| Demo page | What it verifies |
| --- | --- |
| Full-component schema form | jsonSchema + initial values, all built-in components, hidden/disabled/readPretty, required validation & result summary |
| Reactions & field state | when/otherwise visibility & required, expression totals, cross-field target writes, x-pattern |
| Controller API | builder-composed layouts, nested sub-forms / lists, path read/write, merge/overwrite, reset, setFieldState, query wildcards, array insert/move |
| Lifecycle Effects | real-time form/field event subscription, distinguishing user input from programmatic writes |

Run: `cd example && fvm flutter run`; behavioral regression: `fvm flutter test` (5 cases).

## Related Repositories

| Repo | Role |
|---|---|
| [dform_mobile](https://github.com/kitman1455/dform_mobile) | Mobile component layer: 22 fields / 10 layouts / 16 popup scenarios (Gitee mirror [→](https://gitee.com/kitman/dform_mobile)) |
| Gitee mirror of this repo | [gitee.com/kitman/dform_core](https://gitee.com/kitman/dform_core) |

## License

[Apache-2.0](./LICENSE) © 2026 kitman
