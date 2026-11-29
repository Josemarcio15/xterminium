<script lang="ts">
  interface Props {
    directories: string[];
    selectedIndex: number;
    matchedQuery: string;
    typedFull?: string;
    totalMatches: number;
    position: { x: number; y: number };
    isLoading?: boolean;
    onSelect?: (dirName: string, isTypedOption?: boolean) => void;
  }

  let {
    directories,
    selectedIndex,
    matchedQuery,
    typedFull = "",
    totalMatches,
    position,
    isLoading = false,
    onSelect,
  }: Props = $props();

  let listContainer: HTMLDivElement | null = $state(null);
  let itemRefs: (HTMLDivElement | null)[] = $state([]);

  $effect(() => {
    if (selectedIndex >= 0 && itemRefs[selectedIndex]) {
      itemRefs[selectedIndex]?.scrollIntoView({ block: "nearest" });
    }
  });
</script>

{#if isLoading && directories.length === 0}
  <div
    class="fixed z-50 pointer-events-none select-none animate-in fade-in zoom-in-95 duration-100 ease-out"
    style="left: {position.x}px; top: {position.y}px;"
  >
    <div
      class="flex items-center gap-2 px-3 py-2 rounded-lg bg-(--bg-card,#18181b)/95 backdrop-blur-md border border-red-500/30 shadow-2xl shadow-black/50 text-xs font-mono text-(--text-muted)"
    >
      <span class="w-3 h-3 rounded-full border-2 border-red-400 border-t-transparent animate-spin"></span>
      <span>Carregando pastas...</span>
    </div>
  </div>
{:else if directories.length > 0}
  <div
    class="fixed z-50 pointer-events-auto select-none animate-in fade-in zoom-in-95 duration-100 ease-out"
    style="left: {position.x}px; top: {position.y}px;"
  >
    <!-- Card Flutuante Estilo Inline / Floating Pill (idêntico ao InlineAutocompletePopup) -->
    <div
      class="flex flex-col rounded-lg bg-(--bg-card,#18181b)/95 backdrop-blur-md border border-red-500/30 shadow-2xl shadow-black/50 text-xs font-mono overflow-hidden max-w-[500px]"
    >
      <!-- Se houver mais de 1 sugestão, exibe barra superior com dica do Tab -->
      {#if directories.length > 1}
        <div
          class="flex items-center justify-between px-2.5 py-1 bg-white/5 border-b border-white/10 text-[10px] text-(--text-muted) gap-3"
        >
          <span class="flex items-center gap-1 font-semibold text-red-400">
            <span>📁</span>
            <span>Pastas ({directories.length}{#if totalMatches > directories.length} de {totalMatches}{/if})</span>
          </span>
          <div class="flex items-center gap-1 text-[9px] text-zinc-400">
            <kbd class="px-1 py-0.5 bg-white/10 rounded border border-white/15 text-zinc-300 font-semibold">Tab ⇥</kbd>
            <span class="text-zinc-500">alternar</span>
            <kbd class="px-1 py-0.5 bg-white/10 rounded border border-white/15 text-zinc-300 font-semibold ml-1">↵ Enter</kbd>
          </div>
        </div>
      {/if}

      <!-- Lista de sugestões inline -->
      <div
        bind:this={listContainer}
        class="flex flex-col p-1 gap-0.5 max-h-[180px] overflow-y-auto overflow-x-hidden scroll-smooth"
      >
        {#each directories as dir, idx}
          {@const isSelected = idx === selectedIndex}
          {@const isTypedOption = idx === 0 && typedFull.length > 0 && dir === typedFull}
          {@const matchIdx = !isTypedOption && matchedQuery.length > 0
            ? dir.toLowerCase().indexOf(matchedQuery.toLowerCase())
            : -1}
          {@const beforeMatch = matchIdx > 0 ? dir.slice(0, matchIdx) : ""}
          {@const matchedPart = matchIdx >= 0 ? dir.slice(matchIdx, matchIdx + matchedQuery.length) : ""}
          {@const afterMatch = matchIdx >= 0 ? dir.slice(matchIdx + matchedQuery.length) : dir}
          <!-- svelte-ignore a11y_click_events_have_key_events -->
          <!-- svelte-ignore a11y_no_static_element_interactions -->
          <div
            bind:this={itemRefs[idx]}
            class="flex items-center justify-between gap-3 px-2 py-1 rounded cursor-pointer transition-all {isSelected
              ? 'bg-red-500/15 border border-red-500/30 text-zinc-100'
              : 'text-zinc-400 border border-transparent hover:bg-white/5 hover:text-zinc-200'}"
            onclick={() => onSelect?.(dir, isTypedOption)}
          >
            <div class="flex items-baseline gap-1.5 whitespace-nowrap min-w-0">
              {#if isSelected}
                <span class="text-[10px] text-red-400 font-bold shrink-0">{isTypedOption ? "⌨️" : "📁"}</span>
              {:else}
                <span class="w-2.5 shrink-0"></span>
              {/if}

              <!-- Texto da pasta com trecho correspondente em destaque -->
              <span class="text-xs font-semibold tracking-wide shrink-0 font-mono">{#if isTypedOption}<span
                  class={isSelected
                    ? "underline decoration-red-400 decoration-2 underline-offset-4 text-red-300 font-bold"
                    : "text-zinc-300 font-medium"}
                >{dir}</span>{:else}<span class={isSelected ? "text-zinc-100" : "text-zinc-400"}>{beforeMatch}</span>{#if matchedPart}<span
                    class={isSelected
                      ? "underline decoration-red-400 decoration-2 underline-offset-4 text-red-300 font-bold"
                      : "underline decoration-red-400/70 decoration-2 underline-offset-4 text-red-300/80 font-semibold"}
                  >{matchedPart}</span>{/if}<span class={isSelected ? "text-zinc-100" : "text-zinc-400"}>{afterMatch}</span>{/if}</span>
            </div>

            {#if isSelected && directories.length === 1}
              <!-- Badge Enter se houver apenas 1 sugestão -->
              <div class="flex items-center gap-1 pl-1 border-l border-zinc-700/60 ml-1 shrink-0">
                <kbd
                  class="px-1.5 py-0.5 text-[10px] font-semibold text-zinc-300 bg-zinc-800/80 rounded border border-zinc-600/60 shadow-sm"
                >
                  ↵ Enter
                </kbd>
              </div>
            {/if}
          </div>
        {/each}
      </div>
    </div>
  </div>
{/if}
