<!-- CustomerSection.vue -->
<template>
  <div
    class="p-4"
    :style="{ borderBottom: '1px solid var(--card-border)' }"
  >
    <div ref="selectorRef" class="relative">
    <div
      class="flex items-stretch rounded-lg overflow-hidden"
      :style="{
        border: '1px solid var(--input-border)',
        background: 'var(--input-bg)'
      }"
    >
      <!-- Customer Select -->
      <button
        type="button"
        class="flex-grow min-w-0 flex items-center justify-between gap-2 p-2 px-3 outline-none"
        :style="{ color: 'var(--text-main)' }"
        aria-haspopup="listbox"
        :aria-expanded="isOpen"
        @click="toggleDropdown"
        @keydown.down.prevent="openDropdown"
      >
        <span class="truncate" dir="auto">{{ selectedLabel || __('Select Customer') }}</span>
        <svg class="w-4 h-4 flex-shrink-0 transition-transform" :class="{ 'rotate-180': isOpen }" fill="none" stroke="currentColor" viewBox="0 0 24 24">
          <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M19 9l-7 7-7-7" />
        </svg>
      </button>

      <!-- Add Customer Button -->
      <button
        @click="showAddCustomerModal = true"
        class="flex items-center gap-2 px-3 py-2 font-bold text-white focus:outline-none transition-all whitespace-nowrap shadow-sm"
        :style="{
          background: primaryColor,
          color: '#fff',
          borderLeft: '1px solid var(--card-border)'
        }"
        :title="__('Create New Customer')"
      >
        <svg class="w-5 h-5 font-bold" fill="none" stroke="currentColor" viewBox="0 0 24 24">
          <path stroke-linecap="round" stroke-linejoin="round" stroke-width="3" d="M12 4v16m8-8H4" />
        </svg>
        <span class="font-semibold text-sm">{{ __('Customer') }}</span>
      </button>
    </div>

    <!-- Dropdown -->
    <div
      v-if="isOpen"
      class="absolute inset-x-0 top-full mt-1 z-30 rounded-xl shadow-2xl backdrop-blur-xl overflow-hidden"
      :style="{ background: 'var(--card-bg)', border: '1px solid var(--card-border)' }"
      @keydown.stop="handleKeydown"
    >
      <div class="p-2" :style="{ borderBottom: '1px solid var(--card-border)' }">
        <input
          ref="searchRef"
          v-model="search"
          type="text"
          dir="auto"
          autocomplete="off"
          class="w-full rounded-lg px-3 py-2 text-sm outline-none"
          :style="{ background: 'var(--input-bg)', color: 'var(--text-main)', border: '1px solid var(--input-border)' }"
          :placeholder="__('Search by customer name or phone number')"
        />
        <div v-if="groups.length > 1" class="flex gap-1 mt-2 overflow-x-auto">
          <button
            v-for="group in ['', ...groups]"
            :key="group"
            type="button"
            class="px-2 py-1 rounded-full text-xs whitespace-nowrap"
            :style="group === groupFilter
              ? { background: primaryColor, color: '#fff' }
              : { color: 'var(--text-sub)', border: '1px solid var(--card-border)' }"
            @click="groupFilter = group"
          >
            {{ group || __('All') }}
          </button>
        </div>
      </div>

      <ul ref="listRef" role="listbox" class="max-h-72 overflow-y-auto p-1">
        <li
          v-for="(cust, index) in visibleCustomers"
          :key="cust.name"
          role="option"
          :aria-selected="cust.name === selectedCustomer"
          class="flex items-center gap-3 px-3 py-2 rounded-lg cursor-pointer"
          :style="rowStyle(cust, index)"
          @mouseenter="activeIndex = index"
          @click="selectCustomer(cust)"
        >
          <div
            class="w-10 h-10 rounded-full overflow-hidden flex items-center justify-center flex-shrink-0 text-xs font-bold"
            :style="{ background: tint(15), color: primaryColor }"
          >
            <img v-if="cust.image" :src="cust.image" alt="" loading="lazy" class="w-full h-full object-cover" />
            <svg v-else-if="cust.customer_type === 'Company'" class="w-5 h-5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
              <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M4 21V5a2 2 0 012-2h8a2 2 0 012 2v16m0-11h2a2 2 0 012 2v9M3 21h18M8 7h1m3 0h0M8 11h1m3 0h0M8 15h1m3 0h0" />
            </svg>
            <span v-else>{{ initials(cust) }}</span>
          </div>
          <div class="flex-1 min-w-0 text-start">
            <div class="text-sm font-bold truncate" dir="auto" :style="{ color: 'var(--text-main)' }">
              {{ cust.customer_name || cust.name }}
            </div>
            <div v-if="cust.mobile_no" class="text-xs truncate" :style="{ color: 'var(--text-muted)' }">
              <span aria-hidden="true">📞</span> <bdi dir="ltr">{{ cust.mobile_no }}</bdi>
            </div>
          </div>
          <span
            v-if="cust.customer_group || cust.customer_type"
            class="px-2 py-0.5 rounded-full text-xs whitespace-nowrap"
            :style="{ color: primaryColor, border: `1px solid ${tint(35)}`, background: tint(8) }"
          >
            {{ cust.customer_group || __(cust.customer_type) }}
          </span>
          <span
            class="w-5 h-5 rounded-full flex items-center justify-center text-xs text-white flex-shrink-0"
            :class="{ invisible: cust.name !== selectedCustomer }"
            :style="{ background: primaryColor }"
          >✓</span>
        </li>
        <li v-if="!filteredCustomers.length" class="px-3 py-6 text-center text-sm" :style="{ color: 'var(--text-muted)' }">
          {{ __('No customers found') }}
        </li>
        <li v-else-if="filteredCustomers.length > visibleCustomers.length" class="px-3 py-2 text-center text-xs" :style="{ color: 'var(--text-muted)' }">
          {{ __('Type more to narrow the results') }}
        </li>
      </ul>

      <button
        type="button"
        class="w-full py-3 text-sm font-bold"
        :style="{ color: primaryColor, borderTop: '1px solid var(--card-border)' }"
        @click="createNewCustomer"
      >
        + {{ __('Create New Customer') }}
      </button>
    </div>
    </div>
  </div>

  <div class="mb-8">
    <UpdateCustomer
      v-show="showAddCustomerModal"
      :model-value="showAddCustomerModal"
      :customer-id="customerName"
      :customer-info="customer_info"
      :pos_profile_doc="pos_profile"
      :customers="customers"
      :selectedCustomer="selectedCustomer"
      @close="closeCustomerModal"
      @customer-added="handleCustomerUpdated"
      @clickOutside="closeCustomerModal"
      @customer-updated="handleCustomerUpdated"
    />
  </div>
</template>

<script setup>
import { useAppearance } from '@/composables/useAppearance'
import { ref, onMounted, onUnmounted, computed, watch, nextTick } from 'vue'
import UpdateCustomer from '../modals/UpdateCustomer.vue'
import { useShiftStore } from '@/stores/shift.js'
import { useCartStore } from '@/stores/cart'
import { useSettingsStore } from '@/stores/settings'
const emit = defineEmits(['customer-selected'])
const settingsStore = useSettingsStore()

const settings = computed(() => settingsStore.settings)
const { primaryColor } = useAppearance()

const selectedCustomer = ref('')
const customers = ref([])
const customerName = ref(null)
const customer_info = ref({})
const showAddCustomerModal = ref(false)


const shiftStore = useShiftStore()
const cartStore = useCartStore()
// a loaded invoice puts its customer id (a string) in the cart
const invoiceCustomerId = () =>
  typeof cartStore.currentCustomer === 'string' ? cartStore.currentCustomer : ''
const pos_profile = computed(() => shiftStore.pos_profile || {})

const loadCustomers = async () => {
  try {
    const customersList = await shiftStore.getCustomers(JSON.stringify(pos_profile.value))
    console.log("customersList", customersList)
    if (customersList) {
      customers.value = customersList
      return customersList
    }else{
      return "skipped"
    }
  } catch (e) {
    console.error('Failed to load customers:', e)
  }
}

// ── Dropdown & search ──
const MAX_RESULTS = 50
const selectorRef = ref(null)
const searchRef = ref(null)
const listRef = ref(null)
const isOpen = ref(false)
const search = ref('')
const groupFilter = ref('')
const activeIndex = ref(0)

// ignore Arabic letter variants, diacritics and Arabic-Indic digits
const normalize = (value) =>
  String(value || '')
    .toLowerCase()
    .replace(/[\u064B-\u065F\u0640]/g, '')
    .replace(/[أإآ]/g, 'ا')
    .replace(/ة/g, 'ه')
    .replace(/ى/g, 'ي')
    .replace(/[٠-٩]/g, d => '٠١٢٣٤٥٦٧٨٩'.indexOf(d))

// built once per customer list, so typing stays fast
const searchIndex = computed(() =>
  customers.value.map(cust => ({
    cust,
    text: normalize(
      [cust.customer_name, cust.name, cust.mobile_no, ...(cust.phones || []), cust.tax_id]
        .filter(Boolean)
        .join(' ')
    )
  }))
)

const groups = computed(() =>
  [...new Set(customers.value.map(c => c.customer_group).filter(Boolean))].sort()
)

const filteredCustomers = computed(() => {
  const terms = normalize(search.value).split(/\s+/).filter(Boolean)
  return searchIndex.value
    .filter(({ cust, text }) =>
      (!groupFilter.value || cust.customer_group === groupFilter.value) &&
      terms.every(term => text.includes(term))
    )
    .map(entry => entry.cust)
})

const visibleCustomers = computed(() => {
  let list = filteredCustomers.value
  if (!search.value) {
    // keep the current customer on top
    const current = list.find(c => c.name === selectedCustomer.value)
    if (current) list = [current, ...list.filter(c => c !== current)]
  }
  return list.slice(0, MAX_RESULTS)
})

watch([search, groupFilter], () => { activeIndex.value = 0 })

const selectedLabel = computed(() => {
  const cust = customers.value.find(c => c.name === selectedCustomer.value)
  return cust ? cust.customer_name || cust.name : selectedCustomer.value
})

const tint = (percent) => `color-mix(in srgb, ${primaryColor.value} ${percent}%, transparent)`

const rowStyle = (cust, index) => {
  const selected = cust.name === selectedCustomer.value
  return {
    background: selected ? tint(14) : index === activeIndex.value ? tint(7) : 'transparent',
    border: `1px solid ${selected ? primaryColor.value : 'transparent'}`
  }
}

const initials = (cust) =>
  (cust.customer_name || cust.name).trim().split(/\s+/).slice(0, 2).map(w => w[0]).join('').toUpperCase()

const openDropdown = async () => {
  search.value = ''
  groupFilter.value = ''
  activeIndex.value = 0
  isOpen.value = true
  await nextTick()
  searchRef.value?.focus()
}

const closeDropdown = () => { isOpen.value = false }

const toggleDropdown = () => (isOpen.value ? closeDropdown() : openDropdown())

const selectCustomer = (cust) => {
  selectedCustomer.value = cust.name
  customerName.value = cust.name
  customer_info.value = { ...cust }
  closeDropdown()
  emit('customer-selected', cust)
}

const createNewCustomer = () => {
  closeDropdown()
  customerName.value = null
  customer_info.value = {}
  showAddCustomerModal.value = true
}

const handleKeydown = async (event) => {
  if (event.key === 'Escape') return closeDropdown()
  // let focused buttons handle their own Enter
  if (event.target.tagName === 'BUTTON') return
  if (event.key === 'Enter') {
    event.preventDefault()
    const cust = visibleCustomers.value[activeIndex.value]
    if (cust) selectCustomer(cust)
    return
  }
  if (event.key !== 'ArrowDown' && event.key !== 'ArrowUp') return

  event.preventDefault()
  const step = event.key === 'ArrowDown' ? 1 : -1
  const last = visibleCustomers.value.length - 1
  activeIndex.value = Math.max(0, Math.min(last, activeIndex.value + step))
  await nextTick()
  listRef.value?.children[activeIndex.value]?.scrollIntoView({ block: 'nearest' })
}

const handleOutsideClick = (event) => {
  if (!selectorRef.value?.contains(event.target)) closeDropdown()
}

onMounted(() => document.addEventListener('mousedown', handleOutsideClick))
onUnmounted(() => document.removeEventListener('mousedown', handleOutsideClick))


const handleCustomerUpdated = async (updatedCustomer) => {

  const res = await loadCustomers()
  const existingIndex = res.findIndex(c => c.name === updatedCustomer.name)

  if (existingIndex !== -1) {

    customers.value[existingIndex] = { ...res[existingIndex], ...updatedCustomer }
  } else {
    customers.value.push({ ...updatedCustomer })
  }

  customerName.value = updatedCustomer.name
  customer_info.value = { ...updatedCustomer }
  selectedCustomer.value = updatedCustomer.name
  shiftStore.setCustomer(updatedCustomer)
  emit('customer-selected', updatedCustomer)
}

const closeCustomerModal = () => {
  showAddCustomerModal.value = false
  const currentCustomer = shiftStore.$state.currentCustomer
  if (currentCustomer?.name) {
    const cust = customers.value.find(c => c.name === currentCustomer.name)
    if (cust) {
      selectedCustomer.value = cust.name
      customerName.value = cust.name
      customer_info.value = { ...cust }
      emit('customer-selected', cust)
    }
  }
}

watch(
  () => shiftStore.isShiftOpen,
  async (isOpen) => {
    console.log("shift open changed", isOpen)

    if (!isOpen) return

    const list = await loadCustomers()

    const customerList = list || customers.value

    if (!customerList?.length || !shiftStore.pos_profile?.customer) return

    if (!selectedCustomer.value && !invoiceCustomerId()) {
      const defaultCustomer = customerList.find(
        c => c.name === shiftStore.pos_profile.customer
      )

      if (defaultCustomer) {
        selectedCustomer.value = defaultCustomer.name
        customerName.value = defaultCustomer.name
        customer_info.value = { ...defaultCustomer }

        shiftStore.setCustomer(defaultCustomer)
        emit('customer-selected', defaultCustomer)
      }
    }
  }
)

// show the customer of the loaded invoice; go back to the default after it
let showingInvoiceCustomer = false
const showCustomer = (id) => {
  const cust = customers.value.find(c => c.name === id) || { name: id, customer_name: id }
  selectedCustomer.value = id
  customerName.value = id
  customer_info.value = { ...cust }
  shiftStore.setCustomer(cust)
}
watch(
  [() => cartStore.currentCustomer, customers],
  () => {
    const id = invoiceCustomerId()
    if (id) {
      showingInvoiceCustomer = true
      showCustomer(id)
    } else if (!cartStore.currentCustomer && showingInvoiceCustomer) {
      showingInvoiceCustomer = false
      if (shiftStore.pos_profile?.customer) showCustomer(shiftStore.pos_profile.customer)
    }
  },
  { immediate: true }
)

onMounted(async () => {
  const list = await loadCustomers()
  const savedCustomer = shiftStore.$state.currentCustomer
  if (savedCustomer?.name && list && !invoiceCustomerId()) {
    const exists = list.find(c => c.name === savedCustomer.name)
    if (exists) {
      selectedCustomer.value = exists.name
      customerName.value = exists.name
      customer_info.value = { ...exists }
      emit("customer-selected", exists)
    }
  }
})

</script>
