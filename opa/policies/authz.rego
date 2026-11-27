package company.authz

import rego.v1

default allow := false

# ============================================================================
# Helpers
# ============================================================================

has_any_role(required_roles) if {
    some role in required_roles
    role in input.user.roles
}

is_contractor if { "role_contractor" in input.user.roles }
is_employee if { "role_employee" in input.user.roles }
is_executive if { "role_executive" in input.user.roles } # Le nouveau rôle global

# Vérifie si le département de l'utilisateur correspond au dossier demandé
# On compare en minuscules pour éviter les problèmes de casse
# user.department peut être "accountancy" et target_department peut être "Accountancy"
is_same_department if {
    lower(input.user.department) == lower(input.resource.target_department)
}

# ============================================================================
# MAILU - Email Access
# ============================================================================
# Tous les utilisateurs authentifies (employees, contractors, executives)
# peuvent acceder au webmail. Les comptes suspendus sont bloques.
# ----------------------------------------------------------------------------

allow if {
    input.resource.name == "mailu"
    has_any_role(["role_employee", "role_contractor", "role_executive"])
}

# ============================================================================
# FLASK LEGACY (Email, Admin policies)
# ============================================================================

# Email (Flask legacy)
allow if {
    input.resource.name == "email"
    input.user.suspended != "true"
    has_any_role(["role_employee", "role_contractor", "role_executive"])
}

# ----------------------------------------------------------------------------
# Fichier RH personnel (enonce: "Any employee can access his own HR file")
# Pas de controle 'suspended': un employe suspendu conserve l'acces a ses
# propres donnees personnelles (droit d'acces RGPD). Pendant du personal-hr
# Nextcloud.
# ----------------------------------------------------------------------------
allow if {
    input.resource.name == "hr-file"
    has_any_role(["role_employee", "role_contractor", "role_executive"])
}

# Le departement RH consulte les dossiers de tous les employes
allow if {
    input.resource.name == "hr-file"
    "dept_hr" in input.user.groups
}

# ----------------------------------------------------------------------------
# Fichiers de departement (enonce: "all files of its own department")
# Pendant Flask de dept-root / dept-general.
# ----------------------------------------------------------------------------
allow if {
    input.resource.name == "dept-file"
    is_same_department
    input.user.suspended != "true"
    has_any_role(["role_employee", "role_contractor"])
}

# Executives: tous les departements (enonce: "any document of any department")
allow if {
    input.resource.name == "dept-file"
    is_executive
}

# AC Policy - Admin policies (IT admins et CEO uniquement)
allow if {
    input.resource.name == "ac-policy"
    has_any_role(["role_it_admin", "role_ceo"])
}

# IT Admin folder - Advanced OPA policies
# Meme population que la ressource ac-policy cote Flask: les administrateurs IT
# operent les politiques, le CEO dispose d'un acces de derniere instance.
allow if {
    input.resource.name == "it-admin"
    has_any_role(["role_it_admin", "role_ceo"])
}

# ============================================================================
# KIBANA - Consultation des journaux de securite
# ============================================================================
# Separation des devoirs (enonce section 3). Seul role_auditor entre ici:
#   - un administrateur IT modifie les politiques mais ne lit pas les journaux
#   - un auditeur lit les journaux mais n'administre rien
#   - meme le CEO n'y accede pas: c'est le sens meme de la separation
# Un acces aux journaux devient ainsi un evenement authentifie et journalise.
# ----------------------------------------------------------------------------

allow if {
    input.resource.name == "audit-logs"
    input.user.suspended != "true"
    has_any_role(["role_auditor"])
}

deny_reason["auditor_role_required"] if {
    input.resource.name == "audit-logs"
    not has_any_role(["role_auditor"])
}

# ============================================================================
# NEXTCLOUD - ARCHITECTURE SÉPARÉE
# ============================================================================

# ----------------------------------------------------------------------------
# 2. Dossiers DEPARTMENT ROOT (ex: /IT/, /HR/)
# Accès : Employees du Dept + Contractors du Dept + TOUS les Executives
# Même logique que dept-general mais pour le dossier racine
# ----------------------------------------------------------------------------

# Cas A : Employés et Contractors du bon département
allow if {
    input.resource.name == "dept-root"
    input.user.suspended != "true"
    is_same_department
    has_any_role(["role_employee", "role_contractor"])
}

# Cas B : Executives (accès à tous les départements)
allow if {
    input.resource.name == "dept-root"
    input.user.suspended != "true"
    is_executive
}

# ----------------------------------------------------------------------------
# 3. Dossiers GENERAL (ex: IT_General)
# Accès : Employees du Dept + Contractors du Dept + TOUS les Executives
# ----------------------------------------------------------------------------

# Cas A : Employés et Contractors du bon département
allow if {
    input.resource.name == "dept-general"
    input.user.suspended != "true"
    is_same_department
    has_any_role(["role_employee", "role_contractor"])
}

# Cas B : Executives
allow if {
    input.resource.name == "dept-general"
    input.user.suspended != "true"
    is_executive
}

# ----------------------------------------------------------------------------
# 3. Dossiers SENSITIVE (ex: IT_Sensitive)
# Accès : Employees du Dept + TOUS les Executives (Contractors INTERDITS)
# ----------------------------------------------------------------------------

# Cas A : Employés du bon département (PAS les contractors)
allow if {
    input.resource.name == "dept-sensitive"
    input.user.suspended != "true"
    is_same_department
    is_employee
    not is_contractor # Redondant si les rôles sont distincts, mais sécurité sup.
}

# Cas B : Executives
allow if {
    input.resource.name == "dept-sensitive"
    input.user.suspended != "true"
    is_executive
}

# ----------------------------------------------------------------------------
# 4. Dossiers HR Personnels (GDPR - <username>/files/HR/)
# Accès : Utilisateur à son propre dossier + dept_hr peut voir tous les dossiers
# ----------------------------------------------------------------------------

# Cas A : Utilisateur accède à SON propre dossier
allow if {
    input.resource.name == "personal-hr"
    input.resource.target_hr_user == input.user.username
    has_any_role(["role_employee", "role_contractor", "role_executive"])
}

# Cas B : Département HR peut accéder à tous les dossiers personnels
allow if {
    input.resource.name == "personal-hr"
    "dept_hr" in input.user.groups
}

# ----------------------------------------------------------------------------
# 6. Nextcloud Root / Dashboard
# ----------------------------------------------------------------------------
allow if {
    input.resource.name == "nextcloud"
    input.user.suspended != "true"
    has_any_role(["role_employee", "role_contractor", "role_executive"])
}

# ============================================================================
# Deny Reasons (Mise à jour)
# ============================================================================

deny_reason["contractors_blocked_from_sensitive"] if {
    input.resource.name == "dept-sensitive"
    input.user.suspended != "true"
    is_contractor
    not is_executive
}

deny_reason["wrong_department"] if {
    input.resource.name in ["dept-root", "dept-general", "dept-sensitive"]
    not is_same_department
    not is_executive
}

deny_reason["wrong_personal_hr_folder"] if {
    input.resource.name == "personal-hr"
    input.resource.target_hr_user != input.user.username
    not "dept_hr" in input.user.groups
}

deny_reason["it_admin_access_required"] if {
    input.resource.name == "it-admin"
    not has_any_role(["role_it_admin"])
}

deny_reason["account_suspended"] if {
    input.user.suspended == "true"
}
