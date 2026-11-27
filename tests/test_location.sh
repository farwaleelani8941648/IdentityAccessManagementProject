#!/usr/bin/env bash
# =============================================================================
# Detection de la localisation - test de bout en bout
# =============================================================================
# Les scenarios verifient que la POLITIQUE traite correctement une localisation.
# Ce test verifie que la localisation est correctement DEDUITE, ce qui est une
# question distincte et le coeur du scenario 2.
#
# On n'injecte rien: on emet la requete depuis trois positions reseau reelles
# et on lit ce que Nginx en a conclu dans son journal d'acces.
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_stack

scenario "Detection de la localisation par Nginx"

step "Depuis l'hote, via la passerelle Docker (172.18.0.1)"
assert_equals "classe en office" "office" "$(probe_location office)"

step "Depuis le conteneur wireguard (172.18.0.2)"
info "c'est l'IP dont sort le trafic d'un client VPN, apres le MASQUERADE de wg0.conf"
assert_equals "classe en vpn" "vpn" "$(probe_location vpn)"

step "Depuis un autre conteneur du reseau (172.18.0.12)"
assert_equals "classe en external" "external" "$(probe_location external)"

step "Usurpation: en-tete X-Location force depuis l'exterieur"
assert_equals "l'en-tete du client est ignore" "external" "$(probe_location external 'X-Location: office')"

step "Usurpation: en-tete X-Location force depuis le VPN"
assert_equals "l'en-tete du client est ignore" "vpn" "$(probe_location vpn 'X-Location: external')"

info "Nginx ecrase systematiquement X-Location par la valeur derivee de"
info "\$remote_addr: la localisation est une propriete du transport, jamais"
info "une declaration de l'utilisateur."

summary
