#!/usr/bin/env bash
# =============================================================================
# Scenario 5 - Erin, employee reguliere de l'IT
# =============================================================================
# Enonce section 5: fails to authenticate at 11am and changes her credentials.
#
# Le realm est protege contre le bourrage: deux echecs espaces de moins d'une
# seconde (quickLoginCheckMilliSeconds=1000) verrouillent le compte pendant
# 60 s (minimumQuickLoginWaitSeconds), avant meme d'atteindre le seuil de cinq
# echecs. Le scenario le demontre, puis deverrouille le compte comme le ferait
# un administrateur qui reinitialise un mot de passe.
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_stack

suspend_required_actions erin
NEW_PASSWORD="Nouveau!MotDePasse2026"

cleanup() {
    set_password erin "" "$DEFAULT_PASSWORD" >/dev/null
        "$KEYCLOAK_URL/admin/realms/$REALM/users/$uid/reset-password"
    brute_force_reset erin
    restore_all_required_actions
}
trap cleanup EXIT

brute_force_reset erin

scenario "Scenario 5 - Erin echoue a s'authentifier puis change ses identifiants"

step "11h: deux tentatives avec un mauvais mot de passe, coup sur coup"
assert_no_token "premiere tentative refusee" erin "mauvais-mot-de-passe"
assert_no_token "seconde tentative refusee" erin "encore-mauvais"

step "La protection anti-bourrage se declenche"
assert_equals "compte temporairement verrouille par Keycloak" \
              "true" "$(brute_force_status erin "" disabled)"
info "quickLoginCheckMilliSeconds=1000, minimumQuickLoginWaitSeconds=60"
info "deux echecs a moins d'une seconde suffisent, avant meme le seuil de cinq"

step "Pendant le verrouillage, meme le bon mot de passe est refuse"
assert_no_token "le compte reste inaccessible" erin "$DEFAULT_PASSWORD"

step "Sans jeton, aucune ressource n'est accessible"
decide "" files.company.local "/apps/files/?dir=/Company/IT/IT_General" office "11:00"
assert_deny "la chaine s'arrete avant meme la politique" "no_token"

step "Changement des identifiants par un administrateur"
CODE=$(set_password erin "" "$NEW_PASSWORD")
assert_equals "mot de passe reinitialise" "204" "$CODE"

brute_force_reset erin
assert_equals "compte deverrouille" "false" "$(brute_force_status erin "" disabled)"

step "Authentification avec le nouveau mot de passe"
assert_token "erin se connecte a nouveau" erin "$NEW_PASSWORD"

step "Ses acces sont retrouves"
T=$(user_token erin "$NEW_PASSWORD")
decide "$T" files.company.local "/apps/files/?dir=/Company/IT/IT_General" office "11:00"
assert_allow "fichier de son departement accessible"

step "L'ancien mot de passe ne fonctionne plus"
assert_no_token "l'ancien mot de passe est revoque" erin "$DEFAULT_PASSWORD"

summary
