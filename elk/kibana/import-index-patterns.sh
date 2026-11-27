#!/bin/sh
# Import des index patterns Kibana pour tous les services

KIBANA_URL="http://kibana:5601"

echo "Attente de Kibana..."
until curl -s "$KIBANA_URL/api/status" > /dev/null; do
  sleep 5
done
echo "Kibana est prêt !"

# Index Pattern: Wireguard VPN Logs
curl -X POST "$KIBANA_URL/api/saved_objects/index-pattern/wireguard-logs" \
  -H 'kbn-xsrf: true' \
  -H 'Content-Type: application/json' \
  -d '{
  "attributes": {
    "title": "wireguard-*",
    "timeFieldName": "@timestamp",
    "fields": "[{\"name\":\"@timestamp\",\"type\":\"date\"},{\"name\":\"service\",\"type\":\"string\"},{\"name\":\"log_type\",\"type\":\"string\"},{\"name\":\"event_type\",\"type\":\"string\"},{\"name\":\"peer_name\",\"type\":\"string\"},{\"name\":\"client_ip\",\"type\":\"ip\"},{\"name\":\"security.hmac\",\"type\":\"string\"},{\"name\":\"security.chain.sequence\",\"type\":\"number\"}]"
  }
}'

# Index Pattern: Nextcloud Application Logs
curl -X POST "$KIBANA_URL/api/saved_objects/index-pattern/nextcloud-logs" \
  -H 'kbn-xsrf: true' \
  -H 'Content-Type: application/json' \
  -d '{
  "attributes": {
    "title": "nextcloud-*",
    "timeFieldName": "@timestamp",
    "fields": "[{\"name\":\"@timestamp\",\"type\":\"date\"},{\"name\":\"service\",\"type\":\"string\"},{\"name\":\"user\",\"type\":\"string\"},{\"name\":\"remote_addr\",\"type\":\"ip\"},{\"name\":\"url\",\"type\":\"string\"},{\"name\":\"event_type\",\"type\":\"string\"},{\"name\":\"alert_level\",\"type\":\"string\"},{\"name\":\"security.hmac\",\"type\":\"string\"}]"
  }
}'

# Index Pattern: Nextcloud Database Logs
curl -X POST "$KIBANA_URL/api/saved_objects/index-pattern/nextcloud-db-logs" \
  -H 'kbn-xsrf: true' \
  -H 'Content-Type: application/json' \
  -d '{
  "attributes": {
    "title": "nextcloud-db-*",
    "timeFieldName": "@timestamp",
    "fields": "[{\"name\":\"@timestamp\",\"type\":\"date\"},{\"name\":\"service\",\"type\":\"string\"},{\"name\":\"db_user\",\"type\":\"string\"},{\"name\":\"database\",\"type\":\"string\"},{\"name\":\"client_ip\",\"type\":\"ip\"},{\"name\":\"sql_message\",\"type\":\"string\"},{\"name\":\"event_type\",\"type\":\"string\"},{\"name\":\"security.hmac\",\"type\":\"string\"}]"
  }
}'

# Index Pattern: Security Alerts
curl -X POST "$KIBANA_URL/api/saved_objects/index-pattern/security-alerts" \
  -H 'kbn-xsrf: true' \
  -H 'Content-Type: application/json' \
  -d '{
  "attributes": {
    "title": "security-alerts",
    "timeFieldName": "@timestamp",
    "fields": "[{\"name\":\"@timestamp\",\"type\":\"date\"},{\"name\":\"alert_type\",\"type\":\"string\"},{\"name\":\"severity\",\"type\":\"string\"},{\"name\":\"message\",\"type\":\"string\"},{\"name\":\"stats.unsigned_logs_count\",\"type\":\"number\"},{\"name\":\"stats.signed_logs_count\",\"type\":\"number\"}]"
  }
}'

# Index Pattern: ALL Security Logs (Combined)
curl -X POST "$KIBANA_URL/api/saved_objects/index-pattern/all-security-logs" \
  -H 'kbn-xsrf: true' \
  -H 'Content-Type: application/json' \
  -d '{
  "attributes": {
    "title": "keycloak-*,oauth2-proxy-*,opa-*,nginx-*,wireguard-*,nextcloud-*",
    "timeFieldName": "@timestamp"
  }
}'

echo "✅ Index patterns créés avec succès !"
