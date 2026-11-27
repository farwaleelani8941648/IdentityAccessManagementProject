#!/usr/bin/env bash
# =============================================================================
# bootstrap.sh - Deploiement complet de la stack IAM company.local
# =============================================================================
# Livrable exige par l'enonce (section 6):
#   "projects need to include a bootstrapping script that launches the entire
#    software ecosystem"
#
# Le script est idempotent: il peut etre relance sans risque. Il ne regenere
# ni les secrets ni les certificats s'ils existent deja.
#
# Usage:
#   ./bootstrap.sh              Deploie la stack
#   ./bootstrap.sh --clean      Detruit tout (volumes compris) puis redeploie
#   ./bootstrap.sh --no-wait    Ne bloque pas sur les controles de disponibilite
#   ./bootstrap.sh --help       Affiche cette aide
# =============================================================================

set -euo pipefail

cd "$(dirname "$0")"

# --- Couleurs ----------------------------------------------------------------
if [ -t 1 ]; then
    RED=$'\033[0;31m'; GREEN=$'\033[0;32m'; YELLOW=$'\033[1;33m'
    BLUE=$'\033[0;34m'; BOLD=$'\033[1m'; NC=$'\033[0m'
else
    RED=''; GREEN=''; YELLOW=''; BLUE=''; BOLD=''; NC=''
fi

step()  { echo "${BLUE}==>${NC} ${BOLD}$*${NC}"; }
ok()    { echo "    ${GREEN}OK${NC}    $*"; }
warn()  { echo "    ${YELLOW}ATTENTION${NC} $*"; }
fail()  { echo "    ${RED}ECHEC${NC} $*" >&2; }
die()   { fail "$*"; exit 1; }

CLEAN=0
WAIT=1
for arg in "$@"; do
    case "$arg" in
        --clean)   CLEAN=1 ;;
        --no-wait) WAIT=0 ;;
        --help|-h) sed -n '2,17p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) die "Option inconnue: $arg (voir --help)" ;;
    esac
done

echo
echo "${BOLD}=============================================================${NC}"
echo "${BOLD}  Stack IAM company.local - deploiement${NC}"
echo "${BOLD}=============================================================${NC}"
echo

# =============================================================================
# 1. Prerequis
# =============================================================================
step "Verification des prerequis"

command -v docker >/dev/null 2>&1 || die "docker introuvable. Installe Docker Desktop ou docker-ce."
docker info >/dev/null 2>&1 || die "Le demon Docker ne repond pas. Demarre Docker et relance."
ok "docker $(docker version --format '{{.Server.Version}}' 2>/dev/null || echo '')"

# docker compose (v2) ou docker-compose (v1)
if docker compose version >/dev/null 2>&1; then
    DC="docker compose"
elif command -v docker-compose >/dev/null 2>&1; then
    DC="docker-compose"
else
    die "Ni 'docker compose' ni 'docker-compose' n'est disponible."
fi
ok "compose: $DC"

command -v openssl >/dev/null 2>&1 || die "openssl introuvable (necessaire pour les certificats et les secrets)."
ok "openssl"

# Sous Windows, "python3" existe sous forme d'alias d'execution du Microsoft
# Store: command -v le trouve, mais l'executer n'ouvre qu'un message d'erreur.
# On verifie donc que l'interpreteur repond reellement.
PY=""
for cand in python3 python py; do
    if command -v "$cand" >/dev/null 2>&1 && "$cand" -c "import sys, json" >/dev/null 2>&1; then
        PY="$cand"
        break
    fi
done
[ -n "$PY" ] || die "python introuvable ou non fonctionnel (necessaire pour lire le realm Keycloak)."
ok "python: $PY ($("$PY" -c 'import sys; print("%d.%d.%d" % sys.version_info[:3])'))"

# =============================================================================
# 2. Remise a zero optionnelle
# =============================================================================
if [ "$CLEAN" -eq 1 ]; then
    step "Remise a zero (--clean)"
    warn "Suppression des conteneurs ET des volumes (donnees Nextcloud, Mailu, Elasticsearch)"
    $DC down -v --remove-orphans 2>/dev/null || true
    ok "Environnement nettoye"
fi

# =============================================================================
# 3. Fichier .env
# =============================================================================
# Les valeurs sont FIXES et vivent dans .env.example, versionne. Le script ne
# genere aucun secret: un environnement doit se redeployer a l'identique.
#
# Regenerer les valeurs a chaque deploiement aurait deux consequences:
#   - les secrets clients OIDC ne correspondraient plus au realm Keycloak;
#   - une nouvelle HMAC_SECRET_KEY rendrait inverifiables tous les journaux de
#     securite deja signes, detruisant la piste d'audit.
# =============================================================================
step "Configuration des secrets (.env)"

if [ -f .env ]; then
    ok ".env existant conserve"
elif [ -f .env.example ]; then
    cp .env.example .env
    ok ".env cree a partir de .env.example"
else
    die "Ni .env ni .env.example n'est present."
fi

# Controle: toutes les variables attendues par docker-compose sont-elles la ?
MISSING=""
for v in OAUTH2_PROXY_CLIENT_ID OAUTH2_PROXY_CLIENT_SECRET OAUTH2_PROXY_COOKIE_SECRET \
         NEXTCLOUD_OIDC_CLIENT_SECRET MAILU_OIDC_CLIENT_SECRET MAILU_SECRET_KEY \
         MAILU_DB_PASSWORD HMAC_SECRET_KEY; do
    grep -q "^${v}=" .env || MISSING="$MISSING $v"
done
if [ -n "$MISSING" ]; then
    fail "Variables absentes de .env:$MISSING"
    die "Compare .env avec .env.example, ou supprime .env pour repartir du modele."
fi
ok "8 variables presentes"

# Controle: les secrets OIDC du .env correspondent-ils au realm ?
# C'est la panne la plus penible a diagnostiquer: l'authentification echoue avec
# un message generique alors que tout semble correctement configure.
if ! "$PY" - <<'PYEOF'
import json, re, sys

env = {}
for line in open(".env", encoding="utf-8"):
    m = re.match(r'^\s*([A-Z_][A-Z0-9_]*)\s*=\s*(.*?)\s*$', line)
    if m:
        v = m.group(2)
        if len(v) >= 2 and v[0] == v[-1] and v[0] in "\"'":
            v = v[1:-1]
        env[m.group(1)] = v

realm = json.load(open("keycloak/import/realm-company.json", encoding="utf-8"))
secrets = {c["clientId"]: c.get("secret") for c in realm.get("clients", [])}

bad = [var for cid, var in [("oauth2-proxy", "OAUTH2_PROXY_CLIENT_SECRET"),
                            ("nextcloud", "NEXTCLOUD_OIDC_CLIENT_SECRET"),
                            ("mailu", "MAILU_OIDC_CLIENT_SECRET")]
       if secrets.get(cid) != env.get(var)]
if bad:
    sys.exit("Secrets divergents entre .env et le realm: %s" % ", ".join(bad))
PYEOF
then
    fail "Les secrets OIDC de .env ne correspondent pas au realm Keycloak."
    die "Aligne .env sur keycloak/import/realm-company.json avant de continuer."
fi
ok "secrets OIDC alignes sur le realm"

# =============================================================================
# 4. Certificats TLS
# =============================================================================
step "Certificats TLS auto-signes"

if [ -f nginx/certs/company.local.crt ] && [ -f nginx/certs/company.local.key ]; then
    EXP=$(openssl x509 -in nginx/certs/company.local.crt -noout -enddate 2>/dev/null | cut -d= -f2 || echo "?")
    ok "Certificat existant (expire le $EXP)"
else
    ( cd nginx && bash generate-certs.sh >/dev/null 2>&1 )
    ok "Certificat genere pour *.company.local"
fi

# =============================================================================
# 5. Resolution DNS
# =============================================================================
# Les cinq domaines doivent pointer sur 127.0.0.1. On ne peut pas modifier le
# fichier hosts sans privileges: on verifie et on explique.
# =============================================================================
step "Resolution des domaines *.company.local"

case "$(uname -s)" in
    MINGW*|MSYS*|CYGWIN*) HOSTS_FILE='C:\Windows\System32\drivers\etc\hosts'; ELEV="un editeur lance en administrateur" ;;
    *)                    HOSTS_FILE='/etc/hosts';                            ELEV="sudo" ;;
esac

UNRESOLVED=""
for host in keycloak app files mail kibana; do
    FQDN="${host}.company.local"
    if "$PY" -c "import socket,sys; socket.gethostbyname('$FQDN')" >/dev/null 2>&1; then
        ok "$FQDN"
    else
        UNRESOLVED="$UNRESOLVED $FQDN"
    fi
done

if [ -n "$UNRESOLVED" ]; then
    warn "Domaines non resolus:$UNRESOLVED"
    echo
    echo "    Ajoute ces lignes a $HOSTS_FILE (avec $ELEV) :"
    echo
    echo "        127.0.0.1 keycloak.company.local"
    echo "        127.0.0.1 app.company.local"
    echo "        127.0.0.1 files.company.local"
    echo "        127.0.0.1 mail.company.local"
    echo "        127.0.0.1 kibana.company.local"
    echo
    warn "Le deploiement continue, mais les URL ne seront pas joignables au navigateur."
fi

# =============================================================================
# 6. Demarrage
# =============================================================================
step "Construction et demarrage des conteneurs"
echo "    (premiere execution: comptez plusieurs minutes de telechargement)"
echo

$DC up -d --build

echo
ok "Conteneurs lances"

# =============================================================================
# 7. Disponibilite
# =============================================================================
wait_for() {
    local label="$1" url="$2" timeout="${3:-180}" elapsed=0 host="${4:-}"
    local curl_host=()
    [ -n "$host" ] && curl_host=(-H "Host: $host")
    printf "    ..... %s" "$label"
    while [ "$elapsed" -lt "$timeout" ]; do
        if curl -skf --max-time 3 "${curl_host[@]}" "$url" >/dev/null 2>&1; then
            printf "\r    ${GREEN}OK${NC}    %s (%ss)\n" "$label" "$elapsed"
            return 0
        fi
        sleep 3
        elapsed=$((elapsed + 3))
        printf "\r    ..... %s (%ss)" "$label" "$elapsed"
    done
    printf "\r    ${YELLOW}LENT${NC}  %s: pas de reponse apres %ss\n" "$label" "$timeout"
    return 1
}

if [ "$WAIT" -eq 1 ]; then
    step "Attente de la disponibilite des services"
    wait_for "Keycloak (realm company)" \
             "http://localhost:8080/realms/company/.well-known/openid-configuration" 240 || true
    wait_for "OPA (politiques chargees)" \
             "http://localhost:8181/v1/policies" 60 || true

    # Redemarrage d'OPA: le --watch ne recharge pas les politiques a travers un
    # bind mount Docker Desktop sous Windows. Le JWKS, lui, se rafraichit
    # desormais tout seul (repli sur cache court dans main.rego).
    docker restart opa >/dev/null 2>&1 || true
    wait_for "OPA (politiques rechargees)" \
             "http://localhost:8181/v1/policies" 60 || true

    # Les autres consommateurs OIDC gardent eux aussi le JWKS en cache et
    # rejetteraient les jetons avec "No matching key found in JWKS".
    for c in oauth2-proxy mailu-admin mailu-front; do
        if docker ps --format '{{.Names}}' | grep -qx "$c"; then
            docker restart "$c" >/dev/null 2>&1 || true
            ok "$c redemarre"
        fi
    done

    # Nextcloud: user_oidc stocke le JWKS en BASE, avec un TTL d'une heure.
    # Redemarrer le conteneur ne suffit donc pas, il faut purger l'entree.
    if docker ps --format '{{.Names}}' | grep -qx nextcloud-db; then
        if docker exec nextcloud-db psql -U nextcloud -d nextcloud -c \
             "DELETE FROM oc_appconfig WHERE appid='user_oidc' AND configkey LIKE '%jwksCache%';" \
             >/dev/null 2>&1; then
            ok "cache JWKS de Nextcloud purge"
        else
            warn "cache JWKS de Nextcloud non purge (base pas encore prete)"
        fi
    fi
    # L'en-tete Host est indispensable: Nginx sert plusieurs hotes virtuels
    # et une requete sans Host tombe sur le serveur par defaut.
    wait_for "Nginx (HTTPS)" \
             "https://localhost/" 60 "app.company.local" || true
    wait_for "Nextcloud" \
             "http://localhost:8081/status.php" 300 || true

    step "Provisionnement Nextcloud"
    echo "    (creation des comptes, dossiers et partages: quelques minutes)"
    PROV_TIMEOUT=600; PROV_ELAPSED=0
    while [ "$PROV_ELAPSED" -lt "$PROV_TIMEOUT" ]; do
        STATE=$(docker inspect -f '{{.State.Status}}:{{.State.ExitCode}}' nextcloud-provisioning 2>/dev/null || echo "absent:-")
        case "$STATE" in
            exited:0) ok "Provisionnement termine"; break ;;
            exited:*) warn "Le provisionnement s'est termine en erreur ($STATE)"
                      echo "          docker logs nextcloud-provisioning"
                      break ;;
            absent:*) warn "Conteneur de provisionnement introuvable"; break ;;
        esac
        sleep 5
        PROV_ELAPSED=$((PROV_ELAPSED + 5))
        printf "\r    ..... provisionnement en cours (%ss)" "$PROV_ELAPSED"
    done
    echo
else
    warn "Controles de disponibilite ignores (--no-wait)"
fi

# =============================================================================
# 8. Recapitulatif
# =============================================================================
echo
echo "${BOLD}=============================================================${NC}"
echo "${BOLD}  Stack deployee${NC}"
echo "${BOLD}=============================================================${NC}"
echo
echo "  ${BOLD}Applications${NC} (SSO via Keycloak)"
echo "    Application de demonstration   https://app.company.local"
echo "    Fichiers (Nextcloud)           https://files.company.local"
echo "    Messagerie (Mailu)             https://mail.company.local"
echo
echo "  ${BOLD}Administration${NC}"
echo "    Keycloak                       https://keycloak.company.local   admin / admin"
echo "    Journaux de securite (Kibana)  https://kibana.company.local     role auditor"
echo "    Kibana, acces de secours       http://localhost:5601            contourne le SSO"
echo "    API OPA                        http://localhost:8181"
echo
echo "  ${BOLD}Comptes de demonstration${NC} (mot de passe: password123)"
echo "    iris      Executives      CEO"
echo "    charlie   IT              chef de departement + administrateur IT"
echo "    hugo      RH              chef de departement"
echo "    nadia     Comptabilite    chef de departement"
echo "    oscar     Audit           auditeur securite"
echo "    alice     Comptabilite    employe"
echo "    bob       IT              employe"
echo "    david     RH              contractant externe"
echo "    erin      IT              employe"
echo "    frank     IT              etudiant (avant embauche)"
echo "    gideon    Comptabilite    employe"
echo "    helene    RH              employe"
echo
echo "    Les executives et l'auditeur exigent WebAuthn + TOTP: ils ne peuvent pas"
echo "    obtenir de jeton par mot de passe tant que ces facteurs ne sont pas"
echo "    enregistres. tests/run_tests.sh neutralise puis restaure ces actions."
echo
echo "  ${BOLD}Etapes suivantes${NC}"
echo "    Tests fonctionnels             ./test.sh --all"
echo "    Etat des conteneurs            $DC ps"
echo "    Journaux                       $DC logs -f <service>"
echo
echo "  Le certificat est auto-signe: le navigateur affichera un avertissement"
echo "  a la premiere visite de chaque domaine. Acceptez l'exception."
echo
