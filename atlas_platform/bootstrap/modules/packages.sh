#!/usr/bin/env bash

install_base_packages() {
    log "Updating Ubuntu and installing base packages"

    export DEBIAN_FRONTEND=noninteractive

    apt-get update
    apt-get upgrade -y

    apt-get install -y \
        bash-completion \
        ca-certificates \
        curl \
        dnsutils \
        fail2ban \
        git \
        gnupg \
        htop \
        iotop \
        jq \
        lsof \
        nano \
        ncdu \
        net-tools \
        openssh-server \
        rsync \
        smartmontools \
        tmux \
        tree \
        unattended-upgrades \
        unzip \
        vim-tiny \
        zip

    systemctl enable --now ssh
    systemctl enable --now fail2ban
    systemctl enable --now unattended-upgrades

    cat > /etc/apt/apt.conf.d/20auto-upgrades <<'EOF'
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Unattended-Upgrade "1";
APT::Periodic::AutocleanInterval "7";
EOF

    cat > /etc/apt/apt.conf.d/52atlas-platform <<'EOF'
Unattended-Upgrade::Automatic-Reboot "false";
Unattended-Upgrade::Remove-Unused-Kernel-Packages "true";
Unattended-Upgrade::Remove-New-Unused-Dependencies "true";
EOF

    ok "Base packages installed"
}
