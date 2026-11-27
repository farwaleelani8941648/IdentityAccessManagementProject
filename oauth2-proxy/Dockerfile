# =============================================================================
# OAuth2 Proxy Dockerfile
# =============================================================================
# Documentation: https://oauth2-proxy.github.io/oauth2-proxy/

FROM quay.io/oauth2-proxy/oauth2-proxy:v7.6.0

# Note: This is a distroless image, no shell or package manager
# Healthcheck will be done externally from Docker host

# Copy configuration file
COPY oauth2-proxy.cfg /etc/oauth2-proxy.cfg

# Expose port
EXPOSE 4180 9090

# Run OAuth2 Proxy with config file
ENTRYPOINT ["/bin/oauth2-proxy", "--config=/etc/oauth2-proxy.cfg"]
