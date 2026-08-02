#!/usr/bin/env bash

install_guest_tools() {
    local virt
    virt="$(systemd-detect-virt 2>/dev/null || true)"
    [[ "$virt" == "none" ]] && virt="bare-metal"

    log "Virtualization detected: ${virt:-unknown}"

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
            ok "Hyper-V integration is supplied by the Ubuntu kernel"
            ;;
        bare-metal|"")
            ok "No guest utilities required"
            ;;
        *)
            warn "No dedicated guest-tool installer for '$virt'"
            ;;
    esac

    ATLAS_VIRTUALIZATION_TYPE="${virt:-unknown}"
    export ATLAS_VIRTUALIZATION_TYPE
}
