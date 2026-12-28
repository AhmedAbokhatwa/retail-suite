<template>
  <!-- ── BODY: Phone QR tab ── -->
  <div
    class="flex flex-1 min-h-0 overflow-hidden items-start justify-center p-6 overflow-y-auto"
    style="background: var(--card-bg)"
  >
    <div class="flex flex-col items-center gap-4 w-full max-w-sm">
      <!-- Status pill -->
      <div
        class="flex items-center gap-1.5 px-3 py-1 rounded-full text-xs font-medium"
        :style="
          isListening ? 'background:#dcfce7; color:#16a34a;' : 'background:#fef9c3; color:#ca8a04;'
        "
      >
        <div
          class="w-2 h-2 rounded-full"
          :class="isListening ? 'bg-green-500 animate-pulse' : 'bg-yellow-400'"
        />
        {{ isListening ? __("Listening for barcodes…") : __("Initializing…") }}
      </div>

      <!-- QR canvas -->
      <div
        class="relative rounded-xl p-3"
        style="background: #fff; border: 1px solid var(--card-border)"
      >
        <canvas ref="qrCanvas" class="block" />
        <div class="absolute inset-3 overflow-hidden rounded-lg pointer-events-none">
          <div class="qr-scan-line" />
        </div>
      </div>

      <!-- Session URL + copy -->
      <div class="w-full">
        <p class="text-xs text-center mb-1" style="color: var(--text-muted)">
          {{ __("Session ID") }}
        </p>
        <div
          class="flex items-center gap-2 px-3 py-2 rounded-lg"
          style="background: var(--item-bg); border: 1px solid var(--card-border)"
        >
          <code class="flex-1 text-xs truncate font-mono" style="color: var(--text-main)">{{
            sessionId
          }}</code>
          <button
            class="text-xs px-2 py-0.5 rounded-md font-medium transition-all"
            style="background: var(--info-bg); color: var(--focus-ring)"
            @click="copyQrUrl"
          >
            {{ qrCopied ? __("✓ Copied") : __("Copy URL") }}
          </button>
        </div>
      </div>

      <!-- Last scanned feedback -->
      <Transition name="card-rise">
        <div
          v-if="qrLastScanned"
          class="w-full flex items-center gap-2 px-3 py-2 rounded-lg"
          style="background: #f0fdf4; border: 1px solid #bbf7d0"
        >
          <svg
            class="w-4 h-4 text-green-500 shrink-0"
            viewBox="0 0 24 24"
            fill="none"
            stroke="currentColor"
            stroke-width="2.5"
          >
            <path d="M20 6L9 17l-5-5" />
          </svg>
          <div class="min-w-0">
            <p class="text-xs font-semibold text-green-700 truncate">
              {{ qrLastScanned.barcode }}
            </p>
            <p class="text-xs text-green-600">{{ __("Added to cart ✓") }}</p>
          </div>
        </div>
      </Transition>

      <!-- Steps -->
      <ol class="w-full space-y-1.5">
        <li
          v-for="(step, i) in qrSteps"
          :key="i"
          class="flex items-start gap-2 text-xs"
          style="color: var(--text-muted)"
        >
          <span
            class="shrink-0 w-4 h-4 rounded-full flex items-center justify-center text-[10px] font-bold mt-px"
            style="background: var(--info-bg); color: var(--focus-ring)"
            >{{ i + 1 }}</span
          >
          {{ __(step) }}
        </li>
      </ol>
    </div>
  </div>
</template>

<script setup>
import { ref, watch, nextTick, onUnmounted } from "vue";
import { useMobileScanSession } from "@/services/useMobileScanSession";

const props = defineProps({ active: { type: Boolean, default: false } });
const emit = defineEmits(["paired"]);

// ── QR Session (Phone tab) ─────────────────────────────────────────
const {
  sessionId,
  isListening,
  lastScanned: qrLastScanned,
  pairingConfirmed,
  startListening,
  stopListening,
  getScannerUrl,
} = useMobileScanSession();

const qrCanvas = ref(null);
const qrCopied = ref(false);

const qrSteps = [
  "Open your phone camera or QR reader",
  "Scan the QR code above",
  "The scanner page opens in your browser",
  "Scan product barcodes – cart updates instantly",
];

const generateQR = async () => {
  await nextTick();
  if (!qrCanvas.value) return;
  try {
    let QRCode;
    try {
      QRCode = (await import("qrcode")).default;
    } catch {
      renderQRFallback();
      return;
    }
    const url = getScannerUrl();
    await QRCode.toCanvas(qrCanvas.value, url, {
      width: 220,
      margin: 1,
      color: { dark: "#0f172a", light: "#ffffff" },
      errorCorrectionLevel: "M",
    });
  } catch {
    renderQRFallback();
  }
};

const renderQRFallback = () => {
  const url = getScannerUrl();
  const apiUrl = `https://api.qrserver.com/v1/create-qr-code/?size=220x220&data=${encodeURIComponent(
    url
  )}&color=0f172a&bgcolor=ffffff`;
  const canvas = qrCanvas.value;
  if (!canvas) return;
  const ctx = canvas.getContext("2d");
  canvas.width = 220;
  canvas.height = 220;
  const img = new Image();
  img.crossOrigin = "anonymous";
  img.onload = () => ctx.drawImage(img, 0, 0, 220, 220);
  img.onerror = () => {
    ctx.fillStyle = "#f1f5f9";
    ctx.fillRect(0, 0, 220, 220);
    ctx.fillStyle = "#475569";
    ctx.font = "11px monospace";
    ctx.fillText("QR Error – copy URL below", 8, 110);
  };
  img.src = apiUrl;
};

const copyQrUrl = async () => {
  try {
    await navigator.clipboard.writeText(getScannerUrl());
  } catch {
    const el = document.createElement("textarea");
    el.value = getScannerUrl();
    document.body.appendChild(el);
    el.select();
    document.execCommand("copy");
    document.body.removeChild(el);
  }
  qrCopied.value = true;
  setTimeout(() => {
    qrCopied.value = false;
  }, 2000);
};

watch(
  () => props.active,
  (active) => {
    if (active) {
      startListening();
      generateQR();
    } else {
      stopListening();
    }
  }
);

watch(pairingConfirmed, (value) => {
  if (value) {
    stopListening();
    emit("paired");
  }
});

onUnmounted(stopListening);
</script>

<style scoped>
.qr-scan-line {
  position: absolute;
  left: 0;
  right: 0;
  height: 2px;
  background: linear-gradient(90deg, transparent, var(--focus-ring), transparent);
  animation: beam 2s linear infinite;
  border-radius: 1px;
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
</style>
