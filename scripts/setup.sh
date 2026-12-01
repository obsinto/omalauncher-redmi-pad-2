#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib.sh
source "$SCRIPT_DIR/lib.sh"

DISABLE_PHANTOM=0

usage() {
  cat <<'EOF'
Uso: ./scripts/setup.sh [-s <serial>] [--disable-phantom]

Configura o Redmi Pad 2 (HyperOS) para o Omalauncher:
  1. Define dev.omalauncher/.MainActivity como tela inicial padrao
  2. Libera atalhos Super+D / Super+W do HyperOS (is_custom_shortcut_effective=0)
  3. Oculta teclado na tela com teclado fisico ativo (show_ime_with_hard_keyboard=0)
  4. Adiciona dev.omalauncher na whitelist do Doze (deviceidle)

Opcoes:
  -s <serial>         Serial ADB do dispositivo (opcional se houver apenas 1 conectado)
  --disable-phantom   Desativa tambem o limite de 32 Phantom Processes (so use se levar Signal 9)
  -h, --help          Exibe esta ajuda
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    -s)
      [ $# -ge 2 ] || { echo "Erro: -s exige um serial." >&2; exit 1; }
      ADB_SERIAL="$2"
      shift 2
      ;;
    --disable-phantom)
      DISABLE_PHANTOM=1
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Erro: argumento desconhecido '$1'." >&2
      usage >&2
      exit 1
      ;;
  esac
done

resolve_device
echo "Dispositivo ADB: $ADB_SERIAL"

if ! adb_shell pm list packages "$OMALAUNCHER_PKG" | grep -qx "package:$OMALAUNCHER_PKG"; then
  echo "Erro: pacote '$OMALAUNCHER_PKG' nao esta instalado no tablet." >&2
  echo "Instale o Omalauncher pela Google Play ou GitHub Releases antes de rodar este script." >&2
  exit 1
fi

echo "[1/4] Definindo Omalauncher como tela inicial padrao..."
adb_shell cmd package set-home-activity "$OMALAUNCHER_HOME"

echo "[2/4] Liberando atalhos customizaveis de teclado fisico do HyperOS..."
adb_shell settings put system is_custom_shortcut_effective 0

echo "[3/4] Desativando teclado na tela quando teclado fisico esta conectado..."
adb_shell settings put secure show_ime_with_hard_keyboard 0

echo "[4/4] Adicionando Omalauncher na whitelist de economia de bateria (deviceidle)..."
adb_shell dumpsys deviceidle whitelist "+$OMALAUNCHER_PKG"

if [ "$DISABLE_PHANTOM" -eq 1 ]; then
  echo "[Opcional] Desativando limite de 32 Phantom Processes..."
  adb_shell settings put global settings_enable_monitor_phantom_procs false
  adb_shell device_config set_sync_disabled_for_tests persistent
  adb_shell device_config put activity_manager max_phantom_processes 2147483647
fi

echo ""
echo "Configuracao aplicada com sucesso."
echo "Lembretes manuais no tablet:"
echo "  - Bateria (HyperOS): Configuracoes -> Apps -> Omalauncher -> Economia de bateria -> Sem restricoes."
echo "  - Gboard (pilula lateral): com o teclado fisico conectado, abra Gboard Settings -> Physical keyboard -> desative 'Show toolbar'."
echo "    (Atalho ADB: adb -s $ADB_SERIAL shell am start -n com.google.android.inputmethod.latin/com.google.android.apps.inputmethod.latin.preference.SettingsActivity)"
echo "Execute ./scripts/check.sh -s $ADB_SERIAL para conferir o estado completo."
