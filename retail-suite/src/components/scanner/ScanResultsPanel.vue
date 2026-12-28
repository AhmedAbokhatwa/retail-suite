<template>
  <!-- ══ RIGHT: Results + History ══ -->
  <div class="flex flex-col flex-1 min-w-0 min-h-0 overflow-hidden">
    <!-- Right header -->
    <div
      class="flex items-center justify-between px-4 py-2.5 flex-shrink-0"
      style="border-bottom: 1px solid var(--card-border); background: var(--item-bg)"
    >
      <span
        class="text-[10px] font-bold uppercase tracking-[0.06em]"
        style="color: var(--text-muted)"
        >{{ __("Scan Results") }}</span
      >
      <span class="text-[11px]" style="color: var(--text-muted)">{{
        __("added · {0} total", [history.length])
      }}</span>
    </div>

    <!-- Resolving -->
    <div
      v-if="resolving"
      class="flex items-center justify-center gap-3 py-10"
      style="color: var(--text-muted)"
    >
      <div
        class="w-5 h-5 border-2 rounded-full animate-spin"
        style="border-color: var(--card-border); border-top-color: var(--focus-ring)"
      />
      <span class="text-sm">{{ __("Resolving…") }}</span>
    </div>

    <!-- Scroll area -->
    <div class="flex-1 overflow-y-auto min-h-0 p-4" style="scrollbar-width: thin">
      <!-- Confirmation card -->
      <Transition name="card-rise">
        <div
          v-if="pending && !resolving"
          class="rounded-[8px] overflow-hidden mb-4"
          :style="`border: 1px solid var(--card-border); border-top: 3px solid ${
            typeAccent[pending.type]
          };`"
        >
          <!-- Card header -->
          <div
            class="flex items-center gap-2 px-3.5 py-2"
            style="border-bottom: 1px solid var(--card-border); background: var(--item-bg)"
          >
            <span class="text-sm">{{ typeStyles[pending.type]?.icon }}</span>
            <span
              class="text-[11px] font-bold uppercase tracking-[0.05em]"
              :style="`color: ${typeAccent[pending.type]};`"
            >
              {{ typeLabels[pending.type] }}
            </span>
          </div>

          <!-- Card body -->
          <div class="px-3.5 py-3" style="background: var(--card-bg)">
            <div class="text-[14px] font-semibold leading-tight" style="color: var(--text-main)">
              {{ pending.item_name || pending.item_code }}
            </div>
            <div class="text-[11px] font-mono mt-0.5" style="color: var(--text-muted)">
              {{ pending.item_code }}
            </div>

            <div class="flex flex-wrap gap-1.5 mt-2.5">
              <span
                v-if="pending.serial_no"
                class="text-[11px] font-mono px-2 py-0.5 rounded-[4px]"
                style="background: var(--info-bg); color: var(--focus-ring)"
              >
                {{ __("S/N") }}: {{ pending.serial_no }}
              </span>
              <span
                v-if="pending.batch_no"
                class="text-[11px] font-mono px-2 py-0.5 rounded-[4px]"
                style="background: var(--warning-bg); color: var(--warning-border)"
              >
                {{ __("Batch") }}: {{ pending.batch_no }}
              </span>
              <span
                v-if="pending.uom"
                class="text-[10px] px-2 py-0.5 rounded-[4px]"
                style="
                  background: var(--item-bg);
                  color: var(--text-muted);
                  border: 1px solid var(--card-border);
                "
              >
                {{ pending.uom }}
              </span>
              <span
                v-if="pending.actual_qty !== undefined"
                class="text-[10px] px-2 py-0.5 rounded-[4px]"
                style="
                  background: var(--item-bg);
                  color: var(--text-muted);
                  border: 1px solid var(--card-border);
                "
              >
                {{ __("Stock") }}: {{ pending.actual_qty }}
              </span>
            </div>
          </div>

          <!-- Card actions -->
          <div
            class="flex gap-2 px-3.5 py-2.5"
            style="border-top: 1px solid var(--card-border); background: var(--item-bg)"
          >
            <button
              class="flex-1 flex items-center justify-center gap-1.5 py-2 rounded-[6px] text-[12px] font-semibold text-white transition-opacity hover:opacity-90"
              style="background: var(--focus-ring)"
              @click="$emit('confirm')"
            >
              <svg
                width="11"
                height="11"
                viewBox="0 0 24 24"
                fill="none"
                stroke="currentColor"
                stroke-width="2.5"
                stroke-linecap="round"
              >
                <path d="M12 5v14M5 12l7 7 7-7" />
              </svg>
              {{ __("Add to Cart") }}
            </button>
            <button
              class="px-4 py-2 rounded-[6px] text-[12px] font-medium transition-all"
              style="
                background: var(--item-bg);
                color: var(--text-sub);
                border: 1px solid var(--card-border);
              "
              @mouseover="(e) => (e.currentTarget.style.background = 'var(--nav-item-hover-bg)')"
              @mouseleave="(e) => (e.currentTarget.style.background = 'var(--item-bg)')"
              @click="$emit('cancel')"
            >
              {{ __("Cancel") }}
            </button>
          </div>
        </div>
      </Transition>

      <!-- Empty state -->
      <div
        v-if="!history.length && !pending && !resolving"
        class="flex flex-col items-center justify-center py-16 gap-2 text-center"
        style="color: var(--text-muted)"
      >
        <svg
          width="36"
          height="36"
          viewBox="0 0 24 24"
          fill="none"
          stroke="currentColor"
          stroke-width="1.5"
          stroke-linecap="round"
          style="opacity: 0.25"
        >
          <path
            d="M3 5h2M7 5h1M3 5v2M21 5h-2M17 5h-1M21 5v2M3 19h2M7 19h1M3 19v-2M21 19h-2M17 19h-1M21 19v-2"
          />
          <rect x="7" y="7" width="4" height="4" rx="0.5" />
          <rect x="13" y="7" width="4" height="4" rx="0.5" />
          <rect x="7" y="13" width="4" height="4" rx="0.5" />
        </svg>
        <p class="text-[13px]">{{ __("No scans yet") }}</p>
        <p class="text-[11px] opacity-60">{{ __("Use camera or type a value in the input") }}</p>
      </div>

      <!-- History header -->
      <div v-if="history.length" class="flex items-center justify-between mb-2">
        <span
          class="text-[10px] font-bold uppercase tracking-[0.06em]"
          style="color: var(--text-muted)"
          >{{ __("Recent scans") }}</span
        >
      </div>

      <!-- History list -->
      <TransitionGroup name="scan-list" tag="ul" class="flex flex-col gap-1.5 list-none p-0 m-0">
        <li
          v-for="item in history"
          :key="item.id"
          class="flex items-center gap-3 px-3 py-2.5 rounded-[7px] transition-colors"
          :style="
            item.pending
              ? `border: 1px solid var(--focus-ring); background: var(--info-bg);`
              : item.found
              ? `border: 1px solid var(--card-border); border-left: 3px solid #22c55e; background: var(--card-bg);`
              : `border: 1px solid var(--card-border); border-left: 3px solid #ef4444; background: var(--card-bg);`
          "
        >
          <span class="text-sm flex-shrink-0">{{ typeStyles[item.type]?.icon || "✗" }}</span>

          <div class="flex-1 min-w-0">
            <div class="text-[12px] font-semibold truncate" style="color: var(--text-main)">
              {{ item.item_name || item.rawValue }}
              <span
                v-if="item.type"
                class="text-[10px] font-normal"
                style="color: var(--text-muted)"
                >· {{ __(typeLabels[item.type]) }}</span
              >
            </div>
            <div class="text-[10px] font-mono truncate" style="color: var(--text-muted)">
              {{ item.found ? item.detail : item.message }}
            </div>
          </div>

          <button
            v-if="item.hasSerial && item.found"
            type="button"
            class="px-2 py-1 rounded-[6px] text-[11px] font-bold flex-shrink-0"
            style="border: 1px solid var(--focus-ring); color: var(--focus-ring)"
            @click="$emit('serials', item)"
          >
            {{ __("Serials") }} {{ item.required ? `${item.assigned}/${item.required}` : "" }}
          </button>

          <div class="flex flex-col items-end gap-0.5 flex-shrink-0">
            <span
              class="text-[11px] font-bold"
              :class="item.found ? 'text-green-500' : 'text-red-500'"
              >{{ item.pending ? "…" : item.found ? "✓" : "✗" }}</span
            >
            <span class="text-[10px]" style="color: var(--text-muted)">{{ item.time }}</span>
          </div>
        </li>
      </TransitionGroup>
    </div>
  </div>
</template>

<script setup>
import { typeLabels, typeStyles, typeAccent } from "./scanTypes";

defineProps({
  history: { type: Array, default: () => [] },
  pending: { type: Object, default: null },
  resolving: { type: Boolean, default: false },
});
defineEmits(["confirm", "cancel", "serials"]);
</script>

<style scoped>
.card-rise-enter-active {
  transition: all 0.2s ease-out;
}
.card-rise-enter-from {
  opacity: 0;
  transform: translateY(8px);
}
.card-rise-leave-active {
  transition: all 0.15s ease-in;
}
.card-rise-leave-to {
  opacity: 0;
  transform: translateY(4px);
}
.scan-list-enter-active {
  transition: all 0.2s ease;
}
.scan-list-enter-from {
  opacity: 0;
  transform: translateY(-5px);
}
</style>
