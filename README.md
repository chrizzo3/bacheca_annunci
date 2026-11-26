# Bacheca Annunci

Progetto unificato multi-cartella composto da:

- `frontend/` — App **Flutter** (`bacheca_annunci`)
- `backend/` — Server REST API in **Dart** (`bacheca_annunci_backend`)

Entrambi i moduli possono essere eseguiti singolarmente dalla stessa finestra di Android Studio tramite le due configurazioni di avvio:
- **Backend (server.dart)** (`backend/bin/server.dart`)
- **Frontend (Flutter)** (`frontend/lib/main.dart`)

## Avvio da terminale

### Backend
```bash
cd backend
dart pub get
dart run bin/server.dart
```

### Frontend
```bash
cd frontend
flutter pub get
flutter run
```

## Test

- Backend: `cd backend && dart test`
- Frontend: `cd frontend && flutter test`
