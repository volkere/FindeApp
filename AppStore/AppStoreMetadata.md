# App Store Metadata fuer Finde

## App-Daten

- App-Name: Finde
- Bundle ID: `com.volkere.finde`
- SKU-Vorschlag: `finde-ios`
- Primaere Kategorie: Dienstprogramme
- Mindest-iOS: iOS 26.0
- Primaere Sprache: Deutsch

## Kurzbeschreibung

Finde merkt sich, wo du Dinge abgelegt hast, und findet sie per Sprache oder Texteingabe wieder.

## Beschreibung

Finde hilft dir, Alltagsgegenstaende wiederzufinden. Du sagst oder tippst, wo du etwas abgelegt hast, zum Beispiel:

`Ich habe die Gürtellochpresse im Gartenhaus an der Werkzeugwand abgelegt.`

Spaeter fragst du:

`Wo ist die Presse?`

Die App speichert Ablageorte lokal auf deinem Geraet und zeigt dir den passenden Ort wieder an. Wenn das lokale Apple-Systemmodell verfuegbar ist, versteht Finde auch freiere Formulierungen und Umschreibungen. Falls nicht, nutzt die App einen lokalen regelbasierten Modus.

## Keywords

finden, suchen, merken, Ablageort, Haushalt, Werkzeug, Sprache, Erinnerung, Gegenstaende

## Support-URL

`https://volkere.github.io/FindeApp/`

## Datenschutz-URL

`https://volkere.github.io/FindeApp/#datenschutz`

## Marketing-URL

Optional. Kann leer bleiben, solange App Store Connect dies erlaubt.

## Copyright

`© 2026 Volker Enkrodt`

## Inhaltsrechte

Nein. Die App enthaelt, zeigt oder greift nicht auf lizenzpflichtige Inhalte von Drittanbietern zu.

## Datenschutzantworten fuer App Store Connect

Voraussichtliche Angaben nach aktuellem Stand:

- Tracking: Nein
- Daten, die mit dem Benutzer verknuepft werden: Keine
- Daten, die nicht mit dem Benutzer verknuepft werden: Keine
- Werbung: Nein
- Analytics: Nein
- Drittanbieter-SDKs: Nein
- Account/Registrierung: Nein

Wichtig: Diese Angaben muessen mit `FindeApp/PrivacyInfo.xcprivacy` konsistent bleiben.

## Berechtigungen

Die App fragt diese Systemberechtigungen an:

- Mikrofon: Spracheingabe zum Speichern und Suchen von Ablageorten.
- Spracherkennung: Um Sprache in Text umzuwandeln.

## Review-Hinweise fuer Apple

Die App funktioniert ohne Account und ohne Server.

Testablauf:

1. App starten.
2. `Ort per Sprache merken` antippen oder Textfeld nutzen.
3. Beispiel speichern: `Ich habe die Presse im Gartenhaus abgelegt.`
4. `Frage per Sprache stellen` antippen oder Textfeld nutzen.
5. Beispiel suchen: `Wo ist die Presse?`

Hinweis: Wenn das lokale Apple-Modell auf dem Review-Geraet nicht verfuegbar ist, zeigt die App den regelbasierten Modus an und bleibt weiterhin nutzbar.

## Altersfreigabe

Voraussichtlich 4+, da keine nutzergenerierten oeffentlichen Inhalte, kein Webzugriff, keine Gewalt, keine Kaeufe und keine sozialen Funktionen vorhanden sind.

## Screenshot-Checkliste

Fuer App Store Connect werden Screenshots benoetigt. Empfohlene Motive:

1. Startseite mit den zwei grossen Aktionen `Ort merken` und `Etwas suchen`.
2. Beispiel mit gespeichertem Gegenstand.
3. Suchergebnis nach einer Frage.
4. Hinweis auf lokale Speicherung und einfache Bedienung.

## Vor Upload pruefen

- Bundle ID `com.volkere.finde` in Apple Developer Portal/App Store Connect anlegen.
- Signing Team `PNGJ6LM7JS` fuer Release bestaetigen.
- Support-URL `https://volkere.github.io/FindeApp/` eintragen.
- Datenschutz-URL `https://volkere.github.io/FindeApp/#datenschutz` eintragen.
- Screenshots erstellen.
- App Privacy Details exakt wie oben oder angepasst an den finalen Funktionsumfang ausfuellen.
- Release Archive in Xcode erstellen und in App Store Connect hochladen.
