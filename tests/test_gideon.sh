#!/usr/bin/env bash
# =============================================================================
# Scenario 7 - Gideon, licencie pour fraude
# =============================================================================
# Enonce section 5: "Gideon, a member of the accountancy department who
# committed fraud, is fired."
#
# La revocation se fait a la SOURCE: Keycloak cesse de delivrer des jetons.
# Aucune politique n'a besoin de connaitre le licenciement.
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_stack

suspend_required_actions gideon
rehire() {
    user_update gideon "" '{"enabled":true}' >/dev/null
    restore_all_required_actions
}
trap rehire EXIT

scenario "Scenario 7 - Gideon est licencie"

step "Avant licenciement"
user_update gideon "" '{"enabled":true}' >/dev/null
assert_token "gideon obtient un jeton" gideon
T=$(user_token gideon)
decide "$T" files.company.local "/apps/files/?dir=/Company/Accountancy/Accountancy_General" office "10:00"
assert_allow "il accede aux fichiers de la comptabilite"

step "Son dossier RH documente la fraude"
info "voir Company/... et gideon/HR/Personal-HR-File.txt, section INCIDENTS"

step "Licenciement: desactivation du compte"
CODE=$(user_update gideon "" '{"enabled":false}')
assert_equals "compte desactive dans Keycloak" "204" "$CODE"

step "Apres licenciement"
assert_no_token "plus aucun jeton n'est delivre" gideon

step "Sans jeton, la chaine s'arrete avant meme d'atteindre la politique"
decide "" files.company.local "/apps/files/?dir=/Company/Accountancy/Accountancy_General" office "10:00"
assert_deny "aucun acces possible" "no_token"

step "Portee de la revocation"
info "une session deja ouverte survit jusqu'a l'expiration du jeton d'acces,"
info "soit 300 s ici (accessTokenLifespan du realm)"

summary
