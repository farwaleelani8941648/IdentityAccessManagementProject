#!/bin/bash
# Script pour générer des certificats SSL auto-signés pour *.company.local

set -e

CERTS_DIR="./certs"
DOMAIN="company.local"
WILDCARD_DOMAIN="*.company.local"

echo "🔐 Génération des certificats SSL auto-signés pour $WILDCARD_DOMAIN"

# Créer le répertoire des certificats s'il n'existe pas
mkdir -p "$CERTS_DIR"

# Générer la clé privée
echo "📝 Génération de la clé privée..."
openssl genrsa -out "$CERTS_DIR/$DOMAIN.key" 2048

# Créer le fichier de configuration OpenSSL
cat > "$CERTS_DIR/openssl.cnf" <<EOF
[req]
default_bits = 2048
prompt = no
default_md = sha256
distinguished_name = dn
req_extensions = v3_req

[dn]
C=BE
ST=Brussels
L=Brussels
O=Company IAM Project
OU=IT Department
CN=$DOMAIN

[v3_req]
subjectAltName = @alt_names

[alt_names]
DNS.1 = $DOMAIN
DNS.2 = $WILDCARD_DOMAIN
DNS.3 = keycloak.company.local
DNS.4 = app.company.local
DNS.5 = files.company.local
DNS.6 = mail.company.local
DNS.7 = kibana.company.local
DNS.8 = localhost
EOF

# Générer le certificat auto-signé (valide 365 jours)
echo "📜 Génération du certificat auto-signé..."
openssl req -new -x509 \
    -key "$CERTS_DIR/$DOMAIN.key" \
    -out "$CERTS_DIR/$DOMAIN.crt" \
    -days 365 \
    -config "$CERTS_DIR/openssl.cnf" \
    -extensions v3_req

# Afficher les informations du certificat
echo ""
echo "✅ Certificats générés avec succès!"
echo ""
echo "📂 Fichiers créés:"
echo "   - $CERTS_DIR/$DOMAIN.key (clé privée)"
echo "   - $CERTS_DIR/$DOMAIN.crt (certificat)"
echo ""
echo "🔍 Informations du certificat:"
openssl x509 -in "$CERTS_DIR/$DOMAIN.crt" -text -noout | grep -A 5 "Subject:"
echo ""
echo "🌐 Domaines couverts:"
openssl x509 -in "$CERTS_DIR/$DOMAIN.crt" -text -noout | grep -A 10 "Subject Alternative Name"
echo ""
echo "⚠️  Note: Ce certificat est auto-signé. Votre navigateur affichera un avertissement."
echo "   Vous devrez accepter l'exception de sécurité lors de la première visite."
