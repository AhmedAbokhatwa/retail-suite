import { computed } from 'vue'
import { useSettingsStore } from '@/stores/settings'
import { DEFAULT_PRIMARY_COLOR } from '@/constants/appearance'

// The one place components read appearance colors from
export function useAppearance() {
  const settingsStore = useSettingsStore()

  const primaryColor = computed(
    () => settingsStore.settings?.appearance?.primaryColor || DEFAULT_PRIMARY_COLOR
  )

  return { primaryColor }
}
