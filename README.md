# FilmMosaic

FilmMosaic is a film catalogue and streaming-style application with an ASP.NET Core backend and a Flutter client. Ricardo Morgado developed it as an individual academic project for the Licenciatura em Engenharia Informática at Universidade Politécnica de Portalegre. This repository also includes subsequent maintenance and portfolio preparation.

The project focuses on REST APIs, relational data modelling, authentication and client/backend integration. It is an academic prototype, not a production streaming or payments service.

## Features

- Account registration and login with ASP.NET Core Identity and JWT API authentication.
- Administrator and user roles, with restricted catalogue-management endpoints.
- OMDb movie search and metadata integration.
- Catalogue editing, favourites, watchlists, viewing history and recommendations.
- Video-player UI and simulated subscription tiers; no payments are collected.

## Architecture

```text
Flutter client -> ASP.NET Core API -> SQL Server
                          |
                          +-> OMDb API
                          +-> Local poster and video storage
```

| Component | Implementation |
| --- | --- |
| Backend | C#, ASP.NET Core 8, MVC/Razor and REST controllers |
| Data | SQL Server, Entity Framework Core and migrations |
| Client | Flutter/Dart, HTTP services and secure session storage |
| Local infrastructure | Multi-stage Docker build and Docker Compose |
| Tests | Flutter widget tests and native fullscreen service tests |

`FilmMosaic/` contains the backend, migrations and views. `filmmosaic_flutter/` contains the client and tests. The root `compose.yaml` provides a portable local setup. Private configurations and media are excluded from Git.

## Run locally

Requirements: Docker with Linux containers and Compose, an OMDb API key, and Flutter with a Dart SDK compatible with `^3.11.5` (the constraint in `pubspec.yaml`).

From the repository root in PowerShell:

```powershell
Copy-Item .env.example .env
```

Edit `.env` and replace every placeholder. Supply your own database password, JWT signing secret (at least 32 random characters), OMDb API key, administrator email and administrator password. Use uppercase/lowercase letters, digits and a symbol in passwords. Keep `.env` private.

```powershell
docker compose up --build -d
docker compose logs -f webapp
```

The backend runs at `http://localhost:5000`. SQL Server may take time to start; the backend retries connections and Compose retries failed startup. Migrations run at startup. The configured administrator is created if absent; changing the seed password does not reset an existing account.

In another terminal:

```powershell
cd filmmosaic_flutter
flutter pub get
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:5000
```

Sign in with the administrator credentials from `.env`, or register a regular account. The catalogue starts empty: use administrator OMDb search to add titles.

For the Android emulator, use `http://10.0.2.2:5000` as `API_BASE_URL`. Physical devices need a separate LAN configuration; the supplied Compose port is bound to loopback.

Films, downloaded posters and populated databases are not included. Playback requires your own authorised media and matching catalogue video URLs. Docker volumes hold runtime data. `docker compose down` stops the services while retaining those volumes.

### Backend without Docker

Use the .NET 8 SDK or a compatible later SDK and a running SQL Server. Copy `FilmMosaic/appsettings.example.json` to `FilmMosaic/appsettings.json` and change its storage paths to absolute directories on your machine.

Configure `ConnectionStrings:DefaultConnection`, `Jwt:Key`, `Omdb:ApiKey`, `SeedAdmin:Email` and `SeedAdmin:Password` through .NET user secrets or environment variables (replace `:` with `__`). Administrator seeding is skipped when its configuration is absent.

```powershell
dotnet restore FilmMosaic/FilmMosaic.csproj
dotnet run --project FilmMosaic/FilmMosaic.csproj --launch-profile http
```

This launch profile uses port `5129`; pass `--dart-define=API_BASE_URL=http://localhost:5129` when starting Flutter.

## Build and tests

```powershell
dotnet build FilmMosaic/FilmMosaic.csproj --configuration Release
cd filmmosaic_flutter
flutter pub get
flutter test
```

Tests cover login validation, catalogue metadata refresh, mobile search layouts and fullscreen video controls. There is no automated .NET test suite yet. Client tests do not establish end-to-end playback or database correctness.

## Prototype limitations

The demo uses HTTP and permissive development CORS. Email delivery is a stub and registration does not verify email addresses. Media is served as static files, without production subscription-access enforcement. Payments and cloud deployment are not implemented.

A real deployment would require HTTPS, restricted origins, email verification, protected media delivery, production secret management and broader backend/integration tests. Do not expose this development configuration directly to the internet.

## Author

[Ricardo Morgado](https://www.linkedin.com/in/ricardo-pinheiro-morgado/) - interested in junior .NET/backend roles in Lisbon or remotely.
