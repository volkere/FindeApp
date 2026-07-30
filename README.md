# Finde

Finde ist eine native iOS-App, mit der du dir Ablageorte von Gegenstaenden merken kannst. Du kannst zum Beispiel speichern:

```text
Ich habe die Guertellochpresse in das Gartenhaus an der Werkzeugwand abgelegt
```

Spaeter kannst du fragen:

```text
Wo ist die Presse?
```

Die App antwortet dann mit dem gespeicherten Ort.

## Funktionen

- Ablageorte per Texteingabe oder Spracheingabe speichern.
- Gegenstaende per Texteingabe oder Spracheingabe wiederfinden.
- Lokale Speicherung mit SwiftData.
- Lokales KI-Verstehen mit Apple Foundation Models, sofern auf dem Geraet verfuegbar.
- Regelbasierter Parser-Fallback fuer nicht unterstuetzte Geraete oder nicht bereite Modelle.
- Semantische Aliase fuer bessere Suche nach Umschreibungen.
- Sprachausgabe der Antwort mit `AVSpeechSynthesizer`.
- Kein eigener Server und keine Cloud-KI.
- App-Icon im iOS-Asset-Katalog.

## Projektstruktur

```text
FindeApp.xcodeproj
FindeApp/
  FindeApp.swift
  Info.plist
  Assets.xcassets/
  Models/
    ParsedFinderCommand.swift
    StoredItem.swift
  Services/
    AnswerSpeaker.swift
    IntentParser.swift
    LocalUnderstandingService.swift
    SearchService.swift
    SpeechService.swift
  ViewModels/
    FinderViewModel.swift
  Views/
    ContentView.swift
FindeAppTests/
  IntentParserTests.swift
  ParsedFinderCommandTests.swift
  SearchServiceTests.swift
```

## Voraussetzungen

- macOS mit Xcode 26.6 oder neuer.
- iOS 26 oder neuer als Deployment Target, weil `FoundationModels.framework` genutzt wird.
- Apple Intelligence beziehungsweise das lokale Systemmodell muss auf dem Zielgeraet verfuegbar und bereit sein, sonst nutzt die App automatisch den Parser-Fallback.
- Fuer echte Spracheingabe ein echtes iPhone empfohlen.
- Fuer Installation auf einem iPhone muss in Xcode ein Apple-Developer-Team bei `Signing & Capabilities` gesetzt sein.

Falls Xcode nicht als Standard-Developer-Directory gesetzt ist:

```sh
sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
sudo xcodebuild -license accept
```

## App starten

Projekt in Xcode oeffnen:

```sh
open /Users/blaubaer/Finde/FindeApp.xcodeproj
```

Dann in Xcode:

1. Scheme `FindeApp` auswaehlen.
2. Simulator oder angeschlossenes iPhone als Ziel waehlen.
3. Play druecken.

## Bedienung

### Speichern

Im Textfeld oder per Sprache einen Ablagesatz eingeben:

```text
Ich habe die Presse im Gartenhaus
Ich habe die Guertellochpresse in das Gartenhaus an der Werkzeugwand abgelegt
Ich lege die Presse ins Gartenhaus
Der Akkuschrauber liegt im Kellerregal
Merke dir: Der Reisepass ist in der oberen Schublade
```

Nach dem Speichern erscheint der Gegenstand unter `Gemerkte Dinge`.

### Abfragen

Im Textfeld oder per Sprache eine Suchfrage eingeben:

```text
Wo ist die Presse?
Wo ist die Guertellochpresse?
Wo habe ich den Akkuschrauber hingelegt?
Ich suche den Reisepass
```

Die App sucht zuerst nach exakten Treffern, danach nach Teiltreffern. Dadurch kann `Presse` auch `Guertellochpresse` finden.
Wenn das lokale KI-Verstehen aktiv ist, kann die App zusaetzlich Umschreibungen als Aliase nutzen, zum Beispiel `Werkzeug fuer Lederloecher` fuer `Guertellochpresse`.

### Spracheingabe

1. `Spracheingabe starten` antippen.
2. Satz sprechen.
3. `Aufnahme stoppen & auswerten` antippen.

Im Simulator ist die Spracheingabe je nach macOS- und Xcode-Konfiguration eingeschraenkt. Zum schnellen Testen ist das Textfeld zuverlaessiger. Auf einem echten iPhone funktionieren Mikrofon und Speech-Erkennung in der Regel besser.

## Architektur

Die App bleibt lokal, nutzt aber zwei Stufen fuer Sprachverstehen:

```text
Sprache/Text
  -> LocalUnderstandingService
  -> IntentParser als Fallback
  -> FinderViewModel
  -> SwiftData StoredItem
  -> SearchService
  -> Antwortkarte + AnswerSpeaker
```

### `StoredItem`

`StoredItem` ist das SwiftData-Modell fuer gespeicherte Gegenstaende. Es speichert:

- `name`: Anzeigename des Gegenstands.
- `normalizedName`: normalisierte Form fuer die Suche.
- `locationText`: Ablageort.
- `contextText`: Originalsatz.
- `aliases`: optionale Alternativnamen.
- `createdAt` und `updatedAt`.

### `ParsedFinderCommand`

`ParsedFinderCommand` ist das Codable-Zwischenformat fuer lokale LLM-Antworten. Die App akzeptiert nur strukturierte Daten mit:

- `intent`: `storeItem`, `findItem` oder `unknown`.
- `itemName`: Gegenstand fuer Speichervorgaenge.
- `location`: Ablageort fuer Speichervorgaenge.
- `query`: Suchbegriff fuer Abfragen.
- `aliases`: optionale Synonyme oder Umschreibungen.
- `confidence`: Vertrauenswert. Werte unter `0.60` werden verworfen und fallen auf den Parser zurueck.

### `LocalUnderstandingService`

`LocalUnderstandingService` verwendet `FoundationModels.LanguageModelSession`, um deutsche Transkripte lokal semantisch zu verstehen. Der Service:

- prueft `SystemLanguageModel.default.availability`,
- erzeugt streng strukturierte JSON-Intents,
- dekodiert diese in `ParsedFinderCommand`,
- faellt bei Fehlern, niedriger Confidence oder nicht verfuegbarem Modell auf den Parser zurueck.

### `IntentParser`

`IntentParser` erkennt lokale deutsche Speicher- und Suchsaetze ohne LLM. Er bleibt als deterministischer Fallback erhalten und unterscheidet:

- `storeItem`: Gegenstand und Ort speichern.
- `findItem`: Gegenstand suchen.
- `unknown`: Eingabe wurde nicht verstanden.

### `SearchService`

`SearchService` normalisiert Texte, entfernt einfache Stopwoerter und bewertet Treffer nach:

- exakter Uebereinstimmung,
- Teiltreffer,
- Token-Treffer,
- einfacher Levenshtein-Aehnlichkeit.
- semantischen Alias-Treffern, wenn das lokale KI-Verstehen passende Aliase geliefert oder gespeichert hat.

### `SpeechService`

`SpeechService` kapselt:

- Mikrofonberechtigung,
- Speech-Recognition-Berechtigung,
- `AVAudioEngine`,
- `SFSpeechRecognizer` mit deutscher Locale `de-DE`.

### `AnswerSpeaker`

`AnswerSpeaker` liest Antworten ueber `AVSpeechSynthesizer` mit deutscher Stimme vor.

## Build pruefen

Build ohne Codesigning fuer ein generisches iOS-Ziel:

```sh
DEVELOPER_DIR="/Applications/Xcode.app/Contents/Developer" \
xcodebuild \
  -project "FindeApp.xcodeproj" \
  -scheme "FindeApp" \
  -destination "generic/platform=iOS" \
  -derivedDataPath ".build/DerivedData" \
  CODE_SIGNING_ALLOWED=NO \
  build
```

Test-Bundle kompilieren:

```sh
DEVELOPER_DIR="/Applications/Xcode.app/Contents/Developer" \
xcodebuild \
  -project "FindeApp.xcodeproj" \
  -scheme "FindeApp" \
  -destination "generic/platform=iOS" \
  -derivedDataPath ".build/DerivedData" \
  CODE_SIGNING_ALLOWED=NO \
  build-for-testing
```

## App Store Vorbereitung

Die vorbereiteten App-Store-Texte, Datenschutzantworten, Review-Hinweise und Screenshot-Checkliste liegen in:

```text
AppStore/AppStoreMetadata.md
```

Aktuelle produktive Bundle ID:

```text
com.volkere.finde
```

## Troubleshooting

### Gespeicherter Gegenstand erscheint nicht

- Pruefen, ob der Satz einen Gegenstand und einen Ort enthaelt.
- Gute Beispiele:
  - `Ich habe die Presse im Gartenhaus`
  - `Der Akkuschrauber liegt im Kellerregal`
- Nach dem Speichern sollte die Antwortkarte `Gespeichert` zeigen.

### Abfrage findet nichts

- Zuerst pruefen, ob der Gegenstand unter `Gemerkte Dinge` steht.
- Dann eine kurze Frage stellen, zum Beispiel `Wo ist die Presse?`.
- Bei zusammengesetzten Woertern reicht oft ein Teilwort, zum Beispiel `Presse` fuer `Guertellochpresse`.
- Wenn `Regelbasierter Modus` angezeigt wird, ist das lokale Systemmodell nicht verfuegbar; einfache Saetze funktionieren trotzdem ueber den Fallback.

### Spracheingabe reagiert nicht

- Im Simulator zuerst das Textfeld verwenden.
- Auf dem iPhone die App-Berechtigungen fuer Mikrofon und Spracherkennung erlauben.
- Bei Spracheingabe nach dem Sprechen immer `Aufnahme stoppen & auswerten` antippen.

### App startet nicht auf dem iPhone

- iPhone entsperren.
- `Diesem Computer vertrauen` bestaetigen.
- In Xcode ein Team unter `Signing & Capabilities` waehlen.
- Auf dem iPhone gegebenenfalls den Entwicklermodus aktivieren.

## Grenzen der aktuellen Version

- Das lokale KI-Verstehen haengt von `FoundationModels`/Apple Intelligence und der Geraeteverfuegbarkeit ab.
- Wenn das Systemmodell nicht bereit ist, arbeitet die App im regelbasierten Modus weiter.
- Es gibt noch keine Siri-Shortcut-Integration.
- Es gibt noch keine Fotos oder Raumkarten fuer Ablageorte.
- Die App synchronisiert noch nicht zwischen Geraeten.

## Naechste sinnvolle Schritte

- App Intents fuer Siri Shortcuts ergaenzen.
- Synonyme und Aliase in der UI bearbeitbar machen.
- Sobald Apple Core AI als separates Framework im SDK bereitstellt, kann ein eigenes Core-AI-Sprachmodell als Provider fuer die lokale Verstehensschicht ergaenzt werden.
- Optional Fotos zu Gegenstaenden oder Ablageorten speichern.
- Import/Export oder iCloud-Sync ergaenzen.
