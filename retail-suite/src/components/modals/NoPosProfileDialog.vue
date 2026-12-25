<template>
  <Teleport to="body">
    <div
      class="fixed inset-0 z-50 flex items-center justify-center p-4"
      style="background: rgba(0,0,0,0.55);"
    >
      <div
        role="dialog"
        aria-modal="true"
        class="w-full max-w-md rounded-xl p-6 text-center shadow-xl"
        style="background: var(--card-bg); border: 1px solid var(--card-border);"
      >
        <h3 class="text-base font-bold mb-2" style="color: var(--text-main);">
          {{ __('No POS Profile') }}
        </h3>
        <p class="text-sm" style="color: var(--text-muted);">
          {{ canCreate
            ? __('Create a POS Profile to start selling.')
            : __('Please connect to administrator.') }}
        </p>

        <div class="flex justify-center gap-3 mt-6">
          <button
            type="button"
            class="px-4 py-2 rounded-lg text-sm font-semibold"
            style="color: var(--text-sub); border: 1px solid var(--card-border);"
            @click="reload"
          >
            {{ __('Check Again') }}
          </button>
          <a
            v-if="canCreate"
            href="/desk/pos-profile/new"
            class="px-4 py-2 rounded-lg text-sm font-bold text-white"
            :style="{ background: primaryColor }"
          >
            {{ __('New POS Profile') }}
          </a>
        </div>
      </div>
    </div>
  </Teleport>
</template>

<script setup>
import { computed } from 'vue'
import { useSettingsStore } from '@/stores/settings'

defineProps({
  canCreate: { type: Boolean, default: false },
})

const settingsStore = useSettingsStore()
const settings = computed(() => settingsStore.settings)
const primaryColor = computed(() => {
  return settings.value?.appearance?.primaryColor || '#06b6d4'
})

const reload = () => window.location.reload()
</script>
