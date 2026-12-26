#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PKG_DIR="${SCRIPT_DIR}/package"
APPLET_ID="com.brasil.weather"
OLD_APPLET_ID="com.parana.weather"

if kpackagetool6 --type Plasma/Applet --list 2>/dev/null | grep -qx "${OLD_APPLET_ID}"; then
    echo "Removendo pacote antigo ${OLD_APPLET_ID}..."
    kpackagetool6 --type Plasma/Applet --remove "${OLD_APPLET_ID}"
fi

if kpackagetool6 --type Plasma/Applet --list 2>/dev/null | grep -qx "${APPLET_ID}"; then
    echo "Atualizando ${APPLET_ID}..."
    kpackagetool6 --type Plasma/Applet --upgrade "${PKG_DIR}"
else
    echo "Instalando ${APPLET_ID}..."
    kpackagetool6 --type Plasma/Applet --install "${PKG_DIR}"
fi

echo "Pronto! Widget ${APPLET_ID} instalado."
echo "Para testar em uma janela separada: plasmawindowed ${APPLET_ID}"
