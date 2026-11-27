#!/bin/bash
# =============================================================================
# Nextcloud Provisioning Bootstrap Script
# =============================================================================
# This script is executed by the nextcloud-provisioning container
# It waits for Nextcloud to be ready and then configures OIDC SSO + Folders
# =============================================================================

set -e

# Configuration from environment variables
NEXTCLOUD_CONTAINER="${NEXTCLOUD_CONTAINER:-nextcloud}"
NEXTCLOUD_OIDC_SECRET="${NEXTCLOUD_OIDC_CLIENT_SECRET:-REPLACE_ME_IN_ENV}"
NC_ADMIN_USER="admin"

echo "=============================================="
echo "Nextcloud Provisioning Bootstrap"
echo "=============================================="
echo "Nextcloud Container: $NEXTCLOUD_CONTAINER"
echo ""

# =============================================================================
# Wait for Nextcloud to be ready
# =============================================================================
echo "[0/7] Waiting for Nextcloud to be ready..."

# Wait for Nextcloud container to respond
MAX_ATTEMPTS=60
ATTEMPT=0
until docker exec -u www-data "$NEXTCLOUD_CONTAINER" php occ status &> /dev/null; do
    ATTEMPT=$((ATTEMPT + 1))
    echo "Waiting for Nextcloud CLI... (attempt $ATTEMPT/$MAX_ATTEMPTS)"

    if [ $ATTEMPT -ge $MAX_ATTEMPTS ]; then
        echo "ERROR: Nextcloud did not become ready in time."
        echo "Last error output:"
        docker exec -u www-data "$NEXTCLOUD_CONTAINER" php occ status
        exit 1
    fi

    sleep 5
done

echo "Nextcloud CLI is ready!"

# Additional wait to ensure PHP-FPM/Apache is fully initialized
echo "Waiting additional 30 seconds for full initialization..."
sleep 30

# =============================================================================
# Check if already configured
# =============================================================================
echo "[1/7] Checking if OIDC is already configured..."

# Check if OIDC provider exists
OIDC_PROVIDERS=$(docker exec -u www-data "$NEXTCLOUD_CONTAINER" php occ user_oidc:providers 2>/dev/null || echo "")

if echo "$OIDC_PROVIDERS" | grep -q "Company SSO"; then
    echo "OIDC already configured. Checking folders..."

    # Check if folders exist
    if docker exec -u www-data "$NEXTCLOUD_CONTAINER" php occ files:scan --path="/$NC_ADMIN_USER/files/Company" &> /dev/null; then
        echo "Folders already configured. Skipping provisioning."
        echo "=============================================="
        echo "Provisioning already complete!"
        echo "=============================================="
        exit 0
    fi
fi

echo "Configuration needed, proceeding with setup..."

# =============================================================================
# PART 1: SSO & OIDC Configuration
# =============================================================================

echo ""
echo "[2/7] Disabling user_saml, Enabling user_oidc..."

# Disable user_saml (if exists)
docker exec -u www-data "$NEXTCLOUD_CONTAINER" php occ app:disable user_saml 2>/dev/null || true

# Enable user_oidc app
docker exec -u www-data "$NEXTCLOUD_CONTAINER" php occ app:enable user_oidc || true

echo "[3/7] Configuring OIDC provider..."

# Validate OIDC secret
if [ "$NEXTCLOUD_OIDC_SECRET" = "REPLACE_ME_IN_ENV" ]; then
    echo "ERROR: NEXTCLOUD_OIDC_CLIENT_SECRET not set in environment"
    exit 1
fi

# Create OIDC provider with all settings in one command
# NOTE: Uses HTTP internal Docker URL (keycloak:8080) for discovery
# The discovery endpoint returns HTTPS URLs that browsers will use via Nginx
docker exec -u www-data "$NEXTCLOUD_CONTAINER" php occ user_oidc:provider "Company SSO" \
  --clientid="nextcloud" \
  --clientsecret="$NEXTCLOUD_OIDC_SECRET" \
  --discoveryuri="http://keycloak:8080/realms/company/.well-known/openid-configuration" \
  --endsessionendpointuri="https://keycloak.company.local/realms/company/protocol/openid-connect/logout" \
  --unique-uid=1 \
  --check-bearer=0 \
  --send-id-token-hint=1 \
  --mapping-uid="preferred_username" \
  --mapping-display-name="name" \
  --mapping-email="email" \
  --mapping-groups="groups" \
  --group-provisioning=0

# Allow multiple user backends (for admin user)
docker exec -u www-data "$NEXTCLOUD_CONTAINER" php occ config:app:set user_oidc allow_multiple_user_back_ends --value="1"

# Auto-redirect to OIDC (enabled - users go directly to SSO)
# Access native login via: https://files.company.local/nativlogin
docker exec -u www-data "$NEXTCLOUD_CONTAINER" php occ config:app:set user_oidc auto_redirect --value="1"

echo "OIDC configuration complete!"

# Disable first run wizard popup
docker exec -u www-data "$NEXTCLOUD_CONTAINER" php occ app:disable firstrunwizard 2>/dev/null || true

# Allow self-signed certificates for OIDC HTTP client (for end_session_endpoint via HTTPS)
docker exec -u www-data "$NEXTCLOUD_CONTAINER" php occ config:system:set user_oidc httpclient.allowselfsigned --value=true --type=boolean

echo "[4/7] Configuring reverse proxy settings..."

# Configure trusted proxies (Nginx container and Docker network)
docker exec -u www-data "$NEXTCLOUD_CONTAINER" php occ config:system:set trusted_proxies 0 --value="172.18.0.13"
docker exec -u www-data "$NEXTCLOUD_CONTAINER" php occ config:system:set trusted_proxies 1 --value="172.18.0.0/16"

# Force HTTPS protocol
docker exec -u www-data "$NEXTCLOUD_CONTAINER" php occ config:system:set overwriteprotocol --value="https"

# Set overwrite host
docker exec -u www-data "$NEXTCLOUD_CONTAINER" php occ config:system:set overwritehost --value="files.company.local"

# Set CLI URL
docker exec -u www-data "$NEXTCLOUD_CONTAINER" php occ config:system:set overwrite.cli.url --value="https://files.company.local"

# Add trusted domain (prevent "Access through untrusted domain" error)
docker exec -u www-data "$NEXTCLOUD_CONTAINER" php occ config:system:set trusted_domains 1 --value="files.company.local"

# Allow local remote servers (required for OIDC with Keycloak on same network)
docker exec -u www-data "$NEXTCLOUD_CONTAINER" php occ config:system:set allow_local_remote_servers --value=true --type=boolean

# Enable debug mode (useful for troubleshooting OIDC)
docker exec -u www-data "$NEXTCLOUD_CONTAINER" php occ config:system:set debug --value=true --type=boolean

echo "Reverse proxy configuration complete!"

# =============================================================================
# PART 2: Admin Groups Configuration
# =============================================================================

echo "[5/7] Configuring admin groups..."
docker exec -u www-data "$NEXTCLOUD_CONTAINER" php occ config:app:set core admin_groups --value='["admin"]'

# =============================================================================
# PART 3: Department Folder Structure
# =============================================================================
echo "[6/7] Setting up Department Folders..."

# Department folders based on Keycloak groups (dept_accountancy, dept_it, dept_hr)
FOLDERS=(
    "Company"
    "Company/Public"
    "Company/IT"
    "Company/IT/IT_Admin"
    "Company/IT/IT_General"
    "Company/IT/IT_Sensitive"
    "Company/HR"
    "Company/HR/HR_General"
    "Company/HR/HR_Sensitive"
    "Company/Accountancy"
    "Company/Accountancy/Accountancy_General"
    "Company/Accountancy/Accountancy_Sensitive"
    "Company/Executives"
    "Company/Executives/Executives_General"
    "Company/Executives/Executives_Sensitive"
)

# 1. Register folders in Nextcloud database
echo "   + Creating folder structure..."
for folder in "${FOLDERS[@]}"; do
    echo "     - /$folder"
    docker exec -u www-data "$NEXTCLOUD_CONTAINER" php occ files:mkdir --path="/$folder" --userid="$NC_ADMIN_USER" 2>/dev/null || echo "       (Already exists)"
done

# 2. Create physical files with department-specific content
echo "   + Creating sample files..."

# Function to create physical folder and file
create_file() {
    local folder_path="/var/www/html/data/$NC_ADMIN_USER/files/$1"
    local file_path="$folder_path/$2"
    local content="$3"

    docker exec -u www-data "$NEXTCLOUD_CONTAINER" sh -c "mkdir -p '$folder_path' && echo '$content' > '$file_path'"
}

# Public folder - accessible to all
create_file "Company/Public" "Welcome.txt" "Company Public Information - Accessible to all employees"

# IT Department
create_file "Company/IT/IT_General" "wifi-guest.txt" "Guest WiFi Password: Guest2024!"
create_file "Company/IT/IT_General" "it-procedures.txt" "IT Support Procedures\n\n1. Contact helpdesk\n2. Create ticket\n3. Wait for response"
create_file "Company/IT/IT_Sensitive" "root-passwords.txt" "SENSITIVE: Server Root Passwords\n\nProd Server: SuperSecret123\nDev Server: DevPass456"
create_file "Company/IT/IT_Sensitive" "vpn-config.txt" "SENSITIVE: VPN Configuration\n\nServer: vpn.company.local\nPort: 1194"
create_file "Company/IT/IT_Admin" "AC_Policy.rego" "# Access Control Policy for IT Administrators\n# This file contains advanced OPA policies for system access control\n\npackage company.it.admin\n\nimport rego.v1\n\n# Default deny\ndefault allow := false\n\n# Allow IT administrators with elevated privileges\nallow if {\n    input.user.department == \"IT\"\n    input.user.role == \"it_admin\"\n    input.context.location in [\"office\", \"vpn\"]\n}\n\n# Require MFA for sensitive operations\nallow if {\n    input.user.department == \"IT\"\n    input.user.role == \"it_admin\"\n    input.user.mfa_verified == true\n    input.action in [\"modify_users\", \"change_permissions\", \"access_logs\"]\n}\n\n# Executive override (CEO only)\nallow if {\n    input.user.role == \"ceo\"\n}\n\n# Audit logging\nlog_access[msg] if {\n    msg := sprintf(\"IT Admin access: %s attempted %s at %s\", [\n        input.user.username,\n        input.action,\n        input.timestamp\n    ])\n}"
# HR Department - General
create_file "Company/HR/HR_General" "holidays-2024.txt" "Company Holidays 2024\n\n- Jan 1: New Year\n- Dec 25: Christmas"
create_file "Company/HR/HR_General" "onboarding.txt" "Employee Onboarding Checklist\n\n1. Sign contract\n2. Setup email\n3. Badge access"

# HR Department - Sensitive
create_file "Company/HR/HR_Sensitive" "salaries-summary.txt" "CONFIDENTIAL: All Employee Salaries\n\nAlice: 45000 EUR/year\nBob: 48000 EUR/year\nCharlie: 75000 EUR/year\nDavid: 50 EUR/hour (contractor)\nErin: 46000 EUR/year\nFrank: 1000 EUR/month (intern)\nGideon: 47000 EUR/year\nHelene: 44000 EUR/year"
create_file "Company/HR/HR_Sensitive" "performance-reviews.txt" "CONFIDENTIAL: Performance Reviews 2024\n\nAccess restricted to HR department + Executives"
# HR Department - Personal Folders (GDPR - REMOVED from Company/HR/Personal)
# Personal HR folders are now created in each user's personal space below

# Accountancy Department
create_file "Company/Accountancy/Accountancy_General" "invoices-2024.txt" "Invoice Tracking 2024\n\nTotal invoiced: 250,000 EUR"
create_file "Company/Accountancy/Accountancy_General" "expenses.txt" "Expense Reports\n\nOffice supplies: 5,000 EUR\nTravel: 12,000 EUR"
create_file "Company/Accountancy/Accountancy_Sensitive" "bank-accounts.txt" "CONFIDENTIAL: Company Bank Accounts\n\nIBAN: BE99 9999 9999 9999\nSwift: GKCCBEBB"
create_file "Company/Executives/Executives_General" "board-agenda.txt" "Board Meeting Agenda

1. Quarterly results
2. Headcount planning
3. AOB"
create_file "Company/Executives/Executives_Sensitive" "acquisition-plan.txt" "CONFIDENTIAL: Acquisition Plan

Target: Contoso SA
Valuation: 4.2M EUR
Status: due diligence"
create_file "Company/Accountancy/Accountancy_Sensitive" "financial-report.txt" "CONFIDENTIAL: Q4 2024 Financial Report\n\nRevenue: 1.2M EUR\nProfit: 450K EUR"

# 3. Scan files to register in Nextcloud database
echo "   + Scanning files into database..."
docker exec -u www-data "$NEXTCLOUD_CONTAINER" php occ files:scan --path="/$NC_ADMIN_USER/files/Company"

# =============================================================================
# PART 4: Create Users Manually
# =============================================================================
echo "[7/10] Creating users manually..."

# Create department groups first (for OIDC group provisioning)
echo "   + Creating department groups..."
docker exec -u www-data "$NEXTCLOUD_CONTAINER" php occ group:add "dept_it" 2>/dev/null || echo "     (dept_it already exists)"
docker exec -u www-data "$NEXTCLOUD_CONTAINER" php occ group:add "dept_hr" 2>/dev/null || echo "     (dept_hr already exists)"
docker exec -u www-data "$NEXTCLOUD_CONTAINER" php occ group:add "dept_accountancy" 2>/dev/null || echo "     (dept_accountancy already exists)"
docker exec -u www-data "$NEXTCLOUD_CONTAINER" php occ group:add "dept_executives" 2>/dev/null || echo "     (dept_executives already exists)"
docker exec -u www-data "$NEXTCLOUD_CONTAINER" php occ group:add "dept_audit" 2>/dev/null || echo "     (dept_audit already exists)"

# List of users from Keycloak (username:email:displayName:department)
USERS=(
    "alice:alice@company.local:Alice Rivet:dept_accountancy"
    "bob:bob@company.local:Bob Sponge:dept_it"
    "charlie:charlie@company.local:Charlie Chaplin:dept_it"
    "david:david@company.local:David Brown:dept_hr"
    "erin:erin@company.local:Erin Smith:dept_it"
    "frank:frank@company.local:Frank Johnson:dept_it"
    "gideon:gideon@company.local:Gideon Miller:dept_accountancy"
    "helene:helene@company.local:Helene Wilson:dept_hr"
    "iris:iris@company.local:Iris Delcourt:dept_executives"
    "hugo:hugo@company.local:Hugo Lambert:dept_hr"
    "nadia:nadia@company.local:Nadia Berger:dept_accountancy"
    "oscar:oscar@company.local:Oscar Vandenberghe:dept_audit"
)

# Create each user
echo "   + Creating users..."
for user_info in "${USERS[@]}"; do
    IFS=':' read -r username email displayname department <<< "$user_info"

    echo "     - Creating user: $username ($email) - Department: $department"

    # Create user with strong password (won't be used, OIDC authentication)
    docker exec -u www-data -e "OC_PASS=TempPassword!2024@Nextcloud" "$NEXTCLOUD_CONTAINER" \
        php occ user:add --password-from-env --display-name="$displayname" --email="$email" "$username" 2>/dev/null || echo "       (User already exists)"

    # Assign user to department group
    echo "       Assigning $username to $department"
    docker exec -u www-data "$NEXTCLOUD_CONTAINER" php occ group:adduser "$department" "$username" 2>/dev/null || echo "       (Already in group)"
done

echo "   + Users created successfully!"

# =============================================================================
# PART 5: Create Personal HR Folders in Each User's Space (GDPR)
# =============================================================================
echo "[8/10] Creating personal HR folders for each user..."

# Personal HR data for each user
# username:employee_id:full_name:department:position:compensation:hired_on:address:iban
# Kept aligned with the Keycloak attributes of keycloak/import/realm-company.json
HR_DATA=(
    "alice:E001:Alice Rivet:Accountancy:Employee:45000 EUR/year:2020-01-15:12 rue des Comptes, 1000 Bruxelles:BE68 5390 0754 7034"
    "bob:E002:Bob Sponge:IT:Employee:48000 EUR/year:2019-03-20:3 avenue du Serveur, 1050 Ixelles:BE71 0961 2345 6769"
    "charlie:E003:Charlie Chaplin:IT:Head of department, IT administrator:75000 EUR/year:2015-06-10:77 boulevard Directeur, 1180 Uccle:BE62 5100 0754 7061"
    "david:C001:David Brown:HR:External contractor:50 EUR/hour:2019-06-01:9 chemin du Prestataire, 1200 Woluwe:BE43 0689 9999 9501"
    "erin:E004:Erin Smith:IT:Employee:46000 EUR/year:2021-02-10:24 rue Reseau, 1030 Schaerbeek:BE85 3100 7376 3170"
    "frank:S001:Frank Johnson:IT:Student intern:1000 EUR/month:2023-02-01:5 place de l Ecole, 1040 Etterbeek:BE19 0011 2233 4455"
    "gideon:E005:Gideon Miller:Accountancy:Employee:47000 EUR/year:2018-09-15:18 rue du Bilan, 1060 Saint-Gilles:BE30 0016 6666 7777"
    "helene:E006:Helene Wilson:HR:Employee:44000 EUR/year:2020-11-01:41 avenue des Ressources, 1080 Molenbeek:BE55 0018 8888 9999"
    "iris:E000:Iris Delcourt:Executives:Chief executive officer:120000 EUR/year:2012-01-09:1 avenue du Conseil, 1000 Bruxelles:BE10 0000 0000 0001"
    "hugo:E007:Hugo Lambert:HR:Head of department:68000 EUR/year:2016-04-18:14 rue du Personnel, 1070 Anderlecht:BE24 0077 7777 7788"
    "nadia:E008:Nadia Berger:Accountancy:Head of department:66000 EUR/year:2017-08-22:27 quai des Comptes, 1000 Bruxelles:BE36 0088 8888 8899"
    "oscar:A001:Oscar Vandenberghe:Audit:Security auditor:58000 EUR/year:2019-09-02:6 rue de la Conformite, 1210 Saint-Josse:BE47 0099 1122 3344"
)

# -----------------------------------------------------------------------------
# Narrative sections of the HR file
# -----------------------------------------------------------------------------
# The assignment requires the HR file to carry the identification data, the
# history of the departments the employee belonged to, the results of the
# evaluations and the incidents they were involved in. These three sections
# hold the parts that do not fit a table, and they deliberately match the
# functional test scenarios: Gideon's fraud, Helene's leave, Frank's hiring.
# -----------------------------------------------------------------------------

hr_department_history() {
    case "$1" in
        alice)   printf '  2020-01-15 .. 2021-06-30   IT - helpdesk support\n  2021-07-01 .. present      Accountancy - accounts payable\n' ;;
        bob)     printf '  2019-03-20 .. present      IT - infrastructure\n' ;;
        charlie) printf '  2015-06-10 .. 2018-12-31   IT - systems engineer\n  2019-01-01 .. present      IT - head of department, IT administrator\n' ;;
        david)   printf '  2019-06-01 .. present      HR - external contractor, payroll tooling\n' ;;
        erin)    printf '  2021-02-10 .. present      IT - network operations\n' ;;
        frank)   printf '  2023-02-01 .. present      IT - student intern\n' ;;
        gideon)  printf '  2018-09-15 .. 2020-03-31   Accountancy - accounts receivable\n  2020-04-01 .. present      Accountancy - supplier invoices\n' ;;
        helene)  printf '  2020-11-01 .. present      HR - recruitment and onboarding\n' ;;
        iris)    printf '  2012-01-09 .. 2016-03-31   Accountancy - financial controller\n  2016-04-01 .. present      Executives - chief executive officer\n' ;;
        hugo)    printf '  2016-04-18 .. 2019-09-30   HR - compensation and benefits\n  2019-10-01 .. present      HR - head of department\n' ;;
        nadia)   printf '  2017-08-22 .. 2021-01-31   Accountancy - senior accountant\n  2021-02-01 .. present      Accountancy - head of department\n' ;;
        oscar)   printf '  2019-09-02 .. present      Audit - security log review
' ;;
        *)       printf '  No department change recorded.\n' ;;
    esac
}

hr_evaluations() {
    case "$1" in
        alice)   printf '  2021  Meets expectations   Solid transition from IT to accountancy.\n  2022  Exceeds expectations Took over the quarterly closing on her own.\n  2023  Meets expectations   Steady; asked for training on tax reporting.\n' ;;
        bob)     printf '  2020  Meets expectations   Reliable on infrastructure duty.\n  2022  Exceeds expectations Led the migration of the backup platform.\n  2023  Meets expectations\n' ;;
        charlie) printf '  2019  Exceeds expectations Appointed head of the IT department.\n  2021  Exceeds expectations Rolled out multi-factor authentication.\n  2023  Exceeds expectations\n' ;;
        david)   printf '  2021  Contract review      Deliverables on time; scope limited to payroll tooling.\n  2023  Contract review      Renewed for twelve months.\n' ;;
        erin)    printf '  2022  Meets expectations   Good incident response, slow on documentation.\n  2023  Meets expectations\n' ;;
        frank)   printf '  2023  Internship review    Outstanding student; hiring recommended.\n' ;;
        gideon)  printf '  2019  Meets expectations\n  2021  Below expectations   Repeated discrepancies in supplier reconciliations.\n  2023  Below expectations   Formal warning issued; audit requested.\n' ;;
        helene)  printf '  2021  Meets expectations   Strong onboarding process redesign.\n  2023  Exceeds expectations Cut the average time to hire by a third.\n' ;;
        iris)    printf '  2018  Board review         Company returned to profitability.\n  2022  Board review         Sustained growth; strategy confirmed.\n' ;;
        hugo)    printf '  2020  Exceeds expectations Appointed head of the HR department.\n  2023  Meets expectations\n' ;;
        nadia)   printf '  2021  Exceeds expectations Appointed head of the accountancy department.\n  2023  Exceeds expectations Delivered the annual audit without reservation.\n' ;;
        oscar)   printf '  2021  Meets expectations   Thorough review of the authentication logs.
  2023  Exceeds expectations Detected and reported a chain-of-custody gap.
' ;;
        *)       printf '  No evaluation recorded.\n' ;;
    esac
}

hr_incidents() {
    case "$1" in
        bob)    printf '  2024-05-12  Security  Access attempt from an unrecognised network presented\n                        as originating from the office. Denied by policy.\n                        Employee reminded to use the VPN. No further action.\n' ;;
        erin)   printf '  2024-03-02  Security  Account locked after repeated failed sign-ins.\n                        Credentials reset by the service desk. No compromise found.\n' ;;
        gideon) printf '  2024-01-18  Fraud     Supplier invoices routed to an account under his control.\n  2024-02-05  Fraud     Internal audit confirmed the diversion of funds.\n                        Employment terminated; access revoked the same day.\n' ;;
        helene) printf '  2024-04-02  Leave     Maternity leave. All prerogatives suspended for the\n                        duration; access restored on return.\n' ;;
        david)  printf '  2023-11-20  Access    Requested access to sensitive HR files. Denied:\n                        external contractors are limited to non-sensitive files.\n' ;;
        *)      printf '  No incident recorded.\n' ;;
    esac
}

# Function to create HR folder for a user
create_user_hr_folder() {
    local username="$1"
    local employee_id="$2"
    local full_name="$3"
    local dept="$4"
    local role="$5"
    local salary="$6"
    local hire_date="$7"
    local address="$8"
    local iban="$9"

    echo "   + Creating HR folder for $username..."

    # Create HR directory in user's personal space
    docker exec -u www-data "$NEXTCLOUD_CONTAINER" \
        mkdir -p "/var/www/html/data/$username/files/HR"

    # Piped through tee rather than echo -e: the document is long and contains
    # quotes, which an escaped one-liner handles badly.
    docker exec -i -u www-data "$NEXTCLOUD_CONTAINER" \
        tee "/var/www/html/data/$username/files/HR/Personal-HR-File.txt" >/dev/null <<EOF
===============================================================================
PERSONAL HR FILE - $full_name
===============================================================================
Confidential. Accessible to the employee at any time, and to the HR department.

1. IDENTIFICATION
-------------------------------------------------------------------------------
  Employee number   : $employee_id
  Full name         : $full_name
  Address           : $address
  Bank account      : $iban
  Company email     : $username@company.local

2. CURRENT POSITION
-------------------------------------------------------------------------------
  Department        : $dept
  Position          : $role
  Compensation      : $salary
  Hired on          : $hire_date

3. DEPARTMENT HISTORY
-------------------------------------------------------------------------------
$(hr_department_history "$username")
4. EVALUATIONS
-------------------------------------------------------------------------------
$(hr_evaluations "$username")
5. INCIDENTS
-------------------------------------------------------------------------------
$(hr_incidents "$username")
6. YOUR RIGHTS
-------------------------------------------------------------------------------
  Under the GDPR you may request access to, rectification of, or erasure of
  the personal data held in this file, and object to its processing.
  Write to hr@company.local; the HR department answers within one month.

  This file is reachable at any time, from any location, including outside
  business hours and without a VPN connection.
EOF

    # Scan user files to register in database
    docker exec -u www-data "$NEXTCLOUD_CONTAINER" \
        php occ files:scan --path="/$username/files/HR" 2>/dev/null || echo "       (Scan complete)"

    # Share user's HR folder with dept_hr group
    echo "       Sharing $username/HR with dept_hr..."
    docker exec "$NEXTCLOUD_CONTAINER" curl -s -X POST \
        -u "$username:TempPassword!2024@Nextcloud" \
        -H "OCS-APIREQUEST: true" \
        -d "path=HR" \
        -d "shareType=1" \
        -d "shareWith=dept_hr" \
        -d "permissions=31" \
        "http://localhost/ocs/v2.php/apps/files_sharing/api/v1/shares" 2>/dev/null >/dev/null || echo "       (Share may already exist)"
}

# Create HR folders for all users
for hr_info in "${HR_DATA[@]}"; do
    IFS=':' read -r username employee_id full_name dept role salary hire_date address iban <<< "$hr_info"
    create_user_hr_folder "$username" "$employee_id" "$full_name" "$dept" "$role"                           "$salary" "$hire_date" "$address" "$iban"
done

echo "   + Personal HR folders created and shared with dept_hr!"

# =============================================================================
# PART 6: Share Company Folder with Department Groups
# =============================================================================
echo "[9/10] Sharing Company folder with department groups..."

# Function to share a folder with a group via OCS API
share_with_group() {
    local folder_path="$1"
    local group_name="$2"
    local permissions="${3:-31}"  # 31 = all permissions (read, update, create, delete, share)

    echo "     - Sharing $folder_path with $group_name (permissions: $permissions)"

    # API OCS: shareType=1 = group share
    # permissions: 1=read, 2=update, 4=create, 8=delete, 16=share, 31=all
    # IMPORTANT: path must NOT start with "/" (relative to user)
    docker exec "$NEXTCLOUD_CONTAINER" curl -s -X POST \
        -u "admin:admin" \
        -H "OCS-APIREQUEST: true" \
        -d "path=$folder_path" \
        -d "shareType=1" \
        -d "shareWith=$group_name" \
        -d "permissions=$permissions" \
        "http://localhost/ocs/v2.php/apps/files_sharing/api/v1/shares" 2>/dev/null >/dev/null || echo "       (Share may already exist)"
}

# Share Company root folder with ALL department groups
# Everyone sees all folders (IT, HR, Accountancy)
# OPA will block access when clicking on folders based on department membership
echo "   + Sharing Company folder with all departments..."

share_with_group "Company" "dept_it" "31"
share_with_group "Company" "dept_hr" "31"
share_with_group "Company" "dept_accountancy" "31"
share_with_group "Company" "dept_executives" "31"
# L'auditeur ne recoit pas Company/: sa fonction porte sur les journaux,
# pas sur les fichiers metier. Separation des devoirs.

echo "   + Company folder shared with all departments!"

# =============================================================================
# PART 6b: Force Users into Local Groups (OIDC Compatibility)
# =============================================================================
# OIDC group provisioning creates hash-based groups from Keycloak
# We need to ensure users are ALSO in local groups for folder sharing
# This prevents the issue where users see their HR folder but not Company/
echo ""
echo "   + Ensuring all users are in their local department groups..."

# Force users into their correct local groups (even if they have OIDC groups)
docker exec -u www-data "$NEXTCLOUD_CONTAINER" php occ group:adduser dept_accountancy alice 2>/dev/null || true
docker exec -u www-data "$NEXTCLOUD_CONTAINER" php occ group:adduser dept_accountancy gideon 2>/dev/null || true

docker exec -u www-data "$NEXTCLOUD_CONTAINER" php occ group:adduser dept_it bob 2>/dev/null || true
docker exec -u www-data "$NEXTCLOUD_CONTAINER" php occ group:adduser dept_it charlie 2>/dev/null || true
docker exec -u www-data "$NEXTCLOUD_CONTAINER" php occ group:adduser dept_it erin 2>/dev/null || true
docker exec -u www-data "$NEXTCLOUD_CONTAINER" php occ group:adduser dept_it frank 2>/dev/null || true

docker exec -u www-data "$NEXTCLOUD_CONTAINER" php occ group:adduser dept_hr david 2>/dev/null || true
docker exec -u www-data "$NEXTCLOUD_CONTAINER" php occ group:adduser dept_hr helene 2>/dev/null || true
docker exec -u www-data "$NEXTCLOUD_CONTAINER" php occ group:adduser dept_hr hugo 2>/dev/null || true

docker exec -u www-data "$NEXTCLOUD_CONTAINER" php occ group:adduser dept_accountancy nadia 2>/dev/null || true
docker exec -u www-data "$NEXTCLOUD_CONTAINER" php occ group:adduser dept_executives iris 2>/dev/null || true
docker exec -u www-data "$NEXTCLOUD_CONTAINER" php occ group:adduser dept_audit oscar 2>/dev/null || true

echo "   + All users added to local groups!"

# =============================================================================
# PART 7: Final Verification
# =============================================================================
echo ""
echo "[10/10] Final verification..."
echo ""
echo "OIDC Configuration:"
docker exec -u www-data "$NEXTCLOUD_CONTAINER" php occ user_oidc:providers
echo ""
echo "Auto-redirect enabled:"
docker exec -u www-data "$NEXTCLOUD_CONTAINER" php occ config:app:get user_oidc auto_redirect
echo ""
echo "Created users:"
docker exec -u www-data "$NEXTCLOUD_CONTAINER" php occ user:list 2>/dev/null
echo ""
echo "Department groups with members:"
docker exec -u www-data "$NEXTCLOUD_CONTAINER" php occ group:list 2>/dev/null

echo ""
echo "=============================================="
echo "Nextcloud Provisioning Complete!"
echo "=============================================="
echo ""
echo "Authentication Flow:"
echo "  1. User accesses https://files.company.local"
echo "  2. Auto-redirected to Keycloak (Company SSO)"
echo "  3. User authenticates with Keycloak (WebAuthn, TOTP, or Password)"
echo "  4. Keycloak redirects back to Nextcloud with OIDC token"
echo "  5. Nextcloud matches OIDC user to pre-created account"
echo "  6. OIDC updates user info (email, display name) from Keycloak"
echo "  7. User assigned to department group (dept_it, dept_hr, dept_accountancy)"
echo "  8. User sees Company folder + their personal HR/ folder"
echo "  9. OPA blocks access to unauthorized Company sub-folders"
echo ""
echo "Folder Structure:"
echo "  Company/ (shared with all departments)"
echo "  ├─ Public/ (all can access)"
echo "  ├─ IT/"
echo "  │  ├─ General/ (dept_it + executives)"
echo "  │  └─ Sensitive/ (dept_it + executives)"
echo "  ├─ HR/"
echo "  │  ├─ General/ (all can see)"
echo "  │  └─ Sensitive/ (dept_hr + executives)"
echo "  └─ Accountancy/"
echo "     ├─ General/ (dept_accountancy + executives)"
echo "     └─ Sensitive/ (dept_accountancy + executives)"
echo ""
echo "  Personal User Folders (GDPR):"
echo "  alice/HR/ (alice + dept_hr)"
echo "  bob/HR/ (bob + dept_hr)"
echo "  charlie/HR/ (charlie + dept_hr)"
echo "  david/HR/ (david + dept_hr)"
echo "  erin/HR/ (erin + dept_hr)"
echo "  frank/HR/ (frank + dept_hr)"
echo "  gideon/HR/ (gideon + dept_hr)"
echo "  helene/HR/ (helene + dept_hr)"
echo ""
echo "Access Control Architecture:"
echo "  - Nextcloud Sharing:"
echo "    * Company/ shared with dept_it, dept_hr, dept_accountancy"
echo "    * All users SEE all Company sub-folders (IT, HR, Accountancy)"
echo "    * Each user's HR/ folder shared with dept_hr"
echo "  - OPA: BLOCKS access when user clicks on unauthorized folders"
echo "    * Department-based: IT folder (dept_it only)"
echo "    * Personal HR folders: alice/HR/ (alice + dept_hr only)"
echo "    * Context-aware: business hours, office/VPN location"
echo ""
echo "GDPR Compliance:"
echo "  - Each user has <username>/HR/ folder in their personal space"
echo "  - User sees their own HR folder in their files"
echo "  - dept_hr can access all personal HR folders"
echo "  - Contains personal employee data (salary, hire date, etc.)"
echo "  - Simple OPA rules: no need to check username vs folder name"
echo ""
echo "User-to-Department Mapping (from Keycloak):"
echo "  - dept_accountancy: Alice, Gideon"
echo "  - dept_it: Bob, Charlie, Erin, Frank"
echo "  - dept_hr: David, Helene"
echo ""
echo "Access native admin login via: https://files.company.local/nativlogin"
echo ""
