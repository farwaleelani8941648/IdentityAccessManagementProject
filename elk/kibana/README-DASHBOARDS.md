# Dashboards Kibana - IAM Security Monitoring

## Vue d'ensemble

Ce dossier contient les configurations des dashboards Kibana pour le monitoring de la sécurité IAM avec signatures HMAC et chaîne de hash.

## Dashboards disponibles

### 1. **IAM Security - HMAC Overview**
Dashboard principal pour le monitoring de l'intégrité des logs

**Visualisations incluses :**
- Nombre total de logs signés
- Répartition par service
- Évolution de la séquence HMAC
- Alertes de sécurité
- Table des derniers logs signés

### 2. **Nginx Access Logs**
Analyse des requêtes HTTP passant par le reverse proxy

### 3. **Security Alerts**
Vue des alertes de sécurité (HMAC invalides, chaîne cassée)

## Import automatique des dashboards

### Méthode 1 : Via l'UI Kibana (Manuel)

1. Ouvrir Kibana : `http://localhost:5601`
2. Menu → **Stack Management** → **Saved Objects**
3. Cliquer sur **Import**
4. Sélectionner le fichier `dashboards/iam-security-complete.ndjson`
5. Cliquer sur **Import**

### Méthode 2 : Via l'API (Automatique)

```bash
# Depuis le dossier iam-project
curl -X POST "http://localhost:5601/api/saved_objects/_import?overwrite=true" \
  -H "kbn-xsrf: true" \
  --form file=@elk/kibana/dashboards/iam-security-complete.ndjson
```

### Méthode 3 : Script automatisé

```bash
cd iam-project
chmod +x elk/kibana/import-dashboards.sh
docker exec kibana /usr/share/kibana/dashboards/import-dashboards.sh
```

## Créer tes propres visualisations

### Data Views à utiliser

| Data View | Index Pattern | Usage |
|-----------|---------------|-------|
| **Security Logs** | `keycloak-*,oauth2-proxy-*,opa-*` | Logs de sécurité avec HMAC |
| **Nginx Logs** | `other-logs-*,nginx-*` | Logs HTTP du reverse proxy |
| **Security Alerts** | `security-alerts` | Alertes générées par le monitoring |

### Champs importants à visualiser

#### Pour les logs HMAC

| Champ | Type | Description |
|-------|------|-------------|
| `security.hmac` | keyword | Signature HMAC-SHA256 (64 caractères hex) |
| `security.chain.sequence` | long | Numéro de séquence dans la chaîne |
| `security.chain.previous_hash` | keyword | Hash du log précédent |
| `security.signed_at` | date | Horodatage de la signature |
| `security.signed_fields` | keyword[] | Liste des champs signés |
| `service` | keyword | Service source (keycloak, opa, nginx) |

#### Pour les alertes

| Champ | Type | Description |
|-------|------|-------------|
| `alert_type` | keyword | Type d'alerte (hmac_integrity_failure, etc.) |
| `severity` | keyword | Sévérité (high, critical) |
| `stats.unsigned_logs_count` | integer | Nombre de logs non signés |
| `stats.invalid_hmac_count` | integer | Nombre de HMAC invalides |

## Exemples de visualisations

### 1. Metric : Total logs signés aujourd'hui

```
Type: Metric
Data View: Security Logs
Metric: Count
Filter: security.hmac : * AND @timestamp >= now/d
```

### 2. Pie Chart : Logs par service

```
Type: Pie
Data View: Security Logs
Metric: Count
Buckets:
  - Aggregation: Terms
  - Field: service.keyword
  - Size: 10
```

### 3. Line Chart : Évolution de la séquence HMAC

```
Type: Line
Data View: Security Logs
Metrics:
  - Y-axis: Max
  - Field: security.chain.sequence
Buckets:
  - X-axis: Date Histogram
  - Field: @timestamp
  - Interval: Auto
```

### 4. Data Table : Derniers logs signés avec HMAC

```
Type: Table
Data View: Security Logs
Columns:
  - @timestamp
  - service
  - message
  - security.hmac
  - security.chain.sequence
Rows per page: 25
Sort: @timestamp descending
Filter: security.hmac : *
```

### 5. Area Chart : Logs signés vs non signés

```
Type: Area
Data View: Security Logs
Metrics:
  - Y-axis: Count
Buckets:
  - X-axis: Date Histogram (@timestamp)
  - Split Series: Filters
    - Filter 1: security.hmac : * (label: "Signés")
    - Filter 2: NOT security.hmac : * (label: "Non signés")
```

### 6. Metric : Alertes critiques

```
Type: Metric
Data View: Security Alerts
Metric: Count
Filter: severity : "critical"
Time Range: Last 24 hours
```

### 7. Data Table : Dernières alertes

```
Type: Table
Data View: Security Alerts
Columns:
  - @timestamp
  - alert_type
  - severity
  - stats.unsigned_logs_count
  - stats.invalid_hmac_count
  - message
Sort: @timestamp descending
```

## Export de tes dashboards

Pour sauvegarder tes modifications :

1. Menu → **Stack Management** → **Saved Objects**
2. Sélectionner les dashboards à exporter
3. **Export** → Télécharger le fichier `.ndjson`
4. Copier le fichier dans `elk/kibana/dashboards/`

## Filtres KQL utiles

```
# Logs avec HMAC
security.hmac : *

# Logs d'un service spécifique
service : "keycloak"

# Logs avec erreurs d'authentification
message : "authentication failed" OR message : "login failed"

# Logs de la dernière heure
@timestamp >= now-1h

# Logs avec séquence de chaîne
security.chain.sequence : *

# Alertes critiques
severity : "critical"

# Logs HTTP Nginx avec erreur 5xx
service : "nginx" AND message : "50*"
```

## Troubleshooting

### Les dashboards ne s'importent pas

**Solution :**
1. Vérifier que Kibana est démarré : `docker ps | grep kibana`
2. Vérifier les logs : `docker logs kibana`
3. Réessayer l'import via l'UI

### Les Data Views n'existent pas

**Solution :**
```bash
# Vérifier que les index existent dans Elasticsearch
curl http://localhost:9200/_cat/indices?v

# Créer les Data Views manuellement dans Kibana
```

### Les visualisations sont vides

**Solution :**
1. Vérifier la plage de temps (Time Range) en haut à droite
2. Générer du trafic pour créer des logs
3. Attendre quelques minutes que les logs arrivent dans Elasticsearch

## Références

- [Kibana Dashboards Documentation](https://www.elastic.co/guide/en/kibana/current/dashboard.html)
- [KQL Query Language](https://www.elastic.co/guide/en/kibana/current/kuery-query.html)
- [Visualizations](https://www.elastic.co/guide/en/kibana/current/visualize.html)
