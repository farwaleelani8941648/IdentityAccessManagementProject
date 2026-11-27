#!/usr/bin/env bash
# =============================================================================
# Scenario 3 - Charlie, chef du departement IT
# =============================================================================
# Enonce section 5: authenticates at 10am from the office and
#   - reads a file from his own department
#   - reads a file from the HR department
#   - modifies an AC policy
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_stack

suspend_required_actions charlie
trap 'restore_all_required_actions' EXIT

scenario "Scenario 3 - Charlie, chef de l'IT et administrateur"

step "Authentification"
T=$(user_token charlie)
assert_token "charlie obtient un jeton" charlie
assert_equals "il cumule executive et administrateur IT" \
              '["role_executive", "role_it_admin"]' "$(token_claim "$T" realm_roles)"

step "10h, bureau: fichier de son propre departement"
decide "$T" files.company.local "/apps/files/?dir=/Company/IT/IT_Sensitive" office "10:00"
assert_allow "fichier sensible de l'IT accessible"

step "10h, bureau: fichier du departement RH"
decide "$T" files.company.local "/apps/files/?dir=/Company/HR/HR_Sensitive" office "10:00"
assert_allow "fichier d'un autre departement accessible, par privilege executive"

step "10h, bureau: modification d'une politique de controle d'acces"
decide "$T" files.company.local "/Company/IT/IT_Admin/AC_Policy.rego" office "10:00" "PUT"
assert_allow "politique d'acces modifiable, par privilege it_admin"

step "Portee du privilege executive: hors heures et hors reseau"
decide "$T" files.company.local "/apps/files/?dir=/Company/HR/HR_Sensitive" external "03:00"
assert_allow "un executive accede a tout, partout, a toute heure"

step "Limite de l'administrateur IT: les politiques depuis l'exterieur"
decide "$T" files.company.local "/Company/IT/IT_Admin/AC_Policy.rego" external "10:00"
assert_deny "politique d'acces non modifiable depuis l'exterieur" "context_denied"

summary
