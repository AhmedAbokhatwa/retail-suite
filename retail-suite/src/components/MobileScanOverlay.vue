<!-- components/MobileScanOverlay.vue -->
<template>
  <Teleport to="body">
    <!-- ══ OVERLAY ══ -->
    <Transition name="bu-overlay">
      <div
        v-if="modelValue"
        class="fixed inset-0 z-[9999] flex items-center justify-center p-4"
        style="background: rgba(0, 0, 0, 0.55); backdrop-filter: blur(3px)"
        @click.self="close"
        aria-modal="true"
        role="dialog"
        :aria-label="__('Product Scanner')"
      >
        <!-- ══ DIALOG ══ -->
        <Transition name="bu-dialog">
          <div
            v-if="modelValue"
            class="flex flex-col overflow-hidden rounded-[12px]"
            style="
              width: 95vw;
              height: 92vh;
              max-width: 1500px;
              background: var(--card-bg);
              border: 1px solid var(--card-border);
              box-shadow: 0 24px 64px rgba(0, 0, 0, 0.35), 0 0 0 1px rgba(255, 255, 255, 0.04);
            "
          >
            <!-- ── TOP BAR ── -->
            <div
              class="flex items-center justify-between px-4 py-2.5 flex-shrink-0"
              style="border-bottom: 1px solid var(--card-border); background: var(--item-bg)"
            >
              <div class="flex items-center gap-2">
                <span
                  class="flex items-center justify-center w-7 h-7 rounded-[6px] text-white flex-shrink-0"
                  style="background: var(--focus-ring)"
                >
                  <svg
                    width="14"
                    height="14"
                    viewBox="0 0 24 24"
                    fill="none"
                    stroke="currentColor"
                    stroke-width="2.2"
                    stroke-linecap="round"
                  >
                    <path
                      d="M3 5h2M7 5h1M3 5v2M21 5h-2M17 5h-1M21 5v2M3 19h2M7 19h1M3 19v-2M21 19h-2M17 19h-1M21 19v-2"
                    />
                    <rect x="7" y="7" width="4" height="4" rx="0.5" />
                    <rect x="13" y="7" width="4" height="4" rx="0.5" />
                    <rect x="7" y="13" width="4" height="4" rx="0.5" />
                    <path d="M13 13h1M16 13h1M13 16h4" />
                  </svg>
                </span>
                <span
                  class="text-[13px] font-bold tracking-[0.01em]"
                  style="color: var(--text-main)"
                  >{{ __("Product Scanner") }}</span
                >
                <span
                  class="text-[9px] font-bold px-1.5 py-0.5 rounded-[4px] tracking-[0.08em]"
                  style="background: var(--info-bg); color: var(--focus-ring)"
                  >{{ __("POS") }} {{ activeTab }}</span
                >
              </div>

              <div class="flex items-center gap-2">
                <!-- Fast mode -->
                <button
                  class="flex items-center gap-1.5 px-2.5 py-1 rounded-full text-[11px] font-bold transition-all duration-150"
                  :style="
                    fastMode
                      ? 'background: var(--info-bg); color: var(--focus-ring); border: 1px solid var(--focus-ring);'
                      : 'background: transparent; color: var(--text-muted); border: 1px solid var(--card-border);'
                  "
                  @click="fastMode = !fastMode"
                >
                  ⚡ {{ fastMode ? __("Fast") : __("Normal") }}
                </button>

                <!-- Status dot -->
                <div
                  class="w-2 h-2 rounded-full transition-colors"
                  :class="{
                    'bg-green-500 animate-pulse': socketStatus === 'connected',
                    'bg-amber-400': socketStatus === 'connecting',
                    'bg-red-500': socketStatus === 'error',
                  }"
                  :title="statusText"
                />

                <!-- Close -->
                <button
                  class="flex items-center justify-center w-7 h-7 rounded-[6px] border-none cursor-pointer transition-all duration-150"
                  style="background: transparent; color: var(--text-muted)"
                  @mouseover="
                    (e) => (e.currentTarget.style.background = 'var(--nav-item-hover-bg)')
                  "
                  @mouseleave="(e) => (e.currentTarget.style.background = 'transparent')"
                  @click="close"
                  :aria-label="__('Close')"
                >
                  <svg
                    width="14"
                    height="14"
                    viewBox="0 0 24 24"
                    fill="none"
                    stroke="currentColor"
                    stroke-width="2.5"
                    stroke-linecap="round"
                  >
                    <path d="M18 6 6 18M6 6l12 12" />
                  </svg>
                </button>
              </div>
            </div>

            <!-- ── TAB BAR ── -->
            <div
              class="flex flex-shrink-0"
              style="border-bottom: 1px solid var(--card-border); background: var(--item-bg)"
            >
              <button
                v-for="tab in [
                  { id: 'camera', label: __('Camera') },
                  { id: 'phone', label: __('Phone QR'), icon: '📱' },
                ]"
                :key="tab.id"
                class="flex items-center gap-1.5 px-5 py-2.5 text-[12px] font-semibold transition-all relative"
                :style="
                  activeTab === tab.id
                    ? 'color: var(--focus-ring); background: var(--card-bg);'
                    : 'color: var(--text-muted); background: transparent;'
                "
                @click="activeTab = tab.id"
              >
                <ScanBarcode v-if="tab.id === 'camera'" :size="16" :stroke-width="2" />
                <template v-else>{{ tab.icon }}</template>
                {{ tab.label }}
                <span
                  v-if="activeTab === tab.id"
                  class="absolute bottom-0 left-0 right-0 h-[2px] rounded-t"
                  style="background: var(--focus-ring)"
                />
              </button>
            </div>

            <!-- ── BODY: left camera + right panel tab ── -->
            <div v-show="activeTab === 'camera'" class="flex flex-1 min-h-0 overflow-hidden">
              <div
                class="flex flex-col md:flex-row flex-1 min-h-0 overflow-y-auto md:overflow-hidden"
              >
                <!-- ══ LEFT: Camera + Manual Input ══ -->
                <div
                  class="flex flex-col flex-shrink-0 overflow-hidden w-full md:w-[420px] md:border-r"
                  style="border-color: var(--card-border)"
                >
                  <!-- Camera viewport -->
                  <div
                    class="relative overflow-hidden flex-shrink-0 bg-black"
                    style="height: 280px"
                  >
                    <div ref="scannerEl" class="w-full h-full scanner-target" />

                    <!-- Corner markers -->
                    <div
                      class="absolute top-3 left-3 w-5 h-5 border-t-[3px] border-l-[3px] border-[var(--focus-ring)] rounded-tl z-[2]"
                    />
                    <div
                      class="absolute top-3 right-3 w-5 h-5 border-t-[3px] border-r-[3px] border-[var(--focus-ring)] rounded-tr z-[2]"
                    />
                    <div
                      class="absolute bottom-3 left-3 w-5 h-5 border-b-[3px] border-l-[3px] border-[var(--focus-ring)] rounded-bl z-[2]"
                    />
                    <div
                      class="absolute bottom-3 right-3 w-5 h-5 border-b-[3px] border-r-[3px] border-[var(--focus-ring)] rounded-br z-[2]"
                    />

                    <!-- Scan beam -->
                    <div
                      v-if="isScanning"
                      class="scan-beam absolute left-[8%] right-[8%] h-px z-[2]"
                      style="box-shadow: 0 0 6px var(--focus-ring)"
                    />

                    <!-- Type badge after scan -->
                    <Transition name="badge-pop">
                      <div
                        v-if="resolvedType"
                        class="absolute top-2.5 left-1/2 -translate-x-1/2 flex items-center gap-1.5 px-3 py-1 rounded-full text-[11px] font-bold z-[3] bg-white shadow-md"
                        :style="typeBadgeStyle[resolvedType]"
                      >
                        {{ typeStyles[resolvedType]?.icon }}
                        {{ __(typeLabels[resolvedType] || "") }}
                      </div>
                    </Transition>

                    <!-- Camera error overlay -->
                    <div
                      v-if="cameraError"
                      class="absolute inset-0 flex flex-col items-center justify-center z-[5] p-6 text-center"
                      style="background: rgba(0, 0, 0, 0.85)"
                    >
                      <ScanBarcode :size="32" :stroke-width="2" class="mb-2 text-white" />
                      <p class="text-sm text-white/80 font-medium">{{ cameraError }}</p>
                      <button
                        class="mt-3 px-4 py-1.5 rounded-[6px] text-xs font-bold text-white"
                        style="background: var(--focus-ring)"
                        @click="startScanner"
                      >
                        {{ __("Retry") }}
                      </button>
                    </div>

                    <!-- Start overlay -->
                    <div
                      v-if="!isScanning && !cameraError"
                      class="absolute inset-0 flex flex-col items-center justify-center z-[5] p-6 text-center"
                      style="background: rgba(0, 0, 0, 0.85)"
                    >
                      <ScanBarcode :size="32" :stroke-width="2" class="mb-2 text-white" />
                      <p class="text-sm font-medium" style="color: rgba(255, 255, 255, 0.7)">
                        {{ __("Tap to start camera") }}
                      </p>
                      <button
                        class="mt-3 px-4 py-1.5 rounded-[6px] text-xs font-bold text-white"
                        style="background: var(--focus-ring)"
                        @click="startScanner"
                      >
                        {{ __("Start Scanner") }}
                      </button>
                    </div>
                  </div>

                  <!-- Manual input -->
                  <div
                    class="flex gap-2 items-center px-3 py-2.5 flex-shrink-0"
                    style="border-bottom: 1px solid var(--card-border); background: var(--item-bg)"
                  >
                    <div class="relative flex-1">
                      <svg
                        class="absolute left-2.5 top-1/2 -translate-y-1/2 pointer-events-none"
                        style="color: var(--text-muted)"
                        width="13"
                        height="13"
                        viewBox="0 0 24 24"
                        fill="none"
                        stroke="currentColor"
                        stroke-width="2.2"
                        stroke-linecap="round"
                      >
                        <path
                          d="M3 5h2M7 5h1M3 5v2M21 5h-2M17 5h-1M21 5v2M3 19h2M7 19h1M3 19v-2M21 19h-2M17 19h-1M21 19v-2"
                        />
                      </svg>
                      <input
                        ref="manualInputRef"
                        v-model="manualInput"
                        type="text"
                        :placeholder="__('Barcode / Serial / Batch…')"
                        class="w-full pl-8 pr-7 py-1.5 rounded-[6px] text-[13px] font-mono outline-none transition-all"
                        style="
                          background: var(--input-bg);
                          color: var(--text-main);
                          border: 1.5px solid var(--focus-ring);
                        "
                        @keydown.enter="submitManual"
                        @keydown.escape="manualInput = ''"
                      />
                      <button
                        v-if="manualInput"
                        class="absolute right-2 top-1/2 -translate-y-1/2"
                        style="color: var(--text-muted)"
                        @click="manualInput = ''"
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
                          <path d="M18 6 6 18M6 6l12 12" />
                        </svg>
                      </button>
                    </div>
                    <button
                      class="flex items-center justify-center gap-1.5 px-3 py-1.5 rounded-[6px] text-[12px] font-semibold text-white transition-opacity disabled:opacity-40 disabled:cursor-not-allowed"
                      style="background: var(--focus-ring)"
                      :disabled="!manualInput.trim() || isResolving"
                      @click="submitManual"
                    >
                      <span v-if="isResolving" class="bu-spinner" />
                      <span v-else>{{ __("Send") }}</span>
                    </button>
                  </div>

                  <!-- Camera controls -->
                  <div
                    class="flex items-center gap-2 px-3 py-2 flex-shrink-0"
                    style="border-bottom: 1px solid var(--card-border); background: var(--item-bg)"
                  >
                    <button
                      v-if="isScanning"
                      class="flex-1 py-1.5 rounded-[6px] text-[11px] font-semibold text-white bg-red-500 hover:bg-red-600 transition-colors"
                      @click="stopScanner"
                    >
                      {{ __("Stop Camera") }}
                    </button>
                    <button
                      v-else
                      class="flex-1 py-1.5 rounded-[6px] text-[11px] font-semibold text-white transition-opacity"
                      style="background: var(--focus-ring)"
                      @click="startScanner"
                    >
                      {{ __("Start Camera") }}
                    </button>

                    <button
                      class="px-3 py-1.5 rounded-[6px] text-[11px] font-semibold transition-all"
                      style="
                        background: var(--item-bg);
                        color: var(--text-muted);
                        border: 1px solid var(--card-border);
                      "
                      @click="scanHistory = []"
                    >
                      {{ __("Clear") }}
                    </button>
                  </div>

                  <!-- Stats bar -->
                  <div
                    class="flex items-center gap-4 px-4 py-2.5 flex-shrink-0 mt-auto"
                    style="border-top: 1px solid var(--card-border); background: var(--item-bg)"
                  >
                    <div class="flex flex-col items-center gap-0.5">
                      <span class="text-[15px] font-extrabold text-green-500">{{
                        addedCount
                      }}</span>
                      <span
                        class="text-[9px] uppercase tracking-[0.06em]"
                        style="color: var(--text-muted)"
                        >{{ __("Added") }}</span
                      >
                    </div>
                    <div class="w-px h-5" style="background: var(--card-border)" />
                    <div class="flex flex-col items-center gap-0.5">
                      <span class="text-[15px] font-extrabold text-red-500">{{
                        notFoundCount
                      }}</span>
                      <span
                        class="text-[9px] uppercase tracking-[0.06em]"
                        style="color: var(--text-muted)"
                        >{{ __("Not Found") }}</span
                      >
                    </div>
                    <div class="w-px h-5" style="background: var(--card-border)" />
                    <div class="flex flex-col items-center gap-0.5">
                      <span class="text-[15px] font-extrabold" style="color: var(--text-main)">{{
                        scanHistory.length
                      }}</span>
                      <span
                        class="text-[9px] uppercase tracking-[0.06em]"
                        style="color: var(--text-muted)"
                        >{{ __("Total") }}</span
                      >
                    </div>
                    <div class="flex-1" />
                    <span
                      class="text-[10px] font-semibold px-2.5 py-1 rounded-full"
                      :style="
                        fastMode
                          ? 'background: var(--info-bg); color: var(--focus-ring);'
                          : 'background: var(--item-bg); color: var(--text-muted); border: 1px solid var(--card-border);'
                      "
                      >{{ fastMode ? __("⚡ Fast") : __("🔒 Normal") }}</span
                    >
                  </div>
                </div>

                <!-- right side: results, serial numbers or batch, on the same screen -->
                <div
                  class="scan-right-col flex flex-col flex-1 min-w-0 min-h-[60vh] md:min-h-0 overflow-hidden"
                >
                  <div
                    v-if="!cartStore.pendingBatch"
                    class="flex gap-1 px-3 py-2 flex-shrink-0"
                    style="border-bottom: 1px solid var(--card-border); background: var(--item-bg)"
                  >
                    <button
                      type="button"
                      class="px-3 py-1 rounded-full text-[12px] font-bold"
                      :style="
                        !serialStore.target
                          ? 'background: var(--focus-ring); color: #fff;'
                          : 'color: var(--text-muted);'
                      "
                      @click="serialStore.target = null"
                    >
                      {{ __("Scan Results") }} ({{ scanHistory.length }})
                    </button>
                    <button
                      v-if="firstSerialLine"
                      type="button"
                      class="px-3 py-1 rounded-full text-[12px] font-bold"
                      :style="
                        serialStore.target
                          ? 'background: var(--focus-ring); color: #fff;'
                          : 'color: var(--text-muted);'
                      "
                      @click="serialStore.target || serialStore.open(firstSerialLine)"
                    >
                      {{ __("Serial Numbers") }}
                    </button>
                  </div>
                  <BatchPanel v-if="cartStore.pendingBatch" />
                  <SerialPanel v-else-if="serialStore.target" />
                  <ScanResultsPanel
                    v-else
                    :history="scanHistory"
                    :pending="pendingConfirm"
                    :resolving="isResolving"
                    @confirm="confirmAdd"
                    @cancel="cancelConfirm"
                    @serials="openSerials"
                  />
                </div>
              </div>
            </div>

            <!-- ── BODY: Phone QR tab ── -->
            <PhoneScanTab
              v-show="activeTab === 'phone'"
              :active="activeTab === 'phone'"
              @paired="activeTab = 'camera'"
            />
          </div>
        </Transition>
      </div>
    </Transition>

    <!-- ══ TOAST ══ -->
    <Transition name="toast-pop">
      <div
        v-if="toast && modelValue"
        class="fixed bottom-5 left-1/2 -translate-x-1/2 flex items-center gap-3 px-4 py-3 rounded-[10px] z-[10000] shadow-xl pointer-events-none min-w-[260px] max-w-[90vw]"
        :class="{
          'bg-green-50 border border-green-200': toast.type === 'success',
          'bg-red-50   border border-red-200': toast.type === 'error',
          'bg-amber-50 border border-amber-200': toast.type === 'warning',
        }"
      >
        <span class="text-lg flex-shrink-0">{{ toast.icon }}</span>
        <div class="flex-1 min-w-0">
          <div
            class="text-[13px] font-semibold truncate"
            :class="{
              'text-green-800': toast.type === 'success',
              'text-red-800': toast.type === 'error',
              'text-amber-800': toast.type === 'warning',
            }"
          >
            {{ toast.title }}
          </div>
          <div v-if="toast.sub" class="text-[11px] text-gray-500 mt-0.5 truncate">
            {{ toast.sub }}
          </div>
        </div>
        <span
          v-if="toast.scanType"
          class="text-[10px] font-semibold px-2 py-0.5 rounded-full flex-shrink-0"
          style="background: var(--info-bg); color: var(--focus-ring)"
          >{{ __(typeLabels[toast.scanType]) }}</span
        >
      </div>
    </Transition>
  </Teleport>
</template>

<script setup>
import { ScanBarcode } from "lucide-vue-next";
import { ref, computed, watch, nextTick, onUnmounted } from "vue";
import { __ } from "@/i18n/index";
import { useSerialStore } from "@/stores/serial";
import { useCartStore } from "@/stores/cart";
import SerialPanel from "@/components/scanner/SerialPanel.vue";
import BatchPanel from "@/components/scanner/BatchPanel.vue";
import PhoneScanTab from "@/components/scanner/PhoneScanTab.vue";
import ScanResultsPanel from "@/components/scanner/ScanResultsPanel.vue";
import { useCameraScanner } from "@/components/scanner/useCameraScanner";
import { typeLabels, typeStyles } from "@/components/scanner/scanTypes";

const props = defineProps({
  modelValue: { type: Boolean, default: false },
});
const emit = defineEmits(["update:modelValue"]);
const close = () => {
  stopScanner();
  emit("update:modelValue", false);
};

const serialStore = useSerialStore();
const cartStore = useCartStore();

const firstSerialLine = computed(
  () =>
    cartStore.cart.find(
      (i) => i.has_serial_no && i.serials.length < cartStore.requiredSerials(i)
    ) || cartStore.cart.find((i) => i.has_serial_no)
);

// ── State ──────────────────────────────────────────────────────────
const activeTab = ref("camera"); // 'camera' | 'phone'
const fastMode = ref(true); // false: confirm before adding
const isResolving = ref(false);
const manualInput = ref("");
const manualInputRef = ref(null);
const scannerEl = ref(null);
const socketStatus = ref("connecting");
const scanHistory = ref([]);
const pendingConfirm = ref(null);
const resolvedType = ref("");
const toast = ref(null);
let toastTimer = null;
let resolvedTypeTimer = null;

const typeBadgeStyle = {
  plain: "color: var(--text-muted); border: 1px solid var(--card-border);",
  barcode: "color: var(--focus-ring); border: 1px solid var(--focus-ring);",
  serial: "color: #7c3aed; border: 1px solid #ddd6fe;",
  batch: "color: #d97706; border: 1px solid #fde68a;",
  serial_batch: "color: #0d9488; border: 1px solid #99f6e4;",
};

const addedCount = computed(() => scanHistory.value.filter((i) => i.found).length);
const notFoundCount = computed(() => scanHistory.value.filter((i) => !i.found).length);
const statusText = computed(
  () =>
    ({ connected: "Connected", connecting: "Connecting…", error: "Error" }[socketStatus.value] ||
    "")
);

// ── Scan handling ──────────────────────────────────────────────────
const record = (rawValue, result) => {
  if (result.kind) {
    resolvedType.value = result.kind;
    clearTimeout(resolvedTypeTimer);
    resolvedTypeTimer = setTimeout(() => {
      resolvedType.value = "";
    }, 2000);
  }

  const detail = [
    result.item_code,
    result.serial_no && `${__("S/N")}: ${result.serial_no}`,
    result.batch_no && `${__("Batch")}: ${result.batch_no}`,
  ]
    .filter(Boolean)
    .join("  ");

  scanHistory.value.unshift({
    id: Date.now() + Math.random(),
    rawValue,
    found: result.ok,
    type: result.kind,
    item_code: result.item_code,
    item_name: result.item_name,
    detail,
    message: result.message,
    hasSerial: result.kind === "serial" || result.kind === "serial_batch",
    required: result.required,
    assigned: result.assigned,
    time: new Date().toLocaleTimeString("en-US"),
  });
  if (scanHistory.value.length > 30) scanHistory.value.pop();

  if (result.ok) beepSuccess();
  showToast({
    type: result.ok ? "success" : "error",
    icon: result.ok ? "✓" : "✗",
    title: result.message,
    sub: result.item_name || rawValue,
    scanType: result.kind,
  });
};

// while the serial panel is shown, scans belong to that line only
const scanOptions = () => {
  const line = serialStore.target?.line;
  return {
    item_code: line?.item_code || null,
    batch_no: line?.batch_no || "",
    mode: line ? "serial" : "product",
    openManager: false, // the results list has its own Serials button
  };
};

const processValue = async (rawValue) => {
  if (pendingConfirm.value) return;
  isResolving.value = true;
  try {
    if (fastMode.value) {
      record(rawValue, await serialStore.scan(rawValue, scanOptions()));
      return;
    }
    const found = await serialStore.lookup(rawValue, scanOptions());
    if (!found.ok) return record(rawValue, serialStore.report(found));
    stopScanner();
    pendingConfirm.value = {
      rawValue,
      found,
      type: found.kind,
      item_code: found.item_code,
      item_name: found.item_name,
      serial_no: found.payload.serial_no,
      batch_no: found.payload.batch_no,
      uom: found.payload.uom,
      actual_qty: found.payload.actual_qty,
    };
  } finally {
    isResolving.value = false;
  }
};

const confirmAdd = () => {
  const pending = pendingConfirm.value;
  if (!pending) return;
  pendingConfirm.value = null;
  record(pending.rawValue, serialStore.commit(pending.found, scanOptions()));
  nextTick(() => startScanner());
};

const cancelConfirm = () => {
  pendingConfirm.value = null;
  nextTick(() => startScanner());
};

const openSerials = (entry) => serialStore.openForItem(entry.item_code);

const submitManual = async () => {
  const value = manualInput.value.trim();
  if (!value) return;
  manualInput.value = "";
  await processValue(value);
};

const { isScanning, cameraError, startScanner, stopScanner } = useCameraScanner({
  scannerEl,
  fastMode,
  onCode: processValue,
  onReady: () => {
    socketStatus.value = "connected";
  },
});

// ── Audio + toast ──────────────────────────────────────────────────
const beepSuccess = () => {
  try {
    const ctx = new (window.AudioContext || window.webkitAudioContext)();
    const osc = ctx.createOscillator();
    const gain = ctx.createGain();
    osc.connect(gain);
    gain.connect(ctx.destination);
    osc.frequency.value = 1046;
    gain.gain.setValueAtTime(0.3, ctx.currentTime);
    gain.gain.exponentialRampToValueAtTime(0.001, ctx.currentTime + 0.12);
    osc.start(ctx.currentTime);
    osc.stop(ctx.currentTime + 0.12);
  } catch {
    /* ignore */
  }
};

const showToast = (opts) => {
  toast.value = opts;
  if (toastTimer) clearTimeout(toastTimer);
  toastTimer = setTimeout(() => {
    toast.value = null;
  }, 2000);
};

// ── Lifecycle ───────────────────────────────────────────────────────
watch(
  () => props.modelValue,
  (open) => {
    if (open) {
      setTimeout(() => {
        if (serialStore.autoCamera) startScanner();
        nextTick(() => manualInputRef.value?.focus());
      }, 300);
    } else {
      stopScanner();
      pendingConfirm.value = null;
      toast.value = null;
      resolvedType.value = "";
      manualInput.value = "";
      activeTab.value = "camera";
    }
  }
);

watch(
  () => serialStore.target,
  (target) => {
    if (!target) return;
    activeTab.value = "camera";
    nextTick(() => manualInputRef.value?.focus());
  }
);
// the camera button on a card, pressed for a screen that is already open
watch(
  () => serialStore.autoCamera,
  (wanted) => {
    if (wanted && props.modelValue && !isScanning.value) setTimeout(startScanner, 300);
  }
);
// a removed cart line takes its serial panel with it
watch(
  () => cartStore.cart.length,
  () => {
    const line = serialStore.target?.line;
    if (line && !cartStore.cart.includes(line)) serialStore.target = null;
  }
);

onUnmounted(() => {
  clearTimeout(toastTimer);
  clearTimeout(resolvedTypeTimer);
});
</script>

<style scoped>
:deep(.scanner-target video) {
  width: 100% !important;
  height: 100% !important;
  object-fit: cover !important;
}
:deep(.scanner-target canvas) {
  display: none !important;
}
.scan-beam {
  background: linear-gradient(to right, transparent, var(--focus-ring), transparent);
  animation: beam 2.5s ease-in-out infinite;
}
.bu-spinner {
  display: inline-block;
  width: 12px;
  height: 12px;
  border: 2px solid rgba(255, 255, 255, 0.35);
  border-top-color: #fff;
  border-radius: 50%;
  animation: bu-spin 0.6s linear infinite;
}
@keyframes beam {
  0% {
    top: 10%;
    opacity: 0;
  }
  5% {
    opacity: 1;
  }
  95% {
    opacity: 1;
  }
  100% {
    top: 90%;
    opacity: 0;
  }
}
@keyframes bu-spin {
  to {
    transform: rotate(360deg);
  }
}
.bu-overlay-enter-active,
.bu-overlay-leave-active {
  transition: opacity 0.2s ease;
}
.bu-overlay-enter-from,
.bu-overlay-leave-to {
  opacity: 0;
}
.bu-dialog-enter-active,
.bu-dialog-leave-active {
  transition: opacity 0.2s ease, transform 0.22s ease;
}
.bu-dialog-enter-from,
.bu-dialog-leave-to {
  opacity: 0;
  transform: scale(0.97) translateY(8px);
}
.badge-pop-enter-active {
  transition: all 0.2s cubic-bezier(0.34, 1.56, 0.64, 1);
}
.badge-pop-enter-from {
  opacity: 0;
  transform: translateX(-50%) scale(0.8);
}
.badge-pop-leave-active {
  transition: all 0.15s ease-in;
}
.badge-pop-leave-to {
  opacity: 0;
  transform: translateX(-50%) scale(0.9);
}
.toast-pop-enter-active {
  transition: all 0.18s cubic-bezier(0.34, 1.56, 0.64, 1);
}
.toast-pop-enter-from {
  opacity: 0;
  transform: translateX(-50%) translateY(10px) scale(0.96);
}
.toast-pop-leave-active {
  transition: all 0.18s ease-in;
}
.toast-pop-leave-to {
  opacity: 0;
  transform: translateX(-50%) translateY(6px);
}
</style>
