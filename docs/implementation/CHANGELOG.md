# Changelog

All notable changes to the Personal OS backend will be documented in this file.

## [Unreleased]

### Added - Goals Module (Phase 6)
- Goal model with title, description, type, status, dates, hierarchy, project linkage
- KeyResult model with type, target/current/initial values, unit, weight
- Milestone model with due date, status, completion tracking
- GoalService with CRUD, start/complete/pause/cancel, progress calculation, circular reference prevention
- KeyResultService with CRUD, progress updates, auto goal completion
- MilestoneService with CRUD, completion, overdue detection, upcoming queries
- API endpoints for all goals entities
- Comprehensive test coverage (29 tests)

### Fixed - Goals Module
- Fixed enum handling: MilestoneStatus changed to str Enum for proper Pydantic serialization
- Fixed Goal progress calculation to use Decimal division
- Added Goal.update_from_key_results() for automatic goal completion
- Fixed circular reference prevention in goal hierarchy
- Fixed Pydantic DTO enum serialization by setting use_enum_values=False
- Fixed GoalService to properly validate status transitions (not_started goals cannot be completed directly)

### Added - Finance Module (Phase 5)
- FinancialAccount model with types, currencies, balances, multi-currency support
- Payee model for counterparties with contact info
- Category model for hierarchical financial categories (income/expense)
- JournalEntry model for double-entry accounting with lines, draft/posted/reversed/voided states
- JournalEntryLine model for debit/credit lines with account references
- Transaction model for income, expense, transfers with reconciliation
- ExchangeRate model for multi-currency rates with providers, auto-inverse creation
- Budget model for periodic budgets with categories, alerts, rollover
- RecurringTransaction model for RRULE-based recurring with status tracking
- Reconciliation model for account reconciliation with statements
- AccountService with CRUD, balance queries, multi-currency
- PayeeService with CRUD, search
- CategoryService with CRUD, hierarchy
- JournalEntryService with CRUD, post, reverse, void with balance updates
- TransactionService with income, expense, transfer, reconcile
- ExchangeRateService with CRUD, currency conversion
- BudgetService with CRUD, performance tracking
- RecurringTransactionService with CRUD, generation from RRULE
- ReconciliationService with CRUD, completion with auto-reconcile
- ReportingService with net worth, cash flow, spending by category
- API endpoints for all finance entities
- Comprehensive test coverage (35 tests)

### Fixed - Finance Module
- Fixed enum handling: all model fields use `.value` for storage, services convert between enum and string
- Fixed JournalEntry status handling in create/post/reverse/void operations
- Fixed TransactionCategory filtering in repositories using `.value`
- Fixed Pydantic DTO enum serialization by setting `use_enum_values=False`
- Fixed JournalEntryService.create_journal_entry to use DRAFT.value
- Fixed ReportingService cash flow queries with proper enum value filtering

### Added - People Module (Phase 4)
- Contact model with names, email, phone, address, birthday, relationship type, timezone, archival
- ContactGroup model for organizing contacts with colors
- ContactGroupMember for many-to-many group membership
- AvailabilityRule model for recurring contact availability with time ranges and date validity
- ContactEvent model for meetings, appointments, work schedules with confirmation tracking
- Interaction model for contact history with follow-up tracking
- ContactService with CRUD, archive/unarchive, group management
- AvailabilityService with CRUD and filtered listing
- ContactEventService with CRUD and confirmation workflow
- InteractionService with CRUD and follow-up tracking
- ContactSummaryService for unified contact summary
- API endpoints for all people entities

### Fixed
- Fixed AvailabilityRule creation with TimeRange to TimeField conversion
- Fixed Contact model missing `update`, `add_to_group`, `remove_from_group`, `group_ids` methods
- Fixed ContactGroup model missing `contact_ids` property
- Fixed AvailabilityRuleRepository to handle domain entity fields (weekday, contact_id, owner_id)
- Fixed ContactEventRepository to use timezone-aware datetime for upcoming/past queries
- Fixed InteractionService DTO to use `is_follow_up_due` property instead of method call
- Fixed AvailabilityService to use BaseRepository.list correctly with filters and ordering
- Fixed people module model imports and exports
- Fixed Django migration for Interaction.occurred_at default value

### Tests
- All 140 tests passing across Core (8), Identity (13), Planner (20), Projects (13), People (22), Finance (35), Goals (29)
- Django system checks passing
- Database migrations applied successfully

## [2026-12-17] - Phase 0-3 Complete

### Added - Phase 0: Foundation
- Django modular monolith project structure
- PostgreSQL, Redis, MinIO, Celery Docker services
- Environment-based configuration (development, production, testing)
- Structlog logging, custom exception handling
- Pytest + Ruff configuration
- Makefile with common commands

### Added - Phase 1: Core & Identity
- Core: Tag, Category (hierarchical), UserSettings models and APIs
- Identity: Custom User model, JWT authentication, email verification, password reset, session management
- Shared infrastructure: Domain layer, Application layer, Database layer, Events, Utilities, Middleware, Health checks

### Added - Phase 2: Planner
- Task management with dependencies, status, priority, dates
- Calendar events with recurrence and reminders
- Time tracking with timer and manual entries
- Time blocking with conflict detection and availability

### Added - Phase 3: Projects
- Hierarchical project structure with ProjectNode
- Project workflow stages and custom statuses
- Milestone management with due dates and progress tracking