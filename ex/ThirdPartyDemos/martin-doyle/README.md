# mORMot2 Tutorial Demos

Step-by-step examples for learning the mORMot2 framework - from basic ORM to real-world applications.

## Projects

| # | Project | Description |
|---|---------|-------------|
| 01 | [StandAloneORM](01-StandAloneORM/) | GUI application with local SQLite ORM |
| 02 | [HttpClientServerORM](02-HttpClientServerORM/) | Client/Server architecture via HTTP |
| 03 | [MethodBasedServices](03-MethodBasedServices/) | Server methods as REST endpoints |
| 04 | [InterfacedBasedServices](04-InterfacedBasedServices/) | Interface-based services (SOA) |
| 05 | [HttpDaemonORM](05-HttpDaemonORM/) | HTTP server as daemon/service |
| 06 | [DomainDrivenDesign](06-DomainDrivenDesign/) | DDD with repository pattern |
| 07 | [HttpDockerORM](07-HttpDockerORM/) | Docker container deployment |
| 10 | [InvoiceExample](10-InvoiceExample/) | Invoice management with service layer and DTOs |

## Requirements

- **Delphi 7+** or **Free Pascal 3.2 / Lazarus**
- mORMot2 Framework

## Build

```bash
# Free Pascal
cd <project>/src && lazbuild <project>.lpi

# Delphi
# Use the provided .dpr/.dproj files
```

## Security

- Demo code only: plain HTTP. No authentication, except 10.
- 10: login, rights per group, bound to `127.0.0.1`. TLS required for any other address.
- 01, 02, 05, 07: `Exclude(RestServerOptionsDefault, rsoNoTableURI)` enables ORM access over REST, disabled by default in mORMot2.
- 02, 05, 07: any client reaching port 11111 can read and write all tables.
- Production: keep `rsoNoTableURI`, expose services only (see 04, 06, 10), add authentication and TLS.

## mORMot2 Breaking Changes (2026-12-26)

| Commit | Change | Adapted |
|--------|--------|---------|
| `ee147e8fb` | Remote ORM access disabled by default | 01, 02, 05, 07: `rsoNoTableURI` excluded |
| `ed12f3ab3` | Base64 records from clients rejected | 06: records registered with `Rtti.RegisterFromText` (Delphi 7, FPC 3.2) |

Also fixed: 03 returns `Question` as UTF-8 (Delphi 7).
