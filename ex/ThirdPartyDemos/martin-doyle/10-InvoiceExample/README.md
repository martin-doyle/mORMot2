# Rechnung

Invoice management application built with the mORMot2 framework.

## Technology Stack

- **Language**: Free Pascal (FPC) / Delphi 7
- **IDE**: Lazarus (LCL) or Delphi 7
- **Framework**: mORMot2 (Synopse)
- **Database**: SQLite (embedded or via HTTP daemon)
- **Platforms**: Windows, macOS, Linux

## Project Structure

```
10-InvoiceExample/
  src/                     - All application source
    *.pas                  - Pascal units (prefix: rg = Rechnung)
    *.dfm                  - Form definitions (Lazarus + Delphi compatible)
    Rechnung.lpi / .lpr    - Lazarus GUI project
    RechnungDelphi.dpr     - Delphi 7 GUI project
    RechnungDaemon.dpr     - TSynDaemon entry point (Delphi 7 + FPC)
    RechnungDaemon.lpi     - Lazarus daemon project
  Components/              - Reusable components (prefix: md = MartinDoyle)
    mdlayout.pas           - Platform-independent layout engine
    mdforms.pas            - Base form classes
    mdlayout_usage.md      - Layout framework guide
  docs/                    - Project documentation
```

## Architecture

The application supports two operating modes, selected by the `RunMode` constant in
`src/rgConst.pas`:

- **Service mode** (`rmService`, default): GUI connects via HTTP to `RechnungDaemon`
- **Local mode** (`rmLocal`): GUI embeds `TRgServer` + SQLite directly

```
Local mode:
  UI (Forms) → SOA Interfaces → TRgServer → ORM → SQLite

Service mode:
  UI (Forms) → SOA Interfaces → HTTP/JSON → RechnungDaemon → TRgServer → ORM → SQLite
```

Five stateless SOA interfaces (`sicShared`, thread-safe):

| Interface | Purpose |
|-----------|---------|
| `IRgCustomerService` | CRUD + list customers |
| `IRgInvoiceService` | CRUD + list invoices |
| `IRgPaymentService` | Add payment, get open amount |
| `IRgStatisticsService` | Dashboard stats, customer summary |
| `IRgReportService` | Open items, payments, revenue, monthly reports |

Key source files:

| File | Purpose |
|------|---------|
| `rgServiceInterfaces.pas` | 5 SOA interface definitions + `RegisterInterfaces` |
| `rgServiceImplementation.pas` | 5 `TInjectableObjectRest` server implementations |
| `rgServer.pas` | `TRgServer` (`TRestServerDB` + `ServiceDefine`) |
| `rgClient.pas` | `TRgServiceClient` (login, resolves interfaces in local/service mode) |
| `rgLogin.pas` | Login dialog, `ConnectServices` |
| `rgData.pas` | ORM model definitions |
| `rgDtoTypes.pas` | Data Transfer Objects for UI layer |
| `rgConst.pas` | Constants, config, version init, logging setup |

## Design Decisions

### Denormalized JSON Collections

Contacts, addresses, and invoice line items are not stored in separate
relational tables.  Instead they live as **embedded JSON** inside a single ORM
column using standard `TCollection` / `TCollectionItem` hierarchies that
mORMot2 serializes automatically.  A `TOrmCustomer` carries its entire
`TPersonCollection` (with nested phones, emails, and addresses) in one field;
a `TOrmCustomerOrder` stores all line items in a `TItemCollection` field.
This keeps the schema to just three tables and avoids JOINs for nested data.

### Font-Based Responsive Layout

The layout engine (`Components/mdlayout.pas`) positions controls relative to
each other, without absolute pixels or DPI percentages.  Margins and spacing are
**multiples of the font height**, the widths of fields, buttons and grid columns
come from the **longest text** they have to show.  A window gets the size of its
content; on a low screen its grid shows fewer rows.  Because all of this is
measured with the platform's default font, dialogs adapt automatically without
design-time anchors.

### Cross-Platform Custom Grid

Lazarus' `TListView` crashes under the macOS Cocoa widgetset.  The project
replaces it with `TMDListGrid` (`Components/mdGrids.pas`), a `TDrawGrid`-based
component that provides a ListView-compatible API (`Columns`, `Items`,
`SubItems`, `OnSelectItem`).  It uses `ThemeServices` for native header drawing
on each platform and follows the mORMot2 `TOrmTableToGrid` pattern for safe
destruction (event handlers set to `nil` before freeing).

### SOA Service Layer

No form accesses the ORM directly.  Every database operation goes through one
of 5 **SOA interfaces** defined in `rgServiceInterfaces.pas` and implemented
in `rgServiceImplementation.pas`.  Server implementations inherit from
`TInjectableObjectRest` and access the ORM via `Self.Server.Orm`.  Forms use
the global `RgServices` client which resolves interfaces either locally
(embedded server) or remotely (HTTP client) depending on `RunMode`.

### About Box with Runtime System Information

The About dialog (`rgAbout.pas`) uses `mdLayout` for fully responsive positioning
and retrieves all information at runtime — nothing is hardcoded. Version number
and build date come from the executable's embedded version resources via
mORMot2's `Executable.Version` (`TFileVersion`) set on Windows and POSIX.
System information (OS, CPU, BIOS, memory) comes from mORMot2's
`OSVersionText`, `CpuInfoText`, `BiosInfoText`, and `GetMemoryInfoText` helpers.
The layout places the application image on the left, info labels on the right
with a separator line, and auto-sizes the form to fit the content.

### Data Transfer Objects

ORM entities store contacts as deeply nested JSON collections.  Rather than
exposing these hierarchies to forms, the service layer converts them to **flat
DTO records** (`rgDtoTypes.pas`) — e.g. `TDtoCustomer` with plain `string`
fields for Phone, City, etc.  DTOs also carry computed values like
`OpenAmount` and invoice `Status` that don't exist in the ORM entity.  This
decouples the UI from the storage structure and confines all `RawUtf8` ↔
`string` encoding to the service layer.

## Sample Database

A ready-to-use SQLite database (`Project10.db`) is available in the
[Data/](https://github.com/martin-doyle/mORMot2-Examples/tree/main/10-InvoiceExample/Data)
folder of the companion repository. It was migrated from the classic **Borland
DBDEMOS** database (the sample `.mdb` that shipped with Delphi) and contains
customers, orders, items, parts, vendors, and employees for a fictional
dive-equipment business. The migration collapsed flat relational tables into
mORMot2 ORM entities with embedded JSON for nested data.

## Build

### Free Pascal / Lazarus

```bash
# GUI client
lazbuild src/Rechnung.lpi

# Server daemon
lazbuild src/RechnungDaemon.lpi
```

### Delphi 7

- GUI: Open `src/RechnungDelphi.dpr` in the Delphi IDE and compile.
- Daemon: Open `src/RechnungDaemon.dpr` in the Delphi IDE and compile.

## Running

### Service Mode (default)

Start the daemon first: without it the GUI client stops with an error at startup.

```bash
# 1. Start the daemon (port 11111)
./RechnungDaemon --console      # Windows: RechnungDaemon.exe /console

# 2. Run the GUI client and log in
./Rechnung                      # Delphi 7: RechnungDelphi.exe
```

Build both from the same sources: the client refuses a daemon with other service
interfaces.  `HttpHost` and `HttpPort` are constants in `src/rgConst.pas`.

The daemon supports Windows service installation (`/install`, `/start`, `/stop`)
and Linux daemonization (`--fork`).

### Users

```bash
# First start without users: 'Admin' is created, its random password is shown once
./RechnungDaemon --console

# New user, or new random password for an existing one (stop the daemon first)
./RechnungDaemon --password <name> [User|Supervisor|Admin]
```

- Default group of a new user: `User`.
- As a service there is no console: run `--password Admin Admin` before the first start.

| Group | Read, create, edit, pay | Delete customers and invoices |
|-------|-------------------------|-------------------------------|
| `User` | yes | no |
| `Supervisor`, `Admin` | yes | yes |
| `Guest`, others | no | no |

### Access From Other Computers (TLS)

```bash
# Stop the daemon, then create the certificate for the name used by the clients
./RechnungDaemon --certificate <hostname>
```

1. Copy `RechnungCA.pem` to the program folder of each client. Never copy `Rechnung.key`.
2. Set `ListenAddress` in `RechnungDaemon.settings` to the IP address of the server (`""` = all).
3. Set `HttpHost` in `src/rgConst.pas` to `<hostname>`, rebuild the client.
4. Start the daemon.

| File | Content | Belongs to |
|------|---------|------------|
| `Rechnung.key` | private key, not encrypted: restrict read access | server only |
| `Rechnung.pem` | server certificate | server |
| `RechnungCA.pem` | CA certificate | server and clients |

- Valid for 825 days. Afterwards, or if the key was stolen: run `--certificate` again, copy the new `RechnungCA.pem`.
- Public certificate instead: set `CertificateFile` and `PrivateKeyFile` (PEM), no `RechnungCA.pem` on the clients.
- Back to local use without TLS: set `CertificateFile` and `PrivateKeyFile` to `""`, `ListenAddress` to `127.0.0.1`, delete `RechnungCA.pem` on the client.
- Certificate set, but file missing or invalid: the daemon does not start. No fallback without TLS.
- Delphi 7: the path of the daemon must be ASCII, otherwise it does not find the certificate.
- Linux, macOS: needs the OpenSSL libraries (untested).

### Local Mode

Set `RunMode` to `rmLocal` in `src/rgConst.pas`, rebuild the GUI and run it directly.
It embeds the server and the SQLite database. No login: whoever can read the file has all data.

## Security

- Login required for all services; rights per group are checked on the server.
- No default users or passwords. Stored: BCrypt/SCRAM hash only.
- No ORM access over REST, no CORS.
- Listens on `127.0.0.1` only: `ListenAddress` in `RechnungDaemon.settings` (`""` = all addresses).
- Any other address needs a certificate: without one, the daemon does not start.
- The client uses TLS if `RechnungCA.pem` exists, and always for another computer. No option to ignore certificate errors.
- The server certificate is checked for each connection, before the login: CA, dates, usage, host name.
- The private key of the CA is never saved. No revocation list.
- Without a certificate, data on `127.0.0.1` is not encrypted.
- `log/` contains business data (verbose logging).
- The login adds the tables `AuthUser` and `AuthGroup` to an existing database.

## Configuration

Machine-specific paths (lazbuild, mORMot2 source) are stored in `.claude.local` (not committed).
Copy `.claude.local.example` to `.claude.local` and adjust for your system.

## Documentation

| Document | Purpose |
|----------|---------|
| `docs/SOA-IMPLEMENTATION-PLAN.md` | SOA migration plan and status |
| `docs/UI-DESIGN.md` | UI specification |
| `Components/mdlayout_usage.md` | mdLayout framework guide |
| `CLAUDE.md` | Coding rules for Claude Code |
