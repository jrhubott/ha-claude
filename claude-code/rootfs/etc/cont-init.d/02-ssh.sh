#!/usr/bin/with-contenv bashio

if ! bashio::config.true 'ssh_enabled'; then
    bashio::log.info "SSH is disabled. Skipping SSH setup."
    exit 0
fi

bashio::log.info "Setting up SSH..."

SSH_PORT="$(bashio::config 'ssh_port')"
PERSIST_SSH="/addon_configs/self/sshd"
mkdir -p "${PERSIST_SSH}"

# Generate persistent host keys if missing
for type in rsa ecdsa ed25519; do
    keyfile="${PERSIST_SSH}/ssh_host_${type}_key"
    if [ ! -f "${keyfile}" ]; then
        bashio::log.info "Generating SSH host key (${type})..."
        ssh-keygen -t "${type}" -f "${keyfile}" -N "" -q
    fi
done

# Write sshd_config
cat > /etc/ssh/sshd_config << EOF
Port ${SSH_PORT}
PermitRootLogin prohibit-password
PasswordAuthentication no
ChallengeResponseAuthentication no
UsePAM no
PrintMotd no
AcceptEnv LANG LC_*
HostKey ${PERSIST_SSH}/ssh_host_rsa_key
HostKey ${PERSIST_SSH}/ssh_host_ecdsa_key
HostKey ${PERSIST_SSH}/ssh_host_ed25519_key
Subsystem sftp /usr/lib/openssh/sftp-server
EOF

# Write authorized_keys
mkdir -p /root/.ssh
chmod 700 /root/.ssh
> /root/.ssh/authorized_keys
if bashio::config.has_value 'ssh_authorized_keys'; then
    while IFS= read -r key; do
        echo "${key}" >> /root/.ssh/authorized_keys
    done <<< "$(bashio::config 'ssh_authorized_keys')"
fi
chmod 600 /root/.ssh/authorized_keys

bashio::log.info "SSH configured on port ${SSH_PORT}."
