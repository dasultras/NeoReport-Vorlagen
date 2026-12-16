#import "@corp/design:0.1.0": accent, company, format-date, letter, markdown, money, muted, number, parse-date
#import "@preview/tiaoma:0.4.0"

#let data = json(bytes(sys.inputs.at("payload", default: read("example.json"))))
#let kunde = data.kunde
#let rechnung = data.rechnung
#let konditionen = data.at("konditionen", default: (:))

#let reverse-charge = konditionen.at("reverse_charge", default: false)
#let discount = decimal(str(konditionen.at("rabatt_prozent", default: 0)))
#let items = data.positionen.map(item => (
  ..item,
  ust: if reverse-charge { 0 } else { item.ust },
  betrag: calc.round(decimal(str(item.menge)) * decimal(str(item.einzelpreis)), digits: 2),
))
#let subtotal = items.map(item => item.betrag).sum()
#let tax-groups = items.map(item => item.ust).dedup().sorted().rev().map(rate => {
  let sum = items.filter(item => item.ust == rate).map(item => item.betrag).sum()
  let net = sum - calc.round(sum * discount / 100, digits: 2)
  (rate: rate, net: net, tax: calc.round(net * rate / 100, digits: 2))
})
#let net = tax-groups.map(group => group.net).sum()
#let total = net + tax-groups.map(group => group.tax).sum()

#let date = parse-date(rechnung.datum)
#let payment-days = konditionen.at("zahlungsziel_tage", default: 14)
#let due = date + duration(days: payment-days)
#let from = rechnung.at("leistung_von", default: none)
#let until = rechnung.at("leistung_bis", default: none)

#show: letter.with(
  title: "Rechnung " + rechnung.nummer,
  recipient: (kunde.name, kunde.at("zusatz", default: none), kunde.strasse, kunde.plz + " " + kunde.ort),
  country: kunde.at("land", default: none),
  info: (
    ("Rechnungsnummer", rechnung.nummer),
    ("Rechnungsdatum", format-date(date)),
    if from == none or until in (none, from) {
      ("Leistungsdatum", if from != none { format-date(from) })
    } else {
      ("Leistungszeitraum", format-date(from) + " – " + format-date(until))
    },
    ("Kundennummer", kunde.at("kundennummer", default: none)),
    ("Ihre Bestellung", rechnung.at("bestellung", default: none)),
    ("Ihre USt-IdNr.", kunde.at("ust_id", default: none)),
    ("Fällig am", format-date(due)),
  ),
)

= Rechnung #rechnung.nummer

Vielen Dank für Ihren Auftrag. Wir berechnen Ihnen folgende Leistungen:

#{
  set text(number-width: "tabular")
  table(
    columns: (auto, 1fr, auto, auto, auto, auto),
    align: (right, left, right, right, right, right),
    stroke: (_, y) => if y == 0 { (bottom: 0.6pt + accent) } else { (bottom: 0.3pt + luma(210)) },
    inset: (x: 4pt, y: 5pt),
    table.header(..("Pos.", "Beschreibung", "Menge", "Einzelpreis", "USt", "Betrag").map(strong)),
    ..items
      .enumerate(start: 1)
      .map(((index, item)) => (
        str(index),
        {
          item.beschreibung
          if "details" in item { block(above: 0.5em, text(size: 8.5pt, fill: muted, markdown(item.details))) }
        },
        number(item.menge) + " " + item.einheit,
        money(item.einzelpreis),
        str(item.ust) + "\u{a0}%",
        money(item.betrag),
      ))
      .flatten(),
  )
}

#align(right, block(width: 95mm, {
  set text(number-width: "tabular")
  grid(
    columns: (1fr, auto),
    row-gutter: 2.2mm,
    align: (left, right),
    ..if discount > 0 { ([Zwischensumme], money(subtotal), [Rabatt #number(discount)~%], money(net - subtotal)) },
    [Nettobetrag], money(net),
    ..tax-groups.map(group => ([Umsatzsteuer #group.rate~% auf #money(group.net)], money(group.tax))).flatten(),
    grid.hline(stroke: 0.6pt + accent),
    strong[Gesamtbetrag], strong(money(total)),
  )
}))

#if from == none [Das Leistungsdatum entspricht dem Rechnungsdatum.]

#if reverse-charge [Steuerschuldnerschaft des Leistungsempfängers (Reverse Charge): Die Umsatzsteuer schuldet der Leistungsempfänger.]

#if "bemerkung" in konditionen { markdown(konditionen.bemerkung) }

#let skonto-percent = konditionen.at("skonto_prozent", default: none)
// WHY: EPC069-12 GiroCode, read by German and most EU banking apps
#let girocode = (
  "BCD", "002", "1", "SCT", company.bic, company.name, company.iban.replace(" ", ""),
  "EUR" + str(total), "", "", "Rechnung " + rechnung.nummer,
).join("\n")

#block(breakable: false, above: 2em, grid(
  columns: (1fr, 24mm),
  column-gutter: 8mm,
  [
    Bitte überweisen Sie *#money(total)* #if payment-days == 0 [sofort] else [bis zum *#format-date(due)*] auf unser Konto bei der #company.bank, IBAN #company.iban, BIC #company.bic, mit dem Verwendungszweck *Rechnung #rechnung.nummer*.
    #if skonto-percent != none {
      let skonto = calc.round(total * decimal(str(skonto-percent)) / 100, digits: 2)
      [Bei Zahlung bis zum #format-date(date + duration(days: konditionen.skonto_tage)) ziehen Sie #number(skonto-percent)~% Skonto ab und überweisen #money(total - skonto).]
    }
  ],
  if total > 0 {
    figure(
      tiaoma.qrcode(girocode, options: (option-1: 2), width: 24mm),
      alt: "GiroCode für die Überweisung von " + money(total) + " an " + company.name,
      caption: text(size: 7pt)[GiroCode],
      numbering: none,
    )
  },
))

#for id in konditionen.at("hinweise", default: ()) {
  block(text(size: 8.5pt, fill: muted, markdown(read("textbausteine/" + id + ".md"))))
}
