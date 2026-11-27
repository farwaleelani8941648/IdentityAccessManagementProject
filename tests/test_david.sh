#!/usr/bin/env bash
# =============================================================================
# Scenario 4 - David, contractant externe du departement RH
# =============================================================================
# Enonce section 5: authenticates at 11am and
#   - reads a non sensitive file from his own department
#   - "somehow" tries to read a sensitive file from his own department, fails
#
# Enonce section 2: "External contractors can only access the files of their
# own departments that have been flagged as non sensitive."
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_stack

scenario "Scenario 4 - David, contractant externe des RH"

step "Authentification"
T=$(user_token david)
assert_token "david obtient un jeton" david
assert_equals "il porte le role de contractant" '["role_contractor"]' "$(token_claim "$T" realm_roles)"

step "11h, bureau: fichier NON sensible de son departement"
decide "$T" files.company.local "/apps/files/?dir=/Company/HR/HR_General" office "11:00"
assert_allow "fichier non sensible accessible"

step "11h, bureau: fichier SENSIBLE de son departement"
decide "$T" files.company.local "/apps/files/?dir=/Company/HR/HR_Sensitive" office "11:00"
assert_deny "fichier sensible refuse" "contractors_blocked_from_sensitive"

step "Restriction supplementaire: le contractant est confine au bureau"
decide "$T" files.company.local "/apps/files/?dir=/Company/HR/HR_General" vpn "11:00"
assert_deny "meme non sensible, le VPN ne suffit pas a un contractant" "context_denied"

step "Comparaison: une employee du meme departement accede au sensible"
AT=$(admin_token); suspend_required_actions helene
trap 'restore_all_required_actions' EXIT
TH=$(user_token helene)
decide "$TH" files.company.local "/apps/files/?dir=/Company/HR/HR_Sensitive" office "11:00"
assert_allow "helene, employee des RH, accede au sensible de son departement"

summary
