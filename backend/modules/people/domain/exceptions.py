"""People domain exceptions."""
from shared.domain.exceptions import DomainError, NotFoundError, ValidationError


class ContactNotFoundError(NotFoundError):
    pass


class ContactGroupNotFoundError(NotFoundError):
    pass


class ContactEventNotFoundError(NotFoundError):
    pass


class AvailabilityRuleNotFoundError(NotFoundError):
    pass


class InteractionNotFoundError(NotFoundError):
    pass


class AvailabilityConflictError(ValidationError):
    pass


class ContactEventOverlapError(ValidationError):
    pass


class InvalidContactEventSourceError(ValidationError):
    pass


class MutualAvailabilityError(DomainError):
    pass