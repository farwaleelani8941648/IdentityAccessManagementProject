package company.main

import rego.v1
import data.company.authz
import data.company.context

# ============================================================================
# Extraction et décodage du JWT (Sécurisé)
# ============================================================================

# Extraction sécurisée du token
default token := ""
token := t if {
	v := input.http.headers.authorization
	startswith(v, "Bearer ")
	t := substring(v, 7, -1)
}

# ============================================================================
# Verification cryptographique du JWT
# ============================================================================
# Le jeton traverse cinq frontieres depuis Keycloak (OAuth2 Proxy, deux serveurs
# Nginx, le middleware Flask, puis OPA). A l'arrivee il n'est plus qu'une chaine
# de caracteres: seule la signature permet de retrouver la garantie d'origine.
#
# Le JWKS est recupere sur l'URL INTERNE. L'URL annoncee par la decouverte OIDC
# est en HTTPS et passerait par Nginx avec un certificat auto-signe.
#
# force_cache evite un appel reseau a chaque decision. raise_error: false fait
# echouer proprement en cas d'indisponibilite: jwks reste indefini, jwt_payload
# vaut {}, et le refus par defaut s'applique (fail-closed).

jwks_url := "http://keycloak:8080/realms/company/protocol/openid-connect/certs"

expected_issuer := "https://keycloak.company.local/realms/company"

# Cache long: le cas courant, aucun appel reseau par decision.
default jwks_cached := ""
jwks_cached := resp.raw_body if {
	resp := http.send({
		"url": jwks_url,
		"method": "GET",
		"force_cache": true,
		"force_cache_duration_seconds": 3600,
		"raise_error": false,
	})
	resp.status_code == 200
}

# Cache court, consulte UNIQUEMENT si la verification a echoue avec le cache
# long. C'est ce qui arrive apres une rotation des cles de Keycloak: le jeton
# porte un "kid" que le JWKS en cache ne contient pas encore.
#
# Sans ce repli, il fallait redemarrer OPA. Les 60 s bornent le nombre d'appels
# si quelqu'un presente des jetons invalides en boucle.
default jwks_recent := ""
jwks_recent := resp.raw_body if {
	resp := http.send({
		"url": jwks_url,
		"method": "GET",
		"force_cache": true,
		"force_cache_duration_seconds": 60,
		"raise_error": false,
	})
	resp.status_code == 200
}

verify_with(jwks_str) := result if {
	result := io.jwt.decode_verify(token, {
		"cert": jwks_str,
		"iss": expected_issuer,
	})
}

default verified_cached := [false, {}, {}]
verified_cached := verify_with(jwks_cached) if {
	token != ""
	jwks_cached != ""
}

# decode_verify controle la signature RS256, mais aussi exp et nbf: un jeton
# expire est rejete, ce que le simple decodage ne faisait pas.
# Pas de contrainte "aud": les jetons Keycloak de ce realm n'en portent pas.
default jwt_payload := {}
jwt_payload := verified_cached[2] if {
	verified_cached[0] == true
}

# Repli sur un JWKS frais: rotation des cles detectee.
jwt_payload := fresh[2] if {
	token != ""
	verified_cached[0] != true
	jwks_recent != ""
	fresh := verify_with(jwks_recent)
	fresh[0] == true
}


# Expose pour le diagnostic: distingue "jeton absent" de "jeton rejete".
default jwt_verified := false
jwt_verified if {
	count(jwt_payload) > 0
}

# ============================================================================
# Extraction du Domaine (Host) - VERSION CORRIGÉE (Cascade)
# ============================================================================

# 1. Par défaut, on ne renvoie rien si aucune règle ne matche
default request_host := ""

# 2. Priorité 1 : Le header Host standard
request_host := input.http.headers.host if {
    input.http.headers.host != ""
}

# 3. Priorité 2 : X-Forwarded-Host (Si le Host standard est vide ou absent)
else := input.http.headers["x-forwarded-host"] if {
    input.http.headers["x-forwarded-host"] != ""
}

# 4. Priorité 3 : X-Original-Host (Dernier recours)
else := input.http.headers["x-original-host"] if {
    input.http.headers["x-original-host"] != ""
}

# ============================================================================
# Détection du contexte (Location & IP)
# ============================================================================

# CORRECTION : Valeur par défaut pour client_ip
default client_ip := "unknown"
client_ip := input.http.headers["x-real-ip"]

# CORRECTION : Valeur par défaut pour location
default location := "external"
location := loc if {
	loc := input.http.headers["x-location"]
	loc != ""
	loc in ["office", "vpn", "external"]
}

# ============================================================================
# Gestion du temps (Business Hours)
# ============================================================================

offset_hours := 1
now_utc_ns := time.now_ns()
now_local_ns := now_utc_ns + (offset_hours * 3600 * 1000000000)

# CORRECTION : Valeur par défaut pour time_source
default time_source := "REAL_SYSTEM_TIME"
time_source := "SIMULATED_HEADER" if {
	input.http.headers["x-test-time"] != ""
}

# Calcul de l'horloge effective
effective_clock := [h, m, 0] if {
	time_str := input.http.headers["x-test-time"]
	time_str != ""
	parts := split(time_str, ":")
	h := to_number(parts[0])
	m := to_number(parts[1])
} else := time.clock(now_local_ns)

# CORRECTION : is_weekday doit être défini même le weekend (default false)
default is_weekday := false
is_weekday if {
	# Force le jour ouvré si on simule l'heure
	input.http.headers["x-test-time"] != ""
}

is_weekday if {
	# Sinon vérification réelle
	not input.http.headers["x-test-time"]
	day := time.weekday(now_local_ns)
	day in ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday"]
}

# CORRECTION : is_business_hours doit avoir un default
default is_business_hours := false
is_business_hours if {
	is_weekday
	hour := effective_clock[0]
	hour >= 8
	hour < 18
}

# ============================================================================
# Extraction des informations utilisateur (Sécurisée avec defaults)
# ============================================================================

# CORRECTION : Default pour les rôles
default user_roles := []
# Keycloak peut envoyer les rôles de deux façons:
# 1. realm_roles (array simple) - mapping employee-attributes scope
# 2. realm_access.roles (objet) - mapping standard OIDC
user_roles := jwt_payload.realm_roles if { jwt_payload.realm_roles }
user_roles := jwt_payload.realm_access.roles if { jwt_payload.realm_access.roles }

# CORRECTION : Default pour les groupes
default user_groups := []
user_groups := jwt_payload.groups if { jwt_payload.groups }

# CORRECTION : Default pour suspended
default user_suspended := "false"
user_suspended := suspended if {
	is_array(jwt_payload.suspended)
	suspended := jwt_payload.suspended[0]
}
user_suspended := suspended if {
	is_string(jwt_payload.suspended)
	suspended := jwt_payload.suspended
}

# CORRECTION : Default pour username
default user_username := "unknown"
user_username := username if {
	is_array(jwt_payload.preferred_username)
	username := jwt_payload.preferred_username[0]
}
user_username := username if {
	is_string(jwt_payload.preferred_username)
	username := jwt_payload.preferred_username
}

# Département de l'utilisateur, extrait du claim "groups".
#
# Forme canonique du groupe Keycloak : "dept_<slug>" en minuscules, SANS slash.
# Elle depend du mapper "groups" du scope employee-attributes (full.path=false)
# et doit rester alignee avec :
#   - authz.rego / context.rego : "dept_hr" in input.user.groups
#   - scripts/nextcloud/bootstrap.sh : occ group:add "dept_hr"
#
# Le slug ainsi obtenu est en minuscules ("accountancy") alors que les dossiers
# Nextcloud sont capitalises ("Accountancy") : la comparaison passe donc par
# lower() dans authz.rego (is_same_department).
# Le tri rend le resultat deterministe: un utilisateur place par erreur dans
# deux groupes dept_* produirait sinon deux valeurs pour une regle complete,
# ce qui interrompt l'evaluation au lieu de refuser proprement.
user_departments := sort([dept |
	some group in user_groups
	startswith(group, "dept_")
	dept := substring(group, 5, -1) # Enlève "dept_" (5 chars)
])

default user_department := "Unknown"
user_department := user_departments[0] if {
	count(user_departments) > 0
}

# ============================================================================
# Extraction de la ressource (Sécurisée)
# ============================================================================

# CORRECTION : Defaults pour URI et Method
default request_uri := ""
request_uri := input.http.headers["x-original-uri"]

default request_method := ""
request_method := input.http.headers["x-original-method"]

default resource_name := "unknown"
default target_department := "none"

# --- Nextcloud Logic (Dossiers Séparés) ---

resource_name := "dept-general" if {
    request_host == "files.company.local"
    contains(request_uri, "_General")
}

resource_name := "dept-sensitive" if {
    request_host == "files.company.local"
    contains(request_uri, "_Sensitive")
}

resource_name := "it-admin" if {
    request_host == "files.company.local"
    contains(request_uri, "IT_Admin")
}

# Extraction Dept cible via Regex
# Cherche /NOMDEPT_General ou /NOMDEPT_Sensitive ou /IT_Admin
target_department := dept if {
    regex_pattern := "/([a-zA-Z0-9]+)_(General|Sensitive|Admin)"
    match := regex.find_all_string_submatch_n(regex_pattern, request_uri, 1)
    count(match) > 0
    dept := match[0][1]
}

# --- Legacy Flask ---

resource_name := "hr-file" if {
    startswith(request_uri, "/files/hr")
}

resource_name := "dept-file" if {
    startswith(request_uri, "/files/department")
}

# En Rego, "target_department := ..." dans le CORPS d'une regle declare une
# variable locale et n'affecte pas la regle du meme nom: il faut des regles
# distinctes. Les URI Flask (/files/hr, /files/department) sont en minuscules
# et ne declenchent donc pas les regexes Nextcloud, qui sont sensibles a la
# casse: pas de conflit de valeurs.
target_department := "HR" if {
    startswith(request_uri, "/files/hr")
}

# /files/department designe TOUJOURS le departement de l'utilisateur courant
target_department := user_department if {
    startswith(request_uri, "/files/department")
}

resource_name := "email" if {
    startswith(request_uri, "/email")
}

# --- Mailu Webmail ---
# Detecte l'acces au webmail Mailu (toutes les routes sauf /sso/oidc qui sont bypass)
resource_name := "mailu" if {
    startswith(request_uri, "/webmail") 
}


resource_name := "ac-policy" if {
    startswith(request_uri, "/admin/policies")
}

# --- Personal HR Folder (User's own HR folder in their personal space) ---
# Détecte l'accès au dossier HR personnel dans l'espace utilisateur
# Pattern: /remote.php/dav/files/<username>/HR/ ou /apps/files/?dir=/HR
# Ex: Alice accessing /remote.php/dav/files/alice/HR/
# PRIORITY: This rule must come BEFORE dept-root to avoid matching /HR/ as department

resource_name := "personal-hr" if {
    request_host == "files.company.local"
    # Pattern: /files/<username>/HR dans l'URI (WebDAV ou web interface)
    regex.match(`/files/[^/]+/HR(/|$|\?)`, request_uri)
}

# Extraction du nom d'utilisateur propriétaire du dossier HR
default target_hr_user := "none"
target_hr_user := username if {
    contains(request_uri, "/HR")
    regex_pattern := `/files/([^/]+)/HR(/|$|\?)`
    match := regex.find_all_string_submatch_n(regex_pattern, request_uri, 1)
    count(match) > 0
    username := match[0][1]
}

# --- Nextcloud Department Root (ex: /IT/, /HR/, /Accountancy/, /Executives/) ---
# Détecte l'accès aux dossiers départementaux racine (sans _General ou _Sensitive)
# IMPORTANT: Personal HR folders (/files/<username>/HR) are handled above

resource_name := "dept-root" if {
    request_host == "files.company.local"
    not contains(request_uri, "_General")
    not contains(request_uri, "_Sensitive")
    not contains(request_uri, "_Admin")
    # Exclude personal HR folders (handled by personal-hr rule)
    not regex.match(`/files/[^/]+/HR(/|$|\?)`, request_uri)
    # Cherche un pattern de dossier département dans l'URI
    regex.match(`/(IT|HR|Accountancy|Executives)(/|$|\?)`, request_uri)
}

# Extraction du département cible pour dept-root
target_department := dept if {
    not contains(request_uri, "_General")
    not contains(request_uri, "_Sensitive")
    not contains(request_uri, "_Admin")
    not regex.match(`/files/[^/]+/HR(/|$|\?)`, request_uri)
    regex_pattern := `/(IT|HR|Accountancy|Executives)(/|$|\?)`
    match := regex.find_all_string_submatch_n(regex_pattern, request_uri, 1)
    count(match) > 0
    dept := match[0][1]
}

# --- Nextcloud Root (Dashboard, interface générale) ---

resource_name := "nextcloud" if {
    request_host == "files.company.local"
    not contains(request_uri, "_General")
    not contains(request_uri, "_Sensitive")
    not regex.match(`/(IT|HR|Accountancy|Executives)(/|$|\?)`, request_uri)
    # Exclude personal HR folders (in user's own space)
    not regex.match(`/files/[^/]+/HR(/|$|\?)`, request_uri)
}

# --- Mailu Root (Email interface générale) ---

resource_name := "mailu" if {
    request_host == "mail.company.local"
    not startswith(request_uri, "/files/")
    not startswith(request_uri, "/email")
    not startswith(request_uri, "/admin/")
}

# --- Kibana : consultation des journaux de securite ---
# Separation des devoirs (enonce section 3): la lecture des journaux est une
# fonction distincte de l'administration des systemes.

resource_name := "audit-logs" if {
    request_host == "kibana.company.local"
}

# Scope
default resource_scope := "read"
resource_scope := "read" if { request_method == "GET" }
resource_scope := "write" if { request_method in ["POST", "PUT", "PATCH"] }
resource_scope := "modify" if { 
    request_method in ["DELETE", "PATCH"]
    startswith(request_uri, "/admin/")
}

# ============================================================================
# Format unifié (Safe car toutes les variables ont un default)
# ============================================================================

unified_input := {
	"user": {
		"username": user_username,
		"roles": user_roles,
		"groups": user_groups,
		"department": user_department,
		"suspended": user_suspended,
	},
	"resource": {
		"name": resource_name,
		"scope": resource_scope,
		"uri": request_uri,
		"method": request_method,
        "target_department": target_department,
        "target_hr_user": target_hr_user,
	},
	"context": {
		"location": location,
		"is_business_hours": is_business_hours,
		"client_ip": client_ip,
	},
}

# ============================================================================
# Décision Finale
# ============================================================================

default authz_allow := false
authz_allow if { authz.allow with input as unified_input }

default context_allow := false
context_allow if { context.allow with input as unified_input }

default authz_deny_reasons := {}
authz_deny_reasons := reasons if { reasons := authz.deny_reason with input as unified_input }

default context_deny_reasons := {}
context_deny_reasons := reasons if { reasons := context.deny_reason with input as unified_input }

default context_alerts := {}
context_alerts := alerts if { alerts := context.alert_reason with input as unified_input }

default allow := false
allow if {
	authz_allow
	context_allow
}

deny_reasons contains reason if {
	not authz_allow
	authz_deny_reasons[reason]
}

deny_reasons contains reason if {
	not context_allow
	context_deny_reasons[reason]
}

deny_reasons contains "rbac_denied" if {
	not authz_allow
	count(authz_deny_reasons) == 0
}

deny_reasons contains "context_denied" if {
	not context_allow
	count(context_deny_reasons) == 0
}

# Distingue l'absence de jeton d'un jeton rejete: signature invalide, emetteur
# inattendu, jeton expire, ou JWKS injoignable.
deny_reasons contains "no_token" if {
	token == ""
}

deny_reasons contains "invalid_token" if {
	token != ""
	not jwt_verified
}

# Endpoint de debug
decision := {
	"allow": allow,
	"authz_allow": authz_allow,
	"context_allow": context_allow,
	"deny_reasons": deny_reasons,
	"alerts": context_alerts,
	"user": {
		"username": user_username,
		"roles": user_roles,
		"groups": user_groups,
		"department": user_department,
		"suspended": user_suspended,
	},
	"context": {
		"location": location,
		"is_business_hours": is_business_hours,
		"client_ip": client_ip,
		"effective_time": sprintf("%02d:%02d", [effective_clock[0], effective_clock[1]]),
		"source": time_source,
	},
	"resource": {
		"name": resource_name,
		"scope": resource_scope,
		"uri": request_uri,
		"method": request_method,
        "target_department": target_department,
        "target_hr_user": target_hr_user,
	},
	"debug_info": {
        "host_received": request_host,
        "uri_received": request_uri,
        "jwt_verified": jwt_verified,
        "jwks_available": jwks_cached != ""
    },
}