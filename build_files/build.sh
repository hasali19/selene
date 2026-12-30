#!/bin/bash

set -ouex pipefail

# Copy the contents of system_files/ of the git repo to /
cp -avf "/ctx/system_files"/. /

### Install packages

# Packages can be installed from any enabled yum repo on the image.
# RPMfusion repos are available by default in ublue main images
# List of rpmfusion packages can be found here:
# https://mirrors.rpmfusion.org/mirrorlist?path=free/fedora/updates/43/x86_64/repoview/index.html&protocol=https&redirect=1

dnf5 -y copr enable ublue-os/packages
dnf5 -y copr enable hasali19/selene
dnf5 -y copr enable duxlabs/dms
dnf5 -y copr enable duxlabs/dux-repo

echo "priority=1" | sudo tee -a /etc/yum.repos.d/_copr:copr.fedorainfracloud.org:hasali19:selene.repo
echo "priority=2" | sudo tee -a /etc/yum.repos.d/_copr:copr.fedorainfracloud.org:duxlabs:dms.repo
echo "priority=2" | sudo tee -a /etc/yum.repos.d/_copr:copr.fedorainfracloud.org:duxlabs:dux-repo.repo

# this installs a package from fedora repos
dnf5 install -y \
    adw-gtk3-theme \
    btop \
    cascadia-code-nf-fonts \
    direnv \
    dmidecode \
    dms \
    du-dust \
    dux-calendar \
    dux-edit \
    dux-files \
    dux-gop \
    dux-greeter \
    dux-icons \
    dux-search \
    edk2-ovmf \
    fd-find \
    fish \
    fprintd \
    fprintd-pam \
    ghostty \
    gnome-boxes \
    greetd \
    helix \
    kde-connect \
    kf6-kitemmodels \
    libatomic \
    liquidctl \
    niri \
    openconnect \
    ripgrep \
    swtpm-tools \
    tuned \
    tuned-ppd \
    uupd \
    waypipe

systemctl disable rpm-ostreed-automatic.timer
systemctl enable uupd.timer

dnf5 config-manager addrepo --from-repofile=https://github.com/terrapkg/subatomic-repos/raw/main/terra.repo && \
    dnf5 install -y noctalia-greeter && \
    rm -f /etc/yum.repos.d/terra.repo

# Use a COPR Example:
#
# dnf5 -y copr enable ublue-os/staging
# dnf5 -y install package
# Disable COPRs so they don't end up enabled on the final image:
# dnf5 -y copr disable ublue-os/staging

#### Example for enabling a System Unit File

systemctl enable podman.socket

systemctl enable greetd.service

# Unlock oo7 on login
sed -i -E 's/^#\s*(-(auth|session)\s+optional\s+pam_oo7\.so)/\1/' /usr/lib/pam.d/greetd
grep -qE '^-auth\s+optional\s+pam_oo7\.so' /usr/lib/pam.d/greetd
grep -qE '^-session\s+optional\s+pam_oo7\.so' /usr/lib/pam.d/greetd

# Directories shared by several packages otherwise end up with build-dependent
# mtimes, which makes chunkah emit different layers for identical content.
# ostree zeroes mtimes on deployment anyway, so this changes nothing at runtime.
find /usr /etc /opt -xdev -type d -exec touch -h -d @0 {} +
