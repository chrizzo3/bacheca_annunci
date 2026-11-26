# Bacheca Annunci - Backend (Dart)

Server REST API locale sviluppato in **Dart** (`shelf` + `shelf_router` + `shelf_multipart`) per la gestione della bacheca annunci di lavoro e delle relative candidature con allegato curriculum.

Compatibile con il front-end Flutter: [bacheca_annunci_frontend](https://github.com/chrizzo3/bacheca_annunci_frontend).

## Requisiti

- Dart SDK `^3.10.0` (incluso con Flutter SDK)

## Avvio del server

```bash
dart pub get
dart run bin/server.dart
```

All'avvio, il server ascolta su `0.0.0.0:3000` (configurabile tramite le variabili d'ambiente `HOST`, `PORT` e `DATA_DIR`) e stampa in console gli URL utili:
- `http://localhost:3000` (desktop / web)
- `http://10.0.2.2:3000` (emulatore Android)
- `http://<IP_LAN_PC>:3000` (smartphone reale connesso alla stessa rete Wi-Fi)

> **Nota per smartphone fisico su Windows:** assicurati che PC e smartphone siano sulla stessa rete Wi-Fi e che Windows Defender Firewall consenta il traffico in ingresso sulla porta `3000` (oppure per `dart.exe`). Nell'app Flutter puoi configurare l'URL dall'icona del server nella barra in alto (`http://<IP_LAN_PC>:3000`).

## Persistenza dati

Tutti i dati vengono salvati localmente nella cartella `data/` (creata automaticamente al primo avvio):
- `data/db.json`: aziende registrate (password salvate con salt casuale e hash iterato HMAC-SHA256), annunci pubblicati e metadati delle candidature.
- `data/uploads/`: file curriculum caricati dai candidati (PDF / DOC / DOCX).

I dati e i token di sessione sopravvivono ai riavvii del server.

## Endpoint API esposti

| Metodo | Endpoint | Autenticazione | Descrizione |
| --- | --- | --- | --- |
| `GET` | `/api/health` | No | Verifica stato del server |
| `POST` | `/api/auth/register` | No | Registrazione nuova azienda (`nome`, `email`, `password`) |
| `POST` | `/api/auth/login` | No | Login azienda (`email`, `password`) -> restituisce `token` JWT |
| `GET` | `/api/annunci` | No | Elenco pubblico di tutti gli annunci |
| `GET` | `/api/annunci/:id` | No | Dettaglio di un singolo annuncio |
| `POST` | `/api/annunci` | Bearer JWT | Pubblicazione nuovo annuncio (`titolo`, `descrizione`, `luogo`, `tipoContratto`) |
| `GET` | `/api/azienda/annunci` | Bearer JWT | Elenco degli annunci dell'azienda autenticata |
| `GET` | `/api/annunci/:id/candidature` | Bearer JWT | Candidature ricevute per un annuncio dell'azienda |
| `POST` | `/api/annunci/:id/candidature` | No (`multipart/form-data`) | Invio candidatura (`nome`, `cognome`, `email`, file `curriculum`) |
| `GET` | `/api/candidature/:id/cv` | Bearer JWT o `?t=...` | Download/apertura del file curriculum allegato |

## Test automatici

```bash
dart test
```
