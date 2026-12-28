<template>
  <div
    v-if="line"
    class="flex-1 min-h-0 flex flex-col overflow-hidden"
    :style="{ color: 'var(--text-main)' }"
  >
    <!-- every serialized line of the cart, one tap away -->
    <div v-if="serialLines.length > 1" class="flex gap-1 px-3 pt-2 overflow-x-auto flex-shrink-0">
      <button
        v-for="(l, i) in serialLines"
        :key="i"
        type="button"
        class="px-3 py-1 rounded-full text-xs font-bold whitespace-nowrap"
        :style="l === line ? { background: primaryColor, color: '#fff' } : outline"
        @click="serialStore.open(l)"
      >
        {{ l.item_name }} · {{ l.serials.length }}/{{ cartStore.requiredSerials(l) }}
      </button>
    </div>

    <!-- Header -->
    <div class="flex items-center gap-3 p-3 flex-shrink-0" :style="divider">
      <img v-if="line.image" :src="line.image" alt="" class="w-12 h-12 rounded-lg object-cover" />
      <div class="flex-1 min-w-0">
        <h3 class="font-bold truncate">{{ line.item_name }}</h3>
        <p class="text-xs" :style="muted">{{ line.qty }} {{ line.uom }}</p>
      </div>
      <div v-for="box in counters" :key="box.label" class="text-center px-2">
        <div class="text-xl font-extrabold" :style="{ color: box.color }">{{ box.value }}</div>
        <div class="text-xs" :style="muted">{{ box.label }}</div>
      </div>
    </div>

    <!-- Serial + Batch: the batch comes first -->
    <div v-if="line.has_batch_no" class="flex items-center gap-2 px-3 pt-3 text-sm">
      <label class="font-bold">{{ __("Batch") }}</label>
      <select
        v-model="line.batch_no"
        class="flex-1 rounded-lg px-3 py-1.5 outline-none"
        :style="field"
        :disabled="line.serials.length > 0"
        @change="loadAvailable"
      >
        <option value="">{{ __("Select a batch") }}</option>
        <option v-for="b in batches" :key="b" :value="b">{{ b }}</option>
      </select>
    </div>

    <!-- Auto assign: scanning uses the camera and input beside this panel -->
    <div class="p-3 space-y-2 flex-shrink-0" :style="divider">
      <button
        type="button"
        class="px-3 py-2 rounded-lg text-sm font-bold disabled:opacity-40"
        :style="outline"
        :disabled="!remaining || busy || needsBatch"
        @click="autoAssign"
      >
        ⚡ {{ __("Auto Assign") }} ({{ remaining }})
      </button>
      <ScanResult :result="serialStore.last" />
    </div>

    <div class="flex-1 min-h-0 overflow-y-auto grid sm:grid-cols-2 gap-3 p-3">
      <!-- Assigned -->
      <section>
        <h4 class="text-sm font-bold mb-2">{{ __("Assigned") }} ({{ line.serials.length }})</h4>
        <p v-if="!line.serials.length" class="text-xs" :style="muted">
          {{ __("No serial numbers yet") }}
        </p>
        <ul class="space-y-1 max-h-72 overflow-y-auto">
          <li
            v-for="sn in [...line.serials].reverse()"
            :key="sn"
            class="flex items-center justify-between rounded-lg px-3 py-1.5 text-sm font-mono"
            :style="outline"
          >
            <bdi>{{ sn }}</bdi>
            <button
              type="button"
              class="px-2"
              style="color: #ef4444"
              :aria-label="__('Remove')"
              @click="cartStore.removeSerial(line, sn)"
            >
              ✕
            </button>
          </li>
        </ul>
      </section>

      <!-- Search / manual / bulk -->
      <section>
        <div class="flex gap-1 mb-2">
          <button
            v-for="t in tabs"
            :key="t.id"
            type="button"
            class="px-3 py-1 rounded-full text-xs font-bold"
            :style="tab === t.id ? { background: primaryColor, color: '#fff' } : outline"
            @click="tab = t.id"
          >
            {{ t.label }}
          </button>
        </div>

        <template v-if="tab === 'pick'">
          <input
            v-model="search"
            type="text"
            class="w-full rounded-lg px-3 py-1.5 text-sm outline-none mb-2"
            :style="field"
            :placeholder="__('Search serial numbers')"
          />
          <ul class="space-y-1 max-h-52 overflow-y-auto">
            <li v-for="sn in selectable" :key="sn">
              <label
                class="flex items-center gap-2 rounded-lg px-3 py-1.5 text-sm font-mono cursor-pointer"
                :style="outline"
              >
                <input
                  v-model="picked"
                  type="checkbox"
                  :value="sn"
                  :disabled="needsBatch || (!picked.includes(sn) && picked.length >= remaining)"
                />
                <bdi>{{ sn }}</bdi>
              </label>
            </li>
          </ul>
          <p v-if="!selectable.length" class="text-xs" :style="muted">
            {{ __("No available serial numbers") }}
          </p>
          <button
            type="button"
            class="w-full mt-2 py-2 rounded-lg text-sm font-bold text-white disabled:opacity-40"
            :style="{ background: primaryColor }"
            :disabled="!picked.length"
            @click="addPicked"
          >
            {{ __("Add Selected") }} ({{ picked.length }})
          </button>
        </template>

        <template v-else>
          <textarea
            v-model="bulk"
            rows="7"
            class="w-full rounded-lg px-3 py-2 text-sm font-mono outline-none"
            :style="field"
            :placeholder="__('Paste serial numbers, one per line')"
          />
          <button
            type="button"
            class="w-full mt-2 py-2 rounded-lg text-sm font-bold text-white disabled:opacity-40"
            :style="{ background: primaryColor }"
            :disabled="!bulk.trim() || !remaining || busy || needsBatch"
            @click="addBulk"
          >
            {{ __("Assign All") }}
          </button>
          <ul class="mt-2 text-xs max-h-24 overflow-y-auto" style="color: #ef4444">
            <li v-for="message in rejected" :key="message">✗ {{ message }}</li>
          </ul>
        </template>
      </section>
    </div>

    <div class="p-3 flex-shrink-0" :style="{ borderTop: '1px solid var(--card-border)' }">
      <button
        type="button"
        class="w-full py-2.5 rounded-lg font-bold text-white"
        :style="{ background: remaining ? '#f59e0b' : primaryColor }"
        @click="serialStore.close()"
      >
        {{ remaining ? __("Close, {0} still needed", [remaining]) : __("Done") }}
      </button>
    </div>
  </div>
</template>

<script setup>
import { ref, computed, watch } from "vue";
import { call } from "frappe-ui";
import { __ } from "@/i18n/index";
import { useCartStore } from "@/stores/cart";
import { useSerialStore } from "@/stores/serial";
import { useSettingsStore } from "@/stores/settings";
import ScanResult from "@/components/serial/ScanResult.vue";

const API = "retail.retail.api.serial.";
const cartStore = useCartStore();
const serialStore = useSerialStore();
const settingsStore = useSettingsStore();
const primaryColor = computed(() => settingsStore.settings?.appearance?.primaryColor || "#06b6d4");

const divider = { borderBottom: "1px solid var(--card-border)" };
const muted = { color: "var(--text-muted)" };
const field = {
  background: "var(--input-bg)",
  color: "var(--text-main)",
  border: "1px solid var(--input-border)",
};
const outline = { border: "1px solid var(--card-border)", color: "var(--text-main)" };
const tabs = [
  { id: "pick", label: __("Choose") },
  { id: "bulk", label: __("Bulk") },
];

const line = computed(() => {
  const current = serialStore.target?.line;
  return current && cartStore.cart.includes(current) ? current : null;
});
const needsBatch = computed(() => !!line.value?.has_batch_no && !line.value.batch_no);
const batches = ref([]);
const required = computed(() => (line.value ? cartStore.requiredSerials(line.value) : 0));
const remaining = computed(() => Math.max(0, required.value - (line.value?.serials.length || 0)));
const counters = computed(() => [
  { label: __("Required"), value: required.value, color: "var(--text-main)" },
  { label: __("Assigned"), value: line.value?.serials.length || 0, color: "#10b981" },
  {
    label: __("Remaining"),
    value: remaining.value,
    color: remaining.value ? "#f59e0b" : "#10b981",
  },
]);

const serialLines = computed(() => cartStore.cart.filter((i) => i.has_serial_no));
const tab = ref("pick");
const search = ref("");
const available = ref([]);
const picked = ref([]);
const bulk = ref("");
const rejected = ref([]);
const busy = ref(false);

const selectable = computed(() =>
  available.value.filter((sn) => !cartStore.serialsInCart.has(sn))
);

const fail = (error) => window.$toast?.error(error.messages?.[0] || __("Request failed"));

let request = 0;
const loadAvailable = async () => {
  if (!line.value) return;
  const current = ++request;
  try {
    const rows = await call(API + "get_available_serials", {
      pos_profile: serialStore.profile(),
      item_code: line.value.item_code,
      search: search.value,
      batch_no: line.value.batch_no,
    });
    if (current === request) available.value = rows;
  } catch (error) {
    fail(error);
  }
};

let timer = null;
watch(search, () => {
  clearTimeout(timer);
  timer = setTimeout(loadAvailable, 250);
});

watch(
  () => serialStore.target,
  (target) => {
    if (!target) return;
    search.value = bulk.value = "";
    picked.value = [];
    rejected.value = [];
    available.value = [];
    tab.value = "pick";
    batches.value = [];
    if (line.value?.has_batch_no) {
      call(API + "get_available_batches", {
        pos_profile: serialStore.profile(),
        item_code: line.value.item_code,
      })
        .then((rows) => {
          batches.value = rows.map((r) => r.batch_no);
        })
        .catch(fail);
    }
    loadAvailable();
  },
  { immediate: true }
);

const autoAssign = async () => {
  busy.value = true;
  try {
    const current = line.value;
    const serials = await call(API + "auto_fetch_serials", {
      pos_profile: serialStore.profile(),
      item_code: current.item_code,
      qty: remaining.value,
      exclude: [...cartStore.serialsInCart].join("\n"),
      batch_no: current.batch_no,
    });
    const added = cartStore.addSerials(current, serials);
    if (remaining.value)
      window.$toast?.warning(__("Only {0} serial numbers were available", [added]));
  } catch (error) {
    fail(error);
  } finally {
    busy.value = false;
  }
};

const addPicked = () => {
  cartStore.addSerials(line.value, picked.value);
  picked.value = [];
};

const addBulk = async () => {
  busy.value = true;
  try {
    const current = line.value;
    const results = await call(API + "validate_serials", {
      serial_nos: bulk.value,
      pos_profile: serialStore.profile(),
      item_code: current.item_code,
    });
    const used = cartStore.serialsInCart;
    const otherBatch = (r) => current.has_batch_no && r.batch_no !== current.batch_no;
    const good = results
      .filter((r) => r.ok && !used.has(r.serial_no) && !otherBatch(r))
      .map((r) => r.serial_no);
    rejected.value = results
      .filter((r) => !r.ok || used.has(r.serial_no) || otherBatch(r))
      .map((r) => {
        if (!r.ok) return r.message;
        return used.has(r.serial_no)
          ? __("Serial {0} already in cart", [r.serial_no])
          : __("Serial {0} belongs to batch {1}", [r.serial_no, r.batch_no || "-"]);
      });
    const added = cartStore.addSerials(current, good);
    if (good.length > added)
      rejected.value.push(__("{0} extra numbers were not needed", [good.length - added]));
    bulk.value = "";
  } catch (error) {
    fail(error);
  } finally {
    busy.value = false;
  }
};
</script>
