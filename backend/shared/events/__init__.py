"""Events layer - domain events, event bus, outbox."""
def __getattr__(name):
    if name in ("EventBus", "event_bus"):
        from shared.events.bus import EventBus, event_bus
        globals().update({"EventBus": EventBus, "event_bus": event_bus})
        return globals()[name]
    if name in ("EventHandler", "event_handler", "register_handlers"):
        from shared.events.handlers import EventHandler, event_handler, register_handlers
        globals().update({"EventHandler": EventHandler, "event_handler": event_handler, "register_handlers": register_handlers})
        return globals()[name]
    if name in ("OutboxEvent", "OutboxProcessor", "save_event_to_outbox", "publish_domain_events", "register_domain_event"):
        from shared.events.outbox import OutboxEvent, OutboxProcessor, save_event_to_outbox, publish_domain_events, register_domain_event
        globals().update({"OutboxEvent": OutboxEvent, "OutboxProcessor": OutboxProcessor, "save_event_to_outbox": save_event_to_outbox, "publish_domain_events": publish_domain_events, "register_domain_event": register_domain_event})
        return globals()[name]
    raise AttributeError(f"module 'shared.events' has no attribute '{name}'")
