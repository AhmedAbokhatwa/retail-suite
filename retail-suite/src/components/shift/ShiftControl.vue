<!-- ShiftControl.vue -->
<template>
  <div class="container-navbar">
    <div class="w-full mx-auto px-4 sm:px-6 lg:px-10">
      <div class="grid grid-cols-4 h-16">
        <!-- Shift Status Left Section -->
        <div class="col-span-3 flex items-center justify-center space-x-4">
          <!-- Shift Status Indicator -->
          <div class="flex items-center">
            <div class="relative">
              <div
                class="w-3 h-3 rounded-full"
                :class="shiftStore.isShiftOpen ? 'bg-green-500' : 'bg-gray-400'"
              />
              <div
                v-if="shiftStore.isShiftOpen"
                class="absolute inset-0 w-3 h-3 bg-green-500 rounded-full animate-ping opacity-75"
              />
            </div>
            <span class="ml-2 text-sm font-medium" style="color: var(--text-secondary)">
              {{ shiftStore.isShiftOpen ? __("Shift Active") : __("Shift Inactive") }}
            </span>
          </div>

          <!-- Current Shift Info -->
          <div
            v-if="shiftStore.isShiftOpen && currentShift"
            class="hidden sm:flex items-center gap-6 text-sm"
            style="color: var(--text-secondary)"
            dir="ltr"
          >
            <div class="flex items-center gap-1">
              <UserIcon class="w-4 h-4" />
              <span>{{ currentShift.user }}</span>
            </div>
            <div class="flex items-center gap-1">
              <ClockIcon class="w-4 h-4" />
              <span>{{ shiftDuration }}</span>
            </div>
            <div class="flex items-center gap-1">
              <ReceiptIcon class="w-4 h-4" />
              <span>{{ currentShift.transactions.length || 0 }}</span>
              <span>{{ __("Transactions") }}</span>
            </div>
            <div class="flex items-center gap-1">
              <CashIcon class="w-7 h-[1.37rem]" />
              <span class="font-medium text-green-600">{{
                formatPrice(currentShift.totalSales || 0)
              }}</span>
            </div>
          </div>
        </div>

        <!-- Right Section - 25% -->
        <div class="col-span-1 flex items-center justify-center gap-1">
          <!-- Shift Info -->
          <button
            v-if="shiftStore.isShiftOpen"
            @click="showShiftInfo = true"
            class="w-8 h-8 flex items-center justify-center rounded-lg transition-all duration-200 hover:scale-110"
            title="Shift Info"
          >
            <Coins class="w-5 h-5" :style="{ color: showShiftInfo ? '#8b5cf6' : '#6b7280' }" />
          </button>

          <!-- Scanner -->
          <button
            @click="serialStore.openScanner()"
            class="w-8 h-8 flex items-center justify-center rounded-lg transition-all duration-200 hover:scale-110"
          >
            <BarcodeScannerIcon
              class="w-5 h-5"
              :style="{ color: serialStore.isOpen ? '#8b5cf6' : '#6b7280' }"
            />
          </button>

          <!-- Close Shift -->
          <button
            v-if="shiftStore.isShiftOpen"
            @click="showCloseShiftModal = true"
            class="w-8 h-8 flex items-center justify-center rounded-lg transition-all duration-200 hover:scale-110 group"
            title="Close Shift"
          >
            <svg
              viewBox="0 0 24 24"
              fill="none"
              stroke="currentColor"
              stroke-width="2.5"
              stroke-linecap="round"
              class="w-5 h-5 transition-colors duration-200 group-hover:text-red-500"
              :style="{ color: showCloseShiftModal ? 'red' : '#6b7280' }"
            >
              <path d="M18.36 6.64a9 9 0 1 1-12.73 0" />
              <line x1="12" y1="2" x2="12" y2="12" />
            </svg>
          </button>

          <!-- Theme Toggle -->
          <button
            @click="toggleTheme"
            class="w-8 h-8 flex items-center justify-center rounded-lg transition-all duration-200 hover:scale-110"
            :style="{ color: isDark ? '#facc15' : '#6b7280' }"
            title="Toggle Theme"
          >
            <svg v-if="isDark" class="w-5 h-5" fill="currentColor" viewBox="0 0 24 24">
              <path d="M21 12.79A9 9 0 1 1 11.21 3 7 7 0 0 0 21 12.79z" />
            </svg>
            <svg v-else class="w-5 h-5" fill="currentColor" viewBox="0 0 24 24">
              <path
                d="M12 2.25a.75.75 0 01.75.75v2.25a.75.75 0 01-1.5 0V3a.75.75 0 01.75-.75zM7.5 12a4.5 4.5 0 119 0 4.5 4.5 0 01-9 0zM18.894 6.166a.75.75 0 00-1.06-1.06l-1.591 1.59a.75.75 0 101.06 1.061l1.591-1.59zM21.75 12a.75.75 0 01-.75.75h-2.25a.75.75 0 010-1.5H21a.75.75 0 01.75.75zM17.834 18.894a.75.75 0 001.06-1.06l-1.59-1.591a.75.75 0 10-1.061 1.06l1.59 1.591zM12 18a.75.75 0 01.75.75V21a.75.75 0 01-1.5 0v-2.25A.75.75 0 0112 18zM7.758 17.303a.75.75 0 00-1.061-1.06l-1.591 1.59a.75.75 0 001.06 1.061l1.591-1.59zM6 12a.75.75 0 01-.75.75H3a.75.75 0 010-1.5h2.25A.75.75 0 016 12zM6.697 7.757a.75.75 0 001.06-1.06l-1.59-1.591a.75.75 0 00-1.061 1.06l1.59 1.591z"
              />
            </svg>
          </button>

          <!-- Wifi -->
          <button
            v-if="shiftStore.isShiftOpen"
            @click="showWifiModal = true"
            class="w-8 h-8 flex items-center justify-center rounded-lg transition-all duration-200 hover:scale-110"
            title="Wifi"
          >
            <Wifi
              class="w-5 h-5"
              :style="{ color: wificonnected === 'connected' ? primaryColor : '#6b7280' }"
            />
          </button>

          <!-- Divider -->
          <div class="h-5 w-px mx-1" style="background: var(--item-border)" />

          <!-- User Profile & Actions Dropdown -->
          <UserProfileMenu
            :user-name="userName"
            :user-email="currentUserEmail"
            :user-image="currentUserImage"
            :pos-profile-name="currentShift?.pos_profile"
            :is-shift-open="shiftStore.isShiftOpen"
            :shift-summary="
              currentShift ? { salesFormatted: formatPrice(currentShift.totalSales || 0) } : null
            "
            @close-shift="showCloseShiftModal = true"
            @switch-desk="switchToDesk"
            @switch-shift="emit('switch-shift')"
            @open-settings="showSettingsModal = true"
            @logout="handleLogout"
          >
            <template #menu-items>
              <!-- Shift Details inside Menu -->
              <button
                v-if="shiftStore.isShiftOpen"
                @click="showShiftInfo = true"
                class="w-full flex items-center gap-3 px-3 py-2 text-sm rounded-xl transition-colors hover:bg-black/5 dark:hover:bg-white/10"
                style="color: var(--text-primary)"
              >
                <Coins class="w-4 h-4 text-purple-500" />
                <span class="flex-1 text-start">{{ __("Shift Summary") }}</span>
              </button>

              <!-- Barcode Scanner -->
              <button
                @click="serialStore.openScanner()"
                class="w-full flex items-center gap-3 px-3 py-2 text-sm rounded-xl transition-colors hover:bg-black/5 dark:hover:bg-white/10"
                style="color: var(--text-primary)"
              >
                <BarcodeScannerIcon class="w-4 h-4 opacity-75" />
                <span class="flex-1 text-start">{{ __("Barcode Scanner") }}</span>
              </button>
            </template>
          </UserProfileMenu>
        </div>
      </div>
    </div>

    <!-- Modals -->
    <OpenShiftModal
      v-if="showOpenShiftModal"
      @close="showOpenShiftModal = false"
      @success="handleShiftOpened"
      @error="handleShiftError"
    />

    <CloseShiftModal
      v-if="showCloseShiftModal"
      @close="showCloseShiftModal = false"
      @success="handleShiftClosed"
      @error="handleShiftError"
    />

    <ShiftInfoModal v-if="showShiftInfo" :shift="currentShift" @close="showShiftInfo = false" />

    <SettingsDialog v-model="showSettingsModal" />
  </div>
</template>

<script setup>
import { useAppearance } from "@/composables/useAppearance";
import { ref, watch, computed, onMounted, onUnmounted } from "vue";
import { Coins, Wifi, FileText } from "lucide-vue-next";
import { useShiftStore } from "@/stores/shift";
import { useSerialStore } from "@/stores/serial";
import OpenShiftModal from "@/components/modals/OpenShiftModal.vue";
import CloseShiftModal from "@/components/modals/CloseShiftModal.vue";
import ShiftInfoModal from "@/components/modals/ShiftInfoModal.vue";
import { formatDuration, formatPrice } from "../../utils/formatters";
import eventBus from "../../utils/eventBus";
import UserIcon from "@/components/icons/UserIcon.svg";
import ClockIcon from "@/components/icons/ClockIcon.svg";
import ReceiptIcon from "@/components/icons/ReceiptIcon.svg";
import CashIcon from "@/components/icons/CashIcon.svg";
import BarcodeScannerIcon from "@/components/icons/BarcodeScanner.svg";
import { useSettingsStore } from "@/stores/settings.js";
import { isOffline } from "@/db/network";
import UserProfileMenu from "@/components/shift/UserProfileMenu.vue";
import SettingsDialog from "@/components/modals/SettingsDialog.vue";
// Stores
const shiftStore = useShiftStore();
const settingsStore = useSettingsStore();

const emit = defineEmits(["shift-opened", "shift-closed", "shift-error", "switch-shift"]);

// Shift Modals
const showOpenShiftModal = ref(false);
const showCloseShiftModal = ref(false);
const showShiftInfo = ref(false);
const shiftDuration = ref("");
const showSettingsModal = ref(false);

let durationInterval = null;

const currentUserEmail = computed(
  () => currentShift.value?.user || window.frappe?.session?.user || ""
);

const currentUserImage = computed(() => window.frappe?.boot?.user?.user_image || "");

const switchToDesk = () => {
  window.location.href = "/app";
};

const handleLogout = async () => {
  try {
    if (window.frappe?.app?.logout) {
      await window.frappe.app.logout();
    } else {
      await fetch("/api/method/logout", { method: "POST" });
      window.location.href = "/login";
    }
  } catch (e) {
    window.location.href = "/login";
  }
};

const wificonnected = computed(() => (isOffline.value ? "disconnected" : "connected"));

const userName = computed(() => shiftStore.userName);

const serialStore = useSerialStore();

const currentShift = computed(() => shiftStore.currentShift);
const isDark = computed(() => settingsStore.settings.appearance.theme === "dark");
const { primaryColor } = useAppearance();

const updateShiftDuration = () => {
  const rawStart = currentShift.value?.period_start_date;
  if (shiftStore.isShiftOpen && rawStart) {
    const formattedStart = typeof rawStart === "string" ? rawStart.replace(" ", "T") : rawStart;
    const startTime = new Date(formattedStart);

    if (!isNaN(startTime.getTime())) {
      shiftDuration.value = formatDuration(startTime, new Date());
      return;
    }
  }
  shiftDuration.value = "00:00";
};

const refreshShiftSummary = async () => {
  try {
    if (shiftStore.isShiftOpen && currentShift.value?.name) {
      const summary = await shiftStore.get_shift_summary({ name: currentShift.value.name });
      shiftStore.currentShift.totalSales = summary.total_sales || 0;
      shiftStore.currentShift.transactions = summary.transactions || [];
    }
  } catch (err) {
    console.error("Failed to refresh shift summary:", err);
  }
};

const handleShiftOpened = (shift) => {
  showOpenShiftModal.value = false;
  emit("shift-opened", shift);
  if (window.$toast) {
    window.$toast.success(`Shift opened successfully for ${shift.userName}`);
  }
};

const handleShiftClosed = (shift) => {
  showCloseShiftModal.value = false;
  emit("shift-closed", shift);
  if (window.$toast) {
    window.$toast.success("Shift closed successfully");
  }
};

const handleShiftError = (error) => {
  emit("shift-error", error);
  if (window.$toast) {
    window.$toast.error(error.message || "Shift operation failed");
  }
};
const toggleTheme = () => {
  const newTheme = settingsStore.settings.appearance.theme === "dark" ? "light" : "dark";
  settingsStore.settings.appearance.theme = newTheme;
  applyTheme(newTheme);
};
const applyTheme = (theme) => {
  if (theme === "dark") {
    document.documentElement.classList.add("dark");
  } else {
    document.documentElement.classList.remove("dark");
  }
};

watch(
  () => [shiftStore.isShiftOpen, currentShift.value?.period_start_date],
  ([isOpen]) => {
    updateShiftDuration();
    if (durationInterval) clearInterval(durationInterval);

    if (isOpen) {
      durationInterval = setInterval(updateShiftDuration, 1000);
    }
  },
  { immediate: true }
);

onUnmounted(() => {
  if (durationInterval) clearInterval(durationInterval);
  eventBus.off("invoice:created", refreshShiftSummary);
});

onMounted(() => {
  updateShiftDuration();
  eventBus.on("invoice:created", refreshShiftSummary);
});

onUnmounted(() => {
  eventBus.off("invoice:created", refreshShiftSummary);
});
</script>

<style scoped>
.container-navbar {
  background: var(--nav-bg);
  border-bottom: 1px solid var(--card-border);
}

/* Animations */
@keyframes ping {
  75%,
  100% {
    transform: scale(2);
    opacity: 0;
  }
}

@keyframes spin {
  to {
    transform: rotate(360deg);
  }
}

.animate-ping {
  animation: ping 1s cubic-bezier(0, 0, 0.2, 1) infinite;
}

.animate-spin {
  animation: spin 1s linear infinite;
}

.animate-pulse {
  animation: pulse 2s cubic-bezier(0.4, 0, 0.6, 1) infinite;
}

@keyframes pulse {
  0%,
  100% {
    opacity: 1;
  }
  50% {
    opacity: 0.5;
  }
}

/* Transitions */
.fade-enter-active,
.fade-leave-active {
  transition: opacity 0.3s ease;
}

.fade-enter-from,
.fade-leave-to {
  opacity: 0;
}

/* Button Styles */
button {
  transition: all 0.2s ease;
}

button:hover:not(:disabled) {
  transform: translateY(-1px);
}

button:active:not(:disabled) {
  transform: translateY(0);
}

button:disabled {
  cursor: not-allowed;
}
/* Responsive */
@media (max-width: 640px) {
  .space-x-5 > * + * {
    margin-left: 0.75rem;
  }
}
</style>
