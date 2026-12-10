# Die Labore zu den Fachbüchern von Lorenz Falkenthal-Bauer

Unter [Releases](https://github.com/LFB-Buchwerkstatt/fachbuch-labore/releases) finden Sie die nach Buchtitel bezeichneten Begleitpakete. Öffnen Sie die Ausgabe zu Ihrem Buch, laden Sie unter **Assets** die Datei mit der Endung **-labor.zip** herunter und entpacken Sie sie. Die Anleitung für den ersten Versuch steht in `labor/README.md`.

| Buch | Was Sie mit dem Labor prüfen |
| --- | --- |
| [Verlässliche Webtests mit Playwright](https://github.com/LFB-Buchwerkstatt/fachbuch-labore/releases/tag/playwright-v1.0.0) · [ZIP herunterladen](https://github.com/LFB-Buchwerkstatt/fachbuch-labore/releases/download/playwright-v1.0.0/webtests-mit-playwright-labor.zip) | Ob ein grüner Browserlauf auch einen fachlich falschen Anwendungszustand erkennt. |
| [Power Query im Betrieb](https://github.com/LFB-Buchwerkstatt/fachbuch-labore/releases/tag/power-query-v1.0.0) · [ZIP herunterladen](https://github.com/LFB-Buchwerkstatt/fachbuch-labore/releases/download/power-query-v1.0.0/power-query-im-betrieb-labor.zip) | Ob Typen, Schlüssel, Fehlerzeilen und Kontrollsummen nach der Transformation noch die erwartete Lieferung beschreiben. |
| [OpenTelemetry im Datenpfad](https://github.com/LFB-Buchwerkstatt/fachbuch-labore/releases/tag/opentelemetry-v1.0.0) · [ZIP herunterladen](https://github.com/LFB-Buchwerkstatt/fachbuch-labore/releases/download/opentelemetry-v1.0.0/opentelemetry-im-datenpfad-labor.zip) | An welchem Übergang eines instrumentierten Dienstes Spans und Messwerte fehlen. |

Jede ZIP-Datei enthält Originalbeispiele, synthetische Daten oder Datengeneratoren sowie eine Liste der Einzelprüfsummen. Unter Linux prüfen Sie die entpackten Dateien mit `sha256sum -c DATEIEN.sha256` im Ordner `labor`. Unter macOS lautet der Befehl `shasum -a 256 -c DATEIEN.sha256`. Die SHA-256-Prüfsumme der ZIP-Datei steht bei der jeweiligen Veröffentlichung.

Der Ordner `power-query-sdk` enthält zusätzlich die Abfrage für den anonymen Buchlabor-Connector. Der GitHub-Actions-Lauf führt deren Prüffälle mit dem Microsoft Power Query SDK unter Windows aus. Die Beispiele mit SQL Server setzen den SQL-Server-Konnektor und eine eigene Datenbank voraus.
