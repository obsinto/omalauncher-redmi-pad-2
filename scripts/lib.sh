#!/usr/bin/env bash
# Helper compartilhado pelos scripts ADB do guia Omalauncher no Redmi Pad 2.

OMALAUNCHER_PKG="dev.omalauncher"
OMALAUNCHER_HOME="dev.omalauncher/.MainActivity"
XIAOMI_HOME="com.miui.home/.launcher.Launcher"

ADB_SERIAL="${ANDROID_SERIAL:-}"

require_adb() {
  if ! command -v adb >/dev/null 2>&1; then
    echo "Erro: 'adb' nao encontrado no PATH. Instale com: sudo apt install adb" >&2
    exit 1
  fi
}

resolve_device() {
  require_adb
  if [ -n "$ADB_SERIAL" ]; then
    local state
    state="$(adb -s "$ADB_SERIAL" get-state 2>/dev/null || true)"
    if [ "$state" != "device" ]; then
      echo "Erro: dispositivo '$ADB_SERIAL' nao esta pronto no ADB (estado: '${state:-ausente}')." >&2
      exit 1
    fi
    return 0
  fi

  local devices=()
  local line serial state
  while IFS=$'\t' read -r serial state; do
    [ -n "$serial" ] || continue
    if [ "$state" = "device" ]; then
      devices+=("$serial")
    fi
  done < <(adb devices | tail -n +2)

  if [ "${#devices[@]}" -eq 0 ]; then
    echo "Erro: nenhum dispositivo Android pronto encontrado em 'adb devices'." >&2
    echo "Verifique o cabo USB, Depuracao USB e a autorizacao na tela do tablet." >&2
    exit 1
  fi

  if [ "${#devices[@]}" -gt 1 ]; then
    echo "Erro: mais de um dispositivo ADB conectado (${devices[*]}). Informe -s <serial>." >&2
    exit 1
  fi

  ADB_SERIAL="${devices[0]}"
}

adb_shell() {
  adb -s "$ADB_SERIAL" shell "$@"
}
