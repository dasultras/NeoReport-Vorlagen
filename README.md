# NeoReport demo templates

## Create your first template

1. Open this repository in VS Code and run **Dev Containers: Reopen in Container**. The container includes Typst 0.14.2 and Tinymist.
2. Copy [templates/brief](templates/brief) **without** its `access.json` to a new folder under `templates/`. In `schema.json`, change the title and give the copy a unique `x-template-id`. Keep that ID when you rename or move the folder.
3. Open `main.typ` and start the Tinymist preview. Edit `example.json` to try different values. Add fields to `schema.json` for the NeoReport form and use them in `main.typ`.

NeoReport passes the validated data through `sys.inputs.payload`. Local previews use `example.json`. All examples use the [Muster GmbH design](packages/corp/design/0.1.0) and fictional data.

## Template access

Each example grants `use` to `oidc-members` in its own `access.json`. Anyone signed in through the configured OIDC provider can use those templates. New folders directly under `templates/` stay private until you grant access. A nested folder inherits the nearest rule.

## More examples

- [Rechnung](templates/rechnung) calculates VAT and discounts, generates a GiroCode and maps fields to DMS properties.
- [Arbeitszeugnis](templates/arbeitszeugnis) selects approved wording from `formulierungen.yaml` based on grades.

See the [NeoReport documentation](https://github.com/dasultras/NeoReport/blob/main/docs/APP.md) for schema changes and PDF imports.

## Compile from the repository root

Outside the container, install Typst 0.14.2 and run the export first. Typst downloads preview packages on first use.

```sh
export TYPST_ROOT=. TYPST_FONT_PATHS=fonts TYPST_PACKAGE_PATH=packages TYPST_IGNORE_SYSTEM_FONTS=true TYPST_IGNORE_EMBEDDED_FONTS=true
typst compile --pdf-standard a-3b templates/brief/main.typ
```

CI validates PDF/A-3b and PDF/UA-1 with veraPDF and uploads both versions as the `pdf` artifact.
