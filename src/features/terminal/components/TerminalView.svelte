<script lang="ts">
  import { onMount, onDestroy } from "svelte";
  import { Terminal } from "@xterm/xterm";
  import { FitAddon } from "@xterm/addon-fit";
  import { WebglAddon } from "@xterm/addon-webgl";
  import "@xterm/xterm/css/xterm.css";
  import { type SshHost, hasBackgroundEffect } from "../../../core/types";
  import { PtyService, SftpService } from "../../../core/services";
  import PasswordModal from "../../sftp/components/PasswordModal.svelte";
  import { configStore } from "../../../core/stores/config.svelte";
  import SshAutocompleteDropdown from "./SshAutocompleteDropdown.svelte";
  import VpsPipelineDropdown from "./VpsPipelineDropdown.svelte";
  import ArgsDualColumnModal from "./ArgsDualColumnModal.svelte";
  import DirectoryAutocompleteDropdown from "./DirectoryAutocompleteDropdown.svelte";
  import InlineAutocompletePopup from "./InlineAutocompletePopup.svelte";
  import CdInlineAutocompletePopup from "./CdInlineAutocompletePopup.svelte";
  import { useAliasSuggestion } from "../composables/useAliasSuggestion.svelte";
  import { useVpsAutocomplete } from "../composables/useVpsAutocomplete.svelte";
  import { useDirectoryAutocomplete } from "../composables/useDirectoryAutocomplete.svelte";
  import { useCdAutocomplete } from "../composables/useCdAutocomplete.svelte";
  import { createTerminalKeyHandler } from "../composables/useTerminalShortcuts";

  interface Props {
    id: string;
    type: "local" | "ssh";
    sshInfo?: SshHost;
    initialPath?: string;
    active: boolean;
    onNewTab: () => void;
    onConnectSsh?: (host: SshHost) => void;
  }

  let { id, type, sshInfo, initialPath, active, onNewTab, onConnectSsh }: Props = $props();

  let container = $state<HTMLDivElement | null>(null);
  let term: Terminal | null = null;
  let fitAddon: FitAddon | null = null;
  let webglAddon: WebglAddon | null = null;
  let resizeObserver: ResizeObserver | null = null;

  // Autenticação SFTP em background para Path Suggestion no SSH
  let hasAttemptedSftpConnect = false;
  let showSshAuthModal = $state(false);
  let sshAuthPassphraseOnly = $state(false);
  let sshAuthRequirePassword = $state(false);
  let sshAuthError = $state("");
  let isSshAuthConnecting = $state(false);

  $effect(() => {
    if (type === "ssh" && sshInfo && !hasAttemptedSftpConnect) {
      hasAttemptedSftpConnect = true;
      connectSftpForPathSuggestion();
    }
  });

  async function connectSftpForPathSuggestion(password?: string, keyPassphrase?: string) {
    if (!sshInfo?.ip || !sshInfo?.user) return;
    isSshAuthConnecting = true;
    sshAuthError = "";
    try {
      await SftpService.connect({
        host: sshInfo.ip,
        port: sshInfo.port ? parseInt(sshInfo.port, 10) || 22 : 22,
        user: sshInfo.user,
        password,
        key_path: sshInfo.key || undefined,
        key_passphrase: keyPassphrase,
      });
      showSshAuthModal = false;
      if (password) {
        PtyService.writePty(id, `${password}\n`).catch(() => {});
      }
    } catch (err: any) {
      const msg = String(err);
      if (msg.includes("PASSPHRASE_REQUIRED")) {
        sshAuthPassphraseOnly = true;
        sshAuthRequirePassword = false;
        showSshAuthModal = true;
      } else if (msg.includes("AUTH_FAILED")) {
        sshAuthPassphraseOnly = false;
        sshAuthRequirePassword = true;
        sshAuthError = showSshAuthModal ? "Senha ou passphrase incorreta." : "";
        showSshAuthModal = true;
      }
    } finally {
      isSshAuthConnecting = false;
    }
  }

  /**
   * Renderer WebGL (GPU): texto mais fluido e fonte nítida em muitas linhas.
   * Carregado apenas quando a aba está visível, pois cada terminal consome um
   * contexto WebGL (o navegador limita a ~16 por página). Se o WebGL2 não
   * estiver disponível, o xterm continua no renderer DOM sem quebrar nada.
   */
  function enableWebglRenderer() {
    if (!term || webglAddon) return;
    try {
      const addon = new WebglAddon();
      addon.onContextLoss(() => {
        addon.dispose();
        if (webglAddon === addon) webglAddon = null;
      });
      term.loadAddon(addon);
      webglAddon = addon;
      fitAddon?.fit();
    } catch (err) {
      console.warn("[xterm] WebGL2 indisponível, mantendo renderer DOM:", err);
      webglAddon = null;
    }
  }

  function disableWebglRenderer() {
    if (!webglAddon) return;
    webglAddon.dispose();
    webglAddon = null;
  }

  // Composables modulares de Autocomplete e Sugestões
  const aliasSug = useAliasSuggestion(
    () => id,
    () => term,
    () => container,
  );

  const vpsAuto = useVpsAutocomplete(
    () => id,
    () => type,
    () => term,
    () => container,
    (host) => onConnectSsh?.(host),
  );

  const dirAuto = useDirectoryAutocomplete(
    () => id,
    () => type,
    () => term,
    () => container,
  );

  const cdAuto = useCdAutocomplete(
    () => id,
    () => type,
    () => term,
    () => container,
  );

  /**
   * Reavalia a sugestão de alias depois que o xterm **processou** a saída.
   *
   * O buffer do xterm só conhece a tecla digitada quando o shell a ecoa de
   * volta (`pty-out` -> `term.write`). Agendar por tempo fixo no `onData`
   * assume um echo instantâneo: no Windows o ConPTY + o repaint de linha do
   * PSReadLine devolvem o echo depois do prazo, então o buffer fica uma tecla
   * atrás — um alias de 3 letras só era reconhecido a partir da 3ª. Amarrando
   * ao processamento da saída o comportamento fica igual nos dois SOs.
   */
  let suggestionTimer: ReturnType<typeof setTimeout> | null = null;

  function scheduleSuggestionCheck() {
    if (suggestionTimer) return;
    suggestionTimer = setTimeout(async () => {
      suggestionTimer = null;
      vpsAuto.check(dirAuto.showDirDropdown || cdAuto.isOpen);
      const isDropdownOpen = vpsAuto.showDropdown || dirAuto.showDirDropdown;
      const isCd = await cdAuto.check(isDropdownOpen);
      aliasSug.check(isDropdownOpen || isCd);
    }, 16);
  }

  onMount(async () => {
    if (!container) return;

    const hasEffect = hasBackgroundEffect(configStore.theme);
    term = new Terminal({
      allowTransparency: true,
      cursorBlink: true,
      cursorStyle: "block",
      cursorInactiveStyle: "outline",
      fontFamily: '"DejaVu Sans Mono", "Noto Sans Mono", "JetBrains Mono", "Fira Code", monospace',
      fontSize: 14,
      lineHeight: configStore.theme.lineHeight || 1.25,
      theme: {
        background: hasEffect
          ? "rgba(0, 0, 0, 0.45)"
          : configStore.theme.terminalBg,
        foreground: configStore.theme.terminalFg,
        cursor:
          type === "ssh"
            ? configStore.theme.terminalCursorSsh
            : configStore.theme.terminalCursorLocal,
        selectionBackground: configStore.theme.terminalSelection,
      },
    });

    fitAddon = new FitAddon();
    term.loadAddon(fitAddon);
    term.open(container);
    fitAddon.fit();

    // GPU só na aba visível
    if (active) enableWebglRenderer();

    // Interceptador modular de atalhos de teclado
    const keyHandler = createTerminalKeyHandler(term, id, {
      onNewTab,
      hasActiveAlias: () =>
        aliasSug.suggestions.length > 0 && !!aliasSug.matchedPrefix,
      onAliasNext: () => aliasSug.next(),
      onAliasPrev: () => aliasSug.prev(),
      applyAlias: () => aliasSug.apply(),
      closeAlias: () => aliasSug.close(),

      hasActiveVps: () =>
        vpsAuto.showDualModal || (vpsAuto.showDropdown && vpsAuto.items.length > 0),
      onVpsNext: () => vpsAuto.next(),
      onVpsPrev: () => vpsAuto.prev(),
      onVpsSelect: () => vpsAuto.selectCurrent(),
      onVpsClose: () => vpsAuto.dismiss(),
      onVpsToggleColumn: () => vpsAuto.dualToggleColumn(),
      triggerVpsManual: () => {
        cdAuto.close();
        aliasSug.close();
        vpsAuto.trigger();
      },

      hasActiveDir: () =>
        dirAuto.showDirDropdown && dirAuto.filteredPaths.length > 0,
      onDirNext: () => dirAuto.next(),
      onDirPrev: () => dirAuto.prev(),
      onDirSelect: () => dirAuto.selectCurrent(),
      onDirClose: () => dirAuto.close(),
      triggerDirManual: () => {
        cdAuto.close();
        aliasSug.close();
        dirAuto.trigger();
      },

      hasActiveCd: () => cdAuto.isOpen && cdAuto.directories.length > 0,
      onCdNext: () => cdAuto.next(),
      onCdPrev: () => cdAuto.prev(),
      onCdSelect: () => cdAuto.selectCurrent(),
      onCdClose: () => cdAuto.close(),
    });

    term.attachCustomKeyEventHandler(keyHandler);

    // Inicia PTY
    if (type === "ssh" && sshInfo) {
      const portArg =
        sshInfo.port && sshInfo.port !== "22" ? ["-p", sshInfo.port] : [];
      const keyArg = sshInfo.key ? ["-i", sshInfo.key] : [];
      PtyService.spawnPty({
        id,
        cols: term.cols,
        rows: term.rows,
        command: "ssh",
        args: [...keyArg, ...portArg, `${sshInfo.user}@${sshInfo.ip}`],
      }).catch(console.error);
    } else {
      // Garante que a preferência de shell já foi carregada do disco
      await configStore.init();
      const shell = configStore.shells.default;
      PtyService.spawnPty({
        id,
        cols: term.cols,
        rows: term.rows,
        command: shell?.path || undefined,
        args: shell?.args && shell.args.length > 0 ? shell.args : undefined,
        cwd: initialPath,
      }).catch(console.error);
    }

    // Fluxo de dados e digitação
    term.onData((data) => {
      aliasSug.onUserInput();

      if (data === "\r" && term) {
        const buf = term.buffer.active;
        const line = buf.getLine(buf.baseY + buf.cursorY)?.translateToString(true).trim() || "";
        // Limpa apenas o scrollback (sem apagar o prompt de 2 linhas) ao executar `clear` ou `cls`
        if (/(?:^|\s|[$#>❯])\s*(clear|cls)$/i.test(line)) {
          setTimeout(() => term?.write("\x1b[3J"), 60);
        }
        // Limpa o cache de diretórios SSH ao mudar de pasta com `cd`
        if (/(?:^|\s|[$#>❯])\s*cd\b/i.test(line)) {
          cdAuto.clearRemoteCache();
        }
      }

      // Ignora teclas de navegação vazadas para o terminal caso algum dropdown ou sugestão esteja aberto
      if (
        (vpsAuto.showDropdown ||
          dirAuto.showDirDropdown ||
          cdAuto.isOpen ||
          aliasSug.suggestions.length > 0) &&
        (data === "\t" || data === "\x1b[Z")
      ) {
        return;
      }

      // Fecha dropdowns se o usuário der Enter ou sinais de cancelamento
      const isCancelOrEnter =
        data.includes("\r") ||
        data.includes("\n") ||
        data === "\x03" ||
        data === "\x15";

      if (vpsAuto.showDropdown && isCancelOrEnter) vpsAuto.close();
      if (dirAuto.showDirDropdown && isCancelOrEnter) dirAuto.close();
      if (cdAuto.isOpen && isCancelOrEnter) cdAuto.close();
      if (aliasSug.suggestions.length > 0 && isCancelOrEnter) aliasSug.close();

      PtyService.writePty(id, data).catch(console.error);

      // Reavalia imediatamente no onData para digitação rápida (apenas se não for Enter / cancel)
      if (!isCancelOrEnter) {
        scheduleSuggestionCheck();
      }
    });

    resizeObserver = new ResizeObserver(() => {
      fitAddon?.fit();
      if (term) {
        PtyService.resizePty(id, term.cols, term.rows).catch(console.error);
      }
    });
    resizeObserver.observe(container);

    setTimeout(() => {
      fitAddon?.fit();
      term?.focus();
    }, 50);
  });

  export function write(data: string) {
    if (!term) return;
    // O callback roda após o xterm parsear o chunk, com o buffer já atualizado.
    term.write(data, scheduleSuggestionCheck);
  }

  export function clear() {
    if (term) term.clear();
  }

  export function fitAndFocus() {
    if (fitAddon && term) {
      fitAddon.fit();
      term.focus();
      PtyService.resizePty(id, term.cols, term.rows).catch(console.error);
    }
  }

  // Atualiza tema do terminal reativamente quando a configuração muda
  $effect(() => {
    if (!term) return;
    const t = configStore.theme;
    const hasEffect = hasBackgroundEffect(t);
    term.options.theme = {
      background: hasEffect ? "rgba(0, 0, 0, 0.45)" : t.terminalBg,
      foreground: t.terminalFg,
      cursor: type === "ssh" ? t.terminalCursorSsh : t.terminalCursorLocal,
      selectionBackground: t.terminalSelection,
    };
    if (typeof t.lineHeight === "number") {
      term.options.lineHeight = t.lineHeight;
    }
    // Recalcula o tamanho caso o padding, fonte ou formato tenha sido alterado
    fitAddon?.fit();
    PtyService.resizePty(id, term.cols, term.rows).catch(console.error);
  });

  // Liga/desliga o renderer WebGL conforme a aba fica visível
  $effect(() => {
    if (!term) return;
    if (active) enableWebglRenderer();
    else disableWebglRenderer();
  });

  onDestroy(() => {
    if (suggestionTimer) clearTimeout(suggestionTimer);
    resizeObserver?.disconnect();
    disableWebglRenderer();
    PtyService.closePty(id).catch(console.error);
    if (term) term.dispose();
  });
</script>

<div
  bind:this={container}
  style="padding-bottom: var(--terminal-padding-bottom, 24px); padding-left: var(--terminal-padding-x, 12px); padding-right: var(--terminal-padding-x, 12px); padding-top: var(--terminal-padding-top, 8px);"
  class="absolute inset-0 box-border overflow-hidden {active
    ? 'visible pointer-events-auto z-2'
    : 'invisible pointer-events-none z-1'}"
></div>

{#if vpsAuto.showDualModal && active}
  <ArgsDualColumnModal
    show={vpsAuto.showDualModal}
    activeColumn={vpsAuto.activeColumn}
    arg1List={vpsAuto.arg1List}
    arg2List={vpsAuto.arg2List}
    selectedArg1Index={vpsAuto.selectedArg1Index}
    selectedArg2Index={vpsAuto.selectedArg2Index}
    position={vpsAuto.dropdownPosition}
    triggerCmd={vpsAuto.activeTrigger}
    onSelectColumn={vpsAuto.setColumn}
    onSelectArg1={vpsAuto.setArg1Index}
    onSelectArg2={vpsAuto.setArg2Index}
    onConfirm={vpsAuto.dualConfirm}
    onSkipToVps={vpsAuto.openVpsStep}
  />
{/if}

{#if vpsAuto.showDropdown && active}
  <VpsPipelineDropdown
    items={vpsAuto.items}
    selectedIndex={vpsAuto.selectedIndex}
    position={vpsAuto.dropdownPosition}
    stepTitle={vpsAuto.stepTitle}
    stepColor={vpsAuto.stepColor}
    onSelect={vpsAuto.apply}
  />
{/if}

{#if dirAuto.showDirDropdown && active}
  <DirectoryAutocompleteDropdown
    paths={dirAuto.filteredPaths}
    selectedIndex={dirAuto.selectedDirIndex}
    position={dirAuto.dirDropdownPosition}
    onSelect={dirAuto.apply}
  />
{/if}

{#if ((cdAuto.isOpen && cdAuto.directories.length > 0) || cdAuto.isLoading) && active}
  <CdInlineAutocompletePopup
    directories={cdAuto.directories}
    selectedIndex={cdAuto.selectedIndex}
    matchedQuery={cdAuto.matchedQuery}
    typedFull={cdAuto.typedFull}
    totalMatches={cdAuto.totalMatches}
    position={cdAuto.position}
    isLoading={cdAuto.isLoading}
    onSelect={cdAuto.apply}
  />
{/if}

{#if aliasSug.suggestions.length > 0 && active}
  <InlineAutocompletePopup
    suggestions={aliasSug.suggestions}
    selectedIndex={aliasSug.selectedIndex}
    matchedPrefix={aliasSug.matchedPrefix}
    position={aliasSug.position}
    onSelect={aliasSug.apply}
  />
{/if}

{#if showSshAuthModal && sshInfo && active}
  <PasswordModal
    isOpen={showSshAuthModal}
    sshUser={sshInfo.user}
    sshHost={sshInfo.ip}
    hasKey={!!sshInfo.key}
    initialPassphraseOnly={sshAuthPassphraseOnly}
    requireVpsPassword={sshAuthRequirePassword}
    errorMessage={sshAuthError}
    isConnecting={isSshAuthConnecting}
    onSubmit={(data) => connectSftpForPathSuggestion(data.password, data.passphrase)}
    onClose={() => {
      showSshAuthModal = false;
    }}
  />
{/if}

<style>
  :global(.xterm) {
    height: 100%;
    box-sizing: border-box;
    background-color: var(--terminal-bg, var(--bg-base));
  }

  :global(.xterm-viewport) {
    overflow-y: auto !important;
    overflow-x: hidden !important;
    background-color: var(--terminal-bg, var(--bg-base)) !important;
  }

  /* Efeitos de fundo (Matrix, Fogo, Gelo, Chuva): torna as camadas transparentes para a animação aparecer */
  :global(.matrix-rain-active .xterm) {
    background-color: transparent !important;
  }
  :global(.matrix-rain-active .xterm-viewport) {
    background-color: transparent !important;
  }
  :global(.matrix-rain-active .xterm-screen) {
    background-color: transparent !important;
  }
</style>
