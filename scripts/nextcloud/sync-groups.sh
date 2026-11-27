#!/bin/bash
# =============================================================================
# Nextcloud Group Synchronization Script
# =============================================================================
# This script synchronizes OIDC user groups with Nextcloud groups
# Run this after users log in via OIDC to assign them to proper groups
#
# Usage:
#   bash scripts/nextcloud/sync-groups.sh
#   OR
#   docker-compose run --rm nextcloud-provisioning bash /tmp/sync-groups.sh
# =============================================================================

NEXTCLOUD_CONTAINER="${NEXTCLOUD_CONTAINER:-nextcloud}"

echo "=============================================="
echo "Nextcloud Group Synchronization"
echo "=============================================="

docker exec -u www-data "$NEXTCLOUD_CONTAINER" bash -c '
echo "Fetching OIDC users from Nextcloud..."
echo ""

# Process all users
for line in $(php occ user:list --output=plain); do
    # Skip if line is empty or admin
    if [[ -z "$line" ]] || [[ "$line" == *"admin"* ]]; then
        continue
    fi

    # Extract user ID
    user_id=$(echo "$line" | cut -d":" -f1 | tr -d " ")

    # Get email for this user
    email=$(php occ user:info "$user_id" 2>/dev/null | grep "email:" | cut -d":" -f2 | tr -d " ")

    if [[ -z "$email" ]]; then
        continue
    fi

    echo "User: $email"

    # Add to groups based on email (mapped from Keycloak users)
    case "$email" in
        alice@company.local)
            php occ group:adduser role_employee "$user_id" 2>/dev/null || true
            php occ group:adduser dept_accountancy "$user_id" 2>/dev/null || true
            echo "  ✓ Added to: role_employee, dept_accountancy"
            ;;
        bob@company.local)
            php occ group:adduser role_employee "$user_id" 2>/dev/null || true
            php occ group:adduser dept_it "$user_id" 2>/dev/null || true
            echo "  ✓ Added to: role_employee, dept_it"
            ;;
        charlie@company.local)
            php occ group:adduser role_executive "$user_id" 2>/dev/null || true
            php occ group:adduser role_it_admin "$user_id" 2>/dev/null || true
            php occ group:adduser dept_it "$user_id" 2>/dev/null || true
            echo "  ✓ Added to: role_executive, role_it_admin, dept_it"
            ;;
        david@company.local)
            php occ group:adduser role_contractor "$user_id" 2>/dev/null || true
            php occ group:adduser dept_hr "$user_id" 2>/dev/null || true
            echo "  ✓ Added to: role_contractor, dept_hr"
            ;;
        erin@company.local)
            php occ group:adduser role_employee "$user_id" 2>/dev/null || true
            php occ group:adduser dept_it "$user_id" 2>/dev/null || true
            echo "  ✓ Added to: role_employee, dept_it"
            ;;
        frank@company.local)
            php occ group:adduser role_student "$user_id" 2>/dev/null || true
            php occ group:adduser dept_it "$user_id" 2>/dev/null || true
            echo "  ✓ Added to: role_student, dept_it"
            ;;
        gideon@company.local)
            php occ group:adduser role_employee "$user_id" 2>/dev/null || true
            php occ group:adduser dept_accountancy "$user_id" 2>/dev/null || true
            echo "  ✓ Added to: role_employee, dept_accountancy"
            ;;
        helene@company.local)
            php occ group:adduser role_employee "$user_id" 2>/dev/null || true
            php occ group:adduser dept_hr "$user_id" 2>/dev/null || true
            echo "  ✓ Added to: role_employee, dept_hr"
            ;;
        *)
            if [[ "$email" == admin@* ]]; then
                echo "  → Admin user, skipping"
            else
                echo "  → Unknown user"
            fi
            ;;
    esac
    echo ""
done

echo "=============================================="
echo "Group Synchronization Complete!"
echo "=============================================="
echo ""
echo "Current groups:"
php occ group:list
'

echo ""
echo "To verify a specific user groups:"
echo "  docker exec -u www-data nextcloud php occ user:info <user_id>"
echo ""
