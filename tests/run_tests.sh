#!/usr/bin/env bash
# =============================================================================
# Orchestrateur des tests fonctionnels
# =============================================================================
# Les huit scenarios de la section 5 de l'enonce, plus un test de detection de
# la localisation.
#
# Chaque scenario restaure lui-meme ce qu'il modifie (mots de passe, roles,
# attributs, required actions) au moyen d'un trap EXIT: interrompre un test au
# clavier laisse le realm dans son etat d'origine.
# =============================================================================

set -uo pipefail

cd "$(dirname "$0")"
source ./lib.sh

SCENARIOS="alice bob charlie david erin frank gideon helene location"

declare -A LABEL=(
    [alice]="1  Alice        controle horaire et dossier RH personnel"
    [bob]="2  Bob          usurpation de localisation, puis acces via VPN"
    [charlie]="3  Charlie      cumul executive et administrateur IT"
    [david]="4  David        contractant externe et fichiers sensibles"
    [erin]="5  Erin         echec d'authentification et changement d'identifiants"
    [frank]="6  Frank        embauche d'un nouvel employe"
    [gideon]="7  Gideon       licenciement"
    [helene]="8  Helene       suspension temporaire et retour"
    [location]="-  Detection    localisation deduite de l'IP source"
)

usage() {
    cat <<'EOF'
Usage: ./test.sh [OPTION]          (ou tests/run_tests.sh directement)

  -a, --all           Lance tous les scenarios
  -t, --test <nom>    Lance un scenario en particulier
  -l, --list          Liste les scenarios disponibles
  -h, --help          Affiche cette aide

Prerequis: la stack doit tourner (./bootstrap.sh).
EOF
}

list_scenarios() {
    echo "Scenarios disponibles:"
    for s in $SCENARIOS; do
        printf "   %-10s %s\n" "$s" "${LABEL[$s]}"
    done
}

run_one() {
    local name="$1"
    if [ ! -f "test_${name}.sh" ]; then
        echo "${RED}Scenario inconnu: $name${NC}" >&2
        list_scenarios >&2
        return 1
    fi
    bash "test_${name}.sh"
}

run_all() {
    local failed=0 total=0 ok=0
    for s in $SCENARIOS; do
        total=$((total + 1))
        if run_one "$s"; then ok=$((ok + 1)); else failed=$((failed + 1)); fi
    done

    echo
    echo "${BOLD}=====================================================================${NC}"
    if [ "$failed" -eq 0 ]; then
        echo "  ${GREEN}${BOLD}$ok/$total scenarios reussis${NC}"
    else
        echo "  ${RED}${BOLD}$failed/$total scenarios en echec${NC}"
    fi
    echo "${BOLD}=====================================================================${NC}"
    echo
    return "$failed"
}

case "${1:-}" in
    -a|--all)   require_stack; run_all ;;
    -t|--test)  [ -n "${2:-}" ] || { usage >&2; exit 1; }; require_stack; run_one "$2" ;;
    -l|--list)  list_scenarios ;;
    -h|--help|"") usage ;;
    *)          echo "Option inconnue: $1" >&2; usage >&2; exit 1 ;;
esac
