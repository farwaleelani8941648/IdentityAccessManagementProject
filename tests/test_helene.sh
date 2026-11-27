#!/usr/bin/env bash
# =============================================================================
# Scenario 8 - Helene, conge maternite
# =============================================================================
# Enonce section 5: "Helene, a pregnant member of the HR department, takes her
# maternity leave and has all her prerogatives suspended until she returns six
# weeks later."
#
# Suspension et non licenciement: le compte reste actif, elle conserve donc
# l'acces a SES donnees personnelles (droit d'acces RGPD). Ce sont ses
# prerogatives professionnelles qui tombent.
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_stack

suspend_required_actions helene
ATTRS_ACTIVE='{"attributes":{"employee_number":["E006"],"bank-account-number":["BE55 0018 8888 9999"],"address":["41 avenue des Ressources, 1080 Molenbeek"],"suspended":["false"]}}'
ATTRS_SUSPENDED='{"attributes":{"employee_number":["E006"],"bank-account-number":["BE55 0018 8888 9999"],"address":["41 avenue des Ressources, 1080 Molenbeek"],"suspended":["true"]}}'

# La restauration des facteurs d'authentification n'appartient qu'a la sortie:
# la declencher en cours de test empecherait helene d'obtenir un jeton.
cleanup() {
    user_update helene "" "$ATTRS_ACTIVE" >/dev/null
    restore_all_required_actions
}
trap cleanup EXIT

scenario "Scenario 8 - Helene part en conge maternite"

step "Avant le conge"
user_update helene "" "$ATTRS_ACTIVE" >/dev/null
T=$(user_token helene)
assert_equals "le claim suspended vaut false" "false" "$(token_claim "$T" suspended)"
decide "$T" files.company.local "/apps/files/?dir=/Company/HR/HR_General" office "10:00"
assert_allow "elle accede aux fichiers des RH"

step "Depart en conge: suspension des prerogatives"
CODE=$(user_update helene "" "$ATTRS_SUSPENDED")
assert_equals "attribut suspended positionne" "204" "$CODE"

T=$(user_token helene)
assert_equals "le claim suspended vaut true dans le nouveau jeton" "true" "$(token_claim "$T" suspended)"

step "Pendant le conge"
decide "$T" files.company.local "/apps/files/?dir=/Company/HR/HR_General" office "10:00"
assert_deny "fichiers de departement refuses" "account_suspended"
decide "$T" files.company.local "/apps/files/?dir=/Company/HR/HR_Sensitive" office "10:00"
assert_deny "fichiers sensibles refuses" "account_suspended"

step "Mais elle conserve ses droits sur ses propres donnees"
decide "$T" files.company.local "/remote.php/dav/files/helene/HR/Personal-HR-File.txt" external "23:00"
assert_allow "son dossier RH personnel reste accessible, droit d'acces RGPD"

step "Elle peut toujours s'authentifier: le compte n'est pas supprime"
assert_token "l'authentification fonctionne" helene

step "Retour de conge, six semaines plus tard"
CODE=$(user_update helene "" "$ATTRS_ACTIVE")
assert_equals "attribut suspended retire" "204" "$CODE"

T=$(user_token helene)
decide "$T" files.company.local "/apps/files/?dir=/Company/HR/HR_General" office "10:00"
assert_allow "elle retrouve l'integralite de ses acces"

summary
