#!/bin/bash
# Exemples de requêtes API Elasticsearch pour visualiser les logs

ES_URL="http://localhost:9200"

echo "=== REQUÊTES API ELASTICSEARCH - LOGS IAM ==="
echo ""

# 1. Voir tous les logs Wireguard (connexions VPN)
echo "📡 1. LOGS WIREGUARD (Connexions VPN)"
echo "------------------------------------"
curl -s -X POST "$ES_URL/wireguard-*/_search?pretty" \
  -H 'Content-Type: application/json' \
  -d '{
  "size": 10,
  "sort": [{"@timestamp": {"order": "desc"}}],
  "query": {
    "match_all": {}
  },
  "_source": ["@timestamp", "service", "event_type", "peer_name", "client_ip", "log_message", "security.hmac"]
}' | head -50

echo ""
echo "------------------------------------"
echo ""

# 2. Voir tous les logs Nextcloud (accès fichiers)
echo "📁 2. LOGS NEXTCLOUD (Accès fichiers)"
echo "------------------------------------"
curl -s -X POST "$ES_URL/nextcloud-*/_search?pretty" \
  -H 'Content-Type: application/json' \
  -d '{
  "size": 10,
  "sort": [{"@timestamp": {"order": "desc"}}],
  "query": {
    "match_all": {}
  },
  "_source": ["@timestamp", "service", "event_type", "user", "url", "remote_addr", "alert_level", "security.hmac"]
}' | head -50

echo ""
echo "------------------------------------"
echo ""

# 3. Compter les logs signés vs non signés
echo "🔐 3. LOGS SIGNÉS vs NON SIGNÉS (dernière heure)"
echo "------------------------------------"
curl -s -X POST "$ES_URL/keycloak-*,oauth2-proxy-*,opa-*,nginx-*,wireguard-*,nextcloud-*/_search?pretty" \
  -H 'Content-Type: application/json' \
  -d '{
  "size": 0,
  "query": {
    "range": {"@timestamp": {"gte": "now-1h"}}
  },
  "aggs": {
    "signed_logs": {
      "filter": {"exists": {"field": "security.hmac"}},
      "aggs": {
        "by_service": {
          "terms": {"field": "service.keyword", "size": 20}
        }
      }
    },
    "unsigned_logs": {
      "filter": {"bool": {"must_not": {"exists": {"field": "security.hmac"}}}},
      "aggs": {
        "by_service": {
          "terms": {"field": "service.keyword", "size": 20}
        }
      }
    }
  }
}' | grep -A 30 "aggregations"

echo ""
echo "------------------------------------"
echo ""

# 4. Voir les connexions VPN (event_type: vpn_connection)
echo "🔌 4. CONNEXIONS VPN ACTIVES"
echo "------------------------------------"
curl -s -X POST "$ES_URL/wireguard-*/_search?pretty" \
  -H 'Content-Type: application/json' \
  -d '{
  "size": 5,
  "sort": [{"@timestamp": {"order": "desc"}}],
  "query": {
    "term": {"event_type.keyword": "vpn_connection"}
  },
  "_source": ["@timestamp", "peer_name", "client_ip", "log_message"]
}' | grep -E "\"@timestamp\"|\"peer_name\"|\"client_ip\"|\"log_message\""

echo ""
echo "------------------------------------"
echo ""

# 5. Voir les accès aux fichiers Nextcloud
echo "📥 5. ACCÈS FICHIERS NEXTCLOUD (Téléchargements/Uploads)"
echo "------------------------------------"
curl -s -X POST "$ES_URL/nextcloud-*/_search?pretty" \
  -H 'Content-Type: application/json' \
  -d '{
  "size": 5,
  "sort": [{"@timestamp": {"order": "desc"}}],
  "query": {
    "term": {"event_type.keyword": "file_access"}
  },
  "_source": ["@timestamp", "user", "url", "method", "remote_addr"]
}' | grep -E "\"@timestamp\"|\"user\"|\"url\"|\"method\""

echo ""
echo "------------------------------------"
echo ""

# 6. Voir les alertes de sécurité
echo "🚨 6. ALERTES DE SÉCURITÉ"
echo "------------------------------------"
curl -s -X POST "$ES_URL/security-alerts/_search?pretty" \
  -H 'Content-Type: application/json' \
  -d '{
  "size": 10,
  "sort": [{"@timestamp": {"order": "desc"}}],
  "query": {
    "match_all": {}
  },
  "_source": ["@timestamp", "alert_type", "severity", "message", "stats"]
}' | head -60

echo ""
echo "------------------------------------"
echo ""

# 7. Voir les partages publics Nextcloud (potentiel risque)
echo "🌐 7. PARTAGES PUBLICS NEXTCLOUD"
echo "------------------------------------"
curl -s -X POST "$ES_URL/nextcloud-*/_search?pretty" \
  -H 'Content-Type: application/json' \
  -d '{
  "size": 5,
  "sort": [{"@timestamp": {"order": "desc"}}],
  "query": {
    "term": {"event_type.keyword": "file_shared_public"}
  },
  "_source": ["@timestamp", "user", "url", "alert_level"]
}'

echo ""
echo "------------------------------------"
echo ""

# 8. Vérifier l'intégrité de la chaîne HMAC
echo "🔗 8. VÉRIFICATION CHAÎNE HMAC"
echo "------------------------------------"
curl -s -X POST "$ES_URL/keycloak-*,oauth2-proxy-*,opa-*,nginx-*,wireguard-*,nextcloud-*/_search?pretty" \
  -H 'Content-Type: application/json' \
  -d '{
  "size": 5,
  "sort": [{"security.chain.sequence": {"order": "desc"}}],
  "query": {
    "exists": {"field": "security.chain.sequence"}
  },
  "_source": ["@timestamp", "service", "security.chain.sequence", "security.chain.previous_hash", "security.hmac"]
}' | grep -A 2 "security"

echo ""
echo "======================================"
echo "✅ Toutes les requêtes terminées !"
