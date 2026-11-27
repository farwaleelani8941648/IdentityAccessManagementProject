# Guide : Créer les visualisations Kibana pour IAM Security

## Prérequis

Les Data Views ont été importés automatiquement :
- ✅ **Security Logs** : `keycloak-*,oauth2-proxy-*,opa-*`
- ✅ **Nginx Access Logs** : `other-logs-*,nginx-*`
- ✅ **Security Alerts** : `security-alerts`

## Dashboard 1 : IAM Security - HMAC Overview

### Étape 1 : Créer le dashboard

1. Ouvrir Kibana : `http://localhost:5601`
2. Menu (☰) → **Dashboard**
3. Cliquer sur **Create dashboard**
4. En haut à droite, cliquer sur **Save**
   - Titre : `IAM Security - HMAC Overview`
   - Description : `Monitoring de l'intégrité des logs avec HMAC et chaîne de hash`
   - Cliquer sur **Save**

### Étape 2 : Ajouter les visualisations

#### Viz 1 : Total logs signés (24h)

1. Cliquer sur **Create visualization**
2. Sélectionner **Metric**
3. Dans le panneau de droite :
   - **Data view** : `Security Logs`
   - **Metric** :
     - Value : `Count`
   - **Add filter** : `security.hmac : *`
   - **Time range** : Last 24 hours
4. **Save and return**
   - Titre : `Total logs signés (24h)`

#### Viz 2 : Logs signés vs non signés

1. **Create visualization** → **Pie**
2. Panneau de droite :
   - **Data view** : `Security Logs`
   - **Slice by** :
     - Aggregation : `Filters`
     - Filter 1 :
       - Label : `Signés`
       - KQL : `security.hmac : *`
     - Filter 2 :
       - Label : `Non signés`
       - KQL : `NOT security.hmac : *`
3. **Save and return**
   - Titre : `Logs signés vs non signés`

#### Viz 3 : Répartition par service

1. **Create visualization** → **Donut**
2. Panneau de droite :
   - **Data view** : `Security Logs`
   - **Slice by** :
     - Aggregation : `Terms`
     - Field : `service.keyword`
     - Number of values : `10`
     - Order by : `Count (Descending)`
3. **Options** → **Labels** → Cocher `Show labels`
4. **Save and return**
   - Titre : `Logs par service`

#### Viz 4 : Évolution de la séquence HMAC

1. **Create visualization** → **Line**
2. Panneau de droite :
   - **Data view** : `Security Logs`
   - **Vertical axis** :
     - Aggregation : `Max`
     - Field : `security.chain.sequence`
     - Custom label : `Séquence HMAC`
   - **Horizontal axis** :
     - Aggregation : `Date Histogram`
     - Field : `@timestamp`
     - Minimum interval : `Auto`
   - **Breakdown** (optionnel) :
     - Field : `service.keyword`
3. **Save and return**
   - Titre : `Évolution de la séquence de chaîne`

#### Viz 5 : Alertes de sécurité

1. **Create visualization** → **Metric**
2. Panneau de droite :
   - **Data view** : `Security Alerts`
   - **Metric** :
     - Value : `Count`
   - **Add filter** : `severity : "critical" OR severity : "high"`
3. **Options** → **Metric options** → **Color mode** : `Background`
4. **Thresholds** :
   - 0-0 : Vert
   - 1-10 : Orange
   - 10+ : Rouge
5. **Save and return**
   - Titre : `Alertes critiques`

#### Viz 6 : Derniers logs signés (Table)

1. **Create visualization** → **Table** (ou aller dans **Discover**)
2. Panneau de droite :
   - **Data view** : `Security Logs`
   - **Columns** :
     - `@timestamp`
     - `service`
     - `message`
     - `security.hmac`
     - `security.chain.sequence`
3. **Options** :
   - **Rows per page** : `15`
   - **Sort** : `@timestamp` (Descending)
4. **Add filter** : `security.hmac : *`
5. **Save and return**
   - Titre : `Derniers logs signés`

### Étape 3 : Organiser le dashboard

1. Glisser-déposer les panneaux pour les organiser
2. Redimensionner en tirant sur les coins
3. Suggestion de layout :

```
┌─────────────────┬─────────────────┬─────────────────┬─────────────────┐
│ Total logs      │ Signés vs       │ Logs par        │ Alertes         │
│ signés (24h)    │ non signés      │ service         │ critiques       │
│ [METRIC]        │ [PIE]           │ [DONUT]         │ [METRIC]        │
├─────────────────┴─────────────────┴─────────────────┴─────────────────┤
│ Évolution de la séquence de chaîne                                    │
│ [LINE CHART]                                                          │
├───────────────────────────────────────────────────────────────────────┤
│ Derniers logs signés                                                  │
│ [TABLE]                                                               │
└───────────────────────────────────────────────────────────────────────┘
```

4. **Save** en haut à droite

## Dashboard 2 : Nginx Access Logs

### Étape 1 : Créer le dashboard

1. **Dashboard** → **Create dashboard**
2. **Save** : `Nginx Access Logs`

### Viz 1 : Requêtes HTTP par status code

1. **Create visualization** → **Bar vertical**
2. Panneau de droite :
   - **Data view** : `Nginx Access Logs`
   - **Vertical axis** :
     - Aggregation : `Count`
   - **Horizontal axis** :
     - Aggregation : `Terms`
     - Field : `message.keyword`
     - Regex filter : `"\\s(\\d{3})\\s"` (capture status code)
   - **Breakdown** :
     - Field : `container.name.keyword`
3. **Save and return** : `Requêtes par status code`

### Viz 2 : Top 10 URLs

1. **Create visualization** → **Table**
2. Panneau de droite :
   - **Data view** : `Nginx Access Logs`
   - **Metric** :
     - Count
   - **Rows** :
     - Aggregation : `Terms`
     - Field : `message.keyword`
     - Number of values : `10`
3. **Save and return** : `Top 10 URLs visitées`

### Viz 3 : Timeline des requêtes

1. **Create visualization** → **Area**
2. Panneau de droite :
   - **Data view** : `Nginx Access Logs`
   - **Vertical axis** :
     - Aggregation : `Count`
   - **Horizontal axis** :
     - Aggregation : `Date Histogram`
     - Field : `@timestamp`
3. **Save and return** : `Timeline des requêtes HTTP`

## Dashboard 3 : Security Alerts

### Étape 1 : Créer le dashboard

1. **Dashboard** → **Create dashboard**
2. **Save** : `Security Alerts`

### Viz 1 : Alertes au fil du temps

1. **Create visualization** → **Bar vertical**
2. Panneau de droite :
   - **Data view** : `Security Alerts`
   - **Vertical axis** :
     - Aggregation : `Count`
   - **Horizontal axis** :
     - Aggregation : `Date Histogram`
     - Field : `@timestamp`
   - **Breakdown** :
     - Field : `severity.keyword`
3. **Options** → **Legend** → Position : `Right`
4. **Save and return** : `Alertes au fil du temps`

### Viz 2 : Dernières alertes (Table)

1. **Create visualization** → **Table**
2. Panneau de droite :
   - **Data view** : `Security Alerts`
   - **Columns** :
     - `@timestamp`
     - `alert_type`
     - `severity`
     - `stats.unsigned_logs_count`
     - `stats.invalid_hmac_count`
     - `message`
3. **Sort** : `@timestamp` (Descending)
4. **Save and return** : `Dernières alertes`

## Export du dashboard

Une fois tes dashboards créés :

1. Menu → **Stack Management** → **Saved Objects**
2. Sélectionner tous les objets (dashboards + visualisations)
3. **Export** → **Export all selected objects**
4. Télécharger le fichier `.ndjson`
5. Le copier dans `elk/kibana/dashboards/` pour le versionner

## Filtres rapides recommandés

Ajouter des filtres en haut du dashboard pour filtrer rapidement :

1. En haut du dashboard, cliquer sur **Add filter**
2. Créer ces filtres :

```
# Voir uniquement Keycloak
service is "keycloak"

# Voir uniquement les logs avec HMAC
security.hmac exists

# Voir uniquement les erreurs
message contains "error" OR message contains "failed"

# Voir les 5 dernières minutes
@timestamp >= now-5m
```

## Conseils

### Performance

- Limiter les tables à 50 lignes maximum
- Utiliser des plages de temps raisonnables (1h, 24h max)
- Éviter les regex complexes sur de gros volumes

### Esthétique

- Utiliser des couleurs cohérentes (vert = OK, rouge = erreur)
- Ajouter des titres explicites
- Grouper les visualisations par thème
- Utiliser markdown dans les panneaux de texte

### Refresh automatique

En haut à droite :
- Cliquer sur l'icône d'horloge
- Sélectionner un intervalle (ex: 30 seconds, 1 minute)
- Activer **Auto-refresh**

C'est idéal pour le monitoring en temps réel !
