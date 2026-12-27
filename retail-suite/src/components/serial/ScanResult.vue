<template>
  <div
    v-if="result"
    role="status"
    aria-live="polite"
    class="rounded-lg px-3 py-2 text-sm"
    :style="result.ok
      ? { background: 'rgba(16,185,129,0.12)', border: '1px solid #10b981' }
      : { background: 'rgba(239,68,68,0.12)', border: '1px solid #ef4444' }"
  >
    <div class="font-bold" :style="{ color: result.ok ? '#10b981' : '#ef4444' }">
      {{ result.ok ? '✓' : '✗' }} {{ result.message }}
    </div>
    <div v-if="result.item_name" class="flex flex-wrap gap-x-3 text-xs mt-1" :style="{ color: 'var(--text-main)' }">
      <span>{{ result.item_name }}</span>
      <bdi v-if="result.serial_no" class="font-mono">{{ result.serial_no }}</bdi>
      <span v-if="result.in_warehouse !== undefined">
        {{ __('In warehouse') }}: {{ result.in_warehouse ? '✓' : '✗' }}
      </span>
      <span v-if="result.required">
        {{ __('{0} of {1} assigned, {2} left', [result.assigned, result.required, result.remaining]) }}
      </span>
    </div>
  </div>
</template>

<script setup>
defineProps({ result: { type: Object, default: null } })
</script>
