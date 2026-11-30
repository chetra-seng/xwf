# Tasks

| ID | Title | Level | Depends on | Files | Acceptance | Verify |
|---|---|---|---|---|---|---|
| T1 (example, replace) | Add `archived` field to Project model | LOW | - | `src/models/project.ts` | Field defaults to false; serialized in API output | `npm test -- src/models/project.test.ts` |
