#!/bin/bash

set -euo pipefail

# --- contrib and non-free ---
for f in /etc/apt/sources.list /etc/apt/sources.list.d/debian.sources; do
    [ -f "$f" ] || continue
    sudo sed -i.bak -E \
        -e '/^deb(-src)? .*\.debian\.org/ s/ main( .*)?$/ main contrib non-free non-free-firmware/' \
        -e 's/^Components: main.*/Components: main contrib non-free non-free-firmware/' \
        "$f"
done

sudo apt update
sudo apt full-upgrade -y
sudo apt install -y ca-certificates curl wget gnupg

# --- repo keys ---
sudo install -d -m 0755 /etc/apt/keyrings

# add_key URL DESTINATION  (converts an ASCII key to binary)
add_key() {
    curl -fsSL "$1" | sudo gpg --dearmor --yes -o "$2"
    sudo chmod 644 "$2"
}

add_key https://download.spotify.com/debian/pubkey_5384CE82BA52C83A.asc /etc/apt/keyrings/spotify.gpg
add_key https://packages.microsoft.com/keys/microsoft.asc /usr/share/keyrings/microsoft.gpg
add_key https://deb.torproject.org/torproject.org/A3C4F0F979CAA22CDBA8F512EE8CBC9E886DDD89.asc /usr/share/keyrings/deb.torproject.org-keyring.gpg

sudo curl -fsSL https://packages.mozilla.org/apt/repo-signing-key.gpg -o /etc/apt/keyrings/packages.mozilla.org.asc
sudo curl -fsSL https://download.docker.com/linux/debian/gpg -o /etc/apt/keyrings/docker.asc
sudo curl -fsSL https://downloads.claude.ai/keys/claude-code.asc -o /etc/apt/keyrings/claude-code.asc
sudo chmod 644 /etc/apt/keyrings/{packages.mozilla.org.asc,docker.asc,claude-code.asc}

# --- repos ---
echo "deb [signed-by=/etc/apt/keyrings/spotify.gpg] https://repository.spotify.com stable non-free" |
    sudo tee /etc/apt/sources.list.d/spotify.list >/dev/null

echo "deb [signed-by=/etc/apt/keyrings/claude-code.asc] https://downloads.claude.ai/claude-code/apt/stable stable main" |
    sudo tee /etc/apt/sources.list.d/claude-code.list >/dev/null

echo "deb [signed-by=/etc/apt/keyrings/packages.mozilla.org.asc] https://packages.mozilla.org/apt mozilla main" |
    sudo tee /etc/apt/sources.list.d/mozilla.list >/dev/null

printf 'Package: *\nPin: origin packages.mozilla.org\nPin-Priority: 1000\n' |
    sudo tee /etc/apt/preferences.d/mozilla >/dev/null

sudo tee /etc/apt/sources.list.d/vscode.sources >/dev/null <<EOT
Types: deb
URIs: https://packages.microsoft.com/repos/code
Suites: stable
Components: main
Architectures: amd64
Signed-By: /usr/share/keyrings/microsoft.gpg
EOT

sudo tee /etc/apt/sources.list.d/docker.sources >/dev/null <<EOT
Types: deb
URIs: https://download.docker.com/linux/debian
Suites: trixie
Components: stable
Architectures: amd64
Signed-By: /etc/apt/keyrings/docker.asc
EOT

sudo tee /etc/apt/sources.list.d/tor.sources >/dev/null <<EOT
Types: deb
URIs: https://deb.torproject.org/torproject.org
Suites: trixie
Components: main
Signed-By: /usr/share/keyrings/deb.torproject.org-keyring.gpg
EOT

sudo apt update

sudo apt install -y \
    kde-plasma-desktop sddm kde-spectacle kdeconnect kcalc plasma-nm plasma-pa ark \
    git audacity blender freecad openscad vlc obs-studio qpwgraph qflipper fastfetch \
    qbittorrent wireshark remmina openvpn wireguard gwakeonlan gimp kate sslscan aircrack-ng \
    krusader htop btop fish zsh podman chromium adb gdb gcc g++ make cmake python3-pip \
    spotify-client firefox firefox-devedition firefox-nightly code claude-code tmux \
    tor deb.torproject.org-keyring torbrowser-launcher kicad libreoffice golang hashcat \
    docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

# --- standalone downloads ---
tmp=$(mktemp -d)
chmod 755 "$tmp"
trap 'rm -rf "$tmp"' EXIT

curl -fL https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb -o "$tmp/chrome.deb"
curl -fL https://download.teamviewer.com/download/linux/teamviewer_amd64.deb -o "$tmp/teamviewer.deb"
curl -fL "https://discord.com/api/download?platform=linux&format=deb" -o "$tmp/discord.deb"
curl -fL https://updatefiles.loxone.com/linux/Release/1734315853-amd64.deb -o "$tmp/loxone.deb"
sudo apt install -y "$tmp"/{chrome,teamviewer,discord,loxone}.deb

# NVM
curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.42.0/install.sh | bash

# Reaper 7.86
curl -fL https://www.reaper.fm/files/7.x/reaper786_linux_x86_64.tar.xz -o "$tmp/reaper.tar.xz"
tar -xf "$tmp/reaper.tar.xz" -C "$tmp"
sudo "$tmp/reaper_linux_x86_64/install-reaper.sh" --install /opt --integrate-desktop --usr-local-binary-symlink

# cloud-hypervisor (official static binary)
curl -fL https://github.com/cloud-hypervisor/cloud-hypervisor/releases/latest/download/cloud-hypervisor-static -o "$tmp/cloud-hypervisor"
sudo install -m 0755 "$tmp/cloud-hypervisor" /usr/local/bin/cloud-hypervisor
sudo /usr/sbin/setcap cap_net_admin+ep /usr/local/bin/cloud-hypervisor

# TeamSpeak 3 (asks you to accept the license, installs into your home)
curl -fL https://files.teamspeak-services.com/releases/client/3.6.2/TeamSpeak3-Client-linux_amd64-3.6.2.run -o "$tmp/ts3.run"
sh "$tmp/ts3.run" --target "$HOME/TeamSpeak3"

echo "Done."
