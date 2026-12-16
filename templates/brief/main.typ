#import "@corp/design:0.1.0": format-date, letter, markdown, signature

#let data = json(bytes(sys.inputs.at("payload", default: read("example.json"))))

#show: letter.with(
  title: data.betreff,
  recipient: data.adresse,
  info: (("Datum", format-date(data.datum)),),
)

= #data.betreff

#data.anrede,

#markdown(data.text)

#signature(data.absender)
