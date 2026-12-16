#import "@corp/design:0.1.0": company, format-date, letter, markdown, signature

#let data = json(bytes(sys.inputs.at("payload", default: read("example.json"))))
#let snippets = yaml("formulierungen.yaml")
#let mitarbeiter = data.mitarbeiter
#let beschaeftigung = data.beschaeftigung
#let bewertung = data.bewertung
#let abschluss = data.abschluss

#let anrede = mitarbeiter.at("anrede", default: "keine")
#let titel = mitarbeiter.at("titel", default: none)
#let full-name = (titel, mitarbeiter.vorname, mitarbeiter.nachname).filter(it => it != none).join(" ")
#let name = if anrede == "keine" { full-name } else {
  (anrede, titel, mitarbeiter.nachname).filter(it => it != none).join(" ")
}
#let snippet(group, key) = markdown(
  snippets.at(group).at(str(key)).replace("{name}", name).replace("{austritt}", format-date(beschaeftigung.austritt)),
)

#show: letter.with(title: "Arbeitszeugnis für " + full-name)

= Arbeitszeugnis

#let geboren = mitarbeiter.at("geburtsdatum", default: none)
#let abteilung = beschaeftigung.at("abteilung", default: none)
#if anrede != "keine" [#anrede ]#full-name#if geboren != none [, geboren am #format-date(geboren),] war vom #format-date(beschaeftigung.eintritt) bis zum #format-date(beschaeftigung.austritt) in unserem Unternehmen als #beschaeftigung.position#if abteilung != none [ in der Abteilung #abteilung] beschäftigt.

Zu den Aufgaben gehörten insbesondere:

#list(..beschaeftigung.aufgaben)

#snippet("leistung", bewertung.leistung)

#snippet("verhalten", bewertung.verhalten)

#snippet("beendigung", beschaeftigung.beendigung)
#snippet("schluss", bewertung.leistung)

#v(1em)
#company.city, #format-date(abschluss.datum)

#signature(abschluss.name, role: abschluss.at("funktion", default: none), closing: none)
