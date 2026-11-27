#!/usr/bin/env bash
# =============================================================================
# Scenario 1 - Alice, employee reguliere du departement comptabilite
# =============================================================================
# Enonce section 5:
#   - authenticates at 10am from the office and reads a department file
#   - authenticates at 10pm from the office (and fails)
#   - authenticates at 11pm from her home and reads her HR file
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_stack

suspend_required_actions alice
trap 'restore_all_required_actions' EXIT

scenario "Scenario 1 - Alice, employee de la comptabilite"

step "Authentification"
T=$(user_token alice)
assert_token "alice obtient un jeton" alice
assert_equals "le jeton porte son departement" '["dept_accountancy"]' "$(token_claim "$T" groups)"
assert_equals "le jeton porte son role"        '["role_employee"]'    "$(token_claim "$T" realm_roles)"

step "10h, depuis le bureau: lecture d'un fichier de son departement"
decide "$T" files.company.local "/apps/files/?dir=/Company/Accountancy/Accountancy_General" office "10:00"
assert_allow "fichier de la comptabilite accessible"

step "22h, depuis le bureau: le meme fichier"
decide "$T" files.company.local "/apps/files/?dir=/Company/Accountancy/Accountancy_General" office "22:00"
assert_deny "refuse hors heures ouvrees" "context_denied"

step "23h, depuis chez elle: lecture de son dossier RH"
decide "$T" files.company.local "/remote.php/dav/files/alice/HR/Personal-HR-File.txt" external "23:00"
assert_allow "dossier RH personnel accessible a toute heure, de partout"

step "Verification de la portee: le dossier RH d'un autre employe"
decide "$T" files.company.local "/remote.php/dav/files/bob/HR/Personal-HR-File.txt" external "23:00"
assert_deny "le dossier RH d'un tiers reste inaccessible" "wrong_personal_hr_folder"

summary
