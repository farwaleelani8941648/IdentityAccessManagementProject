from flask import Flask, jsonify, request, render_template_string
import jwt
from jwt import PyJWKClient
import requests
from middleware_opa import middleware_opa_bp

app = Flask(__name__)

# Register OPA Middleware Blueprint (Infrastructure Layer)
app.register_blueprint(middleware_opa_bp)

# OPA Configuration
OPA_URL = "http://opa:8181/v1/data/company/main/decision"

# ============================================================================
# Verification des jetons
# ============================================================================
# Meme source et meme contrat que opa/policies/main.rego: le JWKS est recupere
# sur l'URL INTERNE, car celle qu'annonce la decouverte OIDC est en HTTPS et
# passerait par Nginx avec un certificat auto-signe.
#
# PyJWKClient garde les cles une heure et rafraichit de lui-meme des qu'un
# "kid" inconnu se presente. C'est indispensable ici: Keycloak n'a pas de
# volume et regenere ses cles RSA a chaque recreation, sans quoi tous les
# jetons seraient rejetes jusqu'a l'expiration du cache.
KEYCLOAK_JWKS_URL = "http://keycloak:8080/realms/company/protocol/openid-connect/certs"
EXPECTED_ISSUER = "https://keycloak.company.local/realms/company"

_jwks_client = PyJWKClient(KEYCLOAK_JWKS_URL, cache_keys=True, lifespan=3600)

# ============================================================================
# Helper Functions
# ============================================================================

def check_access_to_resource(uri, method="GET"):
    """
    Vérifie l'accès à une ressource via OPA
    Retourne True si accès autorisé, False sinon
    """
    try:
        # Récupérer le JWT depuis les headers
        access_token = request.headers.get('X-Auth-Request-Access-Token', '')

        if not access_token:
            return False, ["No access token"]

        # Construire le payload pour OPA (même format que Nginx auth_request)
        # OPA attend: authorization: "Bearer <JWT>"
        payload = {
            "input": {
                "http": {
                    "headers": {
                        "authorization": f"Bearer {access_token}",
                        "x-real-ip": request.headers.get('X-Real-IP', request.remote_addr),
                        "x-original-uri": uri,
                        "x-original-method": method,
                        "x-test-time": request.headers.get('X-Test-Time', ''),
                        "x-location": request.headers.get('X-Location', 'unknown')
                    }
                }
            }
        }

        # Appeler OPA
        response = requests.post(OPA_URL, json=payload, timeout=2)

        if response.status_code == 200:
            result = response.json().get('result', {})
            return result.get('allow', False), result.get('deny_reasons', [])
        else:
            return False, ["OPA unreachable"]

    except Exception as e:
        print(f"Error checking access: {e}")
        return False, ["Error checking access"]

def get_user_from_headers():
    """
    Récupère les informations utilisateur depuis les headers injectés par OAuth2 Proxy
    OAuth2 Proxy injecte automatiquement ces headers après authentification
    """
    access_token = request.headers.get('X-Auth-Request-Access-Token', '')

    if not access_token:
        return None

    # Verifier le jeton: signature RS256 contre le JWKS de Keycloak, emetteur
    # et expiration. Nginx garde deja ces routes via auth_request et OPA fait
    # le meme controle avant d'autoriser, mais Flask reste joignable en direct
    # sur le port 5000 publie: sans cette verification, un jeton dont la charge
    # utile a ete reecrite y serait cru sur parole.
    #
    # Pas de contrainte "aud": les jetons de ce realm n'en portent pas.
    try:
        signing_key = _jwks_client.get_signing_key_from_jwt(access_token)
        decoded = jwt.decode(
            access_token,
            signing_key.key,
            algorithms=["RS256"],
            issuer=EXPECTED_ISSUER,
            options={"verify_aud": False},
        )
    except Exception as e:
        # Fail-closed: les appelants repondent 401 quand l'utilisateur est None.
        print(f"Rejected token: {e}")
        return None

    # Helper pour extraire valeur (peut être string ou liste)
    def get_value(key, default="N/A"):
        val = decoded.get(key, default)
        return val[0] if isinstance(val, list) and len(val) > 0 else val

    # Construire les infos utilisateur
    username = decoded.get("username", "Unknown")
    given_name = get_value("given_name", "")
    family_name = get_value("family_name", "")
    # employee_address et non "address": OIDC reserve le claim "address" a un
    # objet JSON structure (Core 5.1.1). Y placer une chaine fait echouer les
    # clients conformes, Mailu le premier.
    address = get_value("employee_address", "N/A")
    name = f"{given_name} {family_name}".strip() or username
    uuid = get_value("preferred_username", "N/A")
    department = "N/A"

    # Departement, extrait du claim "groups".
    # Forme canonique: "dept_<slug>" minuscules sans slash (mapper full.path=false).
    # Meme contrat que opa/policies/main.rego -> user_department.
    DEPT_LABELS = {"it": "IT", "hr": "HR",
                   "accountancy": "Accountancy", "executives": "Executives"}
    groups = decoded.get("groups", [])
    for group in groups:
        if group.startswith("dept_"):
            slug = group[len("dept_"):].lower()
            department = DEPT_LABELS.get(slug, slug.capitalize())
            break

    # Format roles by delete de prefix role_
    realm_roles = decoded.get("realm_roles", [])
    roles = [role.replace("role_", "") for role in realm_roles if role.startswith("role_")]
    roles = [role.capitalize() for role in roles]

    # Type d'employé: le rôle le plus privilégié détermine le type affiché
    # (un utilisateur peut cumuler plusieurs rôles, ex: Charlie = executive + it_admin)
    employee_type = "unknown"
    for candidate in ["role_executive", "role_it_admin", "role_contractor",
                      "role_employee", "role_student"]:
        if candidate in realm_roles:
            employee_type = candidate.replace("role_", "")
            break

    return {
        "username": username,
        "email": decoded.get("email", "No email"),
        "name": name,
        "employee_number": get_value("employee_number", uuid),
        "department": department,
        "employee_address": address,
        "roles": roles,
        "employee_type": employee_type,
        "bank": get_value("bank-account-number", "N/A"),
        "suspended": get_value("suspended", "false"),
        "location": request.headers.get('X-Location', 'unknown'),
        "test_time": request.headers.get('X-Test-Time', '')
    }

# ============================================================================
# Routes
# ============================================================================

@app.route('/')
def home():
    """Page d'accueil - affiche les informations utilisateur et liste des ressources avec accès"""
    user = get_user_from_headers()

    if not user:
        return "❌ No authentication headers found", 401

    # Définir les ressources à vérifier
    resources = [
        {
            "name": "HR Files",
            "description": "Access to Human Resources files (sensitive employee data)",
            "uri": "/files/hr",
            "icon": "📄"
        },
        {
            "name": "Department Files",
            "description": "Access to department-specific files and documents",
            "uri": "/files/department",
            "icon": "📁"
        },
        {
            "name": "Email System",
            "description": "Access to corporate email inbox",
            "uri": "/email",
            "icon": "📧"
        },
        {
            "name": "Admin Policies",
            "description": "Access control policies management (IT admins only)",
            "uri": "/admin/policies",
            "icon": "🔐"
        }
    ]

    # Vérifier l'accès pour chaque ressource
    for resource in resources:
        allowed, deny_reasons = check_access_to_resource(resource['uri'])
        resource['allowed'] = allowed
        resource['deny_reasons'] = deny_reasons

    html = """
    <!DOCTYPE html>
    <html>
    <head>
        <title>Company IAM - Home</title>
        <style>
            body { font-family: Arial, sans-serif; margin: 40px; background: #f5f5f5; }
            .container { max-width: 800px; margin: 0 auto; background: white; padding: 30px; border-radius: 8px; box-shadow: 0 2px 4px rgba(0,0,0,0.1); }
            h1 { color: #333; border-bottom: 2px solid #4CAF50; padding-bottom: 10px; }
            .user-info { background: #f9f9f9; padding: 20px; border-radius: 4px; margin: 20px 0; }
            .user-info h2 { margin-top: 0; color: #4CAF50; }
            .info-row { margin: 10px 0; display: flex; }
            .info-label { font-weight: bold; width: 180px; color: #666; }
            .info-value { color: #333; }
            .badge { display: inline-block; padding: 4px 12px; border-radius: 12px; font-size: 12px; margin-right: 5px; }
            .badge-employee { background: #4CAF50; color: white; }
            .badge-executive { background: #FF9800; color: white; }
            .badge-contractor { background: #2196F3; color: white; }
            .badge-admin { background: #F44336; color: white; }
            .badge-department { background: #9C27B0; color: white; }
            .context { background: #e3f2fd; padding: 15px; border-radius: 4px; margin: 20px 0; }
            .context h3 { margin-top: 0; color: #1976d2; }
            .resources { margin-top: 30px; }
            .resource-item {
                background: #fff;
                border: 1px solid #e0e0e0;
                border-radius: 6px;
                padding: 12px 16px;
                margin: 8px 0;
                transition: all 0.2s ease;
            }
            .resource-item:hover {
                box-shadow: 0 2px 6px rgba(0,0,0,0.08);
                border-color: #ccc;
            }
            .resource-header {
                display: flex;
                justify-content: space-between;
                align-items: center;
            }
            .resource-left {
                display: flex;
                align-items: center;
                flex: 1;
            }
            .resource-icon {
                font-size: 24px;
                margin-right: 12px;
            }
            .resource-info {
                flex: 1;
            }
            .resource-title {
                font-size: 16px;
                font-weight: 600;
                color: #333;
                margin-bottom: 2px;
            }
            .resource-description {
                color: #666;
                font-size: 13px;
            }
            .resource-right {
                display: flex;
                align-items: center;
                gap: 10px;
            }
            .resource-link {
                padding: 8px 20px;
                background: #4CAF50;
                color: white;
                text-decoration: none;
                border-radius: 4px;
                font-size: 14px;
                font-weight: 500;
                transition: background 0.2s;
            }
            .resource-link:hover {
                background: #45a049;
            }
            .info-button {
                position: relative;
                width: 20px;
                height: 20px;
                border-radius: 50%;
                background: transparent;
                color: #F44336;
                border: 2px solid #F44336;
                cursor: pointer;
                font-size: 12px;
                font-weight: bold;
                display: flex;
                align-items: center;
                justify-content: center;
                transition: all 0.2s;
            }
            .info-button:hover {
                background: #ffebee;
                border-color: #d32f2f;
                color: #d32f2f;
            }
            .deny-details {
                display: none;
                margin-top: 8px;
                padding: 10px;
                background: #ffebee;
                border-left: 4px solid #F44336;
                border-radius: 4px;
                font-size: 13px;
                color: #c62828;
            }
            .deny-details.show {
                display: block;
            }
            .deny-details ul {
                margin: 5px 0;
                padding-left: 20px;
            }
            .deny-details li {
                padding: 2px 0;
            }
            .action-buttons {
                margin-top: 30px;
                padding-top: 20px;
                border-top: 1px solid #e0e0e0;
                display: flex;
                gap: 10px;
            }
            .action-btn {
                display: inline-block;
                padding: 10px 20px;
                color: white;
                text-decoration: none;
                border-radius: 4px;
                font-size: 14px;
                font-weight: 500;
                transition: all 0.2s;
            }
            .btn-debug {
                background: #2196F3;
            }
            .btn-debug:hover {
                background: #1976D2;
            }
            .btn-logout {
                background: #757575;
            }
            .btn-logout:hover {
                background: #616161;
            }
        </style>
    </head>
    <body>
        <div class="container">
            <h1>🏢 Company IAM System</h1>

            <div class="user-info">
                <h2>👤 User Information</h2>
                <div class="info-row">
                    <span class="info-label">Name:</span>
                    <span class="info-value">{{ user.name }}</span>
                </div>
                <div class="info-row">
                    <span class="info-label">Username:</span>
                    <span class="info-value">{{ user.username }}</span>
                </div>
                <div class="info-row">
                    <span class="info-label">Email:</span>
                    <span class="info-value">{{ user.email }}</span>
                </div>
                <div class="info-row">
                    <span class="info-label">Employee Number:</span>
                    <span class="info-value">{{ user.employee_number }}</span>
                </div>
                <div class="info-row">
                    <span class="info-label">Employee Address:</span>
                    <span class="info-value">{{ user.employee_address }}</span>
                </div>
                <div class="info-row">
                    <span class="info-label">Bank:</span>
                    <span class="info-value">{{ user.bank }}</span>
                </div>
                <div class="info-row">
                    <span class="info-label">Department:</span>
                    <span class="info-value">{{ user.department }}</span>
                </div>
                <div class="info-row">
                    <span class="info-label">Roles:</span>
                    <span class="info-value">
                        {% for role in user.roles %}
                        <span class="badge badge-{{ 'admin' if 'admin' in role else 'employee' }}">{{ role }}</span>
                        {% endfor %}
                    </span>
                </div>
            </div>

            <div class="context">
                <h3>🌍 Access Context</h3>
                <div class="info-row">
                    <span class="info-label">Location:</span>
                    <span class="info-value">{{ user.location }}</span>
                </div>
                {% if user.test_time %}
                <div class="info-row">
                    <span class="info-label">Test Time:</span>
                    <span class="info-value">{{ user.test_time }}</span>
                </div>
                {% endif %}
            </div>

            <div class="resources">
                <h3>📁 Resource Access Status</h3>
                <p style="color: #666; font-size: 14px;">
                    This list shows all available resources and your current access permissions based on your role, department, location, and time context.
                </p>

                {% for resource in resources %}
                <div class="resource-item">
                    <div class="resource-header">
                        <div class="resource-left">
                            <span class="resource-icon">{{ resource.icon }}</span>
                            <div class="resource-info">
                                <div class="resource-title">{{ resource.name }}</div>
                                <div class="resource-description">{{ resource.description }}</div>
                            </div>
                        </div>
                        <div class="resource-right">
                            {% if resource.allowed %}
                                <a href="{{ resource.uri }}" class="resource-link">Open →</a>
                            {% else %}
                                <div class="info-button" onclick="toggleDetails('resource-{{ loop.index }}')">i</div>
                            {% endif %}
                        </div>
                    </div>
                    {% if not resource.allowed %}
                    <div class="deny-details" id="details-resource-{{ loop.index }}">
                        <strong>Access denied due to:</strong>
                        {% if resource.deny_reasons %}
                        <ul>
                            {% for reason in resource.deny_reasons %}
                            <li>{{ reason.replace('_', ' ').title() }}</li>
                            {% endfor %}
                        </ul>
                        {% else %}
                        <div>No access permissions</div>
                        {% endif %}
                    </div>
                    {% endif %}
                </div>
                {% endfor %}

                <div class="action-buttons">
                    <a href="/debug/context" class="action-btn btn-debug">🔍 Debug Context</a>
                    <a href="/logout" class="action-btn btn-logout">🚪 Logout</a>
                </div>
            </div>
        </div>
        <script>
            function toggleDetails(resourceId) {
                // Trouver les détails par leur ID unique
                const details = document.getElementById('details-' + resourceId);
                if (details) {
                    details.classList.toggle('show');
                }
            }
        </script>
    </body>
    </html>
    """

    return render_template_string(html, user=user, resources=resources)

@app.route('/files/hr')
@app.route('/files/hr/<path:filename>')
def files_hr(filename=None):
    """Route pour les fichiers HR - protégée par OPA (business hours + permissions)"""
    user = get_user_from_headers()

    if not user:
        return "❌ Unauthorized", 401

    return jsonify({
        "message": "HR Files Access",
        "user": user['username'],
        "department": user['department'],
        "employee_type": user['employee_type'],
        "location": user['location'],
        "filename": filename or "index",
        "note": "OPA has authorized this access based on RBAC + ABAC policies"
    })

@app.route('/files/department')
@app.route('/files/department/<path:filename>')
def files_department(filename=None):
    """Route pour les fichiers département - protégée par OPA"""
    user = get_user_from_headers()

    if not user:
        return "❌ Unauthorized", 401

    return jsonify({
        "message": "Department Files Access",
        "user": user['username'],
        "department": user['department'],
        "employee_type": user['employee_type'],
        "location": user['location'],
        "filename": filename or "index",
        "note": "OPA has authorized this access based on department and context"
    })

@app.route('/email')
@app.route('/email/<path:folder>')
def email(folder=None):
    """Route pour les emails - protégée par OPA"""
    user = get_user_from_headers()

    if not user:
        return "❌ Unauthorized", 401

    return jsonify({
        "message": "Email Access",
        "user": user['username'],
        "department": user['department'],
        "folder": folder or "inbox",
        "location": user['location'],
        "note": "OPA has authorized this access"
    })

@app.route('/admin/policies')
def admin_policies():
    """Route admin - protégée par OPA (admin uniquement)"""
    user = get_user_from_headers()

    if not user:
        return "❌ Unauthorized", 401

    return jsonify({
        "message": "Admin Policies Access",
        "user": user['username'],
        "roles": user['roles'],
        "note": "OPA has verified admin privileges"
    })

@app.route('/debug/context')
def debug_context():
    """Route de debug pour voir tous les headers"""
    user = get_user_from_headers()

    headers = {
        'X-Auth-Request-User': request.headers.get('X-Auth-Request-User'),
        'X-Auth-Request-Email': request.headers.get('X-Auth-Request-Email'),
        'X-Auth-Request-Preferred-Username': request.headers.get('X-Auth-Request-Preferred-Username'),
        'X-Location': request.headers.get('X-Location'),
        'X-Test-Time': request.headers.get('X-Test-Time'),
        'X-Real-IP': request.headers.get('X-Real-IP'),
        'X-Forwarded-For': request.headers.get('X-Forwarded-For'),
    }

    return jsonify({
        "message": "Debug Context Information",
        "user_info": user,
        "injected_headers": headers,
        "all_headers": dict(request.headers)
    })

@app.route('/debug/location')
def debug_location():
    """Debug pour tester la détection de location"""
    return jsonify({
        "location": request.headers.get('X-Location', 'unknown'),
        "real_ip": request.headers.get('X-Real-IP', 'unknown'),
        "forwarded_for": request.headers.get('X-Forwarded-For', 'unknown'),
        "test_time": request.headers.get('X-Test-Time', 'not set'),
        "note": "Location is detected by Nginx based on source IP"
    })

# ============================================================================
# Health & Static
# ============================================================================

@app.route('/static/<path:filename>')
def static_files(filename):
    """Route pour les fichiers statiques (non protégée)"""
    return f"Static file: {filename}", 200

# ============================================================================
# Run
# ============================================================================

if __name__ == '__main__':
    app.run(host='0.0.0.0', port=5000, debug=True)
