# Keycloak image without OPA plugin
FROM quay.io/keycloak/keycloak:26.1.3

# Note: Keycloak 26.x uses minimal base image
# Healthcheck will use built-in /health endpoint via external curl

# Build Keycloak with proxy settings and hostname features
RUN /opt/keycloak/bin/kc.sh build --features=hostname:v2

ENTRYPOINT ["/opt/keycloak/bin/kc.sh", "start", "--import-realm", "--optimized", "--proxy-headers=xforwarded"]
