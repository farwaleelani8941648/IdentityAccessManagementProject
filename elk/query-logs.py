#!/usr/bin/env python3
"""
Script pour interroger les logs IAM via l'API Elasticsearch
Usage: python query-logs.py [commande]
"""

import requests
import json
import sys
from datetime import datetime

ES_URL = "http://localhost:9200"

def query_wireguard_connections():
    """Affiche les connexions VPN Wireguard"""
    print("\n📡 CONNEXIONS VPN WIREGUARD\n" + "="*60)

    query = {
        "size": 20,
        "sort": [{"@timestamp": {"order": "desc"}}],
        "query": {
            "bool": {
                "must": [
                    {"term": {"service.keyword": "wireguard"}},
                    {"term": {"event_type.keyword": "vpn_connection"}}
                ]
            }
        },
        "_source": ["@timestamp", "peer_name", "client_ip", "log_message", "security.hmac"]
    }

    response = requests.post(f"{ES_URL}/wireguard-*/_search", json=query)
    hits = response.json().get('hits', {}).get('hits', [])

    if not hits:
        print("❌ Aucune connexion VPN trouvée")
        return

    for hit in hits:
        src = hit['_source']
        timestamp = src.get('@timestamp', 'N/A')
        peer = src.get('peer_name', 'Unknown')
        ip = src.get('client_ip', 'N/A')
        hmac = "✅ Signé" if src.get('security', {}).get('hmac') else "❌ Non signé"

        print(f"{timestamp} | Peer: {peer} | IP: {ip} | {hmac}")

def query_nextcloud_file_access():
    """Affiche les accès aux fichiers Nextcloud"""
    print("\n📁 ACCÈS FICHIERS NEXTCLOUD\n" + "="*60)

    query = {
        "size": 20,
        "sort": [{"@timestamp": {"order": "desc"}}],
        "query": {
            "bool": {
                "must": [
                    {"term": {"service.keyword": "nextcloud"}},
                    {"term": {"event_type.keyword": "file_access"}}
                ]
            }
        },
        "_source": ["@timestamp", "user", "url", "method", "remote_addr", "security.hmac"]
    }

    response = requests.post(f"{ES_URL}/nextcloud-*/_search", json=query)
    hits = response.json().get('hits', {}).get('hits', [])

    if not hits:
        print("❌ Aucun accès fichier trouvé")
        return

    for hit in hits:
        src = hit['_source']
        timestamp = src.get('@timestamp', 'N/A')
        user = src.get('user', 'Unknown')
        url = src.get('url', 'N/A')
        method = src.get('method', 'N/A')
        hmac = "✅ Signé" if src.get('security', {}).get('hmac') else "❌ Non signé"

        print(f"{timestamp} | {user} | {method} {url} | {hmac}")

def query_security_alerts():
    """Affiche les alertes de sécurité"""
    print("\n🚨 ALERTES DE SÉCURITÉ\n" + "="*60)

    query = {
        "size": 50,
        "sort": [{"@timestamp": {"order": "desc"}}],
        "query": {"match_all": {}}
    }

    response = requests.post(f"{ES_URL}/security-alerts/_search", json=query)
    hits = response.json().get('hits', {}).get('hits', [])

    if not hits:
        print("✅ Aucune alerte de sécurité")
        return

    for hit in hits:
        src = hit['_source']
        timestamp = src.get('@timestamp', 'N/A')
        alert_type = src.get('alert_type', 'N/A')
        severity = src.get('severity', 'N/A')
        message = src.get('message', 'N/A')

        severity_icon = "🔴" if severity == "critical" else "🟠" if severity == "high" else "🟡"
        print(f"{severity_icon} {timestamp} | {alert_type} | {message}")

def query_unsigned_logs():
    """Affiche les logs non signés"""
    print("\n⚠️  LOGS NON SIGNÉS (dernière heure)\n" + "="*60)

    query = {
        "size": 0,
        "query": {
            "bool": {
                "must": [
                    {"range": {"@timestamp": {"gte": "now-1h"}}},
                ],
                "must_not": [
                    {"exists": {"field": "security.hmac"}},
                    {"term": {"container.name.keyword": "hmac-monitor"}}
                ]
            }
        },
        "aggs": {
            "by_service": {
                "terms": {"field": "service.keyword", "size": 20}
            }
        }
    }

    response = requests.post(
        f"{ES_URL}/keycloak-*,oauth2-proxy-*,opa-*,nginx-*,wireguard-*,nextcloud-*/_search",
        json=query
    )

    total = response.json().get('hits', {}).get('total', {}).get('value', 0)
    buckets = response.json().get('aggregations', {}).get('by_service', {}).get('buckets', [])

    if total == 0:
        print("✅ Tous les logs sont signés !")
        return

    print(f"⚠️  Total de logs non signés: {total}")
    print("\nRépartition par service:")
    for bucket in buckets:
        service = bucket['key']
        count = bucket['doc_count']
        print(f"  - {service}: {count} logs non signés")

def query_hmac_chain_integrity():
    """Vérifie l'intégrité de la chaîne HMAC"""
    print("\n🔗 INTÉGRITÉ DE LA CHAÎNE HMAC\n" + "="*60)

    query = {
        "size": 10,
        "sort": [{"security.chain.sequence": {"order": "desc"}}],
        "query": {
            "exists": {"field": "security.chain.sequence"}
        },
        "_source": ["@timestamp", "service", "security.chain.sequence", "security.chain.previous_hash", "security.hmac"]
    }

    response = requests.post(
        f"{ES_URL}/keycloak-*,oauth2-proxy-*,opa-*,nginx-*,wireguard-*,nextcloud-*/_search",
        json=query
    )

    hits = response.json().get('hits', {}).get('hits', [])

    if not hits:
        print("❌ Aucun log avec chaîne HMAC trouvé")
        return

    print(f"✅ {len(hits)} logs avec chaîne HMAC trouvés")
    print("\nDerniers logs de la chaîne:")

    for hit in hits:
        src = hit['_source']
        seq = src.get('security', {}).get('chain', {}).get('sequence', 'N/A')
        service = src.get('service', 'N/A')
        hmac = src.get('security', {}).get('hmac', '')[:16] + "..."
        prev_hash = src.get('security', {}).get('chain', {}).get('previous_hash', 'N/A')

        if prev_hash != 'N/A':
            prev_hash = prev_hash[:16] + "..."

        print(f"  Seq {seq} | {service} | HMAC: {hmac} | Prev: {prev_hash}")

def query_all_stats():
    """Affiche les statistiques globales"""
    print("\n📊 STATISTIQUES GLOBALES\n" + "="*60)

    # Compter les logs par service
    query = {
        "size": 0,
        "query": {
            "range": {"@timestamp": {"gte": "now-24h"}}
        },
        "aggs": {
            "by_service": {
                "terms": {"field": "service.keyword", "size": 20}
            }
        }
    }

    response = requests.post(
        f"{ES_URL}/keycloak-*,oauth2-proxy-*,opa-*,nginx-*,wireguard-*,nextcloud-*/_search",
        json=query
    )

    total = response.json().get('hits', {}).get('total', {}).get('value', 0)
    buckets = response.json().get('aggregations', {}).get('by_service', {}).get('buckets', [])

    print(f"📈 Total de logs (24h): {total}")
    print("\nRépartition par service:")
    for bucket in buckets:
        service = bucket['key']
        count = bucket['doc_count']
        percentage = (count / total * 100) if total > 0 else 0
        print(f"  - {service}: {count} ({percentage:.1f}%)")

def main():
    commands = {
        "vpn": query_wireguard_connections,
        "nextcloud": query_nextcloud_file_access,
        "alerts": query_security_alerts,
        "unsigned": query_unsigned_logs,
        "chain": query_hmac_chain_integrity,
        "stats": query_all_stats,
    }

    if len(sys.argv) < 2 or sys.argv[1] not in commands:
        print("Usage: python query-logs.py [commande]")
        print("\nCommandes disponibles:")
        print("  vpn        - Connexions VPN Wireguard")
        print("  nextcloud  - Accès fichiers Nextcloud")
        print("  alerts     - Alertes de sécurité")
        print("  unsigned   - Logs non signés")
        print("  chain      - Intégrité chaîne HMAC")
        print("  stats      - Statistiques globales")
        sys.exit(1)

    command = sys.argv[1]
    commands[command]()

if __name__ == "__main__":
    main()
