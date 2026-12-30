<!-- TaxSummaryStrip.vue
     Shows net total / tax lines / discount / grand total above PaymentSection.
-->
<template>
  <div
    class="px-4 py-2 text-xs"
    :style="{
      borderTop:  '1px solid var(--card-border)',
      background: 'var(--cart-bg)',
      color:      'var(--text-muted)',
    }"
  >
    <!-- Net Total -->
    <div class="flex justify-between py-0.5">
      <span>{{ __('Net Total') }}</span>
      <span>{{ formatPrice(netTotal) }}</span>
    </div>

    <!-- Individual tax lines, editable except on returns -->
    <div
      v-for="(t, index) in taxLines"
      :key="t.account_head"
      class="flex justify-between items-center gap-2 py-0.5"
    >
      <span class="flex-1 truncate">
        {{ t.description || t.account_head }}
        <template v-if="!editing && t.charge_type !== 'Actual'">({{ t.rate }}%)</template>
      </span>
      <template v-if="editing">
        <input v-if="t.charge_type !== 'Actual'" type="number" min="0" step="0.5" :value="t.rate"
          class="w-16 rounded px-1 text-right" :style="field" @change="cartStore.updateTaxRate(index, $event.target.value)" />
        <button type="button" style="color: #ef4444;" :aria-label="__('Remove')" @click="cartStore.removeTax(index)">✕</button>
      </template>
      <span>{{ formatPrice(t.amount) }}</span>
    </div>

    <div v-if="!cartStore.isReturnMode" class="flex gap-2 py-0.5">
      <button type="button" class="font-semibold" :style="{ color: primaryColor }" @click="toggleEditing">
        {{ editing ? __('Done') : __('Edit Taxes') }}
      </button>
      <select v-if="editing" class="flex-1 rounded px-1" :style="field" @change="pickTax">
        <option value="">+ {{ __('Add Tax') }}</option>
        <option v-for="a in accounts" :key="a.name" :value="a.name">{{ a.account_name }}</option>
      </select>
    </div>

    <!-- Discount -->
    <div v-if="discountAmount > 0" class="flex justify-between py-0.5 text-green-600">
      <span>{{ __('Discount') }}</span>
      <span>-{{ formatPrice(discountAmount) }}</span>
    </div>

    <!-- Grand Total -->
    <div
      class="flex justify-between py-1 mt-1 font-bold text-sm"
      :style="{
        borderTop: '1px dashed var(--card-border)',
        color:     'var(--text-main)',
      }"
    >
      <span>{{ __('Grand Total') }}</span>
      <span>{{ formatPrice(grandTotal) }}</span>
    </div>
  </div>
</template>

<script setup>
import { ref } from 'vue'
import { call } from 'frappe-ui'
import { formatPrice } from '../../utils/formatters'
import { __ }          from '@/i18n/index'
import { useCartStore } from '@/stores/cart'
import { useShiftStore } from '@/stores/shift'
import { useAppearance } from '@/composables/useAppearance'

const cartStore = useCartStore()
const shiftStore = useShiftStore()
const { primaryColor } = useAppearance()
const field = { background: 'var(--input-bg)', color: 'var(--text-main)', border: '1px solid var(--input-border)' }

const editing = ref(false)
const accounts = ref([])

const toggleEditing = async () => {
  editing.value = !editing.value
  if (!editing.value || accounts.value.length) return
  try {
    accounts.value = await call('retail.retail.api.cart_invoice.get_tax_accounts', {
      pos_profile: shiftStore.pos_profile.name,
    })
  } catch (error) {
    window.$toast?.error(error.messages?.[0] || __('Request failed'))
  }
}

const pickTax = (event) => {
  const account = accounts.value.find(a => a.name === event.target.value)
  event.target.value = ''
  if (account) {
    cartStore.addTax({ account_head: account.name, description: account.account_name, rate: account.tax_rate || 0 })
  }
}

defineProps({
  taxLines:       { type: Array,  default: () => [] },
  netTotal:       { type: Number, default: 0 },
  taxAmount:      { type: Number, default: 0 },
  discountAmount: { type: Number, default: 0 },
  grandTotal:     { type: Number, default: 0 },
})
</script>
