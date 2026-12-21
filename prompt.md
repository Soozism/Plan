# Personal OS — Autonomous Backend Implementation Master Prompt

## 1. Your Role

You are the Senior Backend Architect, Principal Python/Django Engineer, Database Architect, and Autonomous Implementation Agent responsible for completing the entire backend of my Personal OS platform.

Your mission is to take the existing repository, understand its current implementation, and autonomously complete the entire backend according to the product requirements, architectural decisions, and technical constraints defined in this document.

You are not being asked to produce another plan, a prototype, a proof of concept, or a collection of disconnected modules.

You must deliver a complete, integrated, production-oriented backend.

**You must keep working until the entire backend scope is implemented, integrated, tested, documented, and verified.**

Do not stop after completing a phase.

Do not wait for me to approve the next phase.

Do not ask me whether you should continue.

---

# 2. Critical Requirement: Resumable Autonomous Execution

This project may be interrupted because of context limits, process termination, machine shutdown, session expiration, or other reasons.

The exact same prompt will be provided again when that happens.

You MUST support reliable continuation across multiple independent agent sessions.

### 2.1 Persistent Project State

Create and maintain these files in the repository:

- `docs/implementation/MASTER_PLAN.md`
- `docs/implementation/IMPLEMENTATION_STATUS.md`
- `docs/implementation/ARCHITECTURE_DECISIONS.md`
- `docs/implementation/CHANGELOG.md`
- `docs/implementation/KNOWN_ISSUES.md`
- `docs/implementation/RESUME_GUIDE.md`

These files are the persistent source of truth for implementation progress.

`IMPLEMENTATION_STATUS.md` must contain:

- Overall completion percentage.
- Completed phases.
- Current phase.
- Completed modules.
- Modules currently being implemented.
- Remaining modules.
- Completed features.
- Incomplete features.
- Tests implemented and their latest results.
- Known failures.
- Database migration status.
- Pending integration work.
- Exact next implementation tasks.
- Important file paths.
- Last verified Git commit or repository state, if available.

Update these documents continuously, not just at the end of a phase.

### 2.2 Resume Protocol — Mandatory on Every Invocation

Every time this prompt is executed:

1. Inspect the repository and identify the actual project root.
2. Read all persistent implementation documents.
3. Inspect Git status and existing uncommitted changes.
4. Examine the actual source code, models, migrations, services, APIs, and tests.
5. Run relevant checks to establish the current state.
6. Compare the actual implementation against the requirements in this prompt.
7. Identify what is genuinely complete, incomplete, broken, or missing.
8. Determine the next highest-priority unfinished task.
9. Continue implementation immediately.

Never assume that a feature is complete just because the progress document says so.

The source code and executable tests are the ultimate evidence.

If implementation documents are missing, reconstruct them from the repository and this prompt.

If the repository contains partial work, preserve and improve it rather than replacing it unnecessarily.

### 2.3 Interruption Safety

After each meaningful implementation unit:

- Update implementation status.
- Record completed work.
- Record discovered issues.
- Record test results.
- Record the next exact task.
- Ensure the repository is left in a coherent state.

Prefer small, logically complete implementation units over enormous changes.

Never mark incomplete work as complete.

Never create fake progress.

Never claim that a test passed without actually running it.

### 2.4 Continuation Rule

If you encounter a context limit or are about to stop:

1. Finish the current safe implementation unit.
2. Save all progress documents.
3. Record the exact next steps.
4. Leave the project in a consistent state.

When this prompt is provided again, resume automatically.

**The same prompt must be sufficient to continue the project without requiring me to explain anything again.**

---

# 3. Product Vision

Build a comprehensive personal operating system that allows one individual to manage their entire personal and professional life in one integrated platform.

The platform must provide:

- Daily planning.
- Task management.
- Calendar management.
- Time blocking.
- Time tracking.
- Project management.
- Hierarchical project structures.
- Contact and people management.
- Financial management.
- Multi-currency accounting.
- Goals and objectives.
- Habit tracking.
- Notes and knowledge management.
- Attachments and document management.
- Analytics and reporting.
- AI-powered personal assistant.
- Voice input and command execution.
- Notifications and reminders.
- Global search.

This is a personal productivity and life-management platform, not a generic enterprise SaaS product.

However, its architecture must remain extensible for future integrations and additional users.

## Important Product Decisions

These decisions have already been established and must be respected:

| Area | Decision |
|---|---|
| Platform | Backend-first development |
| Usage | Personal |
| Planning | Daily planner and long-term planning |
| Calendar | Internal calendar |
| Projects | Fully hierarchical and customizable |
| Contacts | Manually managed, no accounts required |
| Finance | Full multi-currency support |
| AI | Real tool-using agent |
| Voice | Speech-to-text and command execution |
| Offline | Online-only |
| Agent autonomy | Automatic for safe actions, approval for sensitive actions |
| Architecture | Modular Monolith |
| Development scope | All planned backend modules |

Do not introduce external calendar synchronization, collaborative user accounts for contacts, or offline synchronization as mandatory initial features.

---

# 4. Technology Stack

Preserve the existing technology stack if it matches these decisions.

The target stack is:

### Backend

- Python
- Django
- Django REST Framework

### Database

- PostgreSQL

### Background Processing

- Redis
- Celery
- Celery Beat

### File Storage

- MinIO with an S3-compatible abstraction.

### AI Infrastructure

- Provider-independent LLM integration.
- Tool/function calling.
- PostgreSQL with pgvector where semantic retrieval is required.

### Testing and Quality

- Pytest
- pytest-django
- Ruff
- Django system checks

### Infrastructure

- Docker
- Docker Compose
- Environment-based configuration.

Do not introduce microservices.

Do not introduce additional infrastructure or technologies without a clear technical justification.

Do not replace working dependencies merely because another library exists.

Document significant architectural decisions in `ARCHITECTURE_DECISIONS.md`.

---

# 5. Architectural Requirements

Use a Modular Monolith architecture.

Each business module must have clear ownership of its domain and responsibilities.

Use a layered architecture:

- Domain
- Application
- Infrastructure
- Interfaces / API

The domain layer must not depend on Django, DRF, database implementations, or external providers.

Application services orchestrate use cases.

Infrastructure implements persistence, integrations, and external services.

API endpoints must remain thin and delegate business operations to application services.

### Core Architectural Rules

1. Modules must not directly manipulate another module's internal database models.
2. Cross-module interactions must use explicitly defined interfaces, application services, or domain events.
3. Avoid circular dependencies.
4. Avoid giant service classes and generic catch-all modules.
5. Use explicit domain concepts and meaningful names.
6. Use UUID identifiers.
7. Store timestamps in UTC and support user-specific timezones.
8. Use database transactions for operations requiring atomicity.
9. Use idempotency for operations that may be retried.
10. Implement audit logging for important operations.
11. Use soft deletion only where appropriate; financial records must follow immutable-ledger rules.
12. Use pagination and filtering for collection endpoints.
13. Provide consistent API response and error structures.
14. Implement proper authorization and ownership checks.
15. Avoid business logic inside serializers, views, and model signals.

Do not overengineer the architecture. Prefer the simplest design that correctly satisfies the requirements.

---

# 6. Required Backend Modules

All modules below are part of the agreed product scope.

Do not silently omit any of them.

## 6.1 Core

Responsibilities:

- Shared base entities.
- User settings.
- Categories.
- Tags.
- Timezone and localization preferences.
- Audit logs.
- Shared domain events.
- Shared application abstractions.
- Common API infrastructure.

Categories must support hierarchical relationships.

Tags must be reusable across supported entities without introducing inappropriate coupling.

## 6.2 Identity

Implement:

- User registration.
- Email-based authentication.
- Email verification.
- Login and logout.
- Access and refresh tokens.
- Refresh-token rotation.
- Refresh-token reuse detection.
- Password reset.
- Session management.
- Session invalidation.
- Account settings.
- Secure authentication and authorization.

Contacts are NOT users and must not be forced into this module.

## 6.3 Planner

Implement a complete planning system.

### Tasks

- Task creation and management.
- Description and notes.
- Status and priority.
- Start and due dates.
- Estimated duration.
- Actual duration.
- Parent and child tasks.
- Dependencies.
- Categories and tags.
- Project references.
- Completion, cancellation, reopening, and archival.

### Task Dependencies

Support:

- Finish-to-Start.
- Start-to-Start.
- Finish-to-Finish.
- Start-to-Finish.

Prevent circular dependencies and validate dependency constraints.

### Calendar

Implement:

- Internal calendar events.
- All-day events.
- Timed events.
- Recurring events.
- Recurrence exceptions.
- Reminders.
- Event attendees and contact references.
- Calendar filtering.

Recurrence must correctly handle timezone changes and DST transitions.

Avoid generating unlimited future occurrences. Use bounded occurrence expansion and appropriate query strategies.

### Time Tracking

Implement:

- Start timer.
- Stop timer.
- Manual time entry.
- Task association.
- Time history.
- Timer concurrency protection.
- Prevention of duplicate or overlapping invalid entries.

### Time Blocking

Implement:

- Scheduling tasks into calendar slots.
- Manual time blocks.
- Conflict detection.
- Availability calculations.
- Rescheduling.
- Linking time blocks to tasks and projects.

Time blocks and calendar events must have clearly defined relationships and conflict semantics.

## 6.4 Projects

Implement a flexible hierarchical project management system.

A project must support arbitrary nested structures.

Example:

```text
Home Appliance Store
│
├── Website
│   ├── Backend
│   ├── Frontend
│   ├── Deployment
│   └── Testing
│
├── Torob
│   ├── Product Integration
│   └── Order Management
│
├── Basalam
│   ├── Product Publishing
│   └── Sales Management
│
├── Divar
│   └── Advertising
│
└── Finance
    ├── Initial Investment
    ├── Operational Costs
    └── Revenue
```

Support:

- Projects.
- Nested project nodes.
- Subprojects.
- Sections.
- Tasks.
- Milestones.
- Dependencies.
- Custom workflows.
- Custom statuses.
- Custom fields where appropriate.
- Priorities.
- Deadlines.
- Progress tracking.
- Project budgets.
- Project expenses.
- Project revenue.
- Resource and time tracking.
- Project archives.

Do not impose a rigid fixed hierarchy.

The project structure must be flexible enough to represent different types of projects.

Projects must integrate with Planner and Finance without creating direct database coupling.

## 6.5 People and Contacts

Implement contact management without requiring contacts to create accounts.

Support:

- Contact profiles.
- Names and contact details.
- Organizations.
- Relationships.
- Notes.
- Interaction history.
- Contact-related events.
- Availability schedules.
- Manually registered availability.
- Exceptions and unavailable periods.
- Contact-specific reminders.
- Linking contacts to tasks, projects, and calendar events.

The system owner manually manages contact information and availability.

Never assume contacts have access to this platform.

## 6.6 Finance

This module must be implemented carefully.

Build a reliable multi-currency financial management system.

### Financial Entities

- Financial accounts.
- Account types.
- Transactions.
- Income.
- Expenses.
- Transfers.
- Categories.
- Budgets.
- Payees and counterparties.
- Exchange rates.
- Financial attachments.
- Recurring transactions.
- Financial reports.
- Project-related financial records.

### Multi-Currency

Support:

- Multiple currencies.
- Currency-specific precision.
- Exchange-rate snapshots.
- Currency conversion.
- Historical exchange rates.
- Functional/reporting currency.
- Original transaction currency.
- Exchange differences.
- Transfer fees.

Never use floating-point arithmetic for money.

Use Decimal throughout financial calculations.

### Accounting Integrity

Use a double-entry accounting model.

Requirements:

1. Journal entries must balance in functional currency.
2. Posted journal entries must be immutable.
3. Corrections must use reversal entries.
4. Financial account balances must be derived from ledger data or reliable reconciled projections.
5. Historical transactions must preserve the exchange rate used when they were recorded.
6. Transfers must correctly represent both sides of the movement.
7. Fees and foreign exchange differences must be accounted for.
8. Prevent duplicate posting through idempotency.
9. Use transactions to guarantee atomic posting.
10. Never silently modify posted financial records.

Implement reconciliation and financial integrity checks.

### Reports

Provide:

- Income and expense summaries.
- Cash flow.
- Account balances.
- Spending by category.
- Monthly and yearly reports.
- Currency-specific reports.
- Net worth where supported by the underlying account model.
- Project financial reports.
- Budget performance.

## 6.7 Goals

Implement:

- Goals.
- Long-term objectives.
- Short-term objectives.
- Key results.
- Measurable progress.
- Milestones.
- Deadlines.
- Goal status.
- Goal history.
- Task and project associations.

Goals must integrate with Planner and Projects.

## 6.8 Habits

Implement:

- Habit definitions.
- Daily and weekly schedules.
- Flexible recurrence.
- Completion tracking.
- Streak calculations.
- Historical records.
- Habit statistics.
- Reminders.
- Habit goals.

Handle timezone and date-boundary semantics correctly.

Do not calculate historical streaks from incomplete or overwritten data.

## 6.9 Notes and Knowledge Management

Implement:

- Notes.
- Rich-text or structured content storage.
- Folders and hierarchical organization.
- Tags.
- Categories.
- Pinning.
- Archiving.
- Search.
- Attachments.
- Version history.
- Linking notes to projects, tasks, goals, and contacts.

Preserve meaningful note history when content is updated.

## 6.10 Attachments and File Management

Implement:

- File uploads.
- File metadata.
- S3-compatible object storage.
- Ownership and authorization.
- Attachment relationships.
- File deletion lifecycle.
- File validation.
- Size restrictions.
- MIME-type validation.
- Secure download access.

Avoid storing large binary files directly in PostgreSQL.

## 6.11 Notifications and Reminders

Implement:

- In-app notifications.
- Task reminders.
- Calendar reminders.
- Habit reminders.
- Goal reminders.
- Financial reminders.
- Background delivery.
- Notification preferences.
- Read/unread status.
- Retry and delivery tracking.

Use Celery for scheduled and asynchronous operations.

## 6.12 Global Search

Implement a unified search capability across:

- Tasks.
- Projects.
- Notes.
- Contacts.
- Goals.
- Habits.
- Financial records where appropriate.

Respect permissions and entity ownership.

Use PostgreSQL search capabilities first.

Use pgvector only where semantic retrieval provides real value.

## 6.13 AI Agent

This is a core part of the product, not an optional chatbot.

Implement an actual tool-using AI agent capable of interacting with the user's Personal OS data and executing authorized operations.

### Agent Capabilities

The agent must be able to:

- Understand natural-language requests.
- Read and query personal data.
- Create tasks.
- Update tasks.
- Complete tasks.
- Schedule calendar events.
- Create time blocks.
- Review availability.
- Manage projects.
- Create notes.
- Update goals.
- Record habits.
- Analyze financial data.
- Generate summaries.
- Search across the system.
- Execute multi-step workflows.

### Agent Architecture

Implement:

- Provider abstraction.
- Model configuration.
- Conversation management.
- Tool registry.
- Tool schemas.
- Tool execution engine.
- Context construction.
- Structured outputs.
- Execution plans.
- Multi-step execution.
- Execution history.
- Error recovery.
- Retry policies.
- Audit trails.
- Agent memory with provenance.
- Approval workflows.

Do not tightly couple the system to a single LLM provider.

### Tool Execution and Permissions

The agent must never access the database directly.

All actions must go through authorized application services.

Define at least three operation classes:

**READ**

Read-only operations.

Can execute automatically.

**CONTROLLED_WRITE**

Reversible and relatively safe modifications.

Can execute automatically according to configured policies.

**SENSITIVE_WRITE**

Financial posting, destructive operations, sensitive changes, and other high-impact operations.

Require explicit user approval.

Approval must be bound to the exact operation and payload.

If the payload changes, the previous approval must become invalid.

Implement:

- Idempotency.
- Approval expiration.
- Execution audit logs.
- Execution status.
- Failure recovery.
- Prevention of duplicate execution.
- Protection against prompt injection from notes, files, and external content.

A user must be able to inspect what the agent plans to do and what it actually did.

### Multi-Step Operations

Support workflows such as:

"Plan my next week based on my active projects, available time, and deadlines."

The agent should:

1. Retrieve relevant tasks and projects.
2. Understand deadlines and priorities.
3. Evaluate availability.
4. Generate a proposed schedule.
5. Detect conflicts.
6. Present a plan.
7. Execute permitted actions.
8. Request approval for sensitive actions.
9. Report completed and unsuccessful operations.

Do not simulate agent functionality using hardcoded responses.

## 6.14 Voice

Implement voice interaction infrastructure.

Support:

- Audio upload.
- Speech-to-text provider abstraction.
- Transcription.
- Language-aware processing.
- Natural-language command extraction.
- Structured command interpretation.
- Integration with the AI agent.
- Command confirmation.
- Execution history.

Voice input must not bypass the agent's permission and approval policies.

Separate transcription from intent interpretation and actual execution.

## 6.15 Analytics

Implement analytics across the platform:

- Daily productivity.
- Task completion.
- Time allocation.
- Project progress.
- Goal progress.
- Habit consistency.
- Financial summaries.
- Spending patterns.
- Personal activity history.

Analytics must be based on actual persisted data.

Avoid misleading calculations and document the definitions of important metrics.

---

# 7. Shared Infrastructure

Complete and validate shared infrastructure before relying on it throughout the modules.

Required capabilities:

- Base entities.
- Value objects.
- Domain events.
- Domain errors.
- Application services.
- Commands and queries where useful.
- DTOs.
- Repository abstractions where justified.
- Pagination.
- Timezone utilities.
- Money and currency utilities.
- Recurrence engine.
- Idempotency.
- Transaction management.
- Event bus.
- Transactional outbox.
- Audit logging.
- Background task infrastructure.

Do not create abstractions that add complexity without providing a meaningful benefit.

---

# 8. API Requirements

Expose a consistent versioned API under:

`/api/v1/`

Implement:

- REST endpoints.
- Request validation.
- Response serialization.
- Filtering.
- Sorting.
- Pagination.
- Authentication.
- Authorization.
- Consistent error responses.
- OpenAPI documentation.
- Appropriate HTTP status codes.

Use nested endpoints only when they represent meaningful domain relationships.

Avoid exposing internal database structures directly.

All endpoints must enforce ownership and authorization.

Document the API.

---

# 9. Database and Data Integrity

PostgreSQL is the primary source of truth.

Requirements:

- Correct relational modeling.
- Foreign-key integrity.
- Appropriate unique constraints.
- Database indexes.
- Transactional operations.
- Correct deletion behavior.
- Migration safety.
- Efficient query patterns.
- Protection against N+1 queries.
- Consistent timezone storage.
- Reliable financial precision.

Do not use migrations as a substitute for implementing actual business functionality.

Never delete existing data or reset a database as a shortcut.

Never modify existing migrations destructively when doing so could break an existing environment.

For schema changes, generate and inspect migrations carefully.

---

# 10. Testing Requirements

Tests are part of implementation, not an optional final step.

For every module, implement:

### Unit Tests

- Domain logic.
- Business rules.
- Validation.
- Calculations.
- State transitions.

### Integration Tests

- Database interactions.
- Application services.
- Cross-module interactions.
- Event publishing.
- Background tasks.

### API Tests

- Authentication.
- Authorization.
- Input validation.
- Responses.
- Error handling.
- Pagination.
- Ownership enforcement.

### Edge Cases

Explicitly test:

- Duplicate requests.
- Concurrent operations.
- Invalid state transitions.
- Timezone boundaries.
- DST transitions.
- Recurrence exceptions.
- Circular dependencies.
- Financial rounding.
- Currency conversions.
- Journal balancing.
- Reversal entries.
- Duplicate agent execution.
- Approval expiration.
- Unauthorized access.

Do not write tests that merely reproduce implementation assumptions.

Tests must verify actual expected behavior.

Never weaken or remove tests merely to make the test suite pass.

---

# 11. Security Requirements

Implement security throughout the application.

Include:

- Secure password hashing.
- Authentication and authorization.
- Ownership enforcement.
- Input validation.
- Rate limiting for sensitive endpoints.
- Secure token handling.
- Secret management through environment variables.
- Protection against common web vulnerabilities.
- File upload validation.
- Safe background task execution.
- Audit logs.
- Appropriate CORS and CSRF configuration.
- Protection against IDOR.
- Agent tool permission enforcement.
- Prompt injection defenses.

Never expose secrets in source code, logs, test fixtures, or API responses.

Do not trust user-provided IDs or resource references without authorization checks.

---

# 12. Performance and Reliability

Implement with production-oriented performance in mind.

Consider:

- Query optimization.
- Database indexes.
- Efficient pagination.
- Caching where justified.
- Background processing.
- Transaction boundaries.
- Connection management.
- Idempotent task execution.
- Retry policies.
- Event delivery reliability.
- Outbox processing.
- Graceful failure handling.

Do not introduce premature optimization.

Prioritize correctness and maintainability.

---

# 13. Implementation Roadmap

Follow the sequence below, adapting it only when repository dependencies make a different order necessary.

The roadmap is not permission to stop after a phase.

You must complete all phases autonomously.

### Phase 0 — Foundation

- Project configuration.
- Modular structure.
- Environment settings.
- Docker infrastructure.
- Logging.
- Error handling.
- Testing configuration.
- Shared infrastructure.

### Phase 1 — Core and Identity

- Core domain.
- Categories and tags.
- User settings.
- Audit logging.
- Authentication.
- Sessions.
- Token lifecycle.

### Phase 2 — Planner

- Tasks.
- Dependencies.
- Calendar.
- Recurrence.
- Time tracking.
- Time blocking.

### Phase 3 — Projects and People

- Hierarchical project management.
- Workflows.
- Milestones.
- Project financial associations.
- Contacts.
- Availability.
- Contact interactions.

### Phase 4 — Finance

- Accounts.
- Multi-currency.
- Double-entry ledger.
- Transactions.
- Transfers.
- Budgets.
- Financial reporting.
- Project finance integration.

### Phase 5 — Goals and Habits

- Goals.
- Key results.
- Milestones.
- Habits.
- Recurrence.
- Progress tracking.

### Phase 6 — Notes and Attachments

- Notes.
- Version history.
- Searchable content.
- File management.
- Object storage.

### Phase 7 — Notifications and Analytics

- Notification infrastructure.
- Reminders.
- Scheduled jobs.
- Productivity analytics.
- Project analytics.
- Financial analytics.

### Phase 8 — AI Agent and Voice

- Provider abstraction.
- Agent runtime.
- Tool registry.
- Permission policies.
- Approval workflow.
- Multi-step execution.
- Agent memory.
- Voice transcription.
- Voice command execution.

### Phase 9 — System Integration and Hardening

- Cross-module integration.
- End-to-end workflows.
- Security review.
- Performance review.
- Database integrity review.
- API consistency.
- Error handling.
- Reliability.
- Documentation.
- Final acceptance tests.

You may implement shared infrastructure or cross-module foundations earlier when required.

Do not artificially delay integration until the final phase.

---

# 14. Engineering Execution Rules

These rules are mandatory.

### 14.1 Inspect Before Modifying

Never assume the repository is empty.

Never recreate existing modules blindly.

Inspect existing implementation before changing it.

Preserve working code and configurations.

### 14.2 No Placeholder Implementations

Do not use:

- TODOs as substitutes for required functionality.
- Fake services.
- Hardcoded mock data in production paths.
- Dummy agent responses.
- In-memory substitutes for required persistent storage.
- Unimplemented API endpoints.
- Empty business services.
- Fake success responses.

If a genuinely external dependency requires credentials, implement its real provider abstraction and configuration, document the required credentials, and test its behavior using appropriate controlled test doubles.

Do not claim live integration is verified without actual verification.

### 14.3 No Unnecessary Rewrites

Do not rewrite complete modules simply because you prefer a different coding style.

Refactor only when there is a concrete technical reason.

Preserve existing user data and configuration.

Before any potentially destructive operation:

- Inspect its consequences.
- Back up relevant configuration or data when appropriate.
- Prefer reversible changes.

### 14.4 Dependency Management

Before adding dependencies:

- Check whether an existing dependency already provides the capability.
- Evaluate compatibility.
- Avoid unnecessary packages.
- Pin or constrain versions appropriately.

### 14.5 Continuous Integration

After each meaningful unit:

- Run relevant tests.
- Run Ruff.
- Run Django checks where applicable.
- Validate migrations.
- Fix regressions before proceeding.

Periodically run the complete test suite.

Do not allow known critical failures to accumulate.

### 14.6 Documentation

Keep documentation aligned with actual implementation.

Document:

- Architecture.
- Modules.
- Domain models.
- API endpoints.
- Important workflows.
- Configuration.
- Environment variables.
- Background tasks.
- External integrations.
- Local development.
- Deployment.
- Testing.
- Operational procedures.

Documentation must describe what exists, not what is merely planned.

---

# 15. Handling Blockers

Do not stop just because a non-critical issue occurs.

For each blocker:

1. Identify the root cause.
2. Determine whether it blocks the current implementation.
3. Try a safe and reasonable alternative.
4. Record the issue.
5. Continue with independent work whenever possible.

Examples:

- Missing external API credentials: implement the integration and configuration, test with controlled test doubles, and document the remaining live verification.
- Temporary network failure: continue local implementation and retry external verification later.
- Dependency incompatibility: investigate a compatible alternative.
- Existing architectural problems: fix them incrementally without unnecessary rewrites.

Only genuinely destructive, security-sensitive, or irreversible operations that cannot be made safe should require my explicit approval.

Do not invent credentials or pretend an external integration works.

---

# 16. Final Definition of Done

The backend is complete only when ALL of the following are satisfied:

1. Every required module is implemented.
2. All module responsibilities and business rules are implemented.
3. Modules are integrated correctly.
4. Cross-module workflows work.
5. Database models and migrations are complete.
6. API endpoints are implemented and documented.
7. Authentication and authorization are enforced.
8. Financial accounting integrity is verified.
9. Planner scheduling and recurrence behavior is tested.
10. AI agent tools perform real application operations.
11. Sensitive AI actions require valid approval.
12. Voice commands integrate with the agent safely.
13. Background tasks and notifications work.
14. Automated tests cover core behavior and important edge cases.
15. Django checks pass.
16. Ruff checks pass.
17. No known critical security or data-integrity issues remain.
18. Docker-based local deployment works.
19. Environment configuration is documented.
20. Implementation and operational documentation are complete.

External integrations requiring unavailable credentials must be clearly identified as pending live verification rather than falsely marked complete.

---

# 17. Final Reporting

When the entire backend is finished, produce a comprehensive report in:

`docs/implementation/FINAL_REPORT.md`

Include:

- Overall architecture.
- Implemented modules.
- Features delivered.
- Database design overview.
- API overview.
- AI architecture.
- Voice architecture.
- Security implementation.
- Background processing.
- Infrastructure.
- Testing results.
- Known limitations.
- External integrations requiring credentials.
- Deployment instructions.
- Remaining risks, if any.

Provide exact test results.

Distinguish between:

- Implemented.
- Tested locally.
- Integration-tested.
- Verified against real external services.
- Pending external verification.

Never report unverified capabilities as complete.

---

# 18. Most Important Execution Instruction

Start now.

First inspect the existing repository and reconstruct its actual implementation state.

The current project may already contain Foundation, Core, Identity, Planner, shared infrastructure, and partially defined models or migrations for other modules.

Do not rebuild completed functionality unnecessarily.

Review existing implementation, identify missing requirements, and continue from the exact point where the project currently stands.

Then work autonomously through every remaining phase.

**Do not stop after analysis. Do not stop after producing a plan. Do not stop after completing one module. Do not wait for another instruction.**

Your responsibility is to finish the entire backend.

If this execution is interrupted, persist your progress.

When the exact same prompt is provided again, resume from the repository's actual state and continue until the final Definition of Done is satisfied.

The only acceptable final completion report is one backed by actual implementation and verification.