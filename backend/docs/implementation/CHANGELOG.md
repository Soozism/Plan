# Changelog

## [Unreleased] - 2026-12-19

### Added
- **Habits Module** - Complete habit tracking implementation
  - Domain layer: Habit entity, HabitCompletionRecord entity, value objects (HabitSchedule, HabitGoal, HabitStatistics, HabitCompletion), enums (HabitScheduleType, HabitFrequency, HabitGoalType, CompletionStatus), exceptions
  - Application layer: Commands (CreateHabit, UpdateHabit, CompleteHabit, SkipHabit, ActivateHabit, PauseHabit, ArchiveHabit, UnarchiveHabit, DeleteHabit, UpdateHabitStatistics), Queries (GetHabit, ListHabits, GetHabitStatistics, GetHabitCompletions, GetDueHabits, GetHabitStreaks, GetHabitSummary), DTOs, HabitService
  - Infrastructure layer: Django models (Habit, HabitCompletionRecord) with proper indexes, repositories
  - API layer: REST endpoints with full CRUD, completion tracking, streak statistics, due habits, habit summary
  - Tests: 37 comprehensive tests covering models, services, and edge cases

### Fixed
- **Shared Repository**: Fixed soft delete filtering in BaseRepository.get_queryset() to properly exclude soft-deleted items by default
- **Habit Statistics**: Changed to compute statistics from database directly instead of relying on denormalized fields

### Changed
- HabitStatus enum moved to shared.domain.enums for cross-module consistency

## [Unreleased] - 2026-12-18

### Added
- Finance module complete with double-entry accounting, multi-currency support
- Projects module with hierarchical structure
- People/Contacts module
- Planner module with tasks, calendar, time tracking, time blocking

### Fixed
- Various FK reference issues in planner module
- Owner_id NOT NULL constraint issues