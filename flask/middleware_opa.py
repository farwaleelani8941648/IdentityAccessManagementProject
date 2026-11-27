"""
OPA Middleware - Pont entre Nginx et OPA
=========================================
Nginx envoie des headers HTTP simples.
Ce middleware construit le payload JSON pour OPA.

Headers attendus de Nginx:
- X-Auth-Request-Access-Token: JWT token
- X-Location: office|vpn|external
- X-Original-URI: URI demandée
- X-Original-Method: GET|POST|PUT|DELETE
- X-Original-Host: Domaine source (mail.company.local, files.company.local, etc.)
- X-Test-Time: HH:MM (optionnel, pour tests)
- X-Real-IP: IP client

Retourne:
- 200 OK: Accès autorisé
- 401 Unauthorized: Pas de token
- 403 Forbidden: Accès refusé par OPA
- 500/504: Erreur OPA
"""
from flask import Blueprint, request, Response, jsonify
import requests
import logging

logger = logging.getLogger("middleware_opa")
middleware_opa_bp = Blueprint('middleware_opa', __name__, url_prefix='/opa')

OPA_URL = "http://opa:8181/v1/data/company/main"


@middleware_opa_bp.route('/health', methods=['GET'])
def health():
    """Health check endpoint"""
    return jsonify({"status": "healthy", "module": "middleware_opa"}), 200


@middleware_opa_bp.route('/authz', methods=['GET', 'POST'])
def authz():
    """
    Endpoint pour Nginx auth_request.
    Lit les headers HTTP, construit le JSON pour OPA, retourne 200/403.
    """
    # Lire les headers de Nginx
    token = request.headers.get('X-Auth-Request-Access-Token', '')
    location = request.headers.get('X-Location', 'external')
    uri = request.headers.get('X-Original-URI', '/')
    method = request.headers.get('X-Original-Method', 'GET')
    original_host = request.headers.get('X-Original-Host', '') or request.headers.get('Host', '')
    test_time = request.headers.get('X-Test-Time', '')
    real_ip = request.headers.get('X-Real-IP', '')

    # Validation: token requis
    if not token:
        logger.warning(f"No access token for {uri}")
        return Response("Unauthorized: No token", status=401)

    # Construire le payload OPA
    opa_payload = {
        "input": {
            "http": {
                "headers": {
                    "authorization": f"Bearer {token}",
                    "x-location": location,
                    "x-original-uri": uri,
                    "x-original-method": method,
                    "x-original-host": original_host,
                    "host": original_host,
                    "x-test-time": test_time,
                    "x-real-ip": real_ip
                }
            }
        }
    }

    logger.info(f"OPA CHECK: Host={original_host}, URI={uri}, Location={location}")
    logger.debug(f"OPA Payload: {opa_payload}")

    try:
        # Un seul appel à /decision (contient allow + deny_reasons)
        response = requests.post(f"{OPA_URL}/decision", json=opa_payload, timeout=5)
        response.raise_for_status()
        decision = response.json().get('result', {})

        if decision.get('allow'):
            logger.debug(f"OPA ALLOW: {uri}")
            return Response("OK", status=200)
        else:
            deny_reasons = decision.get('deny_reasons', [])
            context = decision.get('context', {})
            logger.warning(
                f"OPA DENY: uri={uri}, reasons={list(deny_reasons)}, "
                f"location={context.get('location')}, "
                f"business_hours={context.get('is_business_hours')}"
            )
            response = Response("Forbidden", status=403)
            # Le motif remonte a Nginx, qui l'affiche sur la page d'erreur.
            # Sans lui, un jeton devenu invalide - apres une rotation des cles
            # de Keycloak, par exemple - produit un refus que l'utilisateur
            # attribue a tort a ses droits, a l'heure ou a sa localisation.
            response.headers['X-Deny-Reason'] = ",".join(sorted(deny_reasons)) or "denied"
            return response

    except requests.exceptions.Timeout:
        logger.error("OPA timeout")
        return Response("Gateway Timeout: OPA timeout", status=504)
    except requests.exceptions.RequestException as e:
        logger.error(f"OPA error: {e}")
        return Response("Internal Server Error: OPA unreachable", status=500)
    except Exception as e:
        logger.error(f"Unexpected error: {e}")
        return Response("Internal Server Error", status=500)


@middleware_opa_bp.route('/debug', methods=['GET'])
def debug():
    """Debug endpoint pour vérifier les headers reçus de Nginx."""
    token = request.headers.get('X-Auth-Request-Access-Token', '')
    return jsonify({
        "source": "middleware_opa",
        "headers_received": {
            "X-Auth-Request-Access-Token": token[:50] + "..." if token else "NOT SET",
            "X-Location": request.headers.get('X-Location', 'NOT SET'),
            "X-Original-URI": request.headers.get('X-Original-URI', 'NOT SET'),
            "X-Original-Method": request.headers.get('X-Original-Method', 'NOT SET'),
            "X-Original-Host": request.headers.get('X-Original-Host', 'NOT SET'),
            "Host": request.headers.get('Host', 'NOT SET'),
            "X-Test-Time": request.headers.get('X-Test-Time', 'NOT SET'),
            "X-Real-IP": request.headers.get('X-Real-IP', 'NOT SET')
        }
    })
