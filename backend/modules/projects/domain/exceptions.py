"""Projects domain exceptions."""
from shared.domain.exceptions import DomainError, NotFoundError, ValidationError


class ProjectNotFoundError(NotFoundError):
    pass


class ProjectNodeNotFoundError(NotFoundError):
    pass


class InvalidProjectTransitionError(ValidationError):
    pass


class CircularProjectNodeError(ValidationError):
    pass


class MilestoneNotFoundError(NotFoundError):
    pass


class WorkflowError(DomainError):
    pass