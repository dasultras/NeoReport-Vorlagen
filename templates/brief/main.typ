#import "@corp/design:0.1.0": *
#import "@preview/tiaoma:0.4.0"

#let data = json(bytes(sys.inputs.at("payload", default: read("example.json"))))
#let empfaenger = data.empfaenger
#let versand = data.at("versand", default: (:))
#let bezug = data.bezug
#let inhalt = data.inhalt
#let absender = data.absender

#let anrede = empfaenger.at("anrede", default: "keine")
#let titel = empfaenger.at("titel", default: none)
#let nachname = empfaenger.at("nachname", default: none)
#let name = (titel, empfaenger.at("vorname", default: none), nachname).filter(it => it != none).join(" ")
#let nachricht-vom = bezug.at("ihre_nachricht_vom", default: none)

#let salutation = {
  let short = (titel, nachname).filter(it => it != none).join(" ")
  if nachname == none { "Sehr geehrte Damen und Herren," }
  else if anrede == "Frau" { "Sehr geehrte Frau " + short + "," }
  else if anrede == "Herr" { "Sehr geehrter Herr " + short + "," }
  else { "Guten Tag " + name + "," }
}

#show: letter.with(
  title: inhalt.betreff,
  notice: (
    versand.at("art", default: none),
    if versand.at("vertraulich", default: false) { "Persönlich/Vertraulich" },
  ).filter(it => it != none),
  recipient: (
    empfaenger.at("firma", default: none),
    if name != none { ((if anrede != "keine" { anrede }), name).filter(it => it != none).join(" ") },
    empfaenger.strasse,
    empfaenger.plz + " " + empfaenger.ort,
  ),
  country: empfaenger.at("land", default: none),
  info: (
    ("Ihr Zeichen", bezug.at("ihr_zeichen", default: none)),
    ("Ihre Nachricht vom", if nachricht-vom != none { format-date(nachricht-vom) }),
    ("Unser Zeichen", bezug.at("unser_zeichen", default: none)),
    ("Name", absender.name),
    ("Telefon", absender.at("telefon", default: none)),
    ("E-Mail", absender.at("email", default: none)),
    ("Datum", format-date(bezug.datum)),
  ),
)

= #inhalt.betreff

#salutation

#markdown(inhalt.text)

#let url = inhalt.at("link", default: none)
#if url != none {
  grid(
    columns: (22mm, 1fr),
    column-gutter: 5mm,
    align: horizon,
    figure(tiaoma.qrcode(url, width: 22mm), alt: "QR-Code mit dem Link " + url),
    text(size: 8.5pt)[Scannen Sie den Code oder öffnen Sie \ #link(url)],
  )
}

#signature(absender.name, role: absender.at("funktion", default: none), prefix: absender.at("zeichnung", default: none))

#let anlagen = inhalt.at("anlagen", default: ())
#if anlagen.len() > 0 {
  v(1.5em)
  strong(if anlagen.len() == 1 { "Anlage" } else { "Anlagen" })
  linebreak()
  anlagen.join(linebreak())
}
