import { defineStore } from 'pinia'
import { ref } from 'vue'
import { call } from 'frappe-ui'
import { __ } from '@/i18n/index'
import { useCartStore } from '@/stores/cart'
import { useShiftStore } from '@/stores/shift'

const API = 'retail.retail.api.serial.'

export const useSerialStore = defineStore('serial', () => {
  const cartStore = useCartStore()
  const shiftStore = useShiftStore()

  const target = ref(null)     // { item_code, uom } while the manager is open
  const camera = ref(null)     // { item_code } or { item_code: null } while the camera is open
  const last = ref(null)       // result of the last scan
  const products = new Map()   // item data, fetched once per item

  const profile = () => shiftStore.pos_profile?.name

  const open = (item_code, uom) => { last.value = null; target.value = { item_code, uom } }
  const close = () => { target.value = null }

  // open the manager from a product card (adds the first unit if needed)
  const openForProduct = (product) => {
    products.set(`${profile()}:${product.item_code}`, product)
    const uom = product.uom || product.stock_uom
    const exists = cartStore.cart.some(i => i.item_code === product.item_code && i.uom === uom)
    if (!exists && !cartStore.addToCart(product)) return false
    open(product.item_code, uom)
    return true
  }

  const fetchProduct = async (item_code, code) => {
    const key = `${profile()}:${item_code}`
    if (!products.has(key)) {
      const pos = shiftStore.pos_profile
      const res = await shiftStore.getItemsFromFrappeDB(pos, pos.selling_price_list, null, code)
      const product = (res?.items || []).find(i => i.item_code === item_code)
      if (!product) return null
      products.set(key, product)
    }
    return products.get(key)
  }

  const progress = (item_code) => {
    const lines = cartStore.cart.filter(i => i.item_code === item_code && i.has_serial_no)
    const required = lines.reduce((sum, i) => sum + cartStore.requiredSerials(i), 0)
    const assigned = lines.reduce((sum, i) => sum + i.serials.length, 0)
    return { required, assigned, remaining: Math.max(0, required - assigned) }
  }

  const report = (data) => {
    last.value = { at: Date.now(), ...data, ...(data.item_code ? progress(data.item_code) : {}) }
    navigator.vibrate?.(data.ok ? [60] : [80, 40, 80])
    return last.value
  }

  const handle = async (code, { mode, item_code }) => {
    if (!shiftStore.isShiftOpen) return report({ ok: false, message: __('Please open the POS first') })
    try {
      const found = await call(API + 'resolve_scan', { code, pos_profile: profile(), item_code, mode })
      if (!found.ok) return report(found)

      if (found.type === 'serial' && cartStore.serialsInCart.has(found.serial_no)) {
        return report({ ...found, ok: false, reason: 'duplicate',
          message: __('Serial {0} already in cart', [found.serial_no]) })
      }

      const product = await fetchProduct(found.item_code, code)
      if (!product) return report({ ...found, ok: false, message: __('Item is not sold in this POS') })

      const uom = found.uom || product.stock_uom
      const price = product.uom_prices?.[uom]
      const payload = {
        ...product,
        uom,
        rate: price?.rate || product.rate,
        conversion_factor: price?.conversion_factor || 1,
        serial_no: found.type === 'serial' ? found.serial_no : '',
      }

      // the barcode of a serialized item asks for serials, it does not add blindly
      if (found.type === 'barcode' && product.has_serial_no) {
        if (!openForProduct(payload)) return report({ ...found, ok: false, message: __('Not enough stock') })
        return report({ ...found, ok: true, message: __('Now scan the serial numbers') })
      }

      if (!cartStore.addToCart(payload)) return report({ ...found, ok: false, message: __('Not enough stock') })
      return report({ ...found, ok: true, message: __('Added to cart') })
    } catch (error) {
      console.error('Scan failed:', error)
      return report({ ok: false, message: error.messages?.[0] || __('Could not check the code. Check the connection.') })
    }
  }

  // one scan at a time, in order, so fast scanning drops nothing
  let queue = Promise.resolve()
  const scan = (code, options = {}) => {
    const run = () => handle(code.trim(), { mode: 'product', item_code: null, ...options })
    queue = queue.then(run, run)
    return queue
  }

  return { target, camera, last, open, close, openForProduct, scan, progress, profile }
})
