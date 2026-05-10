#!/bin/sh
set -e

# Generate config.json from environment variables
cat > /usr/share/nginx/html/config.json <<EOF
{
  "environment": "${APP_ENVIRONMENT:-development}",
  "version": "${APP_VERSION:-1.0.0}",
  "cluster": "${CLUSTER_NAME:-aks-cluster}",
  "namespace": "${NAMESPACE:-default}"
}
EOF

echo "Configuration generated:"
cat /usr/share/nginx/html/config.json

# Start nginx
exec nginx -g 'daemon off;'
