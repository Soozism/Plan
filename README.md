# Personal OS Backend

AI-powered personal and professional management platform backend.

## Quick Start

```bash
# Install dependencies
pip install -e ".[dev]"

# Copy environment file
cp .env.example .env

# Run migrations
python backend/manage.py migrate

# Create superuser
python backend/manage.py createsuperuser

# Run server
python backend/manage.py runserver
```

## Docker

```bash
docker-compose up -d
```

## Testing

```bash
pytest
```
