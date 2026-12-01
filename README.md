# Omalauncher no Redmi Pad 2 (HyperOS)

Guia prático e scripts ADB para configurar o **[Omalauncher](https://github.com/SimonSchubert/omalauncher)** (launcher inspirado no **Omarchy** com ambiente **Arch Linux ARM** sem root via `proot` + compositor Wayland) no **Redmi Pad 2**, removendo os conflitos do HyperOS com atalhos de teclado físico e economia de bateria.

> **Por que Omalauncher em vez de Omarchy nativo?**
> O Redmi Pad 2 (`taiko`, SoC MediaTek `MT8781V/NA`) não possui port nativo funcional de Omarchy/Linux mainline. O Omalauncher roda um **Arch Linux ARM (`aarch64`) real** no espaço de usuário via `proot` sobre o kernel Linux do próprio Android, sem root nem desbloqueio de bootloader, com janelas Wayland integradas ao Android.

## Ambiente validado

Configuração testada e verificada em **01/12/2026**:

| Item | Valor verificado |
|---|---|
| Dispositivo | Redmi Pad 2, modelo `25040RP0AL`, codinome `taiko` |
| SoC / GPU | MediaTek `MT8781V/NA` (`mt6789`) — **ARM Mali-G57 MC2** (OpenGL ES 3.2) |
| Sistema | Android 16, HyperOS `OS3.0.305.0.WOVMIXM` |
| Launcher | `dev.omalauncher` (`dev.omalauncher/.MainActivity`) |
| Linux interno | Arch Linux ARM (`aarch64`) via `proot` (`libproot.so`) + Wayland + `dbus` + `pulseaudio` |
| Teclado testado | Teclado físico Bluetooth (`Wireless Keyboard` HID) |

## Pré-requisitos

1. **Omalauncher** instalado no tablet (Google Play ou [GitHub Releases](https://github.com/SimonSchubert/omalauncher/releases)).
2. **Depuração USB** ativada em *Configurações → Configurações adicionais → Opções do desenvolvedor*.
3. **`adb`** instalado no computador (`sudo apt install adb` no Pop!_OS/Ubuntu).
4. **Teclado físico Bluetooth** (ou USB) conectado ao tablet para usar os atalhos estilo Omarchy.

## Configuração rápida (scripts ADB)

Conecte o Redmi Pad 2 ao PC, confirme `adb devices` e rode:

```bash
# 1. Aplicar a configuração recomendada (Home padrão + liberar Super+D/W + ocultar IME com teclado físico + whitelist de bateria)
./scripts/setup.sh

# 2. Verificar saúde do ambiente Linux, kills, bateria, atalhos e GPU (somente leitura)
./scripts/check.sh
```

> Se houver mais de um dispositivo conectado no ADB, passe `-s <serial>` (ex.: `./scripts/setup.sh -s hux8hicaqk8hrojr`).

## O que a configuração faz (e como fazer manualmente)

### 1. Definir o Omalauncher como tela inicial padrão

```bash
adb shell cmd package set-home-activity dev.omalauncher/.MainActivity
```

> **Comportamento conhecido do HyperOS:** ao trocar o launcher padrão (`com.miui.home`) por qualquer launcher de terceiros, o HyperOS alterna `navigation_mode` de `2` (gestos) para `0` (barra de 3 botões). Isso é esperado no HyperOS.

### 2. Liberar os atalhos `Super + ...` sequestrados pelo HyperOS

Por padrão, o HyperOS intercepta atalhos globais de teclado físico (`MiuiKeyboardShortcutInfo`) antes que cheguem ao Omalauncher — por exemplo, `Super + D` aciona `launch_home`, `Super + W` aciona `close_app` e `Super + ↓` aciona `launch_app_small_window`.

Para desativar a interceptação dos atalhos customizáveis do HyperOS em tempo de execução:

```bash
adb shell settings put system is_custom_shortcut_effective 0
```

- **Liberados imediatamente:** `Super + D` (gaveta de apps do Omalauncher), `Super + W` (fechar janela Linux), `Super + A`, `Super + C`, `Super + L`, `Super + M`, `Super + N`, `Super + Tab`.
- **Já funcionam sem conflito:** `Super + T` (terminal), `Super + Esc` (sair da janela/terminal sem fechar), `Super + 1`..`9` (páginas da Home).
- **Continuam fixos no HyperOS:** `Super + ↑ / ↓ / ← / →` (`mCustomized=false` no framework da Xiaomi).

### 3. Remover teclado na tela e pílula flutuante do Gboard com teclado físico

No Redmi Pad 2 com teclado físico conectado, duas configurações fazem aparecer o teclado virtual ou a pílula flutuante lateral do Gboard (ícone de teclado, emoji e idioma `BR`) sempre que um campo de texto ou terminal recebe foco:

1. **Chave ADB do sistema (aplicada automaticamente pelo `setup.sh`):** desativa *Use on-screen keyboard* enquanto o teclado físico estiver ativo:

```bash
adb shell settings put secure show_ime_with_hard_keyboard 0
```

2. **Barra de teclado físico do Gboard (`show_pk_toolbar`) — passo manual complementar:** mesmo com `show_ime_with_hard_keyboard=0`, o Gboard mantém a pílula flutuante ativa por padrão em suas preferências internas (`show_pk_toolbar=true`). Com o **teclado físico conectado/acordado** (o menu *Physical keyboard* só aparece no Gboard enquanto o teclado externo está ativo), abra as configurações do Gboard e desative **Physical keyboard → Toolbar → Show toolbar**:

```bash
# Atalho ADB para abrir diretamente as configurações do Gboard no tablet
adb shell am start -n com.google.android.inputmethod.latin/com.google.android.apps.inputmethod.latin.preference.SettingsActivity
```

### 4. Colocar o Omalauncher na whitelist de bateria

Evita que o Doze do Android suspenda o compositor Wayland ou os processos `proot` em segundo plano:

```bash
adb shell dumpsys deviceidle whitelist +dev.omalauncher
```

**Passo manual complementar no HyperOS (PowerKeeper):**
No tablet, acesse **Configurações → Apps → Omalauncher → Economia de bateria → Sem restrições**.

### 5. Instalar o ambiente Linux (Arch Linux ARM)

Dentro do próprio Omalauncher, inicie a instalação da camada Linux:
- Mantenha a tela ligada durante o download e extração do Arch Linux ARM.
- Ao concluir, rode `./scripts/check.sh` para confirmar os processos `proot`/`dbus`/`pulseaudio`/`foot` rodando sem kills.

### 6. Phantom Process Monitor (limite de 32 processos) — **opcional**

No Android 16 / HyperOS, o monitoramento de processos secundários vem ativo por padrão com limite **`max_phantom_processes=32`**. Com 1 terminal aberto em repouso, o Omalauncher já usa cerca de **9 de 32** slots (`libproot.so`, `dbus-daemon`, `pulseaudio`, `bash`, `foot`).

Nos testes iniciais (mais de 1 hora contínua), o `PolicyMaker` do HyperOS manteve o `dev.omalauncher` protegido como *Foreground Service* e não houve nenhum kill (`exit-info` zerado). Por isso, o `setup.sh` **não altera essa flag por padrão**.

Se ao rodar agentes de código (Node/Claude Code/Codex), compilações ou múltiplos terminais algum processo fechar sozinho com **`Signal 9`**, libere o limite sob demanda:

```bash
./scripts/setup.sh --disable-phantom
```

Ou manualmente:

```bash
adb shell settings put global settings_enable_monitor_phantom_procs false
adb shell device_config set_sync_disabled_for_tests persistent
adb shell device_config put activity_manager max_phantom_processes 2147483647
```

### 7. Aceleração por GPU no Redmi Pad 2 (`Mali-G57 MC2`)

Por padrão, o `proot` do Omalauncher inicia com renderização por software (`LIBGL_ALWAYS_SOFTWARE=1` e Vulkan via `lvp_icd.json`/Lavapipe):
- **Terminal, CLI, SSH, Neovim e agentes de IA:** o modo software já funciona bem e é o mais estável.
- **Apps gráficos Linux pesados (navegador, Electron/VS Code, 3D):** o Omalauncher oferece aceleração de GPU opt-in (Mesa/Zink) com suporte para GPUs **Mali** e Adreno 6xx+. Caso queira testar, ative diretamente nas **Configurações do Omalauncher** (seção Linux/GPU) e reinicie a sessão Linux; se houver artefatos ou travamentos na Mali-G57, basta desativar novamente.

## Colinha de uso diário

### Atalhos do Omalauncher (teclado físico)

| Atalho | Ação |
|---|---|
| `Super + D` | Abrir gaveta de apps com busca (Android + Linux) |
| `Super + T` | Abrir terminal (`foot`) |
| `Super + 1` até `9` | Trocar página/workspace na Home |
| `Super + W` | Fechar janela Linux atual |
| `Super + Esc` | Sair da janela/terminal Linux sem fechar |
| `Setas / Tab` | Navegar entre tiles, gaveta e widgets |
| `Enter` / segurar `Enter` | Abrir item selecionado / editar tile |
| `Esc` | Voltar / fechar gaveta ou painel |

*(No toque: deslizar para cima abre a gaveta de apps, deslizar para baixo abre o painel rápido e segurar um tile permite editar.)*

### Comandos úteis no Arch Linux ARM (`aarch64`)

```bash
# Verificar kernel e arquitetura (aarch64 — lembre de baixar binários arm64/aarch64, não x86_64)
uname -a

# Acessar arquivos do armazenamento interno do tablet
ls /sdcard

# Atualizar pacotes e instalar ferramentas essenciais
pacman -Syu
pacman -S fastfetch htop btop neovim git openssh
```

## Solução de problemas

- **ADB aparece `offline` ou `unauthorized` no HyperOS:** reinicie o daemon (`adb kill-server && adb devices`), desconecte/reconecte o cabo com a tela desbloqueada ou troque a porta/cabo USB. Se não aparecer o pop-up de autorização, desligue e religue **Depuração USB** nas *Opções do desenvolvedor*.
- **Nenhum atalho do teclado responde:** confirme no Bluetooth do tablet se o teclado não entrou em repouso ou ficou conectado em outro dispositivo (ex.: PC). Confirme também que você está na Home do Omalauncher e que `is_custom_shortcut_effective` está em `0` (`./scripts/check.sh`).

## Reverter tudo

Para voltar ao launcher padrão da Xiaomi (`com.miui.home`), restaurar os atalhos globais do HyperOS, reativar o teclado na tela com teclado físico (`show_ime_with_hard_keyboard=1`) e remover a whitelist de bateria:

```bash
./scripts/rollback.sh
```

Se também tiver desativado o Phantom Process Monitor e quiser restaurar o padrão:

```bash
./scripts/rollback.sh --restore-phantom
```
