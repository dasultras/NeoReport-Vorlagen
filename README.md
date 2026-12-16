# NeoReport demo templates

A template repository in the shape [NeoReport](https://github.com/dasultras/NeoReport) expects from a customer: Typst templates with a JSON Schema each, a corporate design package, fonts and approved text snippets. Muster GmbH and all data are fictional.

| Template         | What it shows                                                                                                                                                                                     |
| ---------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `brief`          | DIN 5008 letter. Salutation derived from title and name, Markdown body, mailing notice, attachments, a link rendered as QR code                                                                   |
| `rechnung`       | Line items, discount, VAT per rate, due date and early-payment discount computed from the invoice date, reverse charge, GiroCode (EPC QR) built from the total, text snippets, `x-internal` field |
| `arbeitszeugnis` | Grades pick approved wording from `snippets/arbeitszeugnis.yaml`                                                                                                                                  |

## Layout

| Path                              | Content                                                                    |
| --------------------------------- | -------------------------------------------------------------------------- |
| `templates/<folder>/main.typ`     | Typst source                                                               |
| `templates/<folder>/schema.json`  | JSON Schema (draft-07) for payload validation and the form                 |
| `templates/<folder>/example.json` | Example payload for local preview and CI                                   |
| `packages/corp/design/<version>/` | `@corp/design`: letterhead, footer, Markdown, money and date helpers, logo |
| `snippets/`                       | Approved text snippets                                                     |
| `fonts/`                          | The only fonts templates can use (Fira Sans, OFL)                          |

Each `schema.json` must declare a unique `x-template-id`. Keep it unchanged when moving or renaming the folder.

## Payload contract

A template reads its payload as a JSON string from `sys.inputs.payload` and falls back to `example.json`:

```typst
#let data = json(bytes(sys.inputs.at("payload", default: read("example.json"))))
```

NeoReport validates the payload against `schema.json` before rendering, so templates trust it. Fields with `contentMediaType: text/markdown` go through `markdown()` from `@corp/design`, which never runs raw Typst. Templates must not print fields with `x-internal`, they stay out of the embedded payload.

## Schema evolution

NeoReport restores the form from the payload embedded in a generated PDF and migrates it to the current `schema.json` on import. There are no schema version numbers, so migration rules must be idempotent.

- Adding optional fields is compatible and needs no migration.
- Renaming a field: put `"x-renamed-from": "<oldName>"` on the new property, in the same object. Never reuse an old field name.
- New required fields need a `"default"`.
- Fields without a counterpart in the current schema are dropped and listed on the import screen.
- Fields with `"x-internal": true` must never be `required`, they are missing from the embedded payload.

```json
"firma": { "type": "string", "title": "Firma oder Name", "x-renamed-from": "name" }
```

## DMS properties

`"x-dms-property": "<propertyName>"` maps a field to a DMS index property. If the DMS reads and writes different properties, use `{ "read": "<propertyName>", "write": "<propertyName>" }`. Use semantic field names, never instance-specific DMS IDs, because `schema.json` is embedded in the PDF. For Paperless-ngx, `title`, `created`, `correspondent`, and `document_type` map to the built-in document fields; all other names map to custom fields. `x-dms-property` inside array `items` is ignored. Fields with `x-internal`, like `rechnung.kostenstelle`, still go to the DMS, they only stay out of the PDF and its embedded payload. `rechnung` shows the mapping.

## Compile locally

Typst 0.14.2, the version NeoReport pins. `@preview` packages are downloaded on first use.

```sh
export TYPST_ROOT=. TYPST_FONT_PATHS=fonts TYPST_PACKAGE_PATH=packages TYPST_IGNORE_SYSTEM_FONTS=true TYPST_IGNORE_EMBEDDED_FONTS=true
typst compile --pdf-standard a-3b templates/rechnung/main.typ
typst compile --pdf-standard a-3b --input payload="$(cat my-invoice.json)" templates/rechnung/main.typ
```

## CI

Every push compiles each template twice: as PDF/A-3b, which NeoReport renders, and as PDF/UA-1, which proves the tagging (title, alt texts, heading order). veraPDF validates both, and the PDFs are uploaded as the `pdf` artifact.
