# Personal OS - Makefile for common development tasks

.PHONY: help install test check migrate run docker-up docker-down clean

# Default target
help:
	@echo "Personal OS - Development Commands"
	@echo ""
	@echo "Available commands:"
	@echo "  make install      - Install dependencies"
	@echo "  make test         - Run tests"
	@echo "  make check        - Run Django system checks"
	@echo "  make migrate      - Create and apply migrations"
	@echo "  make run          - Run development server"
	@echo "  make docker-up    - Start Docker services"
	@echo "  make docker-down  - Stop Docker services"
	@echo "  make clean        - Clean up generated files"
	@echo ""

# Install dependencies
install:
	pip install -e ".[dev]"

# Run tests
test:
	cd backend && python -m pytest modules/identity/tests/ modules/core/tests/ -v --tb=short --ds=config.settings.testing

# Run all tests
test-all:
	cd backend && python -m pytest -v --tb=short --ds=config.settings.testing

# Run Django system checks
check:
	cd backend && python manage.py check

# Create migrations
makemigrations:
	cd backend && python manage.py makemigrations

# Apply migrations
migrate:
	cd backend && python manage.py migrate

# Run development server
run:
	cd backend && python manage.py runserver

# Run with uvicorn
run-uvicorn:
	cd backend && uvicorn config.asgi:application --host 0.0.0.0 --port 8000 --reload

# Start Docker services
docker-up:
	docker-compose up -d

# Stop Docker services
docker-down:
	docker-compose down

# View Docker logs
docker-logs:
	docker-compose logs -f

# Clean up
clean:
	find . -type d -name "__pycache__" -exec rm -rf {} + 2>/dev/null || true
	find . -type f -name "*.pyc" -delete 2>/dev/null || true
	find . -type f -name "*.pyo" -delete 2>/dev/null || true
	find . -type d -name ".pytest_cache" -exec rm -rf {} + 2>/dev/null || true
	find . -type d -name ".mypy_cache" -exec rm -rf {} + 2>/dev/null || true
	find . -type d -name ".ruff_cache" -exec rm -rf {} + 2>/dev/null || true
	find . -type d -name "htmlcov" -exec rm -rf {} + 2>/dev/null || true

# Lint code
lint:
	cd backend && ruff check .

# Format code
format:
	cd backend && ruff format .

# Type check
typecheck:
	cd backend && mypy .

# Run security checks
security:
	cd backend && python manage.py check --deploy

# Create superuser
createsuperuser:
	cd backend && python manage.py createsuperuser

# Collect static files
collectstatic:
	cd backend && python manage.py collectstatic --noinput

# Run Celery worker
celery-worker:
	cd backend && celery -A config.celery worker -l INFO

# Run Celery beat
celery-beat:
	cd backend && celery -A config.celery beat -l INFO

# Shell
shell:
	cd backend && python manage.py shell

# Database shell
dbshell:
	cd backend && python manage.py dbshell
