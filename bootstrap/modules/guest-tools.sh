#!/usr/bin/env bash

install_guest_tools() {
    local virt
    virt="$(systemd-detect-virt 2>/dev/null || true)"

    log "Detected virtualization platform: ${virt:-bare-metal}"

    case "$virt" in
        oracle)
            apt-get install -y virtualbox-guest-utils
            systemctl enable --now vboxservice || true
            ;;
        vmware)
            apt-get install -y open-vm-tools
            systemctl enable --now open-vm-tools || true
            ;;
        kvm|qemu)
            apt-get install -y qemu-guest-agent
            systemctl enable --now qemu-guest-agent || true
            ;;
        microsoft)
            ok "Hyper-V integration is provided by the Ubuntu kernel"
            ;;
        none|"")
            ok "Bare-metal system detected"
            ;;
        *)
            warn "No dedicated guest-tool installer for '$virt'"
            ;;
    esac
}
