# Betriebshandbuch

## Neue Datenbank

`sql/setup_gdi.sql` richtet die drei Standardschemas für Konfiguration, Lieferhistorie und
JobRunr in einer leeren PostgreSQL-16-Datenbank ein. Die Datei enthält die INTERLIS-Metadaten
und das JobRunr-Migrationsjournal. Vor dem Start der Anwendung führt die
Datenbankadministration das Skript einmal aus.

Die Datenbankadministration stellt die Gruppenrolle `datahub` bereit und weist sie der
Laufzeitidentität zu. Die Identität, die das Skript ausführt, benötigt das Recht, Schemas in der
Datenbank anzulegen und bei Bedarf die Gruppenrollen `datahub_read` und `datahub_write` zu
erstellen. Bereits vorhandene Gruppenrollen werden wiederverwendet.

Im Repository-Root ausführen. `PGHOST`, `PGPORT`, `PGDATABASE` und `PGUSER` legen das Ziel
fest. Bei Passwortauthentifizierung kann eine geschützte Passwortdatei (`PGPASSFILE`, Modus
0600) verwendet werden. Einen aktuellen PostgreSQL-16-Client oder neueren Client verwenden.

```sh
psql -X -f sql/setup_gdi.sql
```

`datahub` erhält Zugriff auf Tabellen und Sequenzen in allen drei Schemas. `datahub_read` darf
alle Tabellen in diesen Schemas lesen, einschliesslich der API-Key-Hashes. `datahub_write`
erhält zusätzlich zum Lesen Schreib- und Sequenzrechte im Konfigurationsschema. Die Vergabe
der Gruppenmitgliedschaften liegt bei der Datenbankadministration.

Bei einem Fehler rollt PostgreSQL die Installation zurück. Für einen Wechsel von einer
bestehenden Installation die neue Datenbank separat einrichten. Vor der Umschaltung die
bisherige Datenbank mit `pg_dump -Fc` und die Arbeits- und Zielablage am selben
Wiederherstellungspunkt sichern. Für einen Rückfall die bisherige Anwendung mit diesen
Daten und ihrer bisherigen Konfiguration starten. Das Setup übernimmt keine Bestandsdaten.

## Container und Konfiguration

`./gradlew buildImage` baut das Image `sogis/datahub:<Version>-local`. Das Image verwendet UBI9
OpenJDK 25 und startet mit `1001:0`. Unter OpenShift kann eine zufällige UID mit Gruppe 0 verwendet
werden. Das Root-Dateisystem kann schreibgeschützt bleiben. Zwei persistente Volumes an `/work` und
`/datahub` sowie ein beschreibbares temporäres Dateisystem an `/tmp` mounten. Die Volumes müssen
die Arbeits- und Zielverzeichnisse mit Gruppe 0 und Gruppen-Schreibrecht bereitstellen.
Bei mehreren Instanzen verwenden Web und JobRunr dieselben Volumes. Bereits existierende
Arbeits- und Themenverzeichnisse vor dem Start mit abweichenden UIDs ebenfalls mit diesen
Gruppenrechten versehen. Die Zielablage muss atomare Umbenennungen erlauben
und unterschiedliche Schreibweisen und Unicode-Normalformen getrennt speichern. Das Thema
bestimmt das Verzeichnis, das Operat den Dateinamen. In diesen Namen keine Schrägstriche,
Backslashes, Prozentzeichen, Semikolons oder Steuerzeichen verwenden.
Das Dockerfile verwendet den Tag `1.24` des UBI9-OpenJDK-25-Runtime-Images. Ein neuer Build
kann eine aktualisierte Ausgabe dieses Tags übernehmen. Das Basisimage kann Port 8443 als
OCI-Metadatum deklarieren. Der Datahub-Dienst veröffentlicht Port 8080. Die JVM-Minderung
`-XX:-UseBASE64Intrinsics` ist im Startbefehl aktiv.
[Red Hat Security Advisory RHSA-2026:100571](https://access.redhat.com/errata/RHSA-2026:100571)

| Einstellung | Verwendung |
| --- | --- |
| `DBURL`, `DBUSR`, `DBPWD` | Laufzeitverbindung mit PostgreSQL |
| `CONFIG_DB_SCHEMA`, `LOG_DB_SCHEMA`, `JOBRUNR_DB_SCHEMA` | Schemas, JobRunr-Präfix mit abschliessendem Punkt |
| `WORK_DIRECTORY`, `TARGET_DIRECTORY` | Arbeits- und Zielablage, im Image `/work` und `/datahub` |
| `PREFERRED_ILI_REPO` | Bevorzugtes INTERLIS-Repository |
| `PUBLIC_BASE_URL` | Öffentliche Basis-URL. Standard `http://localhost:8080` |
| `TIME_ZONE` | Zeitzone für die Anwendungsuhr und die Datumsanzeige im Dateibrowser. Standard `Europe/Zurich` |
| `ACCEPT_DELIVERIES` | Standard `true`. Mit `false` beantwortet Datahub neue Lieferungen mit HTTP `503`. Bereits angenommene Jobs werden weiter verarbeitet |
| `JOBRUNR_SERVER_ENABLED` | Standard `true`. Auf einem Web-Pod ohne Verarbeitung auf `false` setzen |
| `CLEANER_ENABLED` | Automatische Bereinigung aktivieren. Standard `true` |
| `APP_ARTIFACTRETENTION` | Aufbewahrungsdauer für Jobartefakte wie die temporäre Prüfeingabe und das Job-Prüfprotokoll. Standard `3d` |
| `JOBRUNR_WORKER_COUNT` | Standard 1. Bei mehr Workern JDBC-Pool und Validator-Last berücksichtigen |
| `MAIL_ENABLED`, `MAIL_HOST`, `MAIL_PORT` | Optionaler SMTP-Versand für Ergebnisse |
| `MAIL_FROM` | Absender der Ergebnis-Mail bei `MAIL_ENABLED=true`. Standard `datahub@example.test` |
| `ADMIN_KEY_FILE` | Dateipfad im Container für den einmaligen [Admin-Bootstrap](#admin-bootstrap-in-openshift) |

Ein separater Worker verwendet `JOBRUNR_SERVER_ENABLED=true` und kann mit
`SPRING_MAIN_WEB_APPLICATION_TYPE=none` ohne HTTP-Dienst starten. Web und Worker benötigen
dieselbe Datenbank-, Schema-, Ablage- und Modellkonfiguration. Cleanup kann auf einer
Instanz laufen. Der JobRunr-Tabellenersteller bleibt ein separater Wartungsschritt.
OpenShift-Mounts, UID/Gruppenrechte und Netzwerkregeln sind im Zielcluster abzunehmen.

Das Gateway terminiert HTTPS, entfernt vom Client gesetzte Forwarded-Header und setzt die
eigenen Header. Direkter Zugriff auf Port 8080 gehört ins interne Netz. Im Betrieb die
öffentliche HTTPS-Adresse setzen, etwa `PUBLIC_BASE_URL=https://datahub.example.org`.
Datahub verwendet sie für `Operation-Location` nach einem Upload sowie für die Links zum
Prüfprotokoll und in der Ergebnis-Mail.

`/actuator/health`, `/actuator/health/liveness` und `/actuator/health/readiness` dienen den
HTTP-Probes am Web-Pod. `/ping` prüft nur die
Erreichbarkeit des HTTP-Servers. Der SMTP-Check läuft bei aktiviertem Mailversand.
Anwendungslogs gehen auf Standardausgabe. Zugangsdaten
gehören weder in URLs noch in Gateway- oder Header-Logging. Das optionale JobRunr-Dashboard
mit `JOBRUNR_DASHBOARD_ENABLED=true`, `JOBRUNR_DASHBOARD_USER` und `JOBRUNR_DASHBOARD_PWD`
auf einem internen Port (Standard 8000) betreiben.

Bei abgeschlossenen Lieferungen gibt `/api/logs/{jobId}` nach Ablauf der Aufbewahrungsdauer
HTTP `410 Gone` zurück. Das gilt auch bei `CLEANER_ENABLED=false`. Die veröffentlichten
Dateien samt Prüfprotokoll liegen separat in der Zielablage.

### Admin-Bootstrap in OpenShift

Zuerst die [leere Datenbank einrichten](#neue-datenbank). Für den Bootstrap eine Replik
vorsehen. Im Beispiel heissen das Deployment und der Container `datahub`. `datahub-prod`
durch das eigene OpenShift-Projekt ersetzen.

Zwei zufällige UUIDs als eine Zeile im Format `KEY_ID.SECRET` in eine geschützte Datei
schreiben und daraus ein Secret erstellen. Den vollständigen Schlüssel im Passwortmanager
sichern.

```sh
datahub_namespace=datahub-prod
datahub_admin_key_file=$(mktemp "${TMPDIR:-/tmp}/datahub-admin.XXXXXXXX")
printf '%s.%s\n' "$(uuidgen)" "$(uuidgen)" > "$datahub_admin_key_file"

oc -n "$datahub_namespace" create secret generic datahub-admin-bootstrap \
  --from-file=admin-key="$datahub_admin_key_file"
```

Die folgenden Felder in der bestehenden Deployment-Definition ergänzen. Das Secret
wird schreibgeschützt eingehängt. `ADMIN_KEY_FILE` zeigt auf die Datei im Container.

```yaml
spec:
  replicas: 1
  template:
    spec:
      containers:
        - name: datahub
          env:
            - name: ADMIN_KEY_FILE
              value: /run/secrets/datahub-admin/admin-key
          volumeMounts:
            - name: admin-bootstrap
              mountPath: /run/secrets/datahub-admin
              readOnly: true
      volumes:
        - name: admin-bootstrap
          secret:
            secretName: datahub-admin-bootstrap
            defaultMode: 0440
```

Unter der Standard-SCC `restricted-v2` weist OpenShift dem Pod eine `fsGroup` aus dem
Projekt zu. So kann die Laufzeit-UID das Secret über das Gruppenleserecht lesen. Bei einer
eigenen SCC die zugewiesene Gruppe und Lesbarkeit im Pod prüfen.
[OpenShift-Dokumentation zu SCCs](https://docs.redhat.com/en/documentation/openshift_container_platform/4.21/html/authentication_and_authorization/managing-pod-security-policies)

`ADMIN_ACCOUNT_NAME` und `ADMIN_ACCOUNT_MAIL` konfigurieren bei Bedarf die Organisation.
Standard sind `AGI SO` und `admin@example.test`. Existiert bereits eine Admin-Organisation
oder eine Organisation unter demselben Namen, überspringt der Start die Anlage.

Das Deployment anwenden und den Rollout abwarten. Danach `/ui/files` über die HTTPS-Route
öffnen. Die erste UUID ist der Benutzername, die zweite das Passwort. Nach erfolgreicher Anmeldung `ADMIN_KEY_FILE`, den Volume-Mount und
das Bootstrap-Volume aus dem Deployment entfernen. Nach dem nächsten Rollout die Anmeldung
erneut prüfen und das Bootstrap-Secret sowie die temporäre lokale Datei löschen. Der Schlüssel
bleibt über seinen Datenbankeintrag gültig.

## Basket-Regeln pro Thema

Datahub übergibt die in `Theme.metaConfig` konfigurierte Datensatz-ID als `ilidata:`-Referenz
an ilivalidator. Ohne Basket-Regeln gilt die Standardvalidierung des Validators.

Die referenzierte Meta-Konfiguration kann Baskets anhand ihrer qualifizierten Topic-Namen
steuern. Diese Konfiguration erlaubt `DatahubDemo.Delivery` und sperrt alle übrigen Topics.

```ini
[ch.ehi.ilivalidator]
optionalBaskets=DatahubDemo.Delivery
bannedBaskets=ANY
```

Muss das Topic in jeder Lieferung vorkommen, setze `mandatoryBaskets=DatahubDemo.Delivery`
anstelle des Eintrags unter `optionalBaskets`. Mehrere Topic-Namen werden mit einem Semikolon
getrennt. Die INI-Datei über `ilidata.xml` im Modellrepository registrieren und ihre
Datensatz-ID in `Theme.metaConfig` hinterlegen.

Für bestehende Themen, deren Transferumfang eingeschränkt bleiben soll, die Basket-Regeln
vor dem Versionswechsel hinterlegen. Bei der Annahme speichert Datahub die aktuelle
Meta-Konfiguration zur Lieferung. Vor der Umstellung die Annahme pausieren und bereits
angenommene Lieferungen mit der bisherigen Version abschliessen.

## Verarbeitung und Wiederherstellung

Die öffentliche Jobübersicht ist unter `/jobs` erreichbar.

Datahub speichert die Datei und registriert die Lieferung, bevor JobRunr sie übernimmt. Fehlt der
JobRunr-Eintrag einer angenommenen Lieferung oder begonnenen Übernahme, stellt Datahub ihn
unter derselben ID wieder her.
Technische Fehler wiederholt JobRunr. Eine fehlgeschlagene Übernahme kann nach Beheben der
Ursache im internen Dashboard über denselben Job erneut angestossen werden. Die Prüfeingabe bleibt dafür erhalten.

Während der Validierung hält die Anwendung eine PostgreSQL-Transaktion mit einer Sperre
auf genau der Lieferungszeile. Damit erzeugt eine doppelte Ausführung keine konkurrierenden
Prüfprotokolle. Lange Validierungen belegen jeweils eine Verbindung. Workerzahl und JDBC-Pool
entsprechend dimensionieren.

Vor der Übernahme speichert Datahub die Freigabeabsicht. PostgreSQL serialisiert Veröffentlichungen
für denselben Zielpfad. Datahub stellt beide Dateien bereit und ersetzt dann das Prüfprotokoll
und den XTF-Transfer über je eine atomare Umbenennung. Bei einem Fehler während des Dateitauschs
oder beim anschliessenden Synchronisieren versucht Datahub, die vorherigen Dateien
wiederherzustellen. Dafür wird vorab eine Kopie der vorhandenen Zieldateien angelegt.
Scheitert auch die Wiederherstellung, bleibt die Sicherung erhalten und Datahub protokolliert
ihren Pfad. Eine bereits bestätigte neuere Publikation hat Vorrang
vor älteren Jobs. Der Index folgt der letzten bestätigten Publikation mit Modellangaben.

Dateisystem und Datenbank haben getrennte Commit-Grenzen. Bei einem Prozessabbruch zwischen
Dateitausch und Datenbank-Commit können Index und Dateien vorübergehend unterschiedliche Stände
zeigen. Solange JobRunr einen Versuch ausführt oder einen Retry plant, kann es beide Dateien
erneut schreiben. Nach ausgeschöpften Wiederholungen die Ursache beheben und den Job im
Dashboard erneut ausführen. Transfer, Protokoll und Index anschliessend vergleichen.
Falls die Eingabe inzwischen abgelaufen ist, die Lieferung aus einer gesicherten Transferdatei
erneut einreichen.

Ergebnis-Mail ist optional. Der Versand erfolgt nach dem Datenbank-Commit und kann bei einem
Abbruch in diesem Zeitfenster entfallen. Cleanup entfernt Arbeitsdateien nach der Aufbewahrungsfrist
und überspringt laufende und geplante JobRunr-Versuche. Endgültige Fehler und verwaiste Uploads
werden ebenfalls bereinigt. Verwaiste temporäre Dateien im Zielverzeichnis werden für bestätigte
oder überholte Lieferungen nach der Aufbewahrungsfrist entfernt. Bei endgültig fehlgeschlagenen
Übernahmen verbleiben Wiederherstellungskopien bis zur manuellen Prüfung.
Lieferungshistorie und veröffentlichte Lieferungsdateien bleiben erhalten.

## GDI-Infrastruktur

Die installationsbezogene Infrastruktur beschreibt die [GDI-Dokumentation](https://github.com/sogis/dok/blob/dok/dok_funktionale_einheiten/Documents/datahub/datahub.md).
Für Datenbankinstallation und Laufzeitkonfiguration gilt die Anleitung in diesem Handbuch.
