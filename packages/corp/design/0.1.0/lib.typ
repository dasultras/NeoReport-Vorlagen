#import "@preview/cmarker:0.1.8"

#let accent = rgb("#0f5f8c")
#let muted = luma(90)

#let company = (
  name: "Muster GmbH",
  street: "Musterstraße 1",
  postal-code: "12345",
  city: "Musterstadt",
  phone: "+49 123 456789-0",
  email: "info@muster-gmbh.example",
  web: "www.muster-gmbh.example",
  vat-id: "DE123456789",
  register: "Amtsgericht Musterstadt, HRB 12345",
  managing-director: "Erika Mustermann",
  bank: "Musterbank",
  iban: "DE89 3704 0044 0532 0130 00",
  bic: "COBADEFFXXX",
)

#let parse-date(iso) = {
  let (year, month, day) = iso.split("-").map(int)
  datetime(year: year, month: month, day: day)
}

#let format-date(date) = {
  if type(date) == str { date = parse-date(date) }
  date.display("[day].[month].[year]")
}

#let number(value) = str(value).replace(".", ",")

#let money(amount) = {
  let cents = int(calc.round(decimal(str(amount)) * 100))
  let euros = str(calc.quo(calc.abs(cents), 100)).rev().clusters().chunks(3).map(it => it.join()).join(".").rev()
  let rest = ("0" + str(calc.rem(calc.abs(cents), 100))).slice(-2)
  (if cents < 0 { "−" } else { "" }) + euros + "," + rest + "\u{a0}€"
}

// WHY: payload Markdown is user input, so raw Typst in HTML comments must never run
#let markdown(text) = cmarker.render(text, raw-typst: false, h1-level: 2)

#let signature(name, role: none, prefix: none, closing: "Mit freundlichen Grüßen") = block(
  breakable: false,
  above: 2em,
  {
    if closing != none {
      closing
      linebreak()
    }
    company.name
    v(12mm)
    (prefix, name).filter(it => it != none).join(" ")
    if role != none {
      linebreak()
      role
    }
  },
)

#let footer = {
  set text(size: 7pt, fill: muted)
  context {
    let pages = counter(page).final().first()
    if pages > 1 { align(right)[Seite #counter(page).display() von #pages] }
  }
  line(length: 100%, stroke: 0.4pt + accent)
  grid(
    columns: (auto,) * 4,
    column-gutter: 1fr,
    [#company.name \ #company.street \ #company.postal-code #company.city],
    [Telefon #company.phone \ #company.email \ #company.web],
    [#company.bank \ IBAN #company.iban \ BIC #company.bic],
    [#company.register \ USt-IdNr. #company.vat-id \ Geschäftsführung: #company.managing-director],
  )
}

// WHY: DIN 5008 form B fixes fold marks, address field (45 mm), info block (50 mm) and subject (98.46 mm)
#let letter(title: none, recipient: none, country: none, notice: (), info: (), body) = {
  set document(title: title, author: company.name)
  set text(font: "Fira Sans", size: 10pt, lang: "de", region: "DE")
  set par(leading: 0.6em, spacing: 1.2em)
  set page(
    paper: "a4",
    margin: (top: 27mm, bottom: 34mm, left: 25mm, right: 20mm),
    footer: footer,
    footer-descent: 6mm,
    background: {
      for (y, length) in ((105mm, 5mm), (148.5mm, 8mm), (210mm, 5mm)) {
        place(top + left, dx: 4mm, dy: y, line(length: length, stroke: 0.3pt + muted))
      }
      context if counter(page).get().first() == 1 {
        place(top + right, dx: -20mm, dy: 12mm, stack(
          dir: ltr,
          spacing: 3mm,
          image("logo.svg", height: 10mm),
          align(horizon, text(size: 14pt, weight: "bold", fill: accent, company.name)),
        ))
      }
    },
  )
  show heading: set text(size: 11pt, weight: "bold")
  show heading: set block(above: 1.6em, below: 1.2em)

  if recipient == none {
    v(18mm)
  } else {
    place(top + left, dy: 18mm, block(width: 80mm, {
      block(height: 17.7mm, width: 100%, spacing: 0pt, {
        text(size: 7pt, underline[#company.name · #company.street · #company.postal-code #company.city])
        place(bottom + left, text(size: 8pt, notice.join(linebreak())))
      })
      let lines = recipient
      if country != none and lower(country) != "deutschland" { lines.push(upper(country)) }
      block(height: 27.3mm, inset: (top: 1mm), lines.filter(it => it not in (none, "")).join(linebreak()))
    }))
    place(top + left, dx: 100mm, dy: 23mm, grid(
      columns: 2,
      column-gutter: 3mm,
      row-gutter: 1.6mm,
      ..info
        .filter(((_, value)) => value not in (none, ""))
        .map(((label, value)) => (text(size: 7.5pt, fill: muted, label), text(size: 8.5pt, value)))
        .flatten(),
    ))
    v(71.46mm)
  }
  body
}
