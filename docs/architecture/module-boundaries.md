---
title: Module boundaries
owner: human
tags: [architecture, modules]
status: current
last_reviewed: 2026-04-06
---

# Module Boundaries

## Module Map

| Module | Path | Responsibility | Dependencies |
|--------|------|----------------|-------------|
| API | src/api/ | HTTP endpoints, request validation | Service layer |
| Service | src/service/ | Business logic | Repository layer |
| Repository | src/repo/ | Data access, queries | Database |
| Auth | src/auth/ | Authentication, authorization | — |
| Config | src/config/ | Environment and app configuration | — |

## Boundary Rules

### API Layer

- Handles HTTP request/response only
- No business logic — delegates to Service layer
- Validates input shape, returns structured errors
- Each endpoint maps to one doc in `docs/api/`

### Service Layer

- Contains all business logic
- No direct database access — uses Repository layer
- No HTTP awareness — receives and returns domain objects

### Repository Layer

- Sole interface to the database
- Returns domain objects, not raw query results
- No business logic — pure data access

### Auth Module

- Self-contained authentication and authorization
- Other modules call Auth, never implement their own checks
- Token validation, session management, permission checks

## Inter-Module Communication

```
HTTP Request → API → Service → Repository → Database
                ↑                    ↓
               Auth            Domain Objects
```

## Related

- [[system-overview]]
- [[tech-stack]]
