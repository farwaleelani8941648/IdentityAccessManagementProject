#!/usr/bin/env bash
# =============================================================================
# Bibliotheque commune aux tests fonctionnels
# =============================================================================
# Trois principes:
#
# 1. Les jetons utilisateur sont obtenus via le client "oauth2-proxy", pas
#    "admin-cli". admin-cli ne porte pas le scope employee-attributes: ses
#    jetons n'ont ni realm_roles, ni groups, ni suspended. Tester avec eux
#    revient a tester une identite vide.
#
# 2. Les decisions passent par /v1/data/company/main/decision, l'endpoint
#    reellement appele en production. Interroger authz/allow ou context/allow
#    avec un input fabrique a la main court-circuite le decodage du jeton, la
#    detection de ressource et le calcul du contexte.
#
# 3. La localisation n'est pas declaree mais deduite: probe_location emet la
#    requete depuis une position reseau reelle et relit ce que Nginx en a
#    conclu.
# =============================================================================

set -uo pipefail

KEYCLOAK_URL="${KEYCLOAK_URL:-http://localhost:8080}"
OPA_URL="${OPA_URL:-http://localhost:8181}"
REALM="${REALM:-company}"
CLIENT_ID="oauth2-proxy"
DEFAULT_PASSWORD="password123"

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# --- Presentation ------------------------------------------------------------
if [ -t 1 ]; then
    RED=$'\033[0;31m'; GREEN=$'\033[0;32m'; YELLOW=$'\033[1;33m'
    BLUE=$'\033[0;34m'; BOLD=$'\033[1m'; DIM=$'\033[2m'; NC=$'\033[0m'
else
    RED=''; GREEN=''; YELLOW=''; BLUE=''; BOLD=''; DIM=''; NC=''
fi

TESTS_RUN=0
TESTS_PASSED=0
TESTS_FAILED=0

scenario() {
    echo
    echo "${BOLD}$*${NC}"
    echo "${DIM}----------------------------------------------------------------------${NC}"
}

step() { echo "  ${BLUE}>${NC} $*"; }
info() { echo "    ${DIM}$*${NC}"; }

pass() {
    TESTS_RUN=$((TESTS_RUN + 1)); TESTS_PASSED=$((TESTS_PASSED + 1))
    echo "  ${GREEN}PASS${NC}  $*"
}

fail() {
    TESTS_RUN=$((TESTS_RUN + 1)); TESTS_FAILED=$((TESTS_FAILED + 1))
    echo "  ${RED}FAIL${NC}  $*"
}

summary() {
    echo
    echo "${DIM}----------------------------------------------------------------------${NC}"
    if [ "$TESTS_FAILED" -eq 0 ]; then
        echo "  ${GREEN}${BOLD}$TESTS_PASSED/$TESTS_RUN verifications reussies${NC}"
    else
        echo "  ${RED}${BOLD}$TESTS_FAILED/$TESTS_RUN verifications en echec${NC}"
    fi
    echo
    return "$TESTS_FAILED"
}

# --- Prerequis ---------------------------------------------------------------
require_stack() {
    if ! curl -sf --max-time 5 \
         "$KEYCLOAK_URL/realms/$REALM/.well-known/openid-configuration" >/dev/null 2>&1; then
        echo "${RED}Keycloak ne repond pas sur $KEYCLOAK_URL${NC}" >&2
        echo "Demarre la stack avec ./bootstrap.sh" >&2
        exit 1
    fi
    if ! curl -sf --max-time 5 "$OPA_URL/v1/policies" >/dev/null 2>&1; then
        echo "${RED}OPA ne repond pas sur $OPA_URL${NC}" >&2
        exit 1
    fi
}

client_secret() {
    grep '^OAUTH2_PROXY_CLIENT_SECRET=' "$PROJECT_DIR/.env" 2>/dev/null \
        | cut -d= -f2- | tr -d '"'"'"'\r'
}

# --- Administration Keycloak -------------------------------------------------
# Le realm master delivre des jetons d'une minute. Un scenario qui dure plus
# longtemps verrait ses dernieres operations echouer avec un code HTTP vide.
# Les helpers obtiennent donc un jeton frais a chaque appel: le second argument
# des fonctions ci-dessous est conserve pour la lisibilite mais ignore.
admin_token() {
    curl -s --max-time 10 -X POST \
        "$KEYCLOAK_URL/realms/master/protocol/openid-connect/token" \
        -d "username=${KC_ADMIN:-admin}&password=${KC_ADMIN_PASSWORD:-admin}" \
        -d "grant_type=password&client_id=admin-cli" \
        | python -c "import sys,json;print(json.load(sys.stdin).get('access_token',''))" 2>/dev/null
}

admin_get() {
    local at; at=$(admin_token)
    curl -s --max-time 15 -H "Authorization: Bearer $at" "$KEYCLOAK_URL$1"
}

admin_call() {
    # admin_call <methode> <chemin> [json] -> code HTTP
    local method="$1" path="$2" data="${3:-}" at
    at=$(admin_token)
    if [ -n "$data" ]; then
        curl -s --max-time 15 -o /dev/null -w '%{http_code}' -X "$method" \
            -H "Authorization: Bearer $at" -H "Content-Type: application/json" \
            -d "$data" "$KEYCLOAK_URL$path"
    else
        curl -s --max-time 15 -o /dev/null -w '%{http_code}' -X "$method" \
            -H "Authorization: Bearer $at" "$KEYCLOAK_URL$path"
    fi
}

user_id() {
    admin_get "/admin/realms/$REALM/users?username=$1&exact=true" \
        | python -c "import sys,json;d=json.load(sys.stdin);print(d[0]['id'] if d else '')" 2>/dev/null
}

user_field() {
    # user_field <username> <token ignore> <champ>
    local uid; uid=$(user_id "$1")
    [ -n "$uid" ] || { echo ""; return; }
    admin_get "/admin/realms/$REALM/users/$uid" \
        | python -c "import sys,json;print(json.dumps(json.load(sys.stdin).get('$3')))" 2>/dev/null
}

user_update() {
    # user_update <username> <token ignore> <json> -> code HTTP
    local uid; uid=$(user_id "$1")
    [ -n "$uid" ] || return 1
    admin_call PUT "/admin/realms/$REALM/users/$uid" "$3"
}

set_password() {
    # set_password <username> <token ignore> <mot de passe> -> code HTTP
    local uid; uid=$(user_id "$1")
    [ -n "$uid" ] || return 1
    admin_call PUT "/admin/realms/$REALM/users/$uid/reset-password" \
        "{\"type\":\"password\",\"value\":\"$3\",\"temporary\":false}"
}

realm_role() {
    # realm_role <nom> -> [{"id":...,"name":...}] pour les mappings
    admin_get "/admin/realms/$REALM/roles/$1" \
        | python -c "import sys,json;r=json.load(sys.stdin);print(json.dumps([{'id':r['id'],'name':r['name']}]))" 2>/dev/null
}

grant_realm_role() {
    # grant_realm_role <username> <role> -> code HTTP
    local uid role; uid=$(user_id "$1"); role=$(realm_role "$2")
    admin_call POST "/admin/realms/$REALM/users/$uid/role-mappings/realm" "$role"
}

revoke_realm_role() {
    local uid role; uid=$(user_id "$1"); role=$(realm_role "$2")
    admin_call DELETE "/admin/realms/$REALM/users/$uid/role-mappings/realm" "$role"
}

brute_force_status() {
    # brute_force_status <username> <token ignore> <champ>
    local uid; uid=$(user_id "$1")
    admin_get "/admin/realms/$REALM/attack-detection/brute-force/users/$uid" \
        | python -c "import sys,json;print(json.dumps(json.load(sys.stdin).get('$3')))" 2>/dev/null
}

brute_force_reset() {
    local uid; uid=$(user_id "$1")
    admin_call DELETE "/admin/realms/$REALM/attack-detection/brute-force/users/$uid" >/dev/null
}

# Les executives et l'auditeur portent WebAuthn + TOTP: sans neutralisation
# temporaire, Keycloak refuse tout grant par mot de passe avec
# "Account is not fully set up". On restaure systematiquement a la sortie.
declare -A SAVED_ACTIONS

suspend_required_actions() {
    local u="$1" saved
    saved=$(user_field "$u" "" requiredActions)
    # Si la capture echoue, on ne neutralise PAS: restaurer une valeur vide
    # ferait perdre le facteur WebAuthn de l'utilisateur sans que rien ne le
    # signale.
    if [ -z "$saved" ]; then
        echo "  ${YELLOW}ATTENTION${NC} etat de $u non capture, facteurs laisses en place" >&2
        return 1
    fi
    SAVED_ACTIONS["$u"]="$saved"
    user_update "$u" "" '{"requiredActions":[]}' >/dev/null
}

restore_required_actions() {
    local u="$1" saved="${SAVED_ACTIONS[$1]:-[]}"
    [ "$saved" = "null" ] && saved="[]"
    user_update "$u" "" "{\"requiredActions\":$saved}" >/dev/null
}

restore_all_required_actions() {
    local u
    for u in "${!SAVED_ACTIONS[@]}"; do
        restore_required_actions "$u"
    done
}

# --- Jetons utilisateur ------------------------------------------------------
user_token() {
    # user_token <username> [password] -> jeton complet, avec tous les claims
    local u="$1" p="${2:-$DEFAULT_PASSWORD}" secret
    secret=$(client_secret)
    curl -s --max-time 15 -X POST \
        "$KEYCLOAK_URL/realms/$REALM/protocol/openid-connect/token" \
        -d "client_id=$CLIENT_ID" -d "client_secret=$secret" \
        -d "grant_type=password" -d "username=$u" -d "password=$p" \
        | python -c "import sys,json;print(json.load(sys.stdin).get('access_token',''))" 2>/dev/null
}

token_claim() {
    python - "$1" "$2" <<'PYEOF' 2>/dev/null
import sys, json, base64
tok, claim = sys.argv[1], sys.argv[2]
try:
    p = tok.split('.')[1]
    d = json.loads(base64.urlsafe_b64decode(p + '=' * (-len(p) % 4)))
    v = d.get(claim)
    print(json.dumps(v) if not isinstance(v, str) else v)
except Exception:
    print("")
PYEOF
}

# --- Decisions OPA -----------------------------------------------------------
DECISION=""

decide() {
    # decide <jeton> <host> <uri> <location> [heure HH:MM] [methode]
    local tok="$1" host="$2" uri="$3" loc="$4" t="${5:-}" method="${6:-GET}"
    DECISION=$(python - "$tok" "$host" "$uri" "$loc" "$t" "$method" "$OPA_URL" <<'PYEOF' 2>/dev/null
import sys, json, urllib.request
tok, host, uri, loc, t, method, opa = sys.argv[1:8]
headers = {
    "authorization": "Bearer " + tok,
    "host": host,
    "x-original-uri": uri,
    "x-original-method": method,
    "x-location": loc,
}
if t:
    headers["x-test-time"] = t
body = json.dumps({"input": {"http": {"headers": headers}}}).encode()
req = urllib.request.Request(opa + "/v1/data/company/main/decision",
                             data=body, headers={"Content-Type": "application/json"})
try:
    with urllib.request.urlopen(req, timeout=15) as r:
        print(json.dumps(json.load(r).get("result", {})))
except Exception as e:
    print(json.dumps({"allow": None, "error": str(e)}))
PYEOF
)
}

d_get() {
    python - "$DECISION" "$1" <<'PYEOF' 2>/dev/null
import sys, json
try:
    cur = json.loads(sys.argv[1])
    for k in sys.argv[2].split('.'):
        cur = cur.get(k) if isinstance(cur, dict) else None
        if cur is None:
            break
    print(json.dumps(cur) if not isinstance(cur, str) else cur)
except Exception:
    print("")
PYEOF
}

d_allow()    { d_get allow; }
d_resource() { d_get resource.name; }
d_reasons()  { d_get deny_reasons; }

# --- Assertions --------------------------------------------------------------
assert_allow() {
    local a; a=$(d_allow)
    if [ "$a" = "true" ]; then
        pass "$1"; info "ressource=$(d_resource)"
    else
        fail "$1"; info "attendu: autorise | obtenu: refuse | motifs: $(d_reasons)"
    fi
}

assert_deny() {
    # assert_deny <libelle> [motif attendu]
    local a reasons; a=$(d_allow); reasons=$(d_reasons)
    if [ "$a" != "true" ]; then
        if [ -n "${2:-}" ] && ! echo "$reasons" | grep -q "$2"; then
            fail "$1"; info "refuse, mais sans le motif '$2' | motifs: $reasons"
            return
        fi
        pass "$1"; info "ressource=$(d_resource) motifs=$reasons"
    else
        fail "$1"; info "attendu: refuse | obtenu: autorise"
    fi
}

assert_equals() {
    if [ "$2" = "$3" ]; then pass "$1"
    else fail "$1"; info "attendu: '$2' | obtenu: '$3'"; fi
}

assert_token() {
    local t; t=$(user_token "$2" "${3:-$DEFAULT_PASSWORD}")
    if [ -n "$t" ]; then pass "$1"; else fail "$1"; info "aucun jeton delivre"; fi
}

# Une seule requete: le realm verrouille 60 s des deux echecs espaces de moins
# d'une seconde (quickLoginCheckMilliSeconds), independamment du seuil de cinq.
# Emettre deux requetes pour une seule assertion revenait a se faire passer
# pour un attaquant et faussait la suite du scenario.
assert_no_token() {
    local resp t err secret
    secret=$(client_secret)
    resp=$(curl -s --max-time 15 -X POST \
        "$KEYCLOAK_URL/realms/$REALM/protocol/openid-connect/token" \
        -d "client_id=$CLIENT_ID" -d "client_secret=$secret" \
        -d "grant_type=password" -d "username=$2" \
        -d "password=${3:-$DEFAULT_PASSWORD}")
    t=$(echo "$resp" | python -c "import sys,json;print(json.load(sys.stdin).get('access_token',''))" 2>/dev/null)
    err=$(echo "$resp" | python -c "import sys,json;d=json.load(sys.stdin);print(d.get('error_description') or d.get('error',''))" 2>/dev/null)
    if [ -z "$t" ]; then pass "$1"; info "reponse de Keycloak: ${err:-refus}"
    else fail "$1"; info "un jeton a ete delivre alors qu'il ne devait pas"; fi
}

# --- Detection reelle de la localisation -------------------------------------
# On n'injecte pas x-location: on emet la requete depuis une position reseau
# donnee et on lit ce que Nginx en a deduit.
#
#   office    depuis l'hote                 -> 172.18.0.1, la passerelle Docker
#   vpn       depuis le conteneur wireguard -> 172.18.0.2, l'IP dont sort le
#             trafic d'un client VPN apres le MASQUERADE de wg0.conf
#   external  depuis un autre conteneur     -> 172.18.0.x, hors des deux cas
probe_location() {
    # probe_location <office|vpn|external> [en-tete a usurper]
    local from="$1" spoof="${2:-}" mark path hdr=()
    mark="probe-$(date +%s%N)"
    path="/$mark"
    [ -n "$spoof" ] && hdr=(-H "$spoof")

    case "$from" in
        office)
            curl -sk -o /dev/null --max-time 5 -H "Host: app.company.local" \
                 "${hdr[@]}" "https://localhost$path" 2>/dev/null ;;
        vpn)
            docker exec wireguard curl -sk -o /dev/null --max-time 5 \
                 -H "Host: app.company.local" "${hdr[@]}" \
                 "https://172.18.0.13$path" 2>/dev/null ;;
        external)
            docker exec flask curl -sk -o /dev/null --max-time 5 \
                 -H "Host: app.company.local" "${hdr[@]}" \
                 "https://172.18.0.13$path" 2>/dev/null ;;
    esac

    sleep 2
    grep -h "$mark" "$PROJECT_DIR"/nginx/logs/app.access.log 2>/dev/null \
        | sed -nE 's/.*Location: "([a-z]+)".*/\1/p' | head -1
}
