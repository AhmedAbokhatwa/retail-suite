<template>
  <div ref="menuRef" class="relative select-none">
    <!-- Trigger Button -->
    <button
      @click="isOpen = !isOpen"
      type="button"
      class="flex items-center gap-2.5 px-2.5 py-1.5 rounded-xl transition-all duration-200 hover:bg-black/5 dark:hover:bg-white/10 border border-transparent"
      :class="{ 'bg-black/5 dark:bg-white/10 border-[var(--card-border)]': isOpen }"
    >
      <!-- User Name & Role (Desktop) -->
      <div class="hidden md:flex flex-col items-end leading-tight">
        <span class="text-xs font-bold" style="color: var(--text-primary)">
          {{ displayName }}
        </span>
        <span
          v-if="posProfileName"
          class="text-[11px] opacity-75"
          style="color: var(--text-secondary)"
        >
          {{ posProfileName }}
        </span>
      </div>

      <!-- Dynamic Local Avatar -->
      <div class="relative flex-shrink-0">
        <div
          class="w-8 h-8 rounded-full flex items-center justify-center overflow-hidden shadow-sm ring-2 transition-transform duration-200"
          :style="{
            background: userImage && !imageError ? 'transparent' : avatarBg,
            color: '#fff',
            '--tw-ring-color': isOpen ? avatarBg : 'transparent',
          }"
        >
          <img
            v-if="userImage && !imageError"
            :src="userImage"
            :alt="displayName"
            @error="imageError = true"
            class="w-full h-full object-cover"
          />
          <span v-else class="text-xs font-extrabold text-white tracking-wider">
            {{ userInitials }}
          </span>
        </div>

        <!-- Active Shift Status Dot -->
        <span
          class="absolute -bottom-0.5 -end-0.5 w-2.5 h-2.5 rounded-full ring-2 ring-white dark:ring-gray-900"
          :class="isShiftOpen ? 'bg-emerald-500' : 'bg-gray-400'"
        />
      </div>

      <!-- Chevron -->
      <ChevronDown
        class="w-4 h-4 transition-transform duration-200 opacity-70"
        :class="{ 'rotate-180': isOpen }"
        style="color: var(--text-secondary)"
      />
    </button>

    <!-- Dropdown Menu -->
    <Transition name="dropdown">
      <div
        v-if="isOpen"
        class="absolute end-0 mt-2 w-72 rounded-2xl shadow-2xl border overflow-hidden z-[250] backdrop-blur-md"
        style="background: var(--nav-bg); border-color: var(--card-border)"
      >
        <!-- Header Card: User Info -->
        <div
          class="p-4 border-b flex items-center gap-3"
          style="border-color: var(--card-border); background: rgba(128, 128, 128, 0.04)"
        >
          <div
            class="w-11 h-11 rounded-full flex items-center justify-center overflow-hidden shadow-md flex-shrink-0"
            :style="{
              background: userImage && !imageError ? 'transparent' : avatarBg,
              color: '#fff',
            }"
          >
            <img
              v-if="userImage && !imageError"
              :src="userImage"
              :alt="displayName"
              @error="imageError = true"
              class="w-full h-full object-cover"
            />
            <span v-else class="text-sm font-extrabold text-white tracking-wider">
              {{ userInitials }}
            </span>
          </div>

          <div class="flex-1 min-w-0">
            <p class="text-sm font-bold truncate" style="color: var(--text-primary)">
              {{ displayName }}
            </p>
            <p
              v-if="userEmail"
              class="text-xs truncate opacity-75"
              style="color: var(--text-secondary)"
            >
              {{ userEmail }}
            </p>
            <div class="mt-1 flex items-center gap-1.5">
              <span
                class="inline-flex items-center gap-1 px-2 py-0.5 rounded-full text-[10px] font-semibold"
                :class="
                  isShiftOpen
                    ? 'bg-emerald-500/15 text-emerald-600 dark:text-emerald-400'
                    : 'bg-gray-500/15 text-gray-500'
                "
              >
                <span
                  class="w-1.5 h-1.5 rounded-full"
                  :class="isShiftOpen ? 'bg-emerald-500' : 'bg-gray-400'"
                />
                {{ isShiftOpen ? __("Active Shift") : __("No Active Shift") }}
              </span>
            </div>
          </div>
        </div>

        <!-- Shift Quick Summary (Only when shift is open) -->
        <div
          v-if="isShiftOpen && shiftSummary"
          class="px-4 py-2.5 border-b grid grid-cols-2 gap-2 text-xs"
          style="border-color: var(--card-border); background: rgba(128, 128, 128, 0.02)"
        >
          <div>
            <span class="block text-[10px] opacity-70" style="color: var(--text-secondary)">
              {{ __("POS Profile") }}
            </span>
            <span class="font-semibold truncate block" style="color: var(--text-primary)">
              {{ posProfileName || "-" }}
            </span>
          </div>
          <div class="text-end">
            <span class="block text-[10px] opacity-70" style="color: var(--text-secondary)">
              {{ __("Total Sales") }}
            </span>
            <span class="font-bold text-emerald-600 dark:text-emerald-400">
              {{ shiftSummary.salesFormatted }}
            </span>
          </div>
        </div>

        <!-- Menu Actions -->
        <div class="p-1.5 space-y-0.5" @click="isOpen = false">
          <slot name="menu-items" />

          <!-- Switch to Frappe Desk -->
          <button
            @click="$emit('switch-desk')"
            class="w-full flex items-center gap-3 px-3 py-2 text-sm rounded-xl transition-colors hover:bg-black/5 dark:hover:bg-white/10"
            style="color: var(--text-primary)"
          >
            <LayoutGrid class="w-4 h-4 opacity-75" />
            <span class="flex-1 text-start">{{ __("Switch to Desk") }}</span>
            <ExternalLink class="w-3.5 h-3.5 opacity-40" />
          </button>

          <!-- Switch between open POS shifts -->
          <button
            v-if="isShiftOpen"
            @click="$emit('switch-shift')"
            class="w-full flex items-center gap-3 px-3 py-2 text-sm rounded-xl transition-colors hover:bg-black/5 dark:hover:bg-white/10"
            style="color: var(--text-primary)"
          >
            <ArrowLeftRight class="w-4 h-4 opacity-75" />
            <span class="flex-1 text-start">{{ __("Switch POS Shift") }}</span>
          </button>

          <!-- Settings -->
          <button
            @click="$emit('open-settings')"
            class="w-full flex items-center gap-3 px-3 py-2 text-sm rounded-xl transition-colors hover:bg-black/5 dark:hover:bg-white/10"
            style="color: var(--text-primary)"
          >
            <Settings class="w-4 h-4 opacity-75" />
            <span class="flex-1 text-start">{{ __("Settings") }}</span>
          </button>
        </div>

        <!-- Danger Zone: Close Shift & Logout -->
        <div class="p-1.5 border-t space-y-0.5" style="border-color: var(--card-border)">
          <button
            v-if="isShiftOpen"
            @click="handleAction('close-shift')"
            class="w-full flex items-center gap-3 px-3 py-2 text-sm font-medium text-amber-600 dark:text-amber-400 rounded-xl transition-colors hover:bg-amber-500/10"
          >
            <Power class="w-4 h-4" />
            <span class="flex-1 text-start">{{ __("Close Shift") }}</span>
          </button>

          <button
            @click="handleAction('logout')"
            class="w-full flex items-center gap-3 px-3 py-2 text-sm font-medium text-red-600 dark:text-red-400 rounded-xl transition-colors hover:bg-red-500/10"
          >
            <LogOut class="w-4 h-4" />
            <span class="flex-1 text-start">{{ __("Logout") }}</span>
          </button>
        </div>
      </div>
    </Transition>
  </div>
</template>

<script setup>
import { ref, computed, onMounted, onUnmounted } from "vue";
import { ChevronDown, LayoutGrid, ExternalLink, Settings, Power, LogOut, ArrowLeftRight } from "lucide-vue-next";
import { useAppearance } from "@/composables/useAppearance";

const props = defineProps({
  userName: {
    type: String,
    default: "",
  },
  userEmail: {
    type: String,
    default: "",
  },
  userImage: {
    type: String,
    default: "",
  },
  posProfileName: {
    type: String,
    default: "",
  },
  isShiftOpen: {
    type: Boolean,
    default: false,
  },
  shiftSummary: {
    type: Object,
    default: null, // { salesFormatted: '0.00 SAR', duration: '01:20' }
  },
});

const emit = defineEmits(["close-shift", "logout", "switch-desk", "switch-shift", "open-settings"]);

const { primaryColor } = useAppearance();
const menuRef = ref(null);
const isOpen = ref(false);
const imageError = ref(false);

// Get actual user name from props or Frappe boot session
const displayName = computed(() => {
  return (
    props.userName ||
    window.frappe?.session?.user_fullname ||
    window.frappe?.boot?.user?.full_name ||
    "Cashier"
  );
});

// Generate smart initials (supports both English & Arabic names)
const userInitials = computed(() => {
  const name = displayName.value.trim();
  if (!name) return "U";
  const parts = name.split(/\s+/).filter(Boolean);
  if (parts.length >= 2) {
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }
  return name.slice(0, 2).toUpperCase();
});

// Dynamic matching app's primary color
const avatarBg = computed(() => {
  return primaryColor.value || "var(--focus-ring)";
});

const handleAction = (eventName) => {
  isOpen.value = false;
  emit(eventName);
};

const handleClickOutside = (event) => {
  if (isOpen.value && menuRef.value && !menuRef.value.contains(event.target)) {
    isOpen.value = false;
  }
};

onMounted(() => {
  document.addEventListener("click", handleClickOutside);
});

onUnmounted(() => {
  document.removeEventListener("click", handleClickOutside);
});
</script>

<style scoped>
.dropdown-enter-active,
.dropdown-leave-active {
  transition: all 0.18s cubic-bezier(0.16, 1, 0.3, 1);
}

.dropdown-enter-from,
.dropdown-leave-to {
  opacity: 0;
  transform: translateY(-6px) scale(0.97);
}
</style>
