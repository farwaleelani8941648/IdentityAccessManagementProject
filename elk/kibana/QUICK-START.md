# Quick Start - Dashboards Kibana IAM Security

## 🚀 Démarrage rapide (5 minutes)

### Étape 1 : Vérifier que tout fonctionne

```bash
cd iam-project

# Vérifier que les services sont démarrés
docker-compose ps

# Vérifier Elasticsearch
curl http://localhost:9200/_cat/health

# Vérifier Kibana
curl http://localhost:5601/api/status
```

### Étape 2 : Accéder à Kibana

1. Ouvrir : `http://localhost:5601`
2. Patienter quelques secondes (première ouverture)

### Étape 3 : Vérifier les Data Views

1. Menu (☰) → **Stack Management** → **Data Views**
2. Tu dois voir 3 Data Views :
   - ✅ **Security Logs (Keycloak, OAuth2-Proxy, OPA)**
   - ✅ **Nginx Access Logs**
   - ✅ **Security Alerts**

Si elles n'existent pas :
```bash
# Réimporter les Data Views
curl -X POST "http://localhost:5601/api/saved_objects/_import?overwrite=true" \
  -H "kbn-xsrf: true" \
  --form file=@elk/kibana/dashboards/iam-security-complete.ndjson
```

### Étape 4 : Créer ton premier dashboard (2 minutes)

#### Option A : Dashboard automatique avec Discover

1. Menu → **Discover**
2. Sélectionner **Security Logs** dans le dropdown en haut à gauche
3. Dans la liste de gauche, cliquer sur `+` pour ajouter ces champs :
   - `@timestamp`
   - `service`
   - `message`
   - `security.hmac`
   - `security.chain.sequence`
4. Ajouter un filtre : `security.hmac : *`
5. En haut à droite, cliquer sur **Save** → **Save to dashboard** → **New dashboard**
   - Nom : `IAM Security Logs`
   - Cocher **Store time with dashboard**
6. Cliquer sur **Go to dashboard**

✅ **Ton premier dashboard est créé !**

#### Option B : Dashboard avec visualisations (5 minutes)

Suivre le guide : [GUIDE-VISUALISATIONS.md](GUIDE-VISUALISATIONS.md)

## 📊 Tableaux de bord recommandés

### Dashboard 1 : Logs de sécurité

**But** : Voir tous les logs avec leur HMAC et séquence de chaîne

1. Menu → **Discover**
2. Data View : **Security Logs**
3. Colonnes :
   - `@timestamp`
   - `service`
   - `message`
   - `security.hmac`
   - `security.chain.sequence`
4. Filtre : `security.hmac : *`
5. Time range : Last 24 hours

### Dashboard 2 : Logs Nginx

**But** : Voir les requêtes HTTP

1. Menu → **Discover**
2. Data View : **Nginx Access Logs**
3. Colonnes :
   - `@timestamp`
   - `container.name`
   - `message`
   - `security.hmac`
4. Time range : Last 1 hour

### Dashboard 3 : Alertes de sécurité

**But** : Voir les alertes HMAC et chaîne cassée

1. Menu → **Discover**
2. Data View : **Security Alerts**
3. Colonnes :
   - `@timestamp`
   - `alert_type`
   - `severity`
   - `stats.unsigned_logs_count`
   - `stats.invalid_hmac_count`
   - `message`
4. Time range : Last 7 days

## 🔍 Requêtes KQL utiles

Copier-coller ces requêtes dans la barre de recherche Kibana :

### Sécurité

```kql
# Tous les logs signés avec HMAC
security.hmac : *

# Logs de Keycloak uniquement
service : "keycloak"

# Logs d'authentification
message : "login" OR message : "authentication" OR message : "session"

# Logs avec erreur
message : "error" OR message : "failed"

# Dernière heure
@timestamp >= now-1h
```

### Nginx

```kql
# Logs Nginx
service : "nginx" OR container.name : "nginx"

# Requêtes GET
message : "GET"

# Erreurs 4xx et 5xx
message : " 4*" OR message : " 5*"

# Requêtes vers /health
message : "/health"
```

### Alertes

```kql
# Alertes critiques
severity : "critical"

# Alertes HMAC invalides
alert_type : "hmac_signature_invalid"

# Chaîne cassée
alert_type : "hash_chain_broken"

# Alertes avec logs non signés
stats.unsigned_logs_count > 0
```

## 🎨 Personnalisation

### Changer les colonnes affichées

1. Dans **Discover**, cliquer sur le nom d'un champ dans la liste de gauche
2. Cliquer sur `+` pour l'ajouter
3. Cliquer sur `−` pour le retirer
4. Glisser-déposer pour réorganiser

### Sauvegarder ta vue

1. Après avoir configuré tes colonnes et filtres
2. En haut à droite : **Save** → **Save search**
3. Nom : `Mes logs de sécurité`
4. La prochaine fois, tu la retrouveras dans **Discover** → **Open**

### Exporter des données

1. Dans Discover ou un dashboard
2. En haut : **Share** → **CSV Reports**
3. **Generate CSV** → Télécharger

## 🔄 Rafraîchissement automatique

Pour le monitoring en temps réel :

1. En haut à droite, cliquer sur l'icône d'horloge ⏰
2. Dans **Refresh every** :
   - Sélectionner `30 seconds` ou `1 minute`
3. Cliquer sur **Start**

Les données se rafraîchiront automatiquement !

## 💾 Exporter ta configuration

Pour sauvegarder tous tes dashboards :

1. Menu → **Stack Management** → **Saved Objects**
2. Sélectionner tous les objets (cocher **Select all**)
3. **Export X objects** → **Export all**
4. Sauvegarder le fichier `.ndjson`
5. Le copier dans `elk/kibana/dashboards/` pour le versionner

## 🆘 Problèmes courants

### Aucun log affiché

**Solutions** :
1. Vérifier la plage de temps (Time Range) en haut à droite → Essayer `Last 7 days`
2. Vérifier que des logs existent : `docker-compose logs keycloak | head -20`
3. Attendre 1-2 minutes que les logs arrivent dans Elasticsearch

### "No data views"

**Solution** :
```bash
# Réimporter les Data Views
curl -X POST "http://localhost:5601/api/saved_objects/_import?overwrite=true" \
  -H "kbn-xsrf: true" \
  --form file=@elk/kibana/dashboards/iam-security-complete.ndjson
```

### Les champs `security.*` n'existent pas

**Solution** :
1. Générer du trafic pour créer des logs signés
2. Attendre 1-2 minutes
3. Menu → **Stack Management** → **Data Views** → **Security Logs** → **Refresh field list**

## 📚 Ressources

- [README-DASHBOARDS.md](README-DASHBOARDS.md) - Documentation complète
- [GUIDE-VISUALISATIONS.md](GUIDE-VISUALISATIONS.md) - Guide de création des visualisations
- [Kibana Query Language (KQL)](https://www.elastic.co/guide/en/kibana/current/kuery-query.html)

## ✅ Checklist de vérification

- [ ] Kibana accessible sur `http://localhost:5601`
- [ ] 3 Data Views créés
- [ ] Au moins un dashboard créé
- [ ] Logs visibles dans Discover
- [ ] Champs `security.hmac` et `security.chain.sequence` présents
- [ ] Rafraîchissement automatique activé (optionnel)
- [ ] Configuration exportée et sauvegardée

**Prêt pour le monitoring de sécurité ! 🎉**
