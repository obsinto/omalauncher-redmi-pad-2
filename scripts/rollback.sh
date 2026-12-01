#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib.sh
source "$SCRIPT_DIR/lib.sh"

RESTORE_PHANTOM=0

usage() {
  cat <<'EOF'
Uso: ./scripts/rollback.sh [-s <serial>] [--restore-phantom]

Reverte as alteracoes feitas pelo setup.sh no Redmi Pad 2:
  1. Restaura com.miui.home/.launcher.Launcher como tela inicial padrao
  2. Reativa os atalhos customizaveis do HyperOS (is_custom_shortcut_effective=1)
  3. Restaura teclado na tela com teclado fisico (show_ime_with_hard_keyboard=1)
  4. Remove dev.omalauncher da whitelist do Doze (deviceidle)

Opcoes:
  -s <serial>         Serial ADB do dispositivo (opcional se houver apenas 1 conectado)
  --restore-phantom   Restaura tambem o comportamento padrao do Phantom Process Monitor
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
    --restore-phantom)
      RESTORE_PHANTOM=1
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

echo "[1/4] Restaurando launcher padrao da Xiaomi..."
adb_shell cmd package set-home-activity "$XIAOMI_HOME"

echo "[2/4] Reativando atalhos customizaveis de teclado do HyperOS..."
adb_shell settings put system is_custom_shortcut_effective 1

echo "[3/4] Restaurando exibicao do teclado na tela com teclado fisico..."
adb_shell settings put secure show_ime_with_hard_keyboard 1

echo "[4/4] Removendo Omalauncher da whitelist do Doze (deviceidle)..."
adb_shell dumpsys deviceidle whitelist "-$OMALAUNCHER_PKG"

if [ "$RESTORE_PHANTOM" -eq 1 ]; then
  echo "[Opcional] Restaurando padrao do Phantom Process Monitor..."
  adb_shell settings delete global settings_enable_monitor_phantom_procs >/dev/null || true
  adb_shell device_config set_sync_disabled_for_tests none
  adb_shell device_config delete activity_manager max_phantom_processes >/dev/null || true
fi

echo ""
echo "Rollback concluido."
