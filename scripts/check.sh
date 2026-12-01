#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib.sh
source "$SCRIPT_DIR/lib.sh"

usage() {
  cat <<'EOF'
Uso: ./scripts/check.sh [-s <serial>]

Inspeciona (somente leitura) o estado do Omalauncher, atalhos do HyperOS,
whitelist de bateria, Phantom Processes, historico de kills, teclados e GPU.
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    -s)
      [ $# -ge 2 ] || { echo "Erro: -s exige um serial." >&2; exit 1; }
      ADB_SERIAL="$2"
      shift 2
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
echo ""

adb_shell '
echo "=== HOME E NAVEGACAO ==="
cmd package resolve-activity --brief -c android.intent.category.HOME -a android.intent.action.MAIN | tail -n 1
echo "navigation_mode=$(settings get secure navigation_mode)"
echo "is_custom_shortcut_effective=$(settings get system is_custom_shortcut_effective)"
echo "show_ime_with_hard_keyboard=$(settings get secure show_ime_with_hard_keyboard)"
pk_toolbar="$(dumpsys input_method | grep -E "^  show_pk_toolbar:" | tail -n 1 | sed "s/^  //" || true)"
echo "gboard_${pk_toolbar:-show_pk_toolbar: default (true)}"

echo ""
echo "=== BATERIA E SEGUNDO PLANO ==="
wl="$(dumpsys deviceidle whitelist | grep -i dev.omalauncher || true)"
echo "deviceidle_whitelist=${wl:-NAO_ESTA_NA_WHITELIST}"
echo "standby_bucket=$(am get-standby-bucket dev.omalauncher 2>/dev/null || echo desconhecido)"

echo ""
echo "=== PHANTOM PROCESS MONITOR ==="
echo "global_monitor=$(settings get global settings_enable_monitor_phantom_procs)"
echo "fflag_monitor=$(getprop persist.sys.fflag.override.settings_enable_monitor_phantom_procs)"
dumpsys activity settings | grep -i "max_phantom_processes" || true
phantom_count="$(dumpsys activity processes | grep -c "PhantomProcessRecord" || true)"
echo "phantom_processes_ativos=$phantom_count"

echo ""
echo "=== HISTORICO DE KILLS / CRASHES (exit-info) ==="
exit_out="$(dumpsys activity exit-info dev.omalauncher | grep -v "^ACTIVITY MANAGER" | grep -v "^Last Timestamp" | head -n 20 || true)"
if [ -n "$exit_out" ]; then
  printf "%s\n" "$exit_out"
else
  echo "nenhum kill/crash registrado"
fi

echo ""
echo "=== TECLADOS EXTERNOS CONECTADOS ==="
kb_out="$(dumpsys input | grep -B 1 "Classes:.*EXTERNAL" | grep -E "^    [0-9]+:" || true)"
if [ -n "$kb_out" ]; then
  printf "%s\n" "$kb_out"
else
  echo "nenhum teclado/mouse externo conectado no momento"
fi

echo ""
echo "=== PROCESSOS LINUX (proot) E MODO GPU ==="
proot_line="$(ps -A -o PID,ARGS | grep libproot.so | grep -v grep | head -n 1 || true)"
if [ -n "$proot_line" ]; then
  proot_count="$(ps -A -o PID,COMM | grep -c libproot.so || true)"
  echo "instancias_libproot=$proot_count"
  if printf "%s" "$proot_line" | grep -q "LIBGL_ALWAYS_SOFTWARE=1"; then
    echo "gpu_linux=software (LIBGL_ALWAYS_SOFTWARE=1 / Lavapipe)"
  else
    echo "gpu_linux=hardware/custom (LIBGL_ALWAYS_SOFTWARE ausente)"
  fi
else
  echo "nenhum processo libproot.so ativo no momento"
fi
'
