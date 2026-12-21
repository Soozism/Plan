"""Application layer - commands, queries, services, DTOs."""
# Lazy imports
def __getattr__(name):
    if name in ("Command", "CommandHandler", "command_bus"):
        from shared.application.commands import Command, CommandHandler, command_bus
        globals().update({"Command": Command, "CommandHandler": CommandHandler, "command_bus": command_bus})
        return globals()[name]
    if name in ("Query", "QueryHandler", "query_bus"):
        from shared.application.queries import Query, QueryHandler, query_bus
        globals().update({"Query": Query, "QueryHandler": QueryHandler, "query_bus": query_bus})
        return globals()[name]
    if name in ("ApplicationService", "ReadOnlyService"):
        from shared.application.services import ApplicationService, ReadOnlyService
        globals().update({"ApplicationService": ApplicationService, "ReadOnlyService": ReadOnlyService})
        return globals()[name]
    if name in ("BaseDTO", "PaginatedResponse", "IdempotencyRequest", "ErrorResponse"):
        from shared.application.dto import BaseDTO, PaginatedResponse, IdempotencyRequest, ErrorResponse
        globals().update({"BaseDTO": BaseDTO, "PaginatedResponse": PaginatedResponse, "IdempotencyRequest": IdempotencyRequest, "ErrorResponse": ErrorResponse})
        return globals()[name]
    raise AttributeError(f"module 'shared.application' has no attribute '{name}'")
