#!/usr/bin/env bash
# =============================================================================
# test.sh - Lancement des tests fonctionnels
# =============================================================================
# Livrable exige par l'enonce (section 6):
#   "projects need to include a script to launch the functional tests"
#
# Point d'entree a la racine, aux cotes de bootstrap.sh, pour que les deux
# livrables soient visibles sans fouiller l'arborescence.
#
# Ce fichier ne fait que deleguer: l'aide, la liste des scenarios et les
# controles de disponibilite vivent dans tests/, pour n'avoir qu'une seule
# source de verite.
#
#   ./test.sh --all           Lance tous les scenarios
#   ./test.sh --test <nom>    Lance un scenario en particulier
#   ./test.sh --list          Liste les scenarios disponibles
#   ./test.sh --help          Affiche l'aide
# =============================================================================

set -euo pipefail

cd "$(dirname "$0")"

RUNNER="tests/run_tests.sh"

if [ ! -f "$RUNNER" ]; then
    echo "Introuvable: $RUNNER" >&2
    exit 1
fi

exec bash "$RUNNER" "$@"
