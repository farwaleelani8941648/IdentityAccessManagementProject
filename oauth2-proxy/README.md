# OAuth2 Proxy Configuration

OAuth2 Proxy gère l'authentification centralisée pour toutes les applications via Keycloak OIDC.

## 🔧 Configuration Initiale

### 1. Générer le Cookie Secret

Le cookie secret doit être exactement **32 bytes** (base64-encoded) :

```bash
python -c 'import os,base64; print(base64.urlsafe_b64encode(os.urandom(32)).decode())'
```

**Copier la valeur générée dans `oauth2-proxy.cfg` à la ligne `cookie_secret`.**

Exemple de sortie :
```
v8JV8z3X5YHGKv_rF9qZ8WqE7xN2mPdS1tU6wA4bC8o=
```

### 2. Créer le Client Keycloak

1. **Accéder à Keycloak Admin Console** : https://keycloak.company.local
   - Username: `admin`
   - Password: `admin`

2. **Aller dans Realm `company`** (créer si nécessaire)

3. **Créer un nouveau client** :
   - Clients → Create Client
   - **Client ID** : `oauth2-proxy`
   - **Client Protocol** : `openid-connect`
   - **Client Type** : `Confidential`

4. **Configuration du client** :
   - **Valid Redirect URIs** :
     - `https://app.company.local/oauth2/callback`
     - `https://files.company.local/oauth2/callback` (pour Nextcloud)
     - `https://mail.company.local/oauth2/callback` (pour Mailu)
   - **Web Origins** : `https://*.company.local`
   - **Root URL** : `https://app.company.local`

5. **Obtenir le Client Secret** :
   - Onglet "Credentials"
   - Copier le **Client Secret**
   - **Coller dans `oauth2-proxy.cfg` à la ligne `client_secret`**

### 3. Configurer les Token Mappers (Custom Claims)

Pour que OPA puisse lire les attributs utilisateur dans le JWT, il faut créer des mappers :

1. **Client Scopes** → `oauth2-proxy-dedicated` → **Add mapper** → **By configuration** → **User Attribute**

Créer ces mappers :

| Mapper Name | User Attribute | Token Claim Name | Claim JSON Type |
|-------------|----------------|------------------|-----------------|
| employee_type | employee_type | employee_type | String |
| department | department | department | String |
| employee_number | employee_number | employee_number | String |
| suspended | suspended | suspended | String |

**Settings pour chaque mapper :**
- Add to ID token: `ON`
- Add to access token: `ON`
- Add to userinfo: `ON`

### 4. Tester la Configuration

Une fois configuré, tester OAuth2 Proxy :

```bash
# Build et start
docker-compose up -d --build oauth2-proxy

# Vérifier les logs
docker-compose logs -f oauth2-proxy

# Tester le ping endpoint
curl https://app.company.local/oauth2/ping

# Tester l'authentification
curl -I https://app.company.local/
# Doit rediriger vers /oauth2/start puis Keycloak
```

## 📁 Structure des Fichiers

```
oauth2-proxy/
├── Dockerfile              # Image Docker avec config
├── oauth2-proxy.cfg        # Configuration principale
├── templates/              # Templates HTML personnalisés
│   └── error.html         # Page d'erreur d'authentification
└── README.md              # Ce fichier
```

## 🔑 Variables Importantes

Dans `oauth2-proxy.cfg`, ces valeurs **DOIVENT** être changées :

1. **`client_secret`** : Copier depuis Keycloak client credentials
2. **`cookie_secret`** : Générer avec la commande Python ci-dessus

## 🌐 Endpoints OAuth2 Proxy

Une fois déployé, OAuth2 Proxy expose ces endpoints :

- `/oauth2/auth` : Vérification de session (pour Nginx auth_request)
- `/oauth2/start` : Démarrage du flux OIDC
- `/oauth2/callback` : Callback après authentification Keycloak
- `/oauth2/sign_out` : Déconnexion
- `/oauth2/ping` : Health check

## 🔍 Debugging

### Vérifier les logs OAuth2 Proxy

```bash
docker-compose logs -f oauth2-proxy
```

### Vérifier le OIDC Discovery

```bash
curl https://keycloak.company.local/realms/company/.well-known/openid-configuration
```

Doit retourner un JSON avec :
- `issuer`
- `authorization_endpoint`
- `token_endpoint`
- `userinfo_endpoint`

### Tester l'authentification manuellement

1. Accéder à `https://app.company.local/`
2. Devrait rediriger vers `https://app.company.local/oauth2/start`
3. Puis vers Keycloak login
4. Après login, rediriger vers `https://app.company.local/oauth2/callback?code=...`
5. OAuth2 Proxy échange le code contre un token
6. Set cookie `_oauth2_proxy`
7. Redirect vers `https://app.company.local/`

### Inspecter le JWT

```bash
# Obtenir le cookie _oauth2_proxy depuis le navigateur
# Decoder à https://jwt.io

# Ou via curl avec cookie
curl -H "Cookie: _oauth2_proxy=<cookie_value>" \
  https://app.company.local/oauth2/userinfo
```

## ⚠️ Common Issues

### 1. Redirect Loop

**Symptôme** : Infinite redirect entre `/` et `/oauth2/start`

**Solution** :
- Vérifier que `cookie_domain = ".company.local"` (avec le point)
- Vérifier que le cookie est bien set (F12 → Application → Cookies)

### 2. "Invalid Client Secret"

**Solution** :
- Vérifier que le `client_secret` dans `oauth2-proxy.cfg` correspond à Keycloak
- Regénérer le secret dans Keycloak si nécessaire

### 3. "Redirect URI mismatch"

**Solution** :
- Vérifier que `https://app.company.local/oauth2/callback` est dans les Valid Redirect URIs de Keycloak
- Vérifier que `redirect_url` dans `oauth2-proxy.cfg` correspond exactement

### 4. SSL Certificate Error

**Symptôme** : `x509: certificate signed by unknown authority`

**Solution temporaire (dev only)** :
- `ssl_insecure_skip_verify = true` dans `oauth2-proxy.cfg`

**Solution production** :
- Utiliser de vrais certificats SSL (Let's Encrypt)

## 🎯 Next Steps

Après avoir configuré OAuth2 Proxy :

1. ✅ Mettre à jour `docker-compose.yml` pour ajouter le service
2. ✅ Modifier Nginx pour utiliser le double auth_request
3. ✅ Mettre à jour les politiques OPA pour lire `x-auth-request-access-token`
4. ✅ Simplifier Flask (supprimer le code OAuth2)
5. ✅ Tester l'authentification end-to-end

## 📚 Documentation

- OAuth2 Proxy: https://oauth2-proxy.github.io/oauth2-proxy/
- Keycloak OIDC: https://www.keycloak.org/docs/latest/securing_apps/index.html#_oidc
