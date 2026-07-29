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
- Lokale deutsche Satzanalyse fuer typische Ablage- und Suchsaetze.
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
    StoredItem.swift
  Services/
    AnswerSpeaker.swift
    IntentParser.swift
    SearchService.swift
    SpeechService.swift
  ViewModels/
    FinderViewModel.swift
  Views/
    ContentView.swift
FindeAppTests/
  IntentParserTests.swift
  SearchServiceTests.swift
```

## Voraussetzungen

- macOS mit Xcode 26.6 oder neuer.
- iOS 17 oder neuer als Deployment Target.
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

### Spracheingabe

1. `Spracheingabe starten` antippen.
2. Satz sprechen.
3. `Aufnahme stoppen & auswerten` antippen.

Im Simulator ist die Spracheingabe je nach macOS- und Xcode-Konfiguration eingeschraenkt. Zum schnellen Testen ist das Textfeld zuverlaessiger. Auf einem echten iPhone funktionieren Mikrofon und Speech-Erkennung in der Regel besser.

## Architektur

Die App ist bewusst lokal und einfach gehalten:

```text
Sprache/Text
  -> IntentParser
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

### `IntentParser`

`IntentParser` erkennt lokale deutsche Speicher- und Suchsaetze. Er unterscheidet:

- `storeItem`: Gegenstand und Ort speichern.
- `findItem`: Gegenstand suchen.
- `unknown`: Eingabe wurde nicht verstanden.

### `SearchService`

`SearchService` normalisiert Texte, entfernt einfache Stopwoerter und bewertet Treffer nach:

- exakter Uebereinstimmung,
- Teiltreffer,
- Token-Treffer,
- einfacher Levenshtein-Aehnlichkeit.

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

- Die Sprachinterpretation ist regelbasiert und lokal. Sehr freie Formulierungen werden nicht immer erkannt.
- Es gibt noch keine Siri-Shortcut-Integration.
- Es gibt noch keine Fotos oder Raumkarten fuer Ablageorte.
- Die App synchronisiert noch nicht zwischen Geraeten.

## Naechste sinnvolle Schritte

- App Intents fuer Siri Shortcuts ergaenzen.
- Synonyme und Aliase in der UI bearbeitbar machen.
- Optional Fotos zu Gegenstaenden oder Ablageorten speichern.
- Import/Export oder iCloud-Sync ergaenzen.
