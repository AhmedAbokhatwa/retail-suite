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

    <!-- Taxes: same collapsible section as Discount -->
    <div class="py-2">
      <button
        type="button"
        class="flex items-center gap-2 w-full text-xs font-semibold"
        :aria-expanded="expanded"
        @click="toggle"
      >
        <Percent :size="16" />
        <span>{{ __('Tax') }}</span>
        <span class="ml-auto" :style="{ color: 'var(--text-main)' }">{{ formatPrice(taxAmount) }}</span>
        <ChevronDown :size="16" class="transition-transform" :class="{ 'rotate-180': expanded }" />
      </button>

      <transition name="slide-down">
        <div v-if="expanded" class="space-y-2 mt-2 max-h-40 overflow-y-auto">
          <div
            v-for="(t, index) in taxLines"
            :key="t.account_head"
            class="flex items-center gap-2 rounded-lg px-3 py-1.5 border"
            :style="{ borderColor: 'var(--card-border)' }"
          >
            <span class="flex-1 truncate" :title="t.account_head">{{ t.description || t.account_head }}</span>
            <template v-if="t.charge_type !== 'Actual'">
              <input
                v-if="!cartStore.isReturnMode"
                type="number" min="0" step="0.5"
                class="w-16 rounded-lg px-2 py-1 text-sm border outline-none text-right"
                :style="field"
                :value="t.rate"
                :aria-label="__('Tax rate')"
                @change="cartStore.updateTaxRate(index, $event.target.value)"
              />
              <span v-else>{{ t.rate }}</span>
              <span>%</span>
            </template>
            <span class="w-20 text-right" :style="{ color: 'var(--text-main)' }">{{ formatPrice(t.amount) }}</span>
            <button
              v-if="!cartStore.isReturnMode"
              type="button"
              :style="{ color: 'var(--danger-text, #b91c1c)' }"
              :aria-label="__('Remove')"
              @click="cartStore.removeTax(index)"
            >✕</button>
          </div>

          <p v-if="!taxLines.length">{{ __('No taxes on this invoice') }}</p>

          <select
            v-if="!cartStore.isReturnMode"
            class="w-full rounded-lg px-3 py-1.5 text-sm border outline-none"
            :style="field"
            @change="pickTax"
          >
            <option value="">+ {{ __('Add Tax') }}</option>
            <option
              v-for="a in accounts"
              :key="a.name"
              :value="a.name"
              :disabled="taxLines.some((t) => t.account_head === a.name)"
            >
              {{ taxLines.some((t) => t.account_head === a.name) ? '✓ ' : '' }}{{ a.account_name }} ({{ a.tax_rate || 0 }}%)
            </option>
          </select>
        </div>
      </transition>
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
import { ChevronDown, Percent } from 'lucide-vue-next'
import { call } from 'frappe-ui'
import { formatPrice } from '../../utils/formatters'
import { __ }          from '@/i18n/index'
import { useCartStore } from '@/stores/cart'
import { useShiftStore } from '@/stores/shift'

const cartStore = useCartStore()
const shiftStore = useShiftStore()
const field = { background: 'var(--input-bg, var(--card-bg))', borderColor: 'var(--card-border)', color: 'var(--text-main)' }

const expanded = ref(false)
const accounts = ref([])

const toggle = async () => {
  expanded.value = !expanded.value
  if (!expanded.value || cartStore.isReturnMode || accounts.value.length) return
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
