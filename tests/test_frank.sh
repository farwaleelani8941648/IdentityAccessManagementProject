#!/usr/bin/env bash
# =============================================================================
# Scenario 6 - Frank, brillant etudiant, embauche a l'IT
# =============================================================================
# Enonce section 5: "Frank, a brilliant student, is hired as a new regular
# employee of the IT department."
#
# Frank porte role_student, auquel aucune politique n'accorde d'acces: c'est
# l'etat avant embauche, et l'illustration du moindre privilege.
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_stack


# Etat d'origine restaure quoi qu'il arrive
revert_hire() {
    revoke_realm_role frank role_employee >/dev/null
    restore_all_required_actions
}
trap revert_hire EXIT

scenario "Scenario 6 - Frank est embauche au departement IT"

step "Avant embauche: Frank est etudiant"
T=$(user_token frank)
assert_token "frank obtient un jeton" frank
assert_equals "il ne porte que le role d'etudiant" '["role_student"]' "$(token_claim "$T" realm_roles)"

step "Aucune politique n'accorde d'acces au role d'etudiant"
decide "$T" files.company.local "/apps/files/?dir=/Company/IT/IT_General" office "10:00"
assert_deny "fichiers de departement inaccessibles avant embauche" "rbac_denied"
decide "$T" files.company.local "/apps/files/?dir=/" office "10:00"
assert_deny "meme le tableau de bord est refuse" "rbac_denied"

step "Embauche: attribution du role d'employe"
CODE=$(grant_realm_role frank role_employee)

step "Il appartient deja au departement IT"
assert_equals "groupe verifie dans le jeton" '["dept_it"]' "$(token_claim "$(user_token frank)" groups)"

step "Apres embauche: ses acces s'ouvrent"
T=$(user_token frank)
decide "$T" files.company.local "/apps/files/?dir=/Company/IT/IT_General" office "10:00"
assert_allow "fichiers de son departement desormais accessibles"

step "Mais les regles generales continuent de s'appliquer"
decide "$T" files.company.local "/apps/files/?dir=/Company/IT/IT_General" office "22:00"
assert_deny "toujours soumis aux heures ouvrees" "context_denied"
decide "$T" files.company.local "/apps/files/?dir=/Company/HR/HR_General" office "10:00"
assert_deny "toujours confine a son departement" "wrong_department"

summary
