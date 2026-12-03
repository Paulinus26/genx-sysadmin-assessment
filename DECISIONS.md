# GenX Leadership Academy
# System Administrator Assessment
# Operational and Security Decisions

## 1. Docker Networking and UFW

UFW default-deny rules alone do not reliably protect Docker-published ports. Docker manages its own NAT and forwarding rules, which can route traffic to published container ports without passing through the normal UFW INPUT filtering path.

My approach is to apply network restrictions at multiple levels:

- Avoid publishing container ports unless external access is required.
- Bind administrative services to 127.0.0.1 where possible.
- Use the DOCKER-USER iptables chain to enforce ingress restrictions before Docker-managed forwarding rules.
- Permit only approved source addresses, destination addresses and service ports.
- Preserve established connections and required bridge-network communication.
- Persist firewall rules through a suitable systemd or iptables-persistent configuration.
- Verify Docker DNS, bridge networking and service connectivity after applying firewall changes.

Firewall changes should be tested while an existing SSH session and provider console access remain available. I would not apply a blanket forwarding policy that could interrupt Docker networking.

## 2. Staff Offboarding and Access Governance

Access should be separated by operational responsibility.

Recommended groups and access boundaries:

- ops: operational monitoring and approved service administration.
- tech-support: customer-facing support tools, logs and approved troubleshooting access.
- tech-admin: privileged infrastructure administration, SSH access and approved sudo permissions.

Permissions should follow least privilege. Individual accounts should be used instead of shared administrator credentials.

### Developer departure at 17:00

The offboarding process should begin at the approved departure time:

1. Disable the user's identity-provider account and revoke active identity-provider sessions.
2. Revoke VPN access, SSH keys and authorized access to Linux hosts.
3. Remove access to cloud accounts, source repositories, ticketing systems and other company services.
4. Revoke personal API tokens and rotate shared credentials the employee could access.
5. Transfer ownership of repositories, scheduled jobs, service accounts and operational documentation.
6. Preserve required audit logs and archive the user's home directory before account deletion.
7. Confirm that no privileged access remains.

### If only Authentik is disabled

Disabling Authentik alone does not guarantee complete access revocation.

The following may remain active:

- Existing local Linux accounts and their SSH authorized_keys.
- Local sudo permissions and group memberships.
- Docker group membership and direct access to the Docker socket.
- Existing SSH sessions.
- Cloud credentials and access tokens.
- API keys and credentials stored in applications.
- Sessions in services that do not depend on Authentik.
- Service accounts and automated jobs.

Each access path must be revoked independently. Identity-provider deactivation is one part of offboarding, not the entire process.

## 3. Recovery Plan: New Ubuntu 24.04 Host on Hostinger

Recovery should preserve administrative access before restoring dependent services.

### Phase 1: Secure administrative access

1. Confirm Hostinger console or recovery access.
2. Confirm the provider firewall allows the required SSH connection.
3. Install required system packages and create a named administrative account.
4. Install and validate the administrator's SSH public key.
5. Open a second SSH session and confirm successful access.
6. Apply SSH hardening only after key-based access has been verified.
7. Disable root SSH login and password authentication.
8. Keep a documented break-glass recovery route.

### Phase 2: Network and container infrastructure

1. Install Docker Engine and the Compose plugin.
2. Configure firewall restrictions and Docker ingress controls.
3. Create the required Docker networks.
4. Restore the Compose files and validate the merged configuration.
5. Restore required environment variables and secrets through a secure process.

### Phase 3: Restore application data

1. Restore PostgreSQL roles and global objects from the globals backup.
2. Restore the PostgreSQL custom-format database archive.
3. Verify the required extensions, tables and application records.
4. Restore n8n application data.
5. Restore the matching N8N_ENCRYPTION_KEY through secure secret handling.
6. Verify application health and credential integrity.

### Phase 4: Restore identity and access services

1. Restore Authentik and its required database and configuration.
2. Validate identity-provider access and administrator accounts.
3. Verify OAuth client configuration, redirect URLs and callback URLs.
4. Confirm DNS and TLS configuration.
5. Restore the reverse proxy after the upstream services are healthy.

### Phase 5: Validate service recovery

- Confirm administrative SSH access remains available.
- Verify database connectivity and expected records.
- Verify application health endpoints.
- Test authenticated and unauthenticated proxy routes.
- Verify monitoring targets and alert rules.
- Review container logs for startup failures.
- Confirm firewall rules and external exposure.

The recovery sequence should keep SSH access independent of Authentik. A failure in identity services must not prevent an administrator from recovering the host through the documented break-glass route.

## 4. Backup and Recovery Limitations

The assessment backup was created and restored in an isolated verification environment on the same Windows host.

The PostgreSQL custom archive and n8n mock data passed the documented integrity checks. However, the current backup location is not independent off-host storage.

For production, backups should be copied to encrypted external storage or a separate cloud object-storage account with restricted access and retention controls.

The n8n service used in this assessment is a Python mock rather than a production n8n deployment. Its credential verification does not demonstrate actual n8n encryption or decryption.

A production recovery exercise should use a real n8n deployment and independently stored backups.

## 5. Assessment Scope and Test Boundaries

The following limitations apply to the submitted lab:

- Authentik is represented by a mock service. The assessment configuration does not demonstrate complete end-to-end OIDC authentication.
- Nginx route tests verify the configured header-presence check, not a complete authenticated session.
- The payload worker reproduces the documented incident sequence through simulated log output. It does not establish that a real JSON serialization exception or OOM event occurred.
- The worker inspection reported OOMKilled=false.
- The n8n application is a Python mock, not a production n8n instance.
- Backup restoration was tested on the same host, not on an independent replacement server.
- SSH configuration and account-management scripts were validated in an Alpine container, not applied to a production Ubuntu server.

These boundaries are documented to distinguish verified lab results from production capabilities that would require further testing.
