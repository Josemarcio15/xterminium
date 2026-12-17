<script lang="ts">
  import { getCurrentWindow } from "@tauri-apps/api/window";
  import SshModal from "../../features/settings/modals/SshModal.svelte";
  import ShortcutsModal from "../../features/settings/modals/ShortcutsModal.svelte";
  import PathsModal from "../../features/settings/modals/PathsModal.svelte";
  import CommandTriggersModal from "../../features/settings/modals/CommandTriggersModal.svelte";
  import AliasesModal from "../../features/settings/modals/AliasesModal.svelte";
  import ThemeModal from "../../features/settings/modals/ThemeModal.svelte";
  import ShellModal from "../../features/settings/modals/ShellModal.svelte";
  import ConfigLocationModal from "../../features/settings/modals/ConfigLocationModal.svelte";
  import AboutModal from "../../features/settings/modals/AboutModal.svelte";
  import Button from "@/shared/components/Button.svelte";
  import CpuIndicator from "../components/CpuIndicator.svelte";
  import { type SshHost, type TabItem } from "../../core/types";

  const appWindow = getCurrentWindow();

  interface Props {
    tabs: TabItem[];
    activeTabId: string;
    onSelectTab: (id: string) => void;
    onCloseTab: (id: string, e: MouseEvent) => void;
    onNewTab: () => void;
    onConnectSsh: (host: SshHost) => void;
    onNavigatePath: (path: string) => void;
    onToggleFileManager?: () => void;
    showFileManager?: boolean;
    onFocusActiveTab?: () => void;
  }

  let {
    tabs,
    activeTabId,
    onSelectTab,
    onCloseTab,
    onNewTab,
    onConnectSsh,
    onNavigatePath,
    onToggleFileManager,
    showFileManager,
    onFocusActiveTab,
  }: Props = $props();

  let showMenu = $state(false);
  let showPathsModal = $state(false);
  let showSshModal = $state(false);
  let showCommandsModal = $state(false);
  let showAliasesModal = $state(false);
  let showShortcutsModal = $state(false);
  let showThemeModal = $state(false);
  let showConfigLocationModal = $state(false);
  let showShellModal = $state(false);
  let showAboutModal = $state(false);
  let tabsScrollArea: HTMLDivElement | null = $state(null);

  function closeAllModals() {
    showPathsModal = false;
    showSshModal = false;
    showCommandsModal = false;
    showAliasesModal = false;
    showShortcutsModal = false;
    showThemeModal = false;
    showConfigLocationModal = false;
    showShellModal = false;
    showAboutModal = false;
    onFocusActiveTab?.();
  }

  function handleStartDragging(e: MouseEvent) {
    if (
      e.button === 0 &&
      !(e.target as HTMLElement).closest(
        "button, input, .tab, .modal-content, .actions-area",
      )
    ) {
      appWindow.startDragging();
    }
  }

  function handleTabsWheel(e: WheelEvent) {
    if (!tabsScrollArea) return;
    if (e.deltaY !== 0) {
      tabsScrollArea.scrollLeft += e.deltaY;
      e.preventDefault();
    } else if (e.deltaX !== 0) {
      tabsScrollArea.scrollLeft += e.deltaX;
    }
  }
</script>

<header
  data-tauri-drag-region
  style="-webkit-app-region: drag;"
  class="h-[38px] bg-(--bg-titlebar) border-b border-(--border-subtle) flex items-center justify-between pl-2.5 select-none relative z-[100] flex-nowrap overflow-visible"
  onmousedown={handleStartDragging}
  role="toolbar"
  tabindex="-1"
>
  <button
    style="-webkit-app-region: no-drag;"
    class="flex items-center gap-1.5 mr-3 px-2 py-1 rounded-(--btn-radius) bg-transparent border border-transparent border-r-(--border-subtle) rounded-r-none cursor-pointer shrink-0 hover:bg-black/5 dark:hover:bg-white/6 transition-all group"
    onclick={onNewTab}
    title="New Tab"
  >
    <img
      src="/terminal.svg"
      class="w-[18px] h-[18px] block shrink-0 pointer-events-none"
      alt="xterminium Logo"
    />
    <span
      class="text-xs font-semibold text-(--text-base) tracking-wide lowercase whitespace-nowrap pointer-events-none"
      >xterminium</span
    >
    <span
      class="text-[13px] font-semibold text-(--text-muted) inline-flex items-center justify-center w-4 h-4 rounded ml-0.5 leading-none shrink-0 group-hover:text-sky-400 group-hover:bg-sky-400/15 transition-all pointer-events-none"
      >+</span
    >
  </button>

  <div
    data-tauri-drag-region
    style="-webkit-app-region: drag;"
    class="flex-1 min-w-0 overflow-x-auto overflow-y-hidden flex items-center scroll-smooth scrollbar-none [&::-webkit-scrollbar]:hidden h-full"
    bind:this={tabsScrollArea}
    onwheel={handleTabsWheel}
  >
    <div
      data-tauri-drag-region
      style="-webkit-app-region: drag;"
      class="flex items-center gap-1 min-w-full h-full"
    >
      {#each tabs as tab (tab.id)}
        <div
          style="-webkit-app-region: no-drag;"
          class="shrink-0 flex items-center"
        >
          <Button
            variant={activeTabId === tab.id ? "tab-active" : "tab"}
            size="tab"
            onclick={() => onSelectTab(tab.id)}
          >
            <span
              class="w-1.5 h-1.5 rounded-full shrink-0 {tab.type === 'ssh'
                ? 'bg-sky-400 shadow-[0_0_6px_#38bdf8]'
                : tab.type === 'sftp'
                  ? 'bg-indigo-400 shadow-[0_0_6px_#818cf8]'
                  : 'bg-[#00e699]'}"
            ></span>
            <span class="max-w-[140px] overflow-hidden text-ellipsis"
              >{tab.title}</span
            >
            <span
              class="bg-transparent border-none text-inherit text-xs leading-none p-0.5 rounded cursor-pointer opacity-60 hover:opacity-100 hover:bg-black/10 dark:hover:bg-white/15 flex items-center justify-center shrink-0"
              onclick={(e) => {
                e.stopPropagation();
                onCloseTab(tab.id, e);
              }}
              onkeydown={(e) =>
                e.key === "Enter" &&
                (e.stopPropagation(),
                onCloseTab(tab.id, e as unknown as MouseEvent))}
              role="button"
              tabindex="0"
              title="Fechar aba"
            >
              <svg
                class="w-3 h-3"
                xmlns="http://www.w3.org/2000/svg"
                viewBox="0 0 24 24"
                fill="none"
                stroke="currentColor"
                stroke-width="2.5"
                stroke-linecap="round"
                stroke-linejoin="round"
              >
                <line x1="18" y1="6" x2="6" y2="18"></line>
                <line x1="6" y1="6" x2="18" y2="18"></line>
              </svg>
            </span>
          </Button>
        </div>
      {/each}
    </div>
  </div>

  <div
    style="-webkit-app-region: no-drag;"
    class="actions-area flex items-center h-full shrink-0"
  >
    <!-- Botão Diretórios Favoritos / Atalho Rápido -->
    <div class="relative">
      <button
        class="bg-transparent border-none outline-none p-1.5 rounded-md cursor-pointer flex items-center justify-center transition-all hover:bg-black/5 dark:hover:bg-white/10 hover:text-(--text-base) {showPathsModal
          ? 'bg-sky-400/15 text-sky-400'
          : 'text-(--text-muted)'}"
        onclick={() => {
          closeAllModals();
          showPathsModal = !showPathsModal;
        }}
        title="Diretórios favoritos (cd rápido)"
      >
        <!-- Ícone de Atalho / Pasta com seta de atalho -->
        <svg
          xmlns="http://www.w3.org/2000/svg"
          width="15"
          height="15"
          viewBox="0 0 24 24"
          fill="none"
          stroke="currentColor"
          stroke-width="2"
          stroke-linecap="round"
          stroke-linejoin="round"
        >
          <path d="M15 3h6v6"></path>
          <path d="M10 14L21 3"></path>
          <path d="M18 13v6a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V8a2 2 0 0 1 2-2h6"
          ></path>
        </svg>
      </button>

      <PathsModal
        show={showPathsModal}
        {activeTabId}
        onClose={() => (showPathsModal = false)}
        onNavigate={(path) => {
          showPathsModal = false;
          onNavigatePath(path);
        }}
      />
    </div>

    <!-- Atalho rápido: Conexões SSH -->
    <button
      class="bg-transparent border-none outline-none p-1.5 rounded-md cursor-pointer flex items-center justify-center transition-all hover:bg-black/5 dark:hover:bg-white/10 {showSshModal
        ? 'bg-sky-400/15 text-sky-400'
        : 'text-(--text-muted) hover:text-sky-400'}"
      onclick={() => {
        showMenu = false;
        closeAllModals();
        showSshModal = true;
      }}
      title="Conexões SSH"
    >
      <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
        <rect x="2" y="2" width="20" height="8" rx="2" ry="2"></rect>
        <rect x="2" y="14" width="20" height="8" rx="2" ry="2"></rect>
        <line x1="6" y1="6" x2="6.01" y2="6"></line>
        <line x1="6" y1="18" x2="6.01" y2="18"></line>
      </svg>
    </button>

    <!-- Atalho rápido: Gerenciador SFTP -->
    <button
      class="bg-transparent border-none outline-none p-1.5 rounded-md cursor-pointer flex items-center justify-center transition-all hover:bg-black/5 dark:hover:bg-white/10 {showFileManager
        ? 'bg-indigo-400/15 text-indigo-400'
        : 'text-(--text-muted) hover:text-indigo-400'}"
      onclick={() => {
        showMenu = false;
        closeAllModals();
        onToggleFileManager?.();
      }}
      title="Gerenciador de Arquivos (SFTP)"
    >
      <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
        <path d="M3 7v10a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2V9a2 2 0 0 0-2-2h-6l-2-2H5a2 2 0 0 0-2 2z"></path>
      </svg>
    </button>

    <!-- Menu Hamburguer com Ferramentas -->
    <div class="relative">
      <button
        class="bg-transparent border-none outline-none p-1.5 rounded-md cursor-pointer flex items-center justify-center transition-all hover:bg-black/5 dark:hover:bg-white/10 hover:text-(--text-base) {showMenu ||
        showSshModal ||
        showCommandsModal ||
        showShortcutsModal ||
        showThemeModal ||
        showConfigLocationModal ||
        showShellModal ||
        showAboutModal ||
        showFileManager
          ? 'bg-sky-400/15 text-sky-400'
          : 'text-(--text-muted)'}"
        onclick={() => (showMenu = !showMenu)}
        title="Menu de Ferramentas e Configurações"
      >
        <!-- Ícone Hambúrguer SVG -->
        <svg
          xmlns="http://www.w3.org/2000/svg"
          width="16"
          height="16"
          viewBox="0 0 24 24"
          fill="none"
          stroke="currentColor"
          stroke-width="2"
          stroke-linecap="round"
          stroke-linejoin="round"
        >
          <line x1="4" y1="6" x2="20" y2="6"></line>
          <line x1="4" y1="12" x2="20" y2="12"></line>
          <line x1="4" y1="18" x2="20" y2="18"></line>
        </svg>
      </button>

      <!-- Dropdown do Menu Hambúrguer -->
      {#if showMenu}
        <button
          type="button"
          class="fixed inset-0 z-[140] bg-transparent border-none cursor-default"
          onclick={() => (showMenu = false)}
          aria-label="Fechar menu"
        ></button>
        <div
          class="absolute top-9 right-0 w-56 bg-(--bg-panel) border border-(--border-panel) rounded-xl shadow-xl p-1.5 z-[150] flex flex-col gap-0.5 text-xs text-(--text-base)"
          role="menu"
          tabindex="-1"
        >
          <!-- Item: Conexões SSH -->
          <button
            type="button"
            class="flex items-center gap-2.5 px-2.5 py-1.5 rounded-md hover:bg-white/10 hover:text-(--text-base) transition-all text-left w-full cursor-pointer border-none bg-transparent text-(--text-base)"
            onclick={() => {
              showMenu = false;
              closeAllModals();
              showSshModal = true;
            }}
          >
            <svg
              class="text-sky-400 shrink-0"
              xmlns="http://www.w3.org/2000/svg"
              width="14"
              height="14"
              viewBox="0 0 24 24"
              fill="none"
              stroke="currentColor"
              stroke-width="2"
              stroke-linecap="round"
              stroke-linejoin="round"
            >
              <rect x="2" y="2" width="20" height="8" rx="2" ry="2"></rect>
              <rect x="2" y="14" width="20" height="8" rx="2" ry="2"></rect>
              <line x1="6" y1="6" x2="6.01" y2="6"></line>
              <line x1="6" y1="18" x2="6.01" y2="18"></line>
            </svg>
            <span class="flex-1">Conexões SSH</span>
          </button>

          <!-- Item: Comandos & Autocomplete -->
          <button
            type="button"
            class="flex items-center gap-2.5 px-2.5 py-1.5 rounded-md hover:bg-white/10 hover:text-(--text-base) transition-all text-left w-full cursor-pointer border-none bg-transparent text-(--text-base)"
            onclick={() => {
              showMenu = false;
              closeAllModals();
              showCommandsModal = true;
            }}
          >
            <svg
              class="text-amber-400 shrink-0"
              xmlns="http://www.w3.org/2000/svg"
              width="14"
              height="14"
              viewBox="0 0 24 24"
              fill="none"
              stroke="currentColor"
              stroke-width="2"
              stroke-linecap="round"
              stroke-linejoin="round"
            >
              <polyline points="4 17 10 11 4 5"></polyline>
              <line x1="12" y1="19" x2="20" y2="19"></line>
            </svg>
            <span class="flex-1">Comandos de VPS</span>
          </button>

          <!-- Item: Aliases de Comandos -->
          <button
            type="button"
            class="flex items-center gap-2.5 px-2.5 py-1.5 rounded-md hover:bg-white/10 hover:text-(--text-base) transition-all text-left w-full cursor-pointer border-none bg-transparent text-(--text-base)"
            onclick={() => {
              showMenu = false;
              closeAllModals();
              showAliasesModal = true;
            }}
          >
            <svg
              class="text-amber-400 shrink-0"
              xmlns="http://www.w3.org/2000/svg"
              width="14"
              height="14"
              viewBox="0 0 24 24"
              fill="none"
              stroke="currentColor"
              stroke-width="2"
              stroke-linecap="round"
              stroke-linejoin="round"
            >
              <polygon points="13 2 3 14 12 14 11 22 21 10 12 10 13 2"
              ></polygon>
            </svg>
            <span class="flex-1">Aliases de Comandos</span>
          </button>

          <!-- Item: SFTP / Explorador Duplo -->
          <button
            type="button"
            class="flex items-center gap-2.5 px-2.5 py-1.5 rounded-md hover:bg-white/10 hover:text-(--text-base) transition-all text-left w-full cursor-pointer border-none bg-transparent text-(--text-base)"
            onclick={() => {
              showMenu = false;
              closeAllModals();
              onToggleFileManager?.();
            }}
          >
            <svg
              class="text-indigo-400 shrink-0"
              xmlns="http://www.w3.org/2000/svg"
              width="14"
              height="14"
              viewBox="0 0 24 24"
              fill="none"
              stroke="currentColor"
              stroke-width="2"
              stroke-linecap="round"
              stroke-linejoin="round"
            >
              <path d="M8 7h12m0 0l-4-4m4 4l-4 4m0 6H4m0 0l4 4m-4-4l4-4"></path>
            </svg>
            <span class="flex-1">Explorador SFTP</span>
          </button>

          <!-- Item: Shell do Terminal -->
          <button
            type="button"
            class="flex items-center gap-2.5 px-2.5 py-1.5 rounded-md hover:bg-white/10 hover:text-(--text-base) transition-all text-left w-full cursor-pointer border-none bg-transparent text-(--text-base)"
            onclick={() => {
              showMenu = false;
              closeAllModals();
              showShellModal = true;
            }}
          >
            <svg
              class="text-emerald-400 shrink-0"
              xmlns="http://www.w3.org/2000/svg"
              width="14"
              height="14"
              viewBox="0 0 24 24"
              fill="none"
              stroke="currentColor"
              stroke-width="2"
              stroke-linecap="round"
              stroke-linejoin="round"
            >
              <polyline points="4 17 10 11 4 5"></polyline>
              <line x1="12" y1="19" x2="20" y2="19"></line>
            </svg>
            <span class="flex-1">Shell do Terminal</span>
          </button>

          <!-- Item: Pasta de Configuração -->
          <button
            type="button"
            class="flex items-center gap-2.5 px-2.5 py-1.5 rounded-md hover:bg-white/10 hover:text-(--text-base) transition-all text-left w-full cursor-pointer border-none bg-transparent text-(--text-base)"
            onclick={() => {
              showMenu = false;
              closeAllModals();
              showConfigLocationModal = true;
            }}
          >
            <svg
              class="text-sky-400 shrink-0"
              xmlns="http://www.w3.org/2000/svg"
              width="14"
              height="14"
              viewBox="0 0 24 24"
              fill="none"
              stroke="currentColor"
              stroke-width="2"
              stroke-linecap="round"
              stroke-linejoin="round"
            >
              <path d="M22 19a2 2 0 0 1-2 2H4a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h5l2 3h9a2 2 0 0 1 2 2z"></path>
              <circle cx="12" cy="13" r="2"></circle>
            </svg>
            <span class="flex-1">Pasta de Configuração</span>
          </button>

          <div class="h-[1px] bg-(--border-subtle) my-1"></div>

          <!-- Item: Atalhos de Teclado -->
          <button
            type="button"
            class="flex items-center gap-2.5 px-2.5 py-1.5 rounded-md hover:bg-black/5 dark:hover:bg-white/10 hover:text-(--text-base) transition-all text-left w-full cursor-pointer border-none bg-transparent text-(--text-base)"
            onclick={() => {
              showMenu = false;
              closeAllModals();
              showShortcutsModal = true;
            }}
          >
            <svg
              class="text-(--text-muted) shrink-0"
              xmlns="http://www.w3.org/2000/svg"
              width="14"
              height="14"
              viewBox="0 0 24 24"
              fill="none"
              stroke="currentColor"
              stroke-width="2"
              stroke-linecap="round"
              stroke-linejoin="round"
            >
              <rect x="2" y="4" width="20" height="16" rx="2" ry="2"></rect>
              <line x1="7" y1="16" x2="17" y2="16"></line>
            </svg>
            <span class="flex-1">Atalhos de Teclado</span>
          </button>

          <!-- Item: Temas & Aparência -->
          <button
            type="button"
            class="flex items-center gap-2.5 px-2.5 py-1.5 rounded-md hover:bg-black/5 dark:hover:bg-white/10 hover:text-(--text-base) transition-all text-left w-full cursor-pointer border-none bg-transparent text-(--text-base)"
            onclick={() => {
              showMenu = false;
              closeAllModals();
              showThemeModal = true;
            }}
          >
            <svg
              class="text-violet-400 shrink-0"
              xmlns="http://www.w3.org/2000/svg"
              width="14"
              height="14"
              viewBox="0 0 24 24"
              fill="none"
              stroke="currentColor"
              stroke-width="2"
              stroke-linecap="round"
              stroke-linejoin="round"
            >
              <circle cx="13.5" cy="6.5" r="2.5"></circle>
              <circle cx="17.5" cy="10.5" r="2.5"></circle>
              <circle cx="8.5" cy="7.5" r="2.5"></circle>
              <circle cx="6.5" cy="12.5" r="2.5"></circle>
              <path d="M12 22c-4.97 0-9-2.69-9-6 0-1.6 1.4-3.1 3.5-4.2"></path>
              <path d="M16.5 19c1.93-1.11 3.5-2.6 3.5-4.2 0-.82-.29-1.6-.8-2.3"
              ></path>
            </svg>
            <span class="flex-1">Temas & Aparência</span>
          </button>

          <!-- Item: Sobre o xterminium -->
          <button
            type="button"
            class="flex items-center gap-2.5 px-2.5 py-1.5 rounded-md hover:bg-black/5 dark:hover:bg-white/10 hover:text-(--text-base) transition-all text-left w-full cursor-pointer border-none bg-transparent text-(--text-base)"
            onclick={() => {
              showMenu = false;
              closeAllModals();
              showAboutModal = true;
            }}
          >
            <svg
              class="text-sky-400 shrink-0"
              xmlns="http://www.w3.org/2000/svg"
              width="14"
              height="14"
              viewBox="0 0 24 24"
              fill="none"
              stroke="currentColor"
              stroke-width="2"
              stroke-linecap="round"
              stroke-linejoin="round"
            >
              <circle cx="12" cy="12" r="10"></circle>
              <line x1="12" y1="16" x2="12" y2="12"></line>
              <line x1="12" y1="8" x2="12.01" y2="8"></line>
            </svg>
            <span class="flex-1">Sobre</span>
          </button>
        </div>
      {/if}

      <!-- Modais Renderizados -->
      <SshModal
        show={showSshModal}
        onClose={() => {
          showSshModal = false;
          onFocusActiveTab?.();
        }}
        onConnect={(h) => {
          showSshModal = false;
          onConnectSsh(h);
        }}
      />

      <CommandTriggersModal
        show={showCommandsModal}
        onClose={() => {
          showCommandsModal = false;
          onFocusActiveTab?.();
        }}
      />

      <AliasesModal
        show={showAliasesModal}
        onClose={() => {
          showAliasesModal = false;
          onFocusActiveTab?.();
        }}
      />

      <ShortcutsModal
        show={showShortcutsModal}
        onClose={() => {
          showShortcutsModal = false;
          onFocusActiveTab?.();
        }}
      />

      <ThemeModal
        show={showThemeModal}
        onClose={() => {
          showThemeModal = false;
          onFocusActiveTab?.();
        }}
      />

      <ShellModal
        show={showShellModal}
        onClose={() => {
          showShellModal = false;
          onFocusActiveTab?.();
        }}
      />

      <ConfigLocationModal
        show={showConfigLocationModal}
        onClose={() => {
          showConfigLocationModal = false;
          onFocusActiveTab?.();
        }}
      />

      <AboutModal
        show={showAboutModal}
        onClose={() => {
          showAboutModal = false;
          onFocusActiveTab?.();
        }}
      />
    </div>

    <CpuIndicator />

    <div class="w-[1px] h-3.5 bg-(--border-subtle) mx-1.5"></div>

    <button
      class="bg-transparent border-none outline-none text-(--text-muted) w-11 h-full flex items-center justify-center cursor-pointer hover:bg-black/5 dark:hover:bg-white/10 hover:text-(--text-base) transition-all"
      onclick={() => appWindow.minimize()}
      title="Minimizar"
    >
      <svg width="11" height="11" viewBox="0 0 12 12"
        ><rect fill="currentColor" width="10" height="1" x="1" y="6"
        ></rect></svg
      >
    </button>

    <button
      class="bg-transparent border-none outline-none text-(--text-muted) w-11 h-full flex items-center justify-center cursor-pointer hover:bg-black/5 dark:hover:bg-white/10 hover:text-(--text-base) transition-all"
      onclick={() => appWindow.toggleMaximize()}
      title="Maximizar"
    >
      <svg width="11" height="11" viewBox="0 0 12 12"
        ><rect
          fill="none"
          stroke="currentColor"
          width="9"
          height="9"
          x="1.5"
          y="1.5"
        ></rect></svg
      >
    </button>

    <button
      class="bg-transparent border-none outline-none text-(--text-muted) w-11 h-full flex items-center justify-center cursor-pointer hover:bg-[#e81123] hover:text-white transition-all"
      onclick={() => appWindow.close()}
      title="Fechar"
    >
      <svg width="11" height="11" viewBox="0 0 12 12"
        ><polygon
          fill="currentColor"
          points="11 1.7 10.3 1 6 5.3 1.7 1 1 1.7 5.3 6 1 10.3 1.7 11 6 6.7 10.3 11 11 10.3 6.7 6"
        ></polygon></svg
      >
    </button>
  </div>
</header>
