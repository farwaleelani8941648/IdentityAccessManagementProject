#!/usr/bin/env python3
import requests
import time
import hmac
import hashlib
import json
import os
from datetime import datetime

ELASTICSEARCH_URL = "http://elasticsearch:9200"
CHECK_INTERVAL = 60

# Charger la clé HMAC depuis l'environnement
HMAC_SECRET = os.getenv('HMAC_SECRET_KEY')

if not HMAC_SECRET:
    print("ERREUR: HMAC_SECRET_KEY non definie dans l'environnement")
    print("Le monitoring continuera mais sans verification HMAC")
    HMAC_SECRET = None

print("Demarrage du monitoring d'integrite HMAC + Hash Chain")
print(f"Intervalle: {CHECK_INTERVAL}s")
if HMAC_SECRET:
    print("Verification HMAC: Active")
else:
    print("Verification HMAC: Desactivee (cle manquante)")
print("")

def verify_hmac_signatures(logs):
    """Vérifie les signatures HMAC des logs récents"""
    if not HMAC_SECRET:
        return True, []  # Skip si pas de clé

    invalid_hmacs = []

    for log in logs:
        try:
            source = log.get('_source', {})
            security = source.get('security', {})

            stored_hmac = security.get('hmac')
            signed_fields = security.get('signed_fields', [])

            if not stored_hmac or not signed_fields:
                continue

            # Reconstruire le payload signé
            payload = {}
            for field in signed_fields:
                keys = field.split('.')
                value = source

                # Naviguer dans la structure imbriquée
                try:
                    for key in keys:
                        value = value.get(key, None) if isinstance(value, dict) else None
                except (AttributeError, TypeError):
                    value = None

                # Construire la structure imbriquée dans payload
                if '.' in field:
                    nested = payload
                    for key in keys[:-1]:
                        if key not in nested:
                            nested[key] = {}
                        nested = nested[key]
                    nested[keys[-1]] = value
                else:
                    payload[field] = value

            # Trier récursivement
            def sort_dict(d):
                if isinstance(d, dict):
                    return {k: sort_dict(v) for k, v in sorted(d.items())}
                return d

            payload_sorted = sort_dict(payload)

            # Convertir en JSON (même format que Logstash)
            payload_json = json.dumps(payload_sorted, separators=(',', ':'), ensure_ascii=False, sort_keys=True)

            # Calculer le HMAC
            calculated_hmac = hmac.new(
                HMAC_SECRET.encode(),
                payload_json.encode(),
                hashlib.sha256
            ).hexdigest()

            # Comparer
            if not hmac.compare_digest(stored_hmac, calculated_hmac):
                invalid_hmacs.append({
                    'sequence': security.get('chain', {}).get('sequence'),
                    'timestamp': source.get('@timestamp'),
                    'expected_hmac': calculated_hmac[:16] + "...",
                    'stored_hmac': stored_hmac[:16] + "...",
                    'service': source.get('service'),
                    'message': source.get('message', '')[:50]
                })

        except Exception as e:
            # Ignorer les erreurs individuelles pour ne pas bloquer tout le monitoring
            continue

    hmac_valid = len(invalid_hmacs) == 0
    return hmac_valid, invalid_hmacs

def verify_hash_chain():
    """Vérifie l'intégrité de la chaîne de hash"""
    try:
        # Récupérer les 100 derniers logs signés avec chaîne, triés par séquence (du plus récent au plus ancien)
        response = requests.post(
            f"{ELASTICSEARCH_URL}/keycloak-*,oauth2-proxy-*,opa-*,nginx-*,wireguard-*,nextcloud-*,other-logs-*/_search",
            json={
                "size": 100,
                "sort": [{"security.chain.sequence": {"order": "desc"}}],
                "query": {
                    "bool": {
                        "must": [
                            {"exists": {"field": "security.hmac"}},
                            {"exists": {"field": "security.chain.sequence"}}
                        ]
                    }
                }
            },
            headers={"Content-Type": "application/json"}
        )

        if response.status_code != 200:
            return True, []  # Skip si erreur

        logs = response.json().get('hits', {}).get('hits', [])

        if len(logs) < 2:
            return True, []  # Pas assez de logs pour vérifier

        # Inverser pour traiter du plus ancien au plus récent
        logs_reversed = list(reversed(logs))

        broken_links = []
        previous_hash = None
        previous_sequence = None

        for log in logs_reversed:
            source = log.get('_source', {})
            security = source.get('security', {})
            chain = security.get('chain', {})

            current_sequence = chain.get('sequence')
            stored_previous_hash = chain.get('previous_hash')
            current_hmac = security.get('hmac')
            is_first = chain.get('first_log', False)

            # Premier log de la chaîne
            if is_first:
                previous_hash = current_hmac
                previous_sequence = current_sequence
                continue

            # Vérifier que le hash précédent correspond
            if previous_hash and stored_previous_hash != previous_hash:
                broken_links.append({
                    'sequence': current_sequence,
                    'timestamp': source.get('@timestamp'),
                    'expected_previous': previous_hash[:16] + "...",
                    'stored_previous': stored_previous_hash[:16] + "..." if stored_previous_hash else "null",
                    'service': source.get('service')
                })

            # Vérifier que les séquences sont consécutives
            if previous_sequence is not None and current_sequence != previous_sequence + 1:
                broken_links.append({
                    'sequence': current_sequence,
                    'timestamp': source.get('@timestamp'),
                    'expected_sequence': previous_sequence + 1,
                    'actual_sequence': current_sequence,
                    'missing_logs': current_sequence - previous_sequence - 1,
                    'service': source.get('service')
                })

            previous_hash = current_hmac
            previous_sequence = current_sequence

        chain_valid = len(broken_links) == 0
        return chain_valid, broken_links

    except Exception as e:
        print(f"   Erreur verification chaine: {e}")
        return True, []  # Skip en cas d'erreur

while True:
    try:
        timestamp = datetime.now().strftime('%Y-%m-%d %H:%M:%S')
        print(f"[{timestamp}] Verification...")

        # ============================================================
        # 1. VÉRIFICATION DES LOGS NON SIGNÉS
        # ============================================================

        # Logs non signés (exclure hmac-monitor car ses logs n'ont pas besoin d'être signés)
        unsigned_query = {
            "query": {
                "bool": {
                    "must": [{"range": {"@timestamp": {"gte": "now-1m"}}}],
                    "must_not": [
                        {"exists": {"field": "security.hmac"}},
                        {"term": {"container.name.keyword": "hmac-monitor"}}
                    ]
                }
            }
        }
        unsigned_resp = requests.post(
            f"{ELASTICSEARCH_URL}/keycloak-*,oauth2-proxy-*,opa-*,nginx-*,wireguard-*,nextcloud-*,other-logs-*/_count",
            json=unsigned_query,
            headers={"Content-Type": "application/json"}
        )
        unsigned = unsigned_resp.json().get('count', 0)

        # Logs signés
        signed_query = {
            "query": {
                "bool": {
                    "must": [
                        {"range": {"@timestamp": {"gte": "now-1m"}}},
                        {"exists": {"field": "security.hmac"}}
                    ]
                }
            }
        }
        signed_resp = requests.post(
            f"{ELASTICSEARCH_URL}/keycloak-*,oauth2-proxy-*,opa-*,nginx-*,wireguard-*,nextcloud-*,other-logs-*/_count",
            json=signed_query,
            headers={"Content-Type": "application/json"}
        )
        signed = signed_resp.json().get('count', 0)

        total = unsigned + signed

        if total == 0:
            print("   Aucun nouveau log")
        else:
            print(f"   Total: {total} | Signes: {signed} | Non signes: {unsigned}")

            if unsigned > 0:
                print("   ALERTE: Logs non signes detectes!")
                # Créer une alerte
                alert = {
                    "@timestamp": datetime.utcnow().isoformat() + "Z",
                    "alert_type": "hmac_integrity_failure",
                    "severity": "high",
                    "stats": {
                        "unsigned_logs_count": unsigned,
                        "total_logs_last_minute": total,
                        "signed_logs_count": signed
                    },
                    "message": f"Probleme: {unsigned} logs non signes sur {total} logs"
                }
                requests.post(
                    f"{ELASTICSEARCH_URL}/security-alerts/_doc",
                    json=alert,
                    headers={"Content-Type": "application/json"}
                )
            else:
                print("   OK: Tous les logs sont signes")

        # ============================================================
        # 2. VÉRIFICATION DES SIGNATURES HMAC (derniers logs)
        # ============================================================

        if HMAC_SECRET and signed > 0:
            # Récupérer les derniers logs signés pour vérifier leurs HMAC
            recent_logs_resp = requests.post(
                f"{ELASTICSEARCH_URL}/keycloak-*,oauth2-proxy-*,opa-*,nginx-*,wireguard-*,nextcloud-*,other-logs-*/_search",
                json={
                    "size": 20,  # Vérifier les 20 derniers logs signés
                    "sort": [{"@timestamp": {"order": "desc"}}],
                    "query": {
                        "bool": {
                            "must": [
                                {"range": {"@timestamp": {"gte": "now-5m"}}},
                                {"exists": {"field": "security.hmac"}}
                            ]
                        }
                    }
                },
                headers={"Content-Type": "application/json"}
            )

            if recent_logs_resp.status_code == 200:
                recent_logs = recent_logs_resp.json().get('hits', {}).get('hits', [])
                hmac_valid, invalid_hmacs = verify_hmac_signatures(recent_logs)

                if not hmac_valid:
                    print(f"   ALERTE: HMAC invalides detectes! ({len(invalid_hmacs)} log(s))")

                    # Créer une alerte pour HMAC invalides
                    alert = {
                        "@timestamp": datetime.utcnow().isoformat() + "Z",
                        "alert_type": "hmac_signature_invalid",
                        "severity": "critical",
                        "stats": {
                            "invalid_hmac_count": len(invalid_hmacs),
                            "total_logs_checked": len(recent_logs)
                        },
                        "invalid_signatures": invalid_hmacs,
                        "message": f"Signatures HMAC invalides: {len(invalid_hmacs)} log(s) avec HMAC incorrect. Possible modification du contenu!"
                    }
                    requests.post(
                        f"{ELASTICSEARCH_URL}/security-alerts/_doc",
                        json=alert,
                        headers={"Content-Type": "application/json"}
                    )

                    # Afficher les détails
                    for sig in invalid_hmacs[:3]:  # Afficher max 3
                        seq = sig.get('sequence', 'N/A')
                        msg = sig.get('message', '')
                        print(f"      Seq {seq}: HMAC incorrect - {msg}")
                else:
                    if len(recent_logs) > 0:
                        print(f"   OK: {len(recent_logs)} HMAC verifies")

        # ============================================================
        # 3. VÉRIFICATION DE LA CHAÎNE DE HASH
        # ============================================================

        chain_valid, broken_links = verify_hash_chain()

        if not chain_valid:
            print(f"   ALERTE: Chaine de hash cassee! ({len(broken_links)} probleme(s))")

            # Créer une alerte pour chaîne cassée
            alert = {
                "@timestamp": datetime.utcnow().isoformat() + "Z",
                "alert_type": "hash_chain_broken",
                "severity": "critical",
                "stats": {
                    "broken_links_count": len(broken_links),
                    "total_logs_checked": 100
                },
                "broken_links": broken_links,
                "message": f"Chaine de hash cassee: {len(broken_links)} lien(s) rompu(s) detecte(s). Possible modification ou suppression de logs!"
            }
            requests.post(
                f"{ELASTICSEARCH_URL}/security-alerts/_doc",
                json=alert,
                headers={"Content-Type": "application/json"}
            )

            # Afficher les détails
            for link in broken_links[:3]:  # Afficher max 3
                if 'missing_logs' in link:
                    print(f"      Seq {link['sequence']}: {link['missing_logs']} log(s) manquant(s)")
                else:
                    print(f"      Seq {link['sequence']}: Hash precedent incorrect")
        else:
            if total > 0:
                print("   OK: Chaine de hash intacte")

    except Exception as e:
        print(f"   Erreur: {e}")

    print("")
    time.sleep(CHECK_INTERVAL)
