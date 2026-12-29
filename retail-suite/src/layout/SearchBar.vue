<template>
  <div class="px-2 space-y-2">
    <div class="sticky top-0 z-0 flex flex-row gap-2 relative">
      <!-- Mode Toggle Button -->
      <div
        @click="switchMode()"
        class="absolute left-5 top-3 px-2 py-2 rounded-full text-white z-10 transition-colors duration-200 cursor-pointer"
        :class="{
          'animate-pulse': isScannerMode,
          'bg-slate-400': !isScannerMode,
          'bg-red-500': isLoading,
        }"
        :style="isScannerMode && !isLoading ? { backgroundColor: primaryColor } : {}"
        :title="getStatusTitle()"
      >
        <BarcodeScannerIcon v-if="isScannerMode" class="w-5 h-5" />
        <svg
          v-else
          xmlns="http://www.w3.org/2000/svg"
          class="h-6 w-6"
          fill="none"
          viewBox="0 0 24 24"
          stroke="currentColor"
        >
          <path
            stroke-linecap="round"
            stroke-linejoin="round"
            stroke-width="2"
            d="M21 21l-6-6m2-5a7 7 0 11-14 0 7 7 0 0114 0z"
          />
        </svg>
      </div>
      <!-- Loading Indicator -->
      <div v-if="isLoading" class="absolute right-16 top-3 px-2 py-2">
        <div
          class="animate-spin h-6 w-6 border-2 border-cyan-500 border-t-transparent rounded-full"
        ></div>
      </div>

      <!-- Results Count -->
      <div
        v-else-if="showResultsCount && modelValue && resultsCount !== null && !isScannerMode"
        class="absolute right-16 top-5 bg-cyan-100 text-cyan-800 text-xs px-2 py-1 rounded-full"
      >
        {{ resultsCount }} {{ resultsCount === 1 ? "result" : "results" }}
      </div>

      <!-- Barcode Mode Indicator -->
      <div
        v-else-if="isScannerMode"
        class="absolute right-16 top-5 bg-green-100 text-green-800 text-xs px-2 py-1 rounded-full flex items-center gap-1 animate-pulse"
      >
        <span class="w-2 h-2 bg-green-600 rounded-full"></span>
        {{ __("Scanner Mode") }}
      </div>

      <!-- Clear Button -->
      <button
        v-if="modelValue && modelValue.length > 0"
        class="absolute right-16 top-3 p-2 text-gray-400 hover:text-gray-600 transition-colors duration-200"
        @click="clearSearch"
        type="button"
        title="Clear search"
      >
        <svg
          xmlns="http://www.w3.org/2000/svg"
          class="h-6 w-6"
          fill="none"
          viewBox="0 0 24 24"
          stroke="currentColor"
        >
          <path
            stroke-linecap="round"
            stroke-linejoin="round"
            stroke-width="2"
            d="M6 18L18 6M6 6l12 12"
          />
        </svg>
      </button>

      <!-- Camera scanner, inside the search bar -->
      <button
        type="button"
        class="absolute right-4 top-3 w-10 h-10 flex items-center justify-center rounded-full text-white z-10"
        :style="{ background: primaryColor }"
        :title="__('Scanner')"
        :aria-label="__('Scanner')"
        @click="serialStore.openScanner()"
      >
        <ScanBarcode :size="16" :stroke-width="2" />
      </button>

      <input
        ref="mainInput"
        type="text"
        :value="modelValue"
        class="rounded-3xl shadow text-lg w-full h-16 py-4 pl-16 pr-28 transition-all duration-300 focus:outline-none"
        :style="{
          backgroundColor: 'var(--input-bg)',
          color: 'var(--input-text)',
          borderColor: 'var(--input-border)',
          boxShadow: 'var(--input-shadow)',
        }"
        autocomplete="off"
        :placeholder="__(currentPlaceholder)"
        @input="handleInput"
        @keydown="handleKeydown"
      />
    </div>
    <ScanResult v-if="showResult" :result="serialStore.last" />
  </div>
</template>

<script setup>
import { useAppearance } from '@/composables/useAppearance'
import { ScanBarcode } from "lucide-vue-next";
import { ref, onMounted, nextTick, computed, watch } from "vue";
import { useSerialStore } from "@/stores/serial";
import ScanResult from "@/components/serial/ScanResult.vue";
import { useShiftStore } from "../stores/shift";
import { useSettingsStore } from "../stores/settings";
import { __ } from "@/i18n/index";
import BarcodeScannerIcon from "@/components/icons/BarcodeScanner.svg";

const props = defineProps({
  modelValue: {
    type: String,
    default: "",
  },
  placeholder: {
    type: String,
    default: __("Search by name, code, barcode, serial or batch"),
  },
  showResultsCount: {
    type: Boolean,
    default: false,
  },
  resultsCount: {
    type: Number,
    default: null,
  },
  autofocus: {
    type: Boolean,
    default: true,
  },
});
const emit = defineEmits(["update:modelValue", "search", "clear", "enter", "barcode-detected"]);

const mainInput = ref(null);
const isLoading = ref(false);

// Stores
const shiftStore = useShiftStore();
const settingsStore = useSettingsStore();

const settings = computed(() => settingsStore.settings);
const { primaryColor } = useAppearance()

const isScannerMode = ref(false);

const currentPlaceholder = computed(() => {
  if (isScannerMode.value) {
    return "Turn on scanner";
  }
  return props.placeholder || "Search by product name Serial No Barcode.";
});

const getStatusTitle = () => {
  return isScannerMode.value ? __("Scanner Mode") : __("Manual Mode");
};

const switchMode = () => {
  isScannerMode.value = !isScannerMode.value;

  if (window.$toast) {
    window.$toast.info(
      isScannerMode.value ? __("Scanner Mode Activated") : __("Manual Mode Activated")
    );
  }

  nextTick(() => {
    if (mainInput.value) {
      mainInput.value.focus();
    }
  });
};

const serialStore = useSerialStore();
const showResult = ref(false);
let resultTimer = null;

const runScan = async (value) => {
  isLoading.value = true;
  emit("update:modelValue", "");
  try {
    return await serialStore.scan(value);
  } finally {
    isLoading.value = false;
  }
};

watch(
  () => serialStore.last,
  (result) => {
    if (!result || serialStore.isOpen) return;
    // an unknown word is only a text search, not a scan error
    if (result.reason === "not_found" && !isScannerMode.value) return;
    showResult.value = true;
    clearTimeout(resultTimer);
    resultTimer = setTimeout(
      () => {
        showResult.value = false;
      },
      result.ok ? 3000 : 6000
    );
  }
);

const handleInput = (event) => {
  const value = event.target.value;
  emit("update:modelValue", value);
};

const handleKeydown = async (event) => {
  if (event.key === "Escape") {
    emit("update:modelValue", "");
    return;
  }

  if (event.key === "Enter") {
    event.preventDefault();
    const value = event.target.value.trim();

    if (!value) return;
    // one box for everything: serial, batch, barcode, item code or name
    const result = await runScan(value);
    // nothing matched exactly: keep it as a text search
    if (result.reason === "not_found" && !isScannerMode.value) {
      emit("update:modelValue", value);
      emit("enter", value);
    }
  }
};

const clearSearch = () => {
  emit("update:modelValue", "");
  emit("clear");

  nextTick(() => {
    if (mainInput.value) {
      mainInput.value.focus();
    }
  });
};

const focus = () => {
  if (mainInput.value) {
    mainInput.value.focus();
  }
};

defineExpose({ focus });

onMounted(() => {
  if (mainInput.value && props.autofocus) {
    nextTick(() => {
      mainInput.value.focus();
    });
  }
});
</script>

<style scoped>
@keyframes pulse {
  0%,
  100% {
    opacity: 1;
  }
  50% {
    opacity: 0.5;
  }
}

.animate-pulse {
  animation: pulse 2s cubic-bezier(0.4, 0, 0.6, 1) infinite;
}
</style>
