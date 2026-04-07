---
title: "[Resource] API"
owner: agent-b
tags: [api, module-name]
status: draft
last_reviewed: YYYY-MM-DD
---

# [Resource] API

## Overview

[One-line description of this endpoint's purpose]

## Endpoints

| Method | Path | Auth |
|--------|------|------|
| GET | /api/v1/resource | Bearer Token |
| POST | /api/v1/resource | Bearer Token |

## Request

### GET /api/v1/resource

**Query Parameters**

| Param | Type | Required | Description |
|-------|------|----------|-------------|
| page | integer | No | Page number, default 1 |
| limit | integer | No | Items per page, default 20 |

### POST /api/v1/resource

**Request Body**

```json
{
  "name": "string (required)",
  "email": "string (required)"
}
```

## Response

**200 OK**

```json
{
  "id": "uuid",
  "name": "string",
  "created_at": "ISO 8601"
}
```

## Error Codes

| Status | Meaning | Suggested Action |
|--------|---------|-----------------|
| 400 | Validation failed | Check request body format |
| 401 | Unauthenticated | Check Bearer Token |
| 404 | Resource not found | Verify ID is valid |

## Related

- Architecture: [[module-boundaries]]
- Auth: [[module-boundaries]]
