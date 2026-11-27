package company.context

import rego.v1

default allow := false

# Helpers (Identiques à avant)
is_office if { input.context.location == "office" }
is_vpn if { input.context.location == "vpn" }

is_business_hours if { input.context.is_business_hours }

is_contractor if { "role_contractor" in input.user.roles }
is_employee if { "role_employee" in input.user.roles }
is_executive if { "role_executive" in input.user.roles }
is_it_admin if { "role_it_admin" in input.user.roles }

# ============================================================================
# Règles de contexte PERSONNEL HR (Dossiers RH personnels)
# ============================================================================
# GDPR: Les utilisateurs peuvent accéder à leur dossier HR personnel
# (<username>/files/HR/) sans restriction de temps/lieu
# Le département HR (dept_hr) peut accéder à tous les dossiers HR personnels
# ----------------------------------------------------------------------------

# Accès au dossier HR personnel : Utilisateur accède à SON propre dossier
allow if {
    input.resource.name == "personal-hr"
    input.resource.target_hr_user == input.user.username
}

# Accès au dossier HR personnel : Département HR accède à n'importe quel dossier
allow if {
    input.resource.name == "personal-hr"
    "dept_hr" in input.user.groups
}

# ============================================================================
# Règles de contexte MAILU (Email)
# ============================================================================
# Contractors : Office uniquement + Business Hours
# Employees : Office ou VPN + Business Hours
# Executives : Pas de restriction
# ----------------------------------------------------------------------------

# (Tout le temps, partout)
allow if {
    input.resource.name == "mailu"
}

# ============================================================================
# Règles de contexte FLASK (Email legacy, Admin...)
# ============================================================================
# Sans ces regles, authz peut dire oui mais allow = authz AND context vaut
# faux: les ressources Flask etaient refusees en permanence.
# ----------------------------------------------------------------------------

# Fichier RH personnel: a tout moment, de n'importe ou
# Enonce: "Any employee can access his own HR file at any time"
allow if {
    input.resource.name == "hr-file"
}

# Email: a tout moment, de n'importe ou
# Enonce: "Emails are available at any time from anywhere"
allow if {
    input.resource.name == "email"
}

# --- Fichiers de departement ---
# Enonce: "during business hours, either from the company offices, or through
# a VPN". Les contractors sont limites au bureau (politique interne, plus
# stricte que l'enonce qui ne tranche pas).

# Contractors : bureau uniquement + heures ouvrees
allow if {
    input.resource.name == "dept-file"
    is_contractor
    is_office
    is_business_hours
}

# Employees : bureau ou VPN + heures ouvrees
allow if {
    input.resource.name == "dept-file"
    is_employee
    input.context.location in ["office", "vpn"]
    is_business_hours
}

# Executives : aucune restriction
# Enonce: "Executives can access any document of any department at any time"
allow if {
    input.resource.name == "dept-file"
    is_executive
}

# --- Politiques de controle d'acces ---
# Enonce: les IT administrators "can modify authentication and access control
# policies". Meme posture que la ressource it-admin de Nextcloud.

# IT admins : bureau ou VPN, jamais depuis l'exterieur
allow if {
    input.resource.name == "ac-policy"
    is_it_admin
    input.context.location in ["office", "vpn"]
}

# CEO : aucune restriction
allow if {
    input.resource.name == "ac-policy"
    "role_ceo" in input.user.roles
}

# ============================================================================
# Règles de contexte KIBANA (journaux de securite)
# ============================================================================
# Bureau ou VPN uniquement, jamais depuis l'exterieur: les journaux de securite
# concentrent l'information la plus sensible du systeme. Pas de restriction
# horaire en revanche, un incident ne se produit pas qu'aux heures ouvrees.
# ----------------------------------------------------------------------------

allow if {
    input.resource.name == "audit-logs"
    input.context.location in ["office", "vpn"]
}

# ============================================================================
# Règles de contexte NEXTCLOUD (General vs Sensitive)
# ============================================================================

# ----------------------------------------------------------------------------
# 1. Dossiers DEPARTMENT ROOT (ex: /IT/, /HR/)
# Mêmes règles contextuelles que dept-general
# ----------------------------------------------------------------------------

# Contractors : Office Only + Business Hours
allow if {
    input.resource.name == "dept-root"
    is_contractor
    is_office
    is_business_hours
}

# Employees : Office OU VPN + Business Hours
allow if {
    input.resource.name == "dept-root"
    is_employee
    input.context.location in ["office", "vpn"]
    is_business_hours
}

# Executives : Pas de restriction (Tout le temps, partout)
allow if {
    input.resource.name == "dept-root"
    is_executive
}

# ----------------------------------------------------------------------------
# 2. Dossiers GENERAL (ex: IT_General)
# ----------------------------------------------------------------------------

# Contractors : Office Only + Business Hours
allow if {
    input.resource.name == "dept-general"
    is_contractor
    is_office
    is_business_hours
}

# Employees : Office OU VPN + Business Hours
allow if {
    input.resource.name == "dept-general"
    is_employee
    input.context.location in ["office", "vpn"]
    is_business_hours
}

# Executives : Pas de restriction (Tout le temps, partout)
allow if {
    input.resource.name == "dept-general"
    is_executive
}

# ----------------------------------------------------------------------------
# 2. Dossiers SENSITIVE (ex: IT_Sensitive)
# Note : Pas besoin de règle pour Contractor ici, car bloqué par Authz (RBAC)
# ----------------------------------------------------------------------------

# Employees : Office OU VPN + Business Hours
allow if {
    input.resource.name == "dept-sensitive"
    is_employee
    input.context.location in ["office", "vpn"]
    is_business_hours
}

# Executives : Pas de restriction
allow if {
    input.resource.name == "dept-sensitive"
    is_executive
}

# ----------------------------------------------------------------------------
# 2b. Dossier IT_Admin (Politiques d'accès sensibles)
# Accès strictement restreint aux IT Admins depuis Office/VPN uniquement
# ----------------------------------------------------------------------------

# IT Admins : Office OU VPN uniquement (pas d'accès externe)
allow if {
    input.resource.name == "it-admin"
    is_it_admin
    input.context.location in ["office", "vpn"]
}

# CEO : aucune restriction, comme pour ac-policy cote Flask
allow if {
    input.resource.name == "it-admin"
    "role_ceo" in input.user.roles
}

# ----------------------------------------------------------------------------
# 3. Nextcloud Root (Dashboard, interface générale)
# ----------------------------------------------------------------------------
# Accès à la page d'accueil / dashboard Nextcloud sans restriction
# Les restrictions de contexte s'appliquent aux dossiers (dept-root, dept-general, etc.)
allow if {
    input.resource.name == "nextcloud"
}