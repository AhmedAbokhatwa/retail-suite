<template>
  <div
    v-if="product"
    class="flex-1 min-h-0 overflow-y-auto p-4"
    :style="{ color: 'var(--text-main)' }"
  >
    <h3 class="font-bold">{{ __("Choose a batch") }}</h3>
    <p class="text-xs mb-3" :style="{ color: 'var(--text-muted)' }">{{ product.item_name }}</p>
    <ul class="space-y-1 max-h-72 overflow-y-auto">
      <li v-for="b in product.batch_no_data" :key="b.batch_no">
        <button
          type="button"
          class="w-full flex justify-between gap-2 rounded-lg px-3 py-2 text-sm"
          :style="{ border: '1px solid var(--card-border)' }"
          @click="choose(b)"
        >
          <bdi class="font-mono">{{ b.batch_no }}</bdi>
          <span :style="{ color: 'var(--text-muted)' }">
            {{ b.batch_qty }} {{ product.stock_uom
            }}<template v-if="b.expiry_date"> · {{ b.expiry_date }}</template>
          </span>
        </button>
      </li>
    </ul>
    <button
      type="button"
      class="w-full mt-3 py-2 rounded-lg text-sm font-bold text-white"
      :style="{ background: primaryColor }"
      @click="close"
    >
      {{ __("Cancel") }}
    </button>
  </div>
</template>

<script setup>
import { computed } from "vue";
import { __ } from "@/i18n/index";
import { useCartStore } from "@/stores/cart";
import { useSettingsStore } from "@/stores/settings";
import { useSerialStore } from "@/stores/serial";

const cartStore = useCartStore();
const settingsStore = useSettingsStore();
const serialStore = useSerialStore();
const primaryColor = computed(() => settingsStore.settings?.appearance?.primaryColor || "#06b6d4");
const product = computed(() => cartStore.pendingBatch);

const close = () => serialStore.finishBatch();
const choose = (batch) => {
  const picked = { ...product.value, batch_no: batch.batch_no };
  cartStore.addToCart(picked);
  close();
};
</script>
