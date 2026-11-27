# =============================================================================
# Masquage des journaux de decision
# =============================================================================
# OPA consulte data.system.log.mask avant d'emettre chaque journal de decision
# et retire les chemins listes ici.
#
# L'entree d'une decision contient l'integralite des en-tetes, dont le jeton
# porteur. Le masquer a la source vaut mieux que de le filtrer plus loin dans
# Logstash: le secret ne quitte jamais OPA.
#
# Les autres champs sont volontairement conserves: l'URI, la methode, la
# localisation et l'heure simulee constituent la piste d'audit.
# =============================================================================

package system.log

import rego.v1

mask contains "/input/http/headers/authorization"
