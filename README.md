# IAM Project — Identity Aware Proxy

Stack IAM complète pour une entreprise fictive (`company.local`), déployée avec
Docker Compose : authentification OAuth2/OIDC via Keycloak, autorisation
contextuelle RBAC + ABAC via OPA, et applications métier (fichiers, messagerie,
VPN, journalisation).

**Année académique** : 2025–2026

**Membres du groupe**

| Nom | Matricule |
|---|---|
| Collard Antoine | etu48444 |
| Perbal Nathan | etu48587 |
| Farwa Leelani | etu55983 |
| Malfroid Romain | etu49612 |

---

## 1. Démarrage — script de bootstrap

Un seul script déploie l'écosystème complet.

```bash
./bootstrap.sh
```

Il enchaîne, dans l'ordre :

1. **contrôle des prérequis** — Docker, Docker Compose, OpenSSL, Python ;
2. **mise en place du fichier `.env`** — copié depuis `.env.example` s'il
   n'existe pas, puis contrôlé : les huit variables attendues sont présentes et
   les secrets clients OIDC correspondent à ceux déclarés dans le realm ;
3. **génération des certificats TLS** auto-signés pour `*.company.local` ;
4. **vérification de la résolution DNS** des cinq domaines ;
5. **construction et démarrage** des conteneurs ;
6. **attente de disponibilité** de Keycloak, OPA, Nginx et Nextcloud, puis du
   provisionnement Nextcloud.

Le script est **idempotent** : il peut être relancé sans risque et ne régénère
ni les secrets ni les certificats s'ils existent déjà.

### Options

| Commande | Effet |
|---|---|
| `./bootstrap.sh` | Déploie la stack |
| `./bootstrap.sh --clean` | Détruit tout, **volumes compris**, puis redéploie |
| `./bootstrap.sh --no-wait` | Ne bloque pas sur les contrôles de disponibilité |
| `./bootstrap.sh --help` | Affiche l'aide |

### Les variables d'environnement

Les valeurs sont **fixes** et vivent dans `.env.example`, versionné. Le script
ne génère aucun secret : un environnement doit se redéployer à l'identique.

Deux raisons, l'une fonctionnelle et l'autre plus subtile :

- les secrets clients OIDC doivent correspondre à ceux déclarés dans
  `keycloak/import/realm-company.json`, sinon l'authentification échoue avec un
  message générique difficile à diagnostiquer — le bootstrap vérifie donc cette
  correspondance et refuse de démarrer en cas d'écart ;
- changer `HMAC_SECRET_KEY` rendrait **invérifiables tous les journaux de
  sécurité déjà signés**. Une clé de signature qui tourne à chaque déploiement
  détruit la piste d'audit qu'elle est censée garantir.

En production, ces valeurs seraient injectées par un coffre (Vault, Docker
secrets) et jamais versionnées. Ici elles n'ont aucune valeur : certificats
auto-signés et comptes de démonstration en `password123`.

Pour repartir du modèle : supprimez `.env`, le script le recréera.

### Prérequis manuel : le fichier `hosts`

Les cinq domaines doivent pointer vers la machine locale. Le script vérifie ce
point et affiche la marche à suivre, mais **ne peut pas modifier le fichier
lui-même** (privilèges administrateur requis).

```
127.0.0.1 keycloak.company.local
127.0.0.1 app.company.local
127.0.0.1 files.company.local
127.0.0.1 mail.company.local
127.0.0.1 kibana.company.local
```

- Linux / macOS : `/etc/hosts` (avec `sudo`)
- Windows : `C:\Windows\System32\drivers\etc\hosts` (éditeur lancé en administrateur)

### Arrêt

```bash
docker compose down
```

```bash
docker compose down -v
```

La seconde forme supprime aussi les volumes : fichiers Nextcloud, boîtes mail et
index Elasticsearch sont perdus.

---

## 2. Tests fonctionnels — script de test

Les huit scénarios exigés par l'énoncé sont automatisés. **La stack doit tourner**
avant de les lancer.

```bash
./test.sh --all
```

```bash
./test.sh --test alice
```

```bash
./test.sh --list
```

| Commande | Effet |
|---|---|
| `./test.sh --all` | Lance les huit scénarios |
| `./test.sh --test <nom>` | Lance un scénario en particulier |
| `./test.sh --list` | Liste les scénarios disponibles |
| `./test.sh --help` | Affiche l'aide |

### Les huit scénarios

| # | `<nom>` | Employé | Ce qui est démontré |
|---|---|---|---|
| 1 | `alice` | Employée, Comptabilité | Accès à 10 h depuis le bureau, refus à 22 h, accès à son dossier RH à 23 h depuis chez elle |
| 2 | `bob` | Employé, IT | Tentative d'usurpation de localisation (échec), puis accès légitime via VPN |
| 3 | `charlie` | Chef IT, executive + admin IT | Lecture de son département, lecture du département RH, modification d'une politique d'accès |
| 4 | `david` | Contractant externe, RH | Lecture d'un fichier non sensible, refus sur un fichier sensible |
| 5 | `erin` | Employée, IT | Échec d'authentification puis changement de mot de passe |
| 6 | `frank` | Étudiant → employé IT | Embauche : attribution du rôle et du département |
| 7 | `gideon` | Employé, Comptabilité | Licenciement : désactivation du compte et perte des accès |
| 8 | `helene` | Employée, RH | Congé maternité : suspension des prérogatives, puis retour |

Un dixième scénario, `location`, vérifie la **détection** de la localisation
plutôt que son traitement.

### Comment les tests fonctionnent

Trois choix méritent d'être connus, parce qu'ils déterminent ce que les tests
prouvent réellement.

**Les jetons viennent du client `oauth2-proxy`**, pas de `admin-cli`. Ce dernier
ne porte pas le scope `employee-attributes` : ses jetons n'ont ni `realm_roles`,
ni `groups`, ni `suspended`. Tester avec eux reviendrait à tester une identité
vide.

**Les décisions passent par `/v1/data/company/main/decision`**, l'endpoint
réellement appelé en production. Interroger `authz/allow` avec une entrée
fabriquée à la main court-circuiterait le décodage du jeton, la détection de
ressource et le calcul du contexte.

**La localisation n'est pas déclarée, elle est déduite.** Le test émet la requête
depuis une position réseau réelle et relit ce que Nginx en a conclu dans son
journal d'accès :

| Position | Source | Classe |
|---|---|---|
| depuis l'hôte | `172.18.0.1`, passerelle Docker | `office` |
| depuis le conteneur `wireguard` | `172.18.0.2` | `vpn` |
| depuis un autre conteneur | `172.18.0.x` | `external` |

`172.18.0.2` n'est pas arbitraire : c'est l'adresse dont sort réellement le
trafic d'un client VPN, après la règle `MASQUERADE` de `wg0.conf`. Le scénario 2
pousse la vérification jusqu'à forcer un en-tête `X-Location` mensonger dans les
deux sens, et constate que Nginx l'ignore.

Chaque scénario restaure ce qu'il modifie — mots de passe, rôles, attributs,
facteurs d'authentification — au moyen d'un `trap EXIT` : interrompre un test au
clavier laisse le realm dans son état d'origine. En dernier recours,
`docker compose up -d --force-recreate keycloak` réimporte le realm.

---

## 3. Accès aux services

### Applications (SSO Keycloak)

| Service | URL |
|---|---|
| Application de démonstration | https://app.company.local |
| Fichiers — Nextcloud | https://files.company.local |
| Messagerie — Mailu | https://mail.company.local |

### Administration

| Service | URL | Identifiants |
|---|---|---|
| Keycloak | https://keycloak.company.local | `admin` / `admin` |
| Kibana — journaux de sécurité | https://kibana.company.local | SSO, rôle `auditor` |
| Kibana — accès direct de secours | http://localhost:5601 | — (contourne le SSO) |
| API OPA | http://localhost:8181 | — |

Le certificat est auto-signé : le navigateur affiche un avertissement à la
première visite de chaque domaine. Acceptez l'exception.

### Comptes de démonstration

Mot de passe commun : **`password123`**

| Utilisateur | Département | Rôles | Fonction | Authentification |
|---|---|---|---|---|
| `iris` | Executives | ceo + executive | **CEO** | WebAuthn passwordless **+ TOTP** |
| `charlie` | IT | executive + it_admin | **Chef IT**, administrateur | WebAuthn passwordless **+ TOTP** |
| `hugo` | RH | executive + employee | **Chef RH** | WebAuthn passwordless **+ TOTP** |
| `nadia` | Comptabilité | executive + employee | **Chef comptabilité** | WebAuthn passwordless **+ TOTP** |
| `alice` | Comptabilité | employee | Employée | WebAuthn ou mot de passe |
| `bob` | IT | employee | Employé | WebAuthn ou mot de passe |
| `david` | RH | contractor | Contractant externe | mot de passe |
| `erin` | IT | employee | Employée | WebAuthn ou mot de passe |
| `frank` | IT | student | Stagiaire | mot de passe |
| `gideon` | Comptabilité | employee | Employé | WebAuthn ou mot de passe |
| `helene` | RH | employee | Employée | WebAuthn ou mot de passe |
| `oscar` | Audit | auditor + employee | **Auditeur sécurité** | WebAuthn passwordless **+ TOTP** |

Les quatre executives — le CEO et les trois chefs de département — portent
`role_executive`, ce qui lève toutes les contraintes de lieu et d'horaire. Seul
le CEO appartient au groupe `dept_executives` ; les chefs restent rattachés à
leur département opérationnel, car un utilisateur ne peut appartenir qu'à un
seul groupe `dept_*` (c'est de là que la politique déduit son département).

`frank` porte le rôle `student`, auquel aucune politique n'accorde d'accès :
c'est l'état « avant embauche » du scénario 6.

Les comptes executives portent les *required actions* WebAuthn et TOTP, comme
l'exige l'énoncé. Ils ne peuvent donc pas obtenir de jeton par simple mot de
passe tant que ces facteurs ne sont pas enregistrés — c'est attendu, et
`tests/run_tests.sh` neutralise puis restaure ces actions le temps des tests.

### VPN

Les configurations client Wireguard sont générées dans `wireguard/config/peer_*/`
(fichier `.conf` et QR code `.png`). Un client connecté obtient une adresse en
`10.13.13.0/24`, ce que Nginx classe en localisation `vpn`.

---

## 4. Architecture

Le projet applique le patron **Identity Aware Proxy** : les applications sont
« aveugles » à l'authentification et reçoivent une identité déjà vérifiée dans
des en-têtes HTTP.

| Rôle | Composant | Question traitée |
|---|---|---|
| Identity Provider (IdP) | Keycloak | « Qui es-tu, et peux-tu le prouver ? » |
| Policy Enforcement Point (PEP) | Nginx | « Je bloque ou je laisse passer ? » |
| Policy Decision Point (PDP) | OPA | « Ici, maintenant, a-t-il le droit ? » |
| Middleware d'authentification | OAuth2 Proxy | Flux OIDC et session SSO |

### Chemin d'une requête

```
Navigateur
   │ HTTPS
   ▼
Nginx :443  (serveur externe)
   │  TLS · map $remote_addr → X-Location (office / vpn / external)
   │  auth_request /oauth2/auth ──────────► OAuth2 Proxy ──OIDC──► Keycloak
   │  ◄── 200 + X-Auth-Request-User / -Email / -Access-Token
   ▼
Nginx :8080|8082|8083  (serveur interne, 127.0.0.1)
   │  auth_request /opa-check ───► Flask /opa/authz ───► OPA
   │  ◄── 200 (autorisé) ou 403 (refusé)
   ▼
Application  (Flask · Nextcloud · Mailu)
```

Le chaînage en deux serveurs est nécessaire : Nginx n'accepte qu'un seul
`auth_request` par bloc `location`. Le serveur externe authentifie et matérialise
le résultat en en-têtes réels ; le serveur interne repart de ces en-têtes pour
l'autorisation.

Le middleware Flask (`flask/middleware_opa.py`) existe parce que Nginx sait poser
des en-têtes mais ne sait pas construire un corps JSON, format attendu par l'API
d'OPA. Il ne décide rien : c'est un adaptateur de format.

### Politiques d'autorisation

Trois fichiers, aux responsabilités séparées, dans `opa/policies/` :

| Fichier | Rôle |
|---|---|
| `main.rego` | Orchestration — décode le JWT, détermine la localisation, l'heure et la ressource, construit `unified_input` |
| `authz.rego` | **RBAC** — rôles, département, propriété du dossier |
| `context.rego` | **ABAC** — localisation et heures ouvrées |

La décision finale est une conjonction stricte, avec refus par défaut :

```rego
default allow := false
allow if {
    authz_allow      # RBAC
    context_allow    # ABAC
}
```

**Vérification du jeton** — avant toute décision, `main.rego` contrôle la
signature RS256 du JWT contre le JWKS de Keycloak, ainsi que l'émetteur et la
date d'expiration. Le jeton traverse cinq frontières depuis Keycloak ; à
l'arrivée, seule la signature permet de retrouver la garantie d'origine. Un
jeton dont le payload a été modifié — pour s'attribuer un rôle, par exemple —
est rejeté avec le motif `invalid_token`.

Le JWKS est récupéré sur l'URL interne `http://keycloak:8080` et mis en cache
une heure : pas d'appel réseau à chaque décision, et aucune dépendance au
certificat auto-signé. Il n'est volontairement pas figé dans un fichier, car
Keycloak n'a pas de volume de persistance et régénère ses clés à chaque
redéploiement.

### Matrice d'accès

| Ressource | Employé du dépt. | Autre dépt. | Contractant | Executive | Contexte |
|---|---|---|---|---|---|
| Dossier de département | oui | non | oui | oui | Employé : bureau ou VPN + heures ouvrées · Contractant : bureau seul · Executive : aucune restriction |
| Dossier sensible | oui | non | **non** | oui | Employé : bureau ou VPN + heures ouvrées · Executive : aucune |
| Dossier `IT_Admin` | non | non | non | si `it_admin` | Bureau ou VPN, jamais depuis l'extérieur |
| Dossier RH personnel | son propre dossier · le département RH accède à tous | | | | **Aucune** — à tout moment, de partout |
| Messagerie | tout rôle authentifié | | | | **Aucune** — à tout moment, de partout |

Les trois axes de différenciation sont orthogonaux : le **département** filtre
horizontalement, la **sensibilité** exclut les contractants, et le rôle
**executive** lève les contraintes contextuelles.

### Le dossier RH personnel

Chaque employé dispose d'un dossier `HR/` dans **son propre espace** Nextcloud,
partagé avec le groupe `dept_hr`. Il contient les six sections exigées par
l'énoncé : identification (matricule, nom, adresse, compte bancaire), poste
actuel, **historique des départements**, **évaluations**, **incidents**, et le
rappel des droits RGPD.

Le contenu est volontairement cohérent avec les scénarios de test : le dossier
de `gideon` documente la fraude qui motive son licenciement, celui de `frank`
porte la recommandation d'embauche, celui de `helene` mentionne son congé.

Ce dossier est le seul accessible **à toute heure et depuis n'importe où**, y
compris pour un compte suspendu : c'est le droit d'accès du RGPD.

### Détection du contexte

**Localisation** — calculée par Nginx à partir de l'IP source, jamais déclarée
par le client :

```nginx
map $remote_addr $client_location {
    default        "external";
    ~^10\.13\.13\. "vpn";      # réseau Wireguard
    172.18.0.2     "vpn";      # conteneur Wireguard
    172.18.0.1     "office";   # passerelle Docker
}
```

C'est la réponse au scénario 2 : un client qui envoie `X-Location: office` voit
sa valeur écrasée par celle dérivée de `$remote_addr`.

**Heures ouvrées** — 8 h à 18 h, du lundi au vendredi, en UTC+1. L'en-tête
`X-Test-Time: HH:MM` permet de simuler l'heure pour les tests ; la décision OPA
indique alors `context.source = SIMULATED_HEADER`.

---

## 5. Accountability

Filebeat collecte les journaux des conteneurs et des fichiers montés, Logstash
les analyse par service, Elasticsearch les indexe, Kibana les restitue.

**Journaux de décision** — OPA émet une entrée structurée pour chaque évaluation
de politique : identifiant de décision, utilisateur, ressource, URI, méthode,
localisation, résultat et motifs de refus. C'est la piste d'audit du contrôle
d'accès. Les champs utiles sont remontés à la racine du document
(`decision_allow`, `decision_user`, `decision_resource`, `decision_location`)
pour être filtrables dans Kibana, et tout refus reçoit `alert_level: medium`.

L'entrée d'une décision contient l'intégralité des en-têtes, donc le jeton
porteur. Il est retiré **à la source** par `opa/policies/mask.rego`, avant même
que l'entrée ne quitte OPA — OPA le confirme dans le champ `erased`.

**Intégrité et non-répudiation** — chaque journal issu d'un service de sécurité
(Keycloak, OAuth2 Proxy, OPA, Nginx, Wireguard, Nextcloud) est signé dans
Logstash :

1. extraction des champs à signer, sérialisés en JSON canonique (clés triées) ;
2. calcul d'un `HMAC-SHA256` avec une clé partagée — intégrité et authenticité ;
3. **chaînage** de chaque entrée à la précédente :
   `chain.hash = SHA256(payload ‖ hash_précédent)`.

Modifier un journal invalide sa signature ; en supprimer un rompt le chaînage de
tous les suivants. Le conteneur `hmac-monitor` revérifie l'ensemble toutes les
60 secondes.

**Séparation des devoirs** — la consultation des journaux de sécurité est une
fonction distincte de l'administration des systèmes. Kibana est servi sur
`https://kibana.company.local`, derrière OAuth2 Proxy puis OPA, et la ressource
`audit-logs` n'est accordée qu'au rôle `auditor` :

| | Accès aux journaux |
|---|---|
| `oscar` — auditeur, depuis le bureau ou le VPN | autorisé, **sans restriction horaire** |
| `oscar` — depuis l'extérieur | refusé |
| `charlie` — administrateur IT | **refusé** (`auditor_role_required`) |
| `iris` — CEO | **refusé** (`auditor_role_required`) |

Trois pouvoirs sont ainsi séparés : l'administrateur IT modifie les politiques
mais ne lit pas les journaux, l'auditeur lit les journaux mais n'administre
rien, et quiconque altérerait un journal romprait la chaîne HMAC dont il ne
détient pas la clé. Même le CEO n'y accède pas : c'est le sens de la mesure.

Kibana en licence Basic ne sait pas faire d'OIDC — les *realms* SSO
d'Elasticsearch sont une fonction Platinum. Le proxy porte donc l'identité, ce
qui présente l'avantage de garder la décision dans OPA plutôt que dans le RBAC
interne d'Elasticsearch. Contrepartie assumée : Kibana ne voit aucune identité,
la traçabilité est portée par les journaux Nginx et les journaux de décision.

**Minimisation (RGPD)** — avant indexation, le pipeline masque les jetons
(`access_token`, `refresh_token`, `Bearer …`), remplace les identifiants de
session par un condensé SHA-256 tronqué, masque partiellement les adresses email
(`al***@company.local`) et neutralise les valeurs des requêtes SQL.

---

## 6. Structure du projet

```
iam-project/
├── bootstrap.sh                 Déploiement complet          ← livrable
├── test.sh                      Tests fonctionnels           ← livrable
├── docker-compose.yml           Orchestration (21 conteneurs)
│
├── keycloak/
│   ├── Dockerfile               Keycloak 26.1.3
│   └── import/realm-company.json   Realm : utilisateurs, rôles, groupes, flux
│
├── oauth2-proxy/
│   └── oauth2-proxy.cfg         Provider OIDC, cookies, en-têtes
│
├── opa/policies/
│   ├── main.rego                Orchestration
│   ├── authz.rego               RBAC
│   └── context.rego             ABAC
│
├── nginx/
│   ├── nginx.conf               Upstreams, détection de localisation
│   ├── conf.d/                  Hôtes virtuels (app, nextcloud, mailu)
│   ├── includes/                Fragments réutilisables
│   └── generate-certs.sh        Certificats auto-signés
│
├── flask/
│   ├── app.py                   Application de démonstration
│   └── middleware_opa.py        Adaptateur Nginx → OPA
│
├── scripts/nextcloud/
│   └── bootstrap.sh             Provisionnement OIDC, dossiers, partages
│
├── elk/                         Elasticsearch, Logstash, Kibana, Filebeat
├── mailu/                       Configuration Mailu-OIDC
├── wireguard/                   VPN et CoreDNS
└── tests/                       Les huit scénarios
```

---

## 7. Commandes utiles

### Journaux

```bash
docker compose logs -f oauth2-proxy
```

```bash
docker compose logs -f flask
```

Le premier montre le flux OIDC, le second les décisions `OPA ALLOW` / `OPA DENY`
avec leurs motifs.

### Interroger OPA directement

```bash
curl -s http://localhost:8181/v1/policies | python -m json.tool
```

Pour une décision complète, avec le détail du refus :

```bash
TOKEN=$(curl -s -X POST http://localhost:8080/realms/company/protocol/openid-connect/token -d "client_id=admin-cli&grant_type=password&username=david&password=password123" | python -c "import sys,json;print(json.load(sys.stdin)['access_token'])")
```

```bash
curl -s -X POST http://localhost:8181/v1/data/company/main/decision -H "Content-Type: application/json" -d "{\"input\":{\"http\":{\"headers\":{\"authorization\":\"Bearer $TOKEN\",\"host\":\"files.company.local\",\"x-original-uri\":\"/Company/HR/HR_Sensitive/salaries-summary.txt\",\"x-original-method\":\"GET\",\"x-location\":\"office\",\"x-test-time\":\"10:00\"}}}}" | python -m json.tool
```

La réponse expose `allow`, `authz_allow`, `context_allow` et `deny_reasons` :
c'est le meilleur outil pour comprendre **pourquoi** un accès est refusé.

### Modifier les politiques

OPA tourne avec `--watch`, mais le rechargement à chaud **ne fonctionne pas de
façon fiable sur un montage Docker Desktop sous Windows** : les événements du
système de fichiers ne traversent pas le bind mount. Après modification d'un
fichier `.rego` :

```bash
docker compose restart opa
```

Pour valider avant de déployer :

```bash
docker run --rm -v "$(pwd)/opa/policies:/policies:ro" openpolicyagent/opa:1.19.1 check --strict /policies
```

### Modifier le realm Keycloak

Keycloak n'a pas de volume : sa base vit dans la couche du conteneur. Pour
réimporter le realm après modification, il faut donc **recréer** le conteneur.

```bash
docker compose up -d --force-recreate keycloak
```

### Reconstruire un service

```bash
docker compose up -d --build flask
```

### Vérifier la configuration Nginx

```bash
docker compose exec nginx nginx -t
```

```bash
docker compose exec nginx nginx -s reload
```

---

## 8. Dépannage

**« Connection refused » sur `https://app.company.local`**
Le fichier `hosts` n'est pas configuré, ou Nginx n'est pas démarré. Vérifiez avec
`docker compose ps` et relisez la section 1.

**Boucle de redirection sur `/oauth2/`**
OAuth2 Proxy n'atteint pas Keycloak. Il doit utiliser l'URL interne
`http://keycloak:8080`, pas l'URL HTTPS publique. Vérifiez
`docker compose logs oauth2-proxy`.

**OPA refuse tous les accès**
Le JWT n'arrive pas jusqu'à lui. Vérifiez que `pass_access_token = true` et
`set_xauthrequest = true` dans `oauth2-proxy.cfg`, puis inspectez
`https://app.company.local/debug/context`, qui affiche les en-têtes reçus.

**Keycloak ne démarre pas**
Le realm est probablement invalide. Vérifiez avec
`python -c "import json;json.load(open('keycloak/import/realm-company.json'))"`,
puis consultez `docker compose logs keycloak`.

**WebAuthn ne fonctionne pas**
WebAuthn exige HTTPS et un `rpId` correspondant au domaine. Passez bien par
`https://keycloak.company.local`, jamais par `http://localhost:8080`.

**Les tests échouent sur l'authentification**
Les utilisateurs ont des *required actions* (enregistrement WebAuthn, TOTP) qui
bloquent l'obtention d'un jeton par mot de passe. `tests/run_tests.sh` les
neutralise le temps des tests et les restaure ensuite.

---

## 9. Limites connues

Ces points sont assumés dans le cadre du projet et documentés par transparence.

| Limite | Portée |
|---|---|
| Ports applicatifs publiés sur l'hôte (`5000`, `8080`, `8081`, `8181`, `5601`) | Permet la démonstration et l'inspection ; en production, seul Nginx exposerait 80 et 443. Le port `5601` contourne notamment le contrôle d'accès aux journaux |
| L'en-tête `X-Test-Time` est accepté du client | Dispositif de test, à neutraliser en production |
| Si le JWKS est injoignable au démarrage d'OPA, tout est refusé | Comportement *fail-closed* volontaire ; le cache d'une heure absorbe une indisponibilité passagère de Keycloak |
| Certificats auto-signés, `ssl_insecure_skip_verify` | Environnement de développement |
| Mots de passe de démonstration en clair dans le realm | Jeu de données de test |
| La chaîne HMAC repart de zéro au redémarrage de Logstash | Le dernier condensé devrait être persisté |
