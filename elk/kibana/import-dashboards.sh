#!/bin/bash

# =============================================================================
# Script d'import automatique des dashboards Kibana
# =============================================================================

KIBANA_URL="http://kibana:5601"
DASHBOARD_DIR="/usr/share/kibana/config/dashboards"

echo "Attente du demarrage de Kibana..."

# Attendre que Kibana soit prêt
until curl -s "$KIBANA_URL/api/status" | grep -q '"level":"available"'; do
    echo "Kibana pas encore pret, attente..."
    sleep 5
done

echo "Kibana est pret!"
echo "Import des dashboards..."

# Importer tous les fichiers .ndjson
for dashboard_file in "$DASHBOARD_DIR"/*.ndjson; do
    if [ -f "$dashboard_file" ]; then
        echo "Import de $(basename $dashboard_file)..."
        curl -X POST "$KIBANA_URL/api/saved_objects/_import?overwrite=true" \
            -H "kbn-xsrf: true" \
            --form file=@"$dashboard_file" \
            2>/dev/null | grep -q '"success":true' && echo "  ✓ Importe" || echo "  ✗ Echec"
    fi
done

echo "Import des dashboards termine!"
