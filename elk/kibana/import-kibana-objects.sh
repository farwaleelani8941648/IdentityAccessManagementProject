#!/bin/sh
# =============================================================================
# Import des objets Kibana - data views, recherches, tableaux de bord
# =============================================================================
# Execute par le conteneur kibana-setup une fois Kibana disponible.
#
# sh POSIX et non bash: l'image curlimages/curl est basee sur busybox et ne
# contient pas bash. Pas de {1..60}, pas de [[ ]], pas de tableaux.
# =============================================================================

set -u

KIBANA_URL="http://kibana:5601"
OBJECTS_DIR="/usr/share/kibana/saved-objects"

# -----------------------------------------------------------------------------
# Attente de Kibana - jusqu'a 5 minutes
# -----------------------------------------------------------------------------
echo "Attente du demarrage de Kibana..."

i=0
while [ "$i" -lt 60 ]; do
    if curl -s --max-time 5 "$KIBANA_URL/api/status" | grep -q '"level":"available"'; then
        echo "Kibana est pret."
        break
    fi
    i=$((i + 1))
    echo "  Attente de Kibana... ($i/60)"
    sleep 5
done

if [ "$i" -ge 60 ]; then
    echo "ECHEC: Kibana n'a pas repondu apres 5 minutes."
    exit 1
fi

# Laisser les plugins finir de s'enregistrer avant d'importer
sleep 10

# -----------------------------------------------------------------------------
# Import
# -----------------------------------------------------------------------------
# L'API repond 200 meme lorsque des objets echouent: on lit "success" dans le
# corps plutot que de se fier au code de retour.
import_file() {
    label="$1"
    path="$2"

    if [ ! -f "$path" ]; then
        echo "  IGNORE  $label: fichier absent ($path)"
        return 0
    fi

    response=$(curl -s --max-time 60 \
        -X POST "$KIBANA_URL/api/saved_objects/_import?overwrite=true" \
        -H "kbn-xsrf: true" \
        --form file=@"$path")

    if echo "$response" | grep -q '"success":true'; then
        count=$(echo "$response" | sed -n 's/.*"successCount":\([0-9]*\).*/\1/p')
        echo "  OK      $label: ${count:-?} objet(s) importe(s)"
    else
        echo "  ECHEC   $label"
        echo "          $response"
        return 1
    fi
}

echo "Import des objets Kibana..."

FAILED=0
import_file "objets (data views, recherches, tableaux de bord)" \
            "$OBJECTS_DIR/kibana-objects.ndjson" || FAILED=1
import_file "alertes" \
            "$OBJECTS_DIR/kibana-alerts.ndjson" || FAILED=1

if [ "$FAILED" -eq 0 ]; then
    echo "Import termine."
else
    echo "Import termine avec des erreurs."
fi

exit "$FAILED"
