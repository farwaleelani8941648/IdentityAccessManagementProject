
# Identity & Access Management Platform

### Identity Aware Proxy | Context-Aware Authorization | Security Monitoring

![Keycloak](https://img.shields.io/badge/Keycloak-26.1.3-4D4D4D?style=for-the-badge&logo=keycloak&logoColor=white)
![OAuth2](https://img.shields.io/badge/OAuth_2.0-Authentication-2563EB?style=for-the-badge)
![OpenID Connect](https://img.shields.io/badge/OpenID_Connect-Identity-F97316?style=for-the-badge)
![OPA](https://img.shields.io/badge/Open_Policy_Agent-Authorization-7B42BC?style=for-the-badge)
![Python](https://img.shields.io/badge/Python-Flask-3776AB?style=for-the-badge&logo=python&logoColor=white)
![Nginx](https://img.shields.io/badge/Nginx-Reverse_Proxy-009639?style=for-the-badge&logo=nginx&logoColor=white)
![Docker](https://img.shields.io/badge/Docker-Compose-2496ED?style=for-the-badge&logo=docker&logoColor=white)
![WireGuard](https://img.shields.io/badge/WireGuard-VPN-88171A?style=for-the-badge&logo=wireguard&logoColor=white)
![Elastic Stack](https://img.shields.io/badge/Elastic_Stack-Monitoring-005571?style=for-the-badge&logo=elastic&logoColor=white)
![WebAuthn](https://img.shields.io/badge/WebAuthn-Passwordless_Authentication-16A34A?style=for-the-badge)
![Security](https://img.shields.io/badge/Domain-Identity_%26_Access_Management-DC2626?style=for-the-badge)
![Collaboration](https://img.shields.io/badge/Development-Team_Project-6366F1?style=for-the-badge)

---

## Table of Contents

- [Project Overview](#project-overview)
- [Project Objectives](#project-objectives)
- [Key Features](#key-features)
- [Team Collaboration](#team-collaboration)
- [Technology Stack](#technology-stack)
- [System Architecture](#system-architecture)
- [Authentication and Identity Management](#authentication-and-identity-management)
- [Authorization and Access Control](#authorization-and-access-control)
- [Context-Aware Security](#context-aware-security)
- [Identity Lifecycle Management](#identity-lifecycle-management)
- [Integrated Applications](#integrated-applications)
- [VPN and Network Security](#vpn-and-network-security)
- [Security Monitoring and Accountability](#security-monitoring-and-accountability)
- [Audit Log Integrity](#audit-log-integrity)
- [Privacy and Data Protection](#privacy-and-data-protection)
- [Project Structure](#project-structure)
- [Installation and Getting Started](#installation-and-getting-started)
- [Environment Configuration](#environment-configuration)
- [Service Endpoints](#service-endpoints)
- [Demonstration Accounts](#demonstration-accounts)
- [Functional Testing](#functional-testing)
- [Infrastructure Management](#infrastructure-management)
- [Troubleshooting](#troubleshooting)
- [Known Limitations](#known-limitations)
- [Future Improvements](#future-improvements)
- [Technical Skills Demonstrated](#technical-skills-demonstrated)
- [Security Disclaimer](#security-disclaimer)
- [Acknowledgments](#acknowledgments)
- [License](#license)

---

## Project Overview

The Identity & Access Management Platform is a containerized cybersecurity infrastructure designed to demonstrate centralized identity management, fine-grained authorization, context-aware access control, secure application integration, and security accountability within a simulated enterprise environment.

The platform represents a fictional organization operating under the internal domain:

```text
company.local
```

It implements an **Identity Aware Proxy (IAP)** architecture that separates authentication and authorization responsibilities from protected business applications.

Authentication is managed through Keycloak and OAuth2 Proxy using OAuth 2.0 and OpenID Connect, while authorization decisions are delegated to Open Policy Agent (OPA).

Access decisions combine:

- User identity.
- Assigned roles.
- Department membership.
- Resource ownership.
- Resource sensitivity.
- Account status.
- Network location.
- Working hours.
- Contextual security policies.

The infrastructure integrates a Flask demonstration application, Nextcloud file management, Mailu email services, WireGuard VPN connectivity, and centralized security monitoring through the Elastic Stack.

The project demonstrates how multiple security technologies can be combined into a unified identity-centric architecture using Docker Compose.

---

## Project Objectives

The primary objectives of this project are to:

- Implement centralized identity and access management.
- Provide Single Sign-On across multiple applications.
- Support passwordless authentication and multi-factor authentication.
- Separate authentication, authorization, and policy enforcement.
- Combine role-based and attribute-based access control.
- Enforce context-aware security policies.
- Manage employee identity lifecycle transitions.
- Prevent unauthorized cross-department access.
- Protect sensitive organizational resources.
- Detect and reject location spoofing attempts.
- Integrate secure remote access through a VPN.
- Implement centralized security event collection.
- Protect audit logs against unauthorized modification.
- Apply privacy-oriented log minimization.
- Demonstrate separation of duties.
- Automate infrastructure deployment and functional testing.

---

## Key Features

| Feature | Description |
|---|---|
| Centralized Identity Management | Keycloak manages identities, roles, groups, authentication flows, and account attributes. |
| Single Sign-On | OAuth2 Proxy integrates protected applications with centralized OpenID Connect authentication. |
| Identity Aware Proxy | Authentication and authorization are enforced before requests reach protected applications. |
| Passwordless Authentication | WebAuthn-based authentication is available for supported user profiles. |
| Multi-Factor Authentication | WebAuthn and TOTP are configured for privileged identities and security auditors. |
| Role-Based Access Control | Access permissions depend on organizational roles, departments, and responsibilities. |
| Attribute-Based Access Control | Authorization incorporates network location, time, resource sensitivity, and account status. |
| JWT Verification | OPA verifies RS256 signatures, token issuer, and expiration using Keycloak's JWKS. |
| Default-Deny Authorization | Requests are rejected unless applicable access policies permit them. |
| VPN Integration | WireGuard provides remote network connectivity and VPN-specific access context. |
| Location Spoofing Protection | Nginx derives location from the observed network source instead of trusting client-supplied location headers. |
| Identity Lifecycle Management | Demonstrates onboarding, termination, suspension, password changes, and account restoration. |
| File Access Management | Nextcloud provides department resources and personal HR folders. |
| Email Integration | Mailu provides an integrated messaging environment. |
| Security Monitoring | Filebeat, Logstash, Elasticsearch, and Kibana provide centralized log processing and visualization. |
| Audit Integrity | HMAC-SHA256 signatures and hash chaining support tamper detection. |
| Log Privacy | Tokens, session identifiers, email addresses, and SQL values receive privacy-oriented processing. |
| Separation of Duties | Administrative and security auditing responsibilities are separated through authorization policies. |
| Automated Deployment | Bash scripts automate infrastructure initialization and service startup. |
| Functional Testing | Automated scenarios exercise authentication, authorization, and identity lifecycle behavior. |

---

## Team Collaboration

This platform was developed as a collaborative team project combining multiple areas of cybersecurity, software development, identity engineering, and infrastructure management.

The implementation brings together work involving:

- Identity provider configuration.
- Authentication flow design.
- Access control policy development.
- Reverse proxy integration.
- Python backend development.
- Containerized infrastructure.
- Enterprise application integration.
- VPN and network configuration.
- Security event processing.
- Audit log integrity.
- Infrastructure automation.
- Functional security testing.
- Technical documentation.

The repository presents the collective implementation and architecture of the project.

It does not imply exclusive authorship or individual ownership of every component.

---

## Technology Stack

### Identity and Authentication

| Technology | Purpose |
|---|---|
| Keycloak 26.1.3 | Identity provider, identity lifecycle, user federation model, roles, groups, and authentication flows |
| OAuth 2.0 | Authorization framework used in the identity integration |
| OpenID Connect | Identity and authentication protocol |
| OAuth2 Proxy | Authentication gateway and SSO session handling |
| WebAuthn | Passwordless public-key authentication |
| TOTP | Time-based one-time password authentication |
| JWT | Identity and authorization token representation |
| JWKS | Distribution of public token-verification keys |
| RS256 | JWT signature verification algorithm |

### Authorization and Policy Management

| Technology | Purpose |
|---|---|
| Open Policy Agent | Centralized policy decision engine |
| Rego | Declarative access control policy language |
| RBAC | Role-Based Access Control |
| ABAC | Attribute-Based Access Control |
| Nginx | Policy enforcement and reverse proxy |
| Python Flask | Authorization request adapter and demonstration application |

### Applications and Networking

| Technology | Purpose |
|---|---|
| Nextcloud | Organizational file management and collaboration |
| Mailu | Containerized email infrastructure |
| WireGuard | VPN connectivity |
| CoreDNS | VPN-related DNS resolution |
| HTTPS/TLS | Encrypted client connections |
| OpenSSL | Local certificate generation |

### Security Monitoring and Cryptography

| Technology | Purpose |
|---|---|
| Elasticsearch | Centralized log indexing and search |
| Logstash | Log transformation, enrichment, masking, and signing |
| Filebeat | Log collection and forwarding |
| Kibana | Security dashboards and audit visualization |
| HMAC-SHA256 | Keyed audit log integrity verification |
| SHA-256 | Hash chaining and identifier hashing |
| Python | Automated audit integrity monitoring |

### Infrastructure and Automation

| Technology | Purpose |
|---|---|
| Docker | Containerized application execution |
| Docker Compose | Multi-service infrastructure orchestration |
| Bash | Deployment and testing automation |
| YAML | Infrastructure configuration |
| JSON / NDJSON | Identity configuration and monitoring objects |
| Git | Source code version control |

---

## System Architecture

### Identity Aware Proxy Pattern

The platform follows an Identity Aware Proxy architecture in which protected applications rely on a centralized security layer rather than independently implementing the entire authentication and authorization workflow.

The architecture separates four major responsibilities:

| Security Responsibility | Component |
|---|---|
| Identity Provider (IdP) | Keycloak |
| Authentication Gateway | OAuth2 Proxy |
| Policy Enforcement Point (PEP) | Nginx |
| Policy Decision Point (PDP) | Open Policy Agent |

Flask middleware acts as an integration adapter between Nginx and the OPA decision API.

### High-Level Architecture

```mermaid
flowchart TD
    USER["Users and Employees"]
    VPN["WireGuard VPN"]
    DNS["CoreDNS"]

    USER -->|HTTPS| NGINX["Nginx Identity Aware Proxy"]
    USER -->|Remote Access| VPN
    VPN --> NGINX
    VPN --> DNS

    NGINX -->|Authentication Request| OAUTH["OAuth2 Proxy"]
    OAUTH <-->|OpenID Connect| KC["Keycloak Identity Provider"]

    NGINX --> INTERNAL["Internal Nginx Authorization Layer"]
    INTERNAL -->|Authorization Request| FLASK["Flask OPA Adapter"]
    FLASK --> OPA["Open Policy Agent"]

    KC -->|JWKS| OPA

    RBAC["RBAC Policies"] --> OPA
    ABAC["ABAC Policies"] --> OPA

    OPA -->|Allow or Deny| FLASK
    FLASK --> INTERNAL

    INTERNAL -->|Authorized Request| APP["Flask Application"]
    INTERNAL -->|Authorized Request| NC["Nextcloud"]
    INTERNAL -->|Authorized Request| MAIL["Mailu"]
    INTERNAL -->|Authorized Auditor| KIBANA["Kibana"]
```

### Architectural Principles

The implementation follows several security-oriented architectural principles:

- Centralized identity management.
- Separation of authentication and authorization.
- Declarative access control policies.
- Explicit policy enforcement.
- Default-deny decisions.
- Context-aware authorization.
- Least privilege.
- Separation of duties.
- Defense in depth.
- Centralized security accountability.

These principles describe the design objectives of the platform rather than a formal security certification.

---

## Authentication and Identity Management

### Centralized Identity Provider

Keycloak serves as the central identity provider for the simulated enterprise.

The configured realm manages:

- User accounts.
- Organizational roles.
- Department groups.
- OpenID Connect clients.
- Authentication flows.
- User attributes.
- Account status.
- Required authentication actions.
- Token claims.
- Public token-verification keys.

The realm configuration is located at:

```text
keycloak/import/realm-company.json
```

This configuration provides a reproducible identity environment for local deployment and testing.

### Single Sign-On

OAuth2 Proxy integrates the applications with Keycloak.

The authentication gateway is responsible for:

- Redirecting unauthenticated users to Keycloak.
- Handling the OpenID Connect authentication workflow.
- Maintaining authentication sessions.
- Forwarding verified identity information.
- Providing access tokens to the authorization layer.
- Supporting centralized application access.

### Authentication Workflow

```mermaid
sequenceDiagram
    actor User
    participant Nginx
    participant Proxy as OAuth2 Proxy
    participant Keycloak
    participant Adapter as Flask Adapter
    participant OPA
    participant App as Protected Application

    User->>Nginx: Request protected resource
    Nginx->>Proxy: Check authentication session

    alt Authentication required
        Proxy-->>User: Redirect to identity provider
        User->>Keycloak: Complete authentication
        Keycloak-->>Proxy: OIDC authentication result
    end

    Proxy-->>Nginx: Verified identity and access token
    Nginx->>Adapter: Request authorization
    Adapter->>OPA: Evaluate identity and context

    alt Access permitted
        OPA-->>Adapter: Allow
        Adapter-->>Nginx: HTTP 200
        Nginx->>App: Forward request
        App-->>User: Protected resource
    else Access denied
        OPA-->>Adapter: Deny
        Adapter-->>Nginx: HTTP 403
        Nginx-->>User: Access denied
    end
```

### Passwordless Authentication

WebAuthn is configured to provide public-key-based authentication.

The authentication model supports different requirements depending on the user's assigned profile.

| User Profile | Authentication Configuration |
|---|---|
| Standard employee | WebAuthn or password |
| External contractor | Password |
| Student or trainee | Password |
| Executive | WebAuthn passwordless and TOTP |
| Security auditor | WebAuthn passwordless and TOTP |

Privileged users must complete their configured authentication enrollment actions before normal access.

### Multi-Factor Authentication

Privileged authentication configurations combine:

- WebAuthn authentication.
- TOTP verification.

This demonstrates stronger authentication requirements for identities with elevated privileges.

### JWT Security

OPA verifies access tokens before making authorization decisions.

The verification process includes:

- RS256 signature verification.
- Token issuer verification.
- Token expiration verification.
- Extraction of relevant identity claims.

Keycloak's public verification keys are retrieved through its JWKS endpoint.

The configured internal Keycloak address is:

```text
http://keycloak:8080
```

The JWKS response is cached for one hour.

This reduces repeated network requests while allowing the policy engine to retrieve signing keys dynamically.

Modified tokens that fail verification are rejected with an authorization denial reason such as:

```text
invalid_token
```

The implementation demonstrates why decoding a JWT without verifying its signature is insufficient for authorization.

---

## Authorization and Access Control

### Hybrid RBAC and ABAC Model

The platform combines two complementary authorization mechanisms.

#### Role-Based Access Control (RBAC)

RBAC determines what actions a user may perform based on organizational roles and responsibilities.

Relevant authorization attributes include:

- Assigned roles.
- Department membership.
- Resource ownership.
- Resource classification.
- Administrative privileges.

#### Attribute-Based Access Control (ABAC)

ABAC evaluates additional contextual attributes, including:

- Network location.
- Current time.
- Working day.
- Account suspension status.
- Resource sensitivity.
- Requested operation.

A valid identity alone does not guarantee access to every resource.

### Policy Decision Architecture

```mermaid
flowchart TD
    REQUEST["Incoming Authorization Request"]
    TOKEN["JWT Verification"]
    IDENTITY["Identity and Role Extraction"]
    CONTEXT["Context and Resource Extraction"]
    RBAC["Evaluate RBAC"]
    ABAC["Evaluate ABAC"]
    DECISION{"Both Policies Allow?"}
    ALLOW["Allow Access"]
    DENY["Deny Access"]

    REQUEST --> TOKEN
    TOKEN -->|Valid| IDENTITY
    TOKEN -->|Invalid| DENY

    IDENTITY --> CONTEXT
    CONTEXT --> RBAC
    CONTEXT --> ABAC

    RBAC --> DECISION
    ABAC --> DECISION

    DECISION -->|Yes| ALLOW
    DECISION -->|No| DENY
```

### Default-Deny Policy

The final authorization model combines role-based and contextual decisions.

A simplified representation of the policy is:

```rego
default allow := false

allow if {
    authz_allow
    context_allow
}
```

Access is denied unless the required authorization conditions are satisfied.

### Rego Policy Organization

The policy implementation is located in:

```text
opa/policies/
```

| Policy File | Responsibility |
|---|---|
| `main.rego` | Token verification, identity extraction, resource detection, context construction, and decision orchestration |
| `authz.rego` | Roles, departments, resource ownership, and authorization rules |
| `context.rego` | Contextual restrictions involving location, time, and access conditions |
| `mask.rego` | Removal of sensitive information from OPA decision logs |

### Authorization Decision Endpoint

The primary policy decision endpoint is:

```text
/v1/data/company/main/decision
```

It evaluates the complete authorization request rather than relying exclusively on isolated policy inputs.

The decision response includes information such as:

```text
allow
authz_allow
context_allow
deny_reasons
```

This supports both access enforcement and authorization troubleshooting.

### Organizational Roles

| Role | Responsibility |
|---|---|
| `employee` | Standard departmental access |
| `contractor` | Restricted external collaborator access |
| `student` | Pre-employment or trainee identity without protected access permissions |
| `executive` | Elevated organizational access privileges |
| `ceo` | Executive leadership profile |
| `it_admin` | IT administration and access policy management |
| `auditor` | Authorized security log consultation |

### Department-Based Access

The simulated organization includes departments such as:

- Information Technology.
- Human Resources.
- Accounting.
- Executive Management.
- Security Audit.

Department membership is represented through Keycloak groups.

Examples include:

```text
dept_it
dept_hr
dept_executives
```

Users belong to a single departmental group used by the authorization policies to determine their organizational context.

Department leaders retain their operational department membership while receiving additional executive privileges.

### Access Control Matrix

The following table summarizes the documented authorization model.

| Resource | Authorized Access | Contextual Restrictions |
|---|---|---|
| Department resources | Employees of the corresponding department | Office or VPN during working hours |
| Sensitive department resources | Authorized employees and executives | Employee access requires office or VPN and working hours |
| Non-sensitive department resources | Eligible contractors | Office-only access |
| Sensitive resources | Contractors denied | Not applicable |
| Cross-department resources | Generally restricted to authorized executives | Resource-specific policies apply |
| IT administration resources | Users with the required IT administration privileges | Office or VPN; external access denied |
| Personal HR folders | Resource owner and authorized HR personnel | Documented exception to time and location restrictions |
| Messaging services | Eligible authenticated identities | Generally available independently of time and location |
| Security audit logs | Security auditors only | Office or VPN; no working-hour restriction |

Resource-specific restrictions remain applicable even when a user holds executive privileges.

In particular, executive status does not automatically grant access to security audit logs.

---

## Context-Aware Security

### Network Location Classification

The platform distinguishes three network contexts:

| Location | Description |
|---|---|
| `office` | Simulated internal office access |
| `vpn` | Access through the WireGuard network |
| `external` | Access outside the recognized office and VPN contexts |

Nginx derives the location from the observed source IP address.

The demonstration configuration uses:

| Network Address | Classification |
|---|---|
| `172.18.0.1` | Office |
| `172.18.0.2` | WireGuard VPN container |
| `10.13.13.0/24` | WireGuard client network |
| Other sources | External |

These addresses belong to the local demonstration topology and are not intended as universal enterprise network settings.

### Location Detection

The location classification follows the configured Nginx mapping.

```nginx
map $remote_addr $client_location {
    default        "external";
    ~^10\.13\.13\. "vpn";
    172.18.0.2     "vpn";
    172.18.0.1     "office";
}
```

### Location Spoofing Protection

The implementation does not rely on an arbitrary location header supplied by the client.

Instead, the location is derived at the reverse proxy and forwarded as a trusted contextual attribute within the intended proxy architecture.

For example, supplying a false location header should not override the observed network classification.

The automated tests include scenarios designed to verify this behavior.

This protection depends on correct network isolation and on preventing unauthorized direct access to downstream services.

### Time-Based Authorization

Standard working hours are configured as:

| Attribute | Configuration |
|---|---|
| Working days | Monday to Friday |
| Start time | 08:00 |
| End time | 18:00 |
| Time offset | UTC+1 |

Ordinary employee access to protected department resources is evaluated against these restrictions.

Executive and resource-specific exceptions are defined in the authorization policies.

### Time Simulation

The development environment includes a test mechanism using:

```text
X-Test-Time
```

This allows automated scenarios to simulate working and non-working hours.

When simulated time is used, the decision context identifies its source as:

```text
SIMULATED_HEADER
```

This mechanism is intended exclusively for functional testing and must not be trusted in a production deployment.

---

## Identity Lifecycle Management

Identity and Access Management involves more than initial user authentication.

The platform demonstrates how access permissions evolve throughout an individual's organizational lifecycle.

```mermaid
flowchart TD
    STUDENT["Student or Pre-Employment Identity"]
    EMPLOYEE["Active Employee"]
    CHANGE["Role or Department Change"]
    SUSPENDED["Temporarily Suspended"]
    RESTORED["Access Restored"]
    TERMINATED["Account Disabled"]

    STUDENT -->|Onboarding| EMPLOYEE
    EMPLOYEE -->|Organizational Change| CHANGE
    CHANGE --> EMPLOYEE
    EMPLOYEE -->|Temporary Leave| SUSPENDED
    SUSPENDED -->|Return| RESTORED
    RESTORED --> EMPLOYEE
    EMPLOYEE -->|Termination| TERMINATED
```

### Onboarding

The onboarding scenario demonstrates the transition from a restricted trainee identity to an active employee.

The process involves:

- Assigning the employee role.
- Configuring department membership.
- Updating the relevant identity attributes.
- Granting access according to organizational policies.

### Role and Department Changes

Changes to Keycloak roles and groups influence authorization decisions.

This allows the same centralized identity to receive different access privileges as organizational responsibilities change.

### Temporary Suspension

The suspension scenario demonstrates temporary removal of ordinary organizational privileges.

The corresponding policies restrict protected business resources while retaining documented exceptions, such as access to a user's own HR records where authentication remains available.

### Account Termination

The termination scenario demonstrates:

- Disabling an employee account.
- Preventing subsequent authentication.
- Removing normal organizational access.

Production-grade immediate revocation of existing sessions and access tokens requires additional lifecycle controls.

### Password Changes

The functional scenarios also demonstrate authentication failure handling and password modification.

---

## Integrated Applications

### Flask Demonstration Application

The Flask application provides a demonstration interface for the identity and authorization infrastructure.

It is located in:

```text
flask/
```

The primary components are:

| File | Responsibility |
|---|---|
| `app.py` | Demonstration application |
| `middleware_opa.py` | Authorization request adapter |
| `requirements.txt` | Python dependencies |
| `Dockerfile` | Container build configuration |

The Flask middleware transforms request information into the JSON structure expected by OPA.

The authorization decision itself remains the responsibility of the policy engine.

### Nginx Authentication and Authorization Layers

Nginx uses a two-stage proxy architecture.

The external server:

- Receives HTTPS requests.
- Determines the network location.
- Requests authentication through OAuth2 Proxy.
- Captures the verified identity and access token.
- Forwards the request to the internal authorization layer.

The internal server:

- Receives identity and contextual information.
- Requests an authorization decision.
- Allows or rejects access according to OPA.
- Routes authorized requests to the protected application.

The documented internal server ports are:

```text
8080
8082
8083
```

The two-stage design accommodates the use of Nginx authentication subrequests for both authentication and authorization.

### Nextcloud Integration

Nextcloud provides the simulated organization's file management environment.

The integration demonstrates:

- Centralized identity integration.
- Department-specific file resources.
- Sensitive and non-sensitive directories.
- Personal HR folders.
- Group-based resource sharing.
- Organizational access restrictions.
- Automated provisioning.
- Group synchronization.

The provisioning scripts are located in:

```text
scripts/nextcloud/
```

### Personal HR Resources

Each employee's personal HR directory represents an organizational personnel record.

The demonstration data models categories such as:

- Employee identification.
- Current position.
- Department history.
- Performance evaluations.
- Administrative incidents.
- Data access rights.

The resources are designed to demonstrate ownership-based authorization and privacy-oriented access policies.

All personnel records used in the demonstration should be fictional.

The implemented access exception is inspired by personal data access rights. It does not establish legal compliance with the GDPR.

### Mailu Integration

Mailu provides the project's messaging environment.

The integration demonstrates email services within the centralized identity and access management infrastructure.

The configuration includes:

- Mail service orchestration.
- Reverse proxy routing.
- Identity integration.
- Application configuration overrides.

Local mail configuration and generated credentials must not be published.

### Kibana Integration

Kibana provides centralized security monitoring and audit visualization.

Access to the protected Kibana endpoint is governed by the same authentication and authorization architecture as the other applications.

The audit resource is restricted to authorized security auditors.

---

## VPN and Network Security

### WireGuard VPN

WireGuard provides secure remote network connectivity to the demonstration infrastructure.

The configured client network is:

```text
10.13.13.0/24
```

VPN connectivity enables the policy engine to distinguish eligible remote access from external access.

### VPN Configuration

Generated client configurations are stored locally under:

```text
wireguard/config/peer_*/
```

Depending on the generated configuration, this directory may contain:

- Client configuration files.
- VPN private keys.
- Connection parameters.
- Enrollment QR codes.

These files are intentionally excluded from version control.

They must never be published in a public repository.

### CoreDNS

CoreDNS supports DNS resolution within the VPN environment.

Its configuration is located at:

```text
wireguard/coredns/Corefile
```

### Network-Oriented Authorization

The access control model distinguishes:

- Office-connected users.
- VPN-connected users.
- External network users.

The VPN provides an additional network context rather than replacing identity verification or resource authorization.

A connected VPN user must still satisfy the applicable identity and access policies.

### TLS Protection

Nginx handles HTTPS connections for the local application domains.

The project includes a certificate generation script:

```text
nginx/generate-certs.sh
```

The local demonstration uses self-signed TLS certificates.

Generated private keys and certificates are excluded from version control.

Production deployment would require appropriately trusted certificates and strict certificate verification.

---

## Security Monitoring and Accountability

The infrastructure includes centralized security event collection using the Elastic Stack.

### Logging Architecture

```mermaid
flowchart TD
    KC["Keycloak Events"]
    NGINX["Nginx Access Logs"]
    OAUTH["OAuth2 Proxy Logs"]
    OPA["OPA Decision Logs"]
    VPN["WireGuard Logs"]
    NC["Nextcloud Logs"]

    KC --> FB["Filebeat"]
    NGINX --> FB
    OAUTH --> FB
    OPA --> FB
    VPN --> FB
    NC --> FB

    FB --> LS["Logstash"]

    LS --> MASK["Sensitive Data Masking"]
    MASK --> SIGN["HMAC Signing and Hash Chaining"]
    SIGN --> ES["Elasticsearch"]

    ES --> KB["Kibana Dashboards"]
    ES --> MON["HMAC Integrity Monitor"]

    MON --> VERIFY["Integrity Verification"]
    KB --> AUDITOR["Authorized Security Auditor"]
```

### Filebeat

Filebeat collects security and application logs from containers and configured log sources.

Its responsibilities include:

- Log collection.
- Event forwarding.
- Service-specific log identification.

### Logstash

Logstash processes incoming security events.

Processing responsibilities include:

- Parsing.
- Field extraction.
- Event normalization.
- Context enrichment.
- Sensitive data masking.
- Cryptographic signing.
- Hash chaining.

### Elasticsearch

Elasticsearch indexes processed security events for querying and analysis.

The indexed data supports investigation of:

- Authentication activity.
- Authorization decisions.
- Access denials.
- Resource access.
- Network context.
- VPN activity.
- Audit integrity events.

### Kibana Dashboards

The repository includes monitoring dashboards and saved objects for areas such as:

- Authentication events.
- User login activity.
- IAM security monitoring.
- Nextcloud file access.
- WireGuard VPN monitoring.
- Security alerts.

Dashboard definitions are located in:

```text
elk/kibana/dashboards/
```

Additional saved objects are available in:

```text
elk/kibana/saved-objects/
```

### Authorization Decision Logs

OPA generates structured decision logs.

The collected information includes:

| Field | Description |
|---|---|
| Decision identifier | Identifies a specific authorization decision |
| User identity | Identity associated with the request |
| Resource | Requested organizational resource |
| URI | Requested application path |
| HTTP method | Requested operation |
| Location | Evaluated network context |
| Decision | Access permitted or denied |
| Denial reasons | Explanation for a rejected request |

The logging pipeline exposes searchable fields such as:

```text
decision_allow
decision_user
decision_resource
decision_location
```

Authorization denials are assigned a medium alert classification in the documented pipeline.

---

## Audit Log Integrity

### HMAC-SHA256 Signing

Security events are signed using HMAC-SHA256.

The documented process consists of:

1. Selecting the relevant security event fields.
2. Serializing the fields into canonical JSON.
3. Calculating an HMAC-SHA256 value using a shared secret key.
4. Associating the resulting authentication code with the event.

Conceptually:

```text
signature = HMAC-SHA256(secret_key, canonical_payload)
```

This allows an integrity verifier possessing the appropriate key to detect unauthorized modifications to signed event data.

### Hash Chaining

Security events are also linked through a hash chain.

Each entry incorporates information from the preceding entry.

```text
hash_n = SHA256(payload_n || hash_n-1)
```

A conceptual representation is:

```mermaid
flowchart LR
    E1["Security Event 1"] --> H1["Hash 1"]
    E2["Security Event 2"] --> H2["Hash 2"]
    E3["Security Event 3"] --> H3["Hash 3"]
    E4["Security Event 4"] --> H4["Hash 4"]

    H1 --> H2
    H2 --> H3
    H3 --> H4
```

The mechanism supports detection of:

- Unauthorized modifications.
- Invalid authentication codes.
- Missing intermediate entries.
- Broken hash chain continuity.

It does not, by itself, guarantee detection of every possible log deletion or replacement scenario.

### Automated Integrity Verification

The HMAC monitoring component is located at:

```text
elk/monitor-hmac.py
```

The documented monitoring interval is:

```text
60 seconds
```

The monitor periodically verifies the stored security logs and their integrity information.

### Signing Key Management

The HMAC key must remain consistent with the events that were signed using it.

Replacing the key without maintaining the historical verification material can prevent verification of existing audit logs.

A production implementation should use:

- Protected signing keys.
- Controlled key rotation.
- Historical key identifiers.
- Secure key storage.
- Persistent chain checkpoints.
- Independent integrity verification.

HMAC provides integrity and shared-key authenticity guarantees. It is not equivalent to asymmetric digital signatures or cryptographic non-repudiation.

---

## Privacy and Data Protection

### Sensitive Data Masking

The logging architecture implements privacy-oriented data minimization before events are indexed.

The processing includes:

- Removal of access tokens.
- Removal of refresh tokens.
- Masking of bearer credentials.
- Partial masking of email addresses.
- Hashing of session identifiers.
- Neutralization of sensitive SQL query values.

### OPA Decision Log Masking

OPA decision inputs can contain sensitive authorization headers.

The policy located at:

```text
opa/policies/mask.rego
```

removes designated sensitive information before decision logs are forwarded.

This reduces unnecessary exposure of authentication tokens within the monitoring infrastructure.

### Separation of Duties

The project separates security administration from security auditing.

| Organizational Profile | Administration | Security Audit Access |
|---|---|---|
| IT administrator | Authorized administrative operations | Denied unless separately authorized as an auditor |
| Security auditor | Not granted system administration by the auditor role | Authorized under the relevant network conditions |
| Executive | Executive resource permissions | No automatic audit access |
| Standard employee | Restricted departmental operations | Denied |

The purpose is to prevent elevated organizational roles from automatically gaining unrestricted access to security accountability records.

The protected audit interface is available through:

```text
https://kibana.company.local
```

The intended architecture places audit access behind OAuth2 Proxy and OPA.

A separate development-only direct Kibana endpoint remains a known limitation.

### Privacy Considerations

The platform demonstrates technical concepts associated with:

- Data minimization.
- Least privilege.
- Resource ownership.
- Restricted personnel data access.
- Privacy-aware monitoring.
- Security accountability.

These mechanisms are educational and demonstrative. They do not constitute a formal GDPR compliance assessment.

---

## Project Structure

```text
IdentityAccessManagementProject/
│
├── .env.example
├── .gitattributes
├── .gitignore
├── README.md
├── bootstrap.sh
├── docker-compose.yml
├── test.sh
│
├── keycloak/
│   ├── Dockerfile
│   └── import/
│       └── realm-company.json
│
├── oauth2-proxy/
│   ├── Dockerfile
│   ├── README.md
│   ├── generate-cookie-secret.py
│   ├── oauth2-proxy.cfg
│   └── templates/
│       └── error.html
│
├── opa/
│   ├── config.yaml
│   └── policies/
│       ├── authz.rego
│       ├── context.rego
│       ├── main.rego
│       └── mask.rego
│
├── nginx/
│   ├── nginx.conf
│   ├── generate-certs.sh
│   ├── certs/
│   │   └── openssl.cnf
│   ├── conf.d/
│   │   ├── company.conf
│   │   ├── kibana.conf
│   │   ├── mailu.conf
│   │   └── nextcloud.conf
│   └── includes/
│       ├── auth-capture.conf
│       ├── logout-redirect.conf
│       ├── oauth2-auth-location.conf
│       ├── oauth2-endpoints.conf
│       ├── opa-check.conf
│       ├── proxy-headers-context.conf
│       ├── proxy-headers-identity.conf
│       ├── proxy-headers-standard.conf
│       └── ssl-params.conf
│
├── flask/
│   ├── Dockerfile
│   ├── app.py
│   ├── middleware_opa.py
│   └── requirements.txt
│
├── nextcloud/
│   ├── logging.config.php
│   ├── security-headers.conf
│   └── servername.conf
│
├── mailu/
│   └── overrides/
│       ├── buffers.conf
│       └── rspamd/
│           └── .gitkeep
│
├── wireguard/
│   └── coredns/
│       └── Corefile
│
├── elk/
│   ├── elasticsearch/
│   │   ├── config/
│   │   │   └── elasticsearch.yml
│   │   └── watcher-verify-all-logs.json
│   ├── filebeat/
│   │   └── config/
│   │       └── filebeat.yml
│   ├── logstash/
│   │   ├── config/
│   │   │   └── logstash.yml
│   │   └── pipeline/
│   │       └── beats-input.conf
│   ├── kibana/
│   │   ├── config/
│   │   ├── dashboards/
│   │   ├── saved-objects/
│   │   └── import scripts and documentation
│   ├── monitor-hmac.py
│   ├── query-logs.py
│   └── queries-api-examples.sh
│
├── scripts/
│   └── nextcloud/
│       ├── bootstrap.sh
│       └── sync-groups.sh
│
└── tests/
    ├── lib.sh
    ├── run_tests.sh
    ├── test_alice.sh
    ├── test_bob.sh
    ├── test_charlie.sh
    ├── test_david.sh
    ├── test_erin.sh
    ├── test_frank.sh
    ├── test_gideon.sh
    ├── test_helene.sh
    └── test_location.sh
```

Generated credentials, private keys, local environment configurations, runtime data, and private documentation are excluded from this source structure.

---

## Installation and Getting Started

### Prerequisites

Before running the project, ensure the following tools are available:

| Requirement | Purpose |
|---|---|
| Docker Engine or Docker Desktop | Running containers |
| Docker Compose | Multi-service orchestration |
| Git | Repository cloning |
| Bash | Deployment and testing scripts |
| OpenSSL | Local TLS certificate generation |
| Python | Bootstrap validation and utility scripts |
| Administrator privileges | Updating the operating system hosts file |

For Windows users, Git Bash or a suitably configured WSL environment is recommended for executing Bash scripts.

Docker must be accessible from the selected shell environment.

### 1. Clone the Repository

Copy the repository's HTTPS clone URL from GitHub.

```bash
git clone <repository-url> IdentityAccessManagementProject
```

Navigate into the project directory:

```bash
cd IdentityAccessManagementProject
```

### 2. Configure Local Domain Resolution

The platform uses five local application domains.

Add the following entries to your operating system hosts file:

```text
127.0.0.1 keycloak.company.local
127.0.0.1 app.company.local
127.0.0.1 files.company.local
127.0.0.1 mail.company.local
127.0.0.1 kibana.company.local
```

#### Linux and macOS

Edit:

```text
/etc/hosts
```

For example:

```bash
sudo nano /etc/hosts
```

#### Windows

Open a text editor with administrator privileges and edit:

```text
C:\Windows\System32\drivers\etc\hosts
```

Save the required entries before deploying the infrastructure.

The bootstrap script verifies local domain resolution but does not automatically modify the hosts file.

### 3. Prepare the Environment Configuration

Create a local environment file from the provided template:

```bash
cp .env.example .env
```

Review the local configuration before starting the services.

The bootstrap script can also create this file from the example when it is missing.

### 4. Prepare the Local Mailu Configuration

The actual Mailu environment configuration is intentionally excluded from Git.

The expected local configuration path is:

```text
mailu/mailu.env
```

Restore or prepare a suitable local Mailu configuration before deploying the complete infrastructure.

A sanitized example configuration should be supplied for reproducible deployment from a fresh clone.

Do not store actual mail credentials, private keys, or sensitive account information in Git.

### 5. Deploy the Infrastructure

From a Bash environment, execute:

```bash
bash bootstrap.sh
```

Alternatively, on a system where the script has executable permissions:

```bash
./bootstrap.sh
```

### Bootstrap Workflow

The automated deployment performs the following documented operations:

1. Checks Docker, Docker Compose, OpenSSL, and Python.
2. Creates or validates the local environment configuration.
3. Validates the expected environment variables.
4. Checks consistency between configured OIDC client secrets and the Keycloak realm.
5. Generates local TLS certificates when required.
6. Verifies local domain resolution.
7. Builds and starts Docker services.
8. Waits for the required services to become available.
9. Waits for Nextcloud provisioning to complete.

The bootstrap script is designed to support repeated deployment without unnecessarily regenerating existing certificates and configuration values.

### Bootstrap Options

| Command | Description |
|---|---|
| `./bootstrap.sh` | Deploy the complete infrastructure |
| `./bootstrap.sh --clean` | Remove the existing deployment and volumes, then redeploy |
| `./bootstrap.sh --no-wait` | Deploy without blocking on service availability checks |
| `./bootstrap.sh --help` | Display available options |

> **Warning:** The `--clean` option removes persistent Docker volumes and may permanently delete application data, mailboxes, files, and indexed security events.

### 6. Verify Service Availability

```bash
docker compose ps
```

Inspect startup logs:

```bash
docker compose logs -f
```

The original infrastructure is documented as containing 21 containers.

The exact running service count depends on the active configuration and successful initialization.

---

## Environment Configuration

The project includes:

```text
.env.example
```

This file documents the environment configuration expected by the bootstrap process.

Configuration categories include:

- OIDC client credentials.
- OAuth2 Proxy session configuration.
- Application and service configuration.
- Audit log signing configuration.
- Infrastructure credentials.

The bootstrap process validates the expected environment values.

### OIDC Client Secret Consistency

OIDC client secrets configured in the environment must correspond to the client configuration in the Keycloak realm.

Inconsistent values may cause authentication failures.

The relevant files include:

```text
.env.example
.env
keycloak/import/realm-company.json
oauth2-proxy/oauth2-proxy.cfg
```

Review the relationship between these files before changing the local demonstration configuration.

### HMAC Signing Configuration

The documented audit signing variable is:

```text
HMAC_SECRET_KEY
```

The value must remain consistent with the relevant signed logs.

Do not publish an active signing key.

### Secret Management

The original demonstration environment uses reproducible configuration values.

These values must be treated as public or disposable demonstration credentials rather than confidential production secrets.

For a real deployment:

- Generate unique credentials.
- Use environment-specific configuration.
- Store secrets outside the source repository.
- Rotate credentials through controlled procedures.
- Restrict access to signing keys.
- Preserve historical audit verification material.
- Avoid embedding credentials in realm exports.

The `.gitignore` configuration excludes common sensitive local files, but it does not automatically remove secrets embedded inside tracked source files.

---

## Service Endpoints

### Protected Application Interfaces

| Service | Local URL |
|---|---|
| Keycloak | https://keycloak.company.local |
| Flask demonstration application | https://app.company.local |
| Nextcloud | https://files.company.local |
| Mailu | https://mail.company.local |
| Kibana | https://kibana.company.local |

These URLs belong to the local demonstration environment and are not publicly hosted application endpoints.

### Development and Diagnostic Endpoints

| Service | Local Endpoint |
|---|---|
| OPA API | http://localhost:8181 |
| Direct Kibana interface | http://localhost:5601 |
| Application context diagnostics | https://app.company.local/debug/context |

The direct service endpoints are intended for local development and troubleshooting.

Some of these endpoints bypass the intended Identity Aware Proxy security boundary.

They must not be exposed publicly.

### TLS Certificate Notice

The demonstration infrastructure uses self-signed certificates.

Browsers may report that the certificate is not trusted.

For local testing, verify the generated certificate and configure trust appropriately for the isolated development environment.

Do not globally disable TLS verification.

---

## Demonstration Accounts

The platform includes fictional organizational identities for functional testing and access control demonstrations.

The following account identifiers are test personas rather than project contributors.

| Test Account | Department | Roles | Organizational Profile |
|---|---|---|---|
| `iris` | Executive Management | `ceo`, `executive` | Executive leadership |
| `charlie` | IT | `executive`, `it_admin` | IT department leadership |
| `hugo` | HR | `executive`, `employee` | HR department leadership |
| `nadia` | Accounting | `executive`, `employee` | Accounting department leadership |
| `alice` | Accounting | `employee` | Standard employee |
| `bob` | IT | `employee` | Standard employee |
| `david` | HR | `contractor` | External contractor |
| `erin` | IT | `employee` | Standard employee |
| `frank` | IT | `student` | Pre-employment identity |
| `gideon` | Accounting | `employee` | Employee lifecycle scenario |
| `helene` | HR | `employee` | Temporary suspension scenario |
| `oscar` | Audit | `auditor`, `employee` | Security auditor |

Demonstration passwords and administrative credentials are not reproduced in this README.

Configure or inspect the local demonstration realm for the credentials required to execute the test scenarios.

Never reuse demonstration credentials in a real environment.

---

## Functional Testing

The project includes automated functional tests designed to evaluate identity management and access control behavior.

The infrastructure must be running before executing the tests.

### Run All Primary Scenarios

```bash
./test.sh --all
```

### Run an Individual Scenario

```bash
./test.sh --test alice
```

### List Available Scenarios

```bash
./test.sh --list
```

### Display Test Help

```bash
./test.sh --help
```

### Test Scenario Coverage

| Scenario | Security Objective | Expected Behavior |
|---|---|---|
| `alice` | Time-based and ownership-based access | Department access during working hours, denial outside working hours, and personal HR resource access |
| `bob` | Network context and location spoofing | Reject false location declarations and permit eligible VPN access |
| `charlie` | Executive and IT administrative authorization | Evaluate cross-department access and administrative permissions |
| `david` | Resource sensitivity | Permit eligible non-sensitive resources and deny sensitive resources |
| `erin` | Authentication lifecycle | Demonstrate failed authentication and password modification |
| `frank` | Employee onboarding | Transition a restricted identity into an authorized employee |
| `gideon` | Employee termination | Disable the identity and demonstrate loss of normal access |
| `helene` | Temporary suspension | Restrict ordinary privileges during suspension and restore access after return |

An additional scenario named `location` evaluates network location detection.

```bash
./test.sh --test location
```

### Test Architecture

The tests use the configured OAuth2 Proxy client to obtain access tokens containing the identity attributes required by the authorization model.

Relevant claims include:

```text
realm_roles
groups
suspended
```

The tests evaluate the primary policy decision endpoint:

```text
/v1/data/company/main/decision
```

This exercises the integrated decision logic involving:

- JWT processing.
- Identity extraction.
- Resource classification.
- Context construction.
- Role-based authorization.
- Attribute-based authorization.

### Network Context Testing

The network-related scenarios generate requests from different positions within the local container topology.

The observed location classification is checked against the Nginx access logs.

The location spoofing scenario also evaluates whether client-provided location headers can improperly override the derived network context.

### Authentication Testing Considerations

Certain privileged accounts have required WebAuthn and TOTP enrollment actions.

These requirements can prevent password-based token acquisition before enrollment is completed.

The automated test runner temporarily adjusts relevant authentication actions for isolated functional testing and attempts to restore their original configuration afterward.

These test adjustments are not part of a production authentication workflow.

### Test State Restoration

The test scripts use cleanup mechanisms to restore modified account information.

Depending on the scenario, this includes:

- Passwords.
- Roles.
- Account attributes.
- Authentication requirements.

Cleanup behavior is implemented using Bash exit traps.

Run tests only against the isolated demonstration environment.

### Test Results

The repository contains automated functional test implementations.

Actual pass or fail results depend on the deployed environment and must be obtained by executing the test suite.

The presence of automated tests does not establish that every security control has been independently validated.

---

## Infrastructure Management

### Check Service Status

```bash
docker compose ps
```

### Display Infrastructure Logs

```bash
docker compose logs -f
```

### Inspect OAuth2 Proxy Logs

```bash
docker compose logs -f oauth2-proxy
```

Useful for investigating authentication sessions and OpenID Connect integration.

### Inspect Flask Logs

```bash
docker compose logs -f flask
```

Useful for investigating authorization requests and decision results.

### Inspect Keycloak Logs

```bash
docker compose logs -f keycloak
```

Useful for diagnosing realm imports and authentication configuration.

### List OPA Policies

```bash
curl -s http://localhost:8181/v1/policies | python -m json.tool
```

This development endpoint provides information about the policies loaded by OPA.

### Inspect Authorization Decisions

The primary decision endpoint is:

```text
http://localhost:8181/v1/data/company/main/decision
```

Diagnostic requests should use valid tokens containing the required identity claims and a correctly structured request context.

The automated test helpers provide examples of the expected authentication and authorization workflow.

Avoid copying active access tokens into documentation or shared terminal logs.

### Validate Rego Policies

```bash
docker run --rm \
  -v "$(pwd)/opa/policies:/policies:ro" \
  openpolicyagent/opa:1.19.1 \
  check --strict /policies
```

### Restart OPA

```bash
docker compose restart opa
```

OPA is configured for policy watching.

However, file change notifications may not reliably propagate through Docker Desktop bind mounts on Windows.

Restarting OPA after policy modifications provides an explicit reload procedure.

### Reimport the Keycloak Realm

```bash
docker compose up -d --force-recreate keycloak
```

> **Warning:** The documented Keycloak configuration does not use a persistent identity database volume. Recreating the container may reset runtime identity changes and regenerate signing keys.

Use this operation only when resetting the demonstration realm is intended.

### Rebuild the Flask Application

```bash
docker compose up -d --build flask
```

### Validate Nginx Configuration

```bash
docker compose exec nginx nginx -t
```

### Reload Nginx

```bash
docker compose exec nginx nginx -s reload
```

### Stop the Infrastructure

```bash
docker compose down
```

### Remove Infrastructure and Persistent Volumes

```bash
docker compose down -v
```

> **Warning:** Removing volumes may permanently delete Nextcloud files, mailboxes, Elasticsearch indexes, and other persistent application data.

---

## Troubleshooting

### Application Connection Refused

Possible causes:

- Local domain mappings are missing.
- Nginx has not started.
- Required services are still initializing.
- A required port is unavailable.

Check:

```bash
docker compose ps
```

Verify the operating system hosts file and inspect the service logs.

### Authentication Redirect Loop

Possible causes:

- Incorrect OIDC endpoint configuration.
- Keycloak is unavailable.
- Client secret mismatch.
- Incorrect redirect configuration.
- Invalid authentication session settings.

Inspect:

```bash
docker compose logs oauth2-proxy
```

Internal container communication must use the appropriate internal service endpoints.

### OPA Denies All Requests

Possible causes:

- Missing access token.
- Invalid JWT signature.
- Expired token.
- Incorrect token issuer.
- Missing required claims.
- Unavailable JWKS.
- Restrictive policy conditions.

Review the OAuth2 Proxy configuration, including:

```text
pass_access_token
set_xauthrequest
```

Inspect the policy decision response and the Flask authorization logs.

### Keycloak Fails to Start

Validate the realm JSON syntax:

```bash
python -m json.tool keycloak/import/realm-company.json
```

Then inspect:

```bash
docker compose logs keycloak
```

JSON syntax validation does not guarantee that the realm configuration is semantically valid.

### WebAuthn Authentication Fails

Verify:

- HTTPS connectivity.
- Browser support.
- Certificate trust.
- Correct relying party identifier.
- Correct Keycloak domain.
- Completion of required authentication enrollment.

Use the configured Keycloak HTTPS domain rather than an unrelated development endpoint.

### Policy Changes Are Not Applied

Restart OPA:

```bash
docker compose restart opa
```

This is particularly relevant when developing with Docker Desktop on Windows.

### Functional Tests Fail During Authentication

Check whether the test identity has mandatory WebAuthn or TOTP enrollment requirements.

The automated runner includes functionality for temporarily adjusting required actions within the isolated test environment.

### Mailu Configuration Is Missing

The actual local Mailu environment file is excluded from Git.

Restore a suitable local configuration at:

```text
mailu/mailu.env
```

Verify its compatibility with the Compose configuration before starting the complete infrastructure.

### Audit Integrity Verification Fails

Possible causes include:

- A changed HMAC signing key.
- Modified security event data.
- Missing intermediate log entries.
- A broken hash chain.
- Restart-related chain state loss.
- Inconsistent log serialization.

Inspect the Logstash pipeline and the HMAC monitoring component.

---

## Known Limitations

This platform is a functional cybersecurity demonstration rather than a production-certified enterprise IAM solution.

The following limitations are documented to communicate its actual security boundaries.

| Limitation | Impact | Recommended Improvement |
|---|---|---|
| Development service ports are exposed | Direct service access can bypass centralized enforcement | Restrict public access to the intended reverse proxy |
| Direct Kibana endpoint | Port 5601 bypasses the intended SSO and authorization layer | Remove direct access or enforce equivalent controls |
| Client-controlled test time header | Time-based policies can be influenced through the testing mechanism | Disable test time simulation in production |
| Self-signed TLS certificates | Local certificate trust and verification limitations | Use trusted certificates and strict verification |
| Insecure TLS verification settings | Weakens endpoint identity verification in affected connections | Remove insecure verification options |
| Demonstration credentials | Public or predictable credentials are unsuitable for production | Generate unique environment-specific credentials |
| Credentials in realm configuration | Static exports may expose sensitive configuration | Use external secret injection and sanitized templates |
| Non-persistent Keycloak configuration | Container recreation may reset identities and signing keys | Introduce a persistent identity database |
| JWKS dependency | Authorization may fail when verification keys are unavailable | Improve resilient key retrieval and lifecycle management |
| Fixed network classification | Authorization depends on the demonstration network topology | Introduce robust trusted network and proxy configuration |
| Fixed UTC+1 time offset | Does not provide a complete timezone and daylight-saving model | Introduce timezone-aware policy evaluation |
| HMAC chain restart behavior | Logstash restarts can reset chain continuity | Persist signed chain checkpoints |
| Shared-key audit signatures | HMAC alone does not provide non-repudiation | Add independently verifiable asymmetric signatures where required |
| Proxy-based Kibana identity | Kibana does not independently receive the complete user identity | Strengthen per-user audit attribution and native integration |
| Local Mailu environment excluded | A fresh clone may require additional configuration | Provide a sanitized configuration template |
| Test-based security validation | Functional scenarios do not replace independent security assessment | Introduce comprehensive automated and manual security testing |

The fail-closed behavior associated with unavailable token verification keys is intentional: authorization should not succeed when the identity cannot be verified.

---

## Future Improvements

Potential improvements include:

### Identity and Authentication

- Persistent Keycloak database integration.
- Enhanced session lifecycle management.
- Immediate session and token revocation strategies.
- Stronger authentication enrollment workflows.
- Recovery mechanisms for privileged identities.
- Controlled signing key rotation.

### Authorization

- Expanded Rego policy unit testing.
- Policy regression testing.
- Version-controlled policy deployment.
- More granular resource classification.
- Improved timezone-aware access policies.
- Additional account lifecycle authorization checks.

### Infrastructure Security

- Production-grade TLS certificate management.
- Stronger network segmentation.
- Removal of direct development service exposure.
- Container runtime hardening.
- Resource limits and health checks.
- Improved backup and recovery procedures.
- High-availability deployment architecture.

### Secret Management

- External secret management integration.
- Automated secret generation.
- Secure environment-specific configuration.
- Secret rotation procedures.
- Automated repository secret scanning.

### Security Monitoring

- Persistent audit hash chain checkpoints.
- Independent audit verification.
- Improved security alert workflows.
- Enhanced log retention controls.
- Tamper-resistant external log storage.
- More detailed security incident correlation.

### DevSecOps

- Continuous Integration and Continuous Deployment.
- Automated infrastructure validation.
- Container vulnerability scanning.
- Software dependency scanning.
- Static application security testing.
- Automated Rego policy validation.
- Security configuration linting.
- Reproducible deployment verification.

These items describe potential enhancements and are not presented as already implemented features.

---

## Technical Skills Demonstrated

### Identity and Access Management

- Centralized identity architecture.
- Identity provider configuration.
- Single Sign-On integration.
- OAuth 2.0 and OpenID Connect.
- JWT processing and signature verification.
- JWKS-based key retrieval.
- Passwordless authentication.
- Multi-factor authentication.
- Identity lifecycle management.
- Role and group management.

### Authorization Engineering

- Role-Based Access Control.
- Attribute-Based Access Control.
- Policy as code.
- Declarative authorization using Rego.
- Context-aware security policies.
- Resource ownership verification.
- Department-based authorization.
- Default-deny access decisions.
- Separation of duties.
- Policy enforcement architecture.

### Application Security

- Identity Aware Proxy architecture.
- Reverse proxy security.
- Authentication gateway integration.
- Trusted identity header handling.
- Authorization middleware development.
- Network context validation.
- Resource-level access restrictions.
- Location spoofing prevention within the intended topology.
- Privacy-aware data processing.

### Cryptography and Accountability

- HMAC-SHA256.
- SHA-256 hash chaining.
- RS256 signature verification.
- Audit integrity monitoring.
- Sensitive data masking.
- TLS certificate generation.
- Cryptographic key management considerations.

### Backend Development

- Python.
- Flask.
- HTTP integration.
- JSON processing.
- Middleware development.
- API-based policy integration.
- Structured logging.

### Networking and Infrastructure

- Nginx reverse proxy.
- WireGuard VPN.
- CoreDNS.
- HTTPS/TLS.
- Docker networking.
- Docker Compose orchestration.
- Multi-service integration.
- Network-based access control.

### Security Monitoring

- Elasticsearch.
- Logstash.
- Filebeat.
- Kibana.
- Centralized security logging.
- Structured security event processing.
- Security dashboards.
- Audit event analysis.
- Log integrity verification.

### DevOps and Testing

- Bash scripting.
- Automated infrastructure deployment.
- Functional security testing.
- Container-based development.
- Identity lifecycle test automation.
- Infrastructure configuration management.
- Git version control.
- Collaborative software development.

---

## Security Disclaimer

This repository contains a demonstration Identity and Access Management infrastructure developed to explore cybersecurity architecture, authorization engineering, identity integration, and security accountability.

The environment uses fictional organizational identities and local application domains.

It must not be deployed directly as a production enterprise identity management solution without appropriate security hardening.

Before any real-world deployment:

- Replace demonstration credentials.
- Protect private keys and signing secrets.
- Remove development-only access mechanisms.
- Enforce network isolation.
- Configure trusted TLS certificates.
- Disable test authorization overrides.
- Review all authorization policies.
- Perform independent security testing.
- Establish appropriate backup and recovery processes.
- Evaluate applicable regulatory requirements.

No claim of production readiness, formal security certification, guaranteed attack prevention, or regulatory compliance is made.

---

## Acknowledgments

This platform was created through collaborative team development.

The repository demonstrates the integration of identity management, application security, declarative authorization, networking, infrastructure automation, cryptography, and centralized security monitoring.

The implementation builds upon the capabilities of established open-source technologies, including:

- Keycloak.
- OAuth2 Proxy.
- Open Policy Agent.
- Nginx.
- Flask.
- WireGuard.
- CoreDNS.
- Nextcloud.
- Mailu.
- Docker.
- Elasticsearch.
- Logstash.
- Filebeat.
- Kibana.

Each third-party component remains subject to its respective licensing terms.

---

## License

This repository contains collaboratively developed project source code and configurations.

No additional open-source license is granted through this README.

Any reuse, redistribution, or public publication of the collaborative source code is subject to the applicable permissions and licensing terms.

Third-party software components retain their respective licenses.

---

<div align="center">

### Identity & Access Management Platform

**Centralized Identity · Context-Aware Authorization · Secure Infrastructure · Security Accountability**

Collaborative Cybersecurity Engineering Project

</div>
