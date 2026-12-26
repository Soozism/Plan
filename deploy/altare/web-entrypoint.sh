#!/bin/sh
# Generate runtime config from env (API_BASE_URL=https://plan-api....).
printf "window.__PLAN_API_BASE_URL__ = '%s';\n" "${API_BASE_URL:-}" \
  > /usr/share/nginx/html/config.js
