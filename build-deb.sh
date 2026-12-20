#!/bin/sh
set -eu
umask 022
cd "$(dirname "$0")"
base=$(mktemp -d)
mkdir -p "$base/DEBIAN" "$base/usr/share/applications" "$base/usr/share/evren-asistan"
chmod 755 "$base" "$base/DEBIAN"
cat > "$base/DEBIAN/control" <<'END'
Package: evren-asistan
Version: 5.1-2
Section: education
Priority: optional
Architecture: all
Maintainer: EVREN Atolye <noreply@users.noreply.github.com>
Depends: python3 (>= 3.9), python3-tk, libsecret-tools, xdg-utils, bubblewrap
Recommends: gnome-keyring, x-terminal-emulator
Description: EVREN dersleri icin grafik oturum asistani
 Requires the ChatGPT desktop app with Codex or the Codex CLI.
END
cat > "$base/usr/share/applications/evren-asistan.desktop" <<'END'
[Desktop Entry]
Type=Application
Name=EVREN Asistan
Comment=EVREN’i ChatGPT masaüstünde veya Codex CLI ile terminalde aç
Exec=/usr/bin/python3 -I /usr/share/evren-asistan/evren.py
Icon=applications-education
Terminal=false
Categories=Education;Development;
END
install -m 644 evren.py terminal_session.py "$base/usr/share/evren-asistan/"
dpkg-deb --root-owner-group -Zxz --build "$base" EVREN-Asistan-5-Linux.deb
dpkg-deb -I EVREN-Asistan-5-Linux.deb
dpkg-deb -c EVREN-Asistan-5-Linux.deb
