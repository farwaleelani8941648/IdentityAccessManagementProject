#!/usr/bin/env bash
# =============================================================================
# Scenario 2 - Bob, employe regulier du departement IT
# =============================================================================
# Enonce section 5:
#   - "somehow" tries to authenticate at 10am from his home as if he was from
#     his office (and fails)
#   - authenticates at 10am from his home and reads a file from his own
#     department
#
# "Depuis chez lui" et l'acces autorise ne se concilient que par le VPN:
# l'enonce accorde l'acces aux fichiers de departement "from the company
# offices, or through a VPN".
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_stack

suspend_required_actions bob
trap 'restore_all_required_actions' EXIT

scenario "Scenario 2 - Bob, employe de l'IT, et l'usurpation de localisation"

step "Authentification"
T=$(user_token bob)
assert_token "bob obtient un jeton" bob

step "Tentative d'usurpation: requete depuis l'exterieur en se declarant au bureau"
info "on emet depuis un conteneur tiers en forcant l'en-tete X-Location: office"
DETECTED=$(probe_location external "X-Location: office")
assert_equals "Nginx ignore l'en-tete et deduit la localisation de l'IP source" "external" "$DETECTED"

step "Consequence sur la decision: localisation reelle = external"
decide "$T" files.company.local "/apps/files/?dir=/Company/IT/IT_General" external "10:00"
assert_deny "acces refuse depuis l'exterieur" "context_denied"

step "10h, depuis chez lui via le VPN"
info "requete emise depuis le conteneur wireguard, l'IP de sortie d'un client VPN"
DETECTED=$(probe_location vpn)
assert_equals "Nginx classe la source en vpn" "vpn" "$DETECTED"

decide "$T" files.company.local "/apps/files/?dir=/Company/IT/IT_General" vpn "10:00"
assert_allow "fichier de son departement accessible via VPN"

summary
