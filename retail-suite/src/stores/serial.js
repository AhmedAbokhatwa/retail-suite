import { defineStore } from "pinia";
import { ref, watch } from "vue";
import { call } from "frappe-ui";
import { __ } from "@/i18n/index";
import { useCartStore } from "@/stores/cart";
import { useShiftStore } from "@/stores/shift";
import { useProductsStore } from "@/stores/products";

const API = "retail.retail.api.serial.";

export const useSerialStore = defineStore("serial", () => {
  const cartStore = useCartStore();
  const shiftStore = useShiftStore();
  const productStore = useProductsStore();

  const target = ref(null); // { item_code, uom } while the manager is open
  const isOpen = ref(false); // the scanner screen
  const autoCamera = ref(false);
  let openedForBatch = false;
  const last = ref(null); // result of the last scan
  const products = new Map(); // item data, fetched once per item

  const profile = () => shiftStore.pos_profile?.name;
  const priceList = () =>
    productStore.selectedPriceList || shiftStore.pos_profile?.selling_price_list;
  const cacheKey = (item_code) => `${profile()}:${priceList()}:${item_code}`;
  const getItems = (code) => {
    const pos = shiftStore.pos_profile;
    return shiftStore.getItemsFromFrappeDB(pos, priceList(), pos.customer, code);
  };

  // show the serial numbers of one cart line inside the scanner
  const open = (line) => {
    last.value = null;
    target.value = { line };
    isOpen.value = true;
  };
  const openScanner = () => {
    autoCamera.value = true;
    isOpen.value = true;
  };
  const close = () => {
    isOpen.value = false;
    autoCamera.value = false;
    openedForBatch = false;
    target.value = null;
    cartStore.pendingBatch = null;
  };
  // batch chosen or cancelled: go back to where the cashier was
  const finishBatch = () => {
    cartStore.pendingBatch = null;
    if (openedForBatch) close();
  };
  watch(
    () => cartStore.pendingBatch,
    (product) => {
      if (product && !isOpen.value) {
        openedForBatch = true;
        isOpen.value = true;
      }
    },
    { flush: "sync" }
  );

  // open the manager from a product card (adds the first unit if needed)
  const openForProduct = (product) => {
    products.set(cacheKey(product.item_code), product);
    const uom = product.uom || product.stock_uom;
    const find = () => {
      const lines = cartStore.cart.filter(
        (i) =>
          i.item_code === product.item_code &&
          i.uom === uom &&
          (!product.batch_no || i.batch_no === product.batch_no)
      );
      return lines.find((i) => i.serials.length < cartStore.requiredSerials(i)) || lines[0];
    };
    if (!find() && !cartStore.addToCart(product)) return false;
    open(find());
    return true;
  };

  const fetchProduct = async (item_code, code) => {
    const key = cacheKey(item_code);
    if (!products.has(key)) {
      const res = await getItems(code);
      const product = (res?.items || []).find((i) => i.item_code === item_code);
      if (!product) return null;
      products.set(key, product);
    }
    return products.get(key);
  };

  const progress = (item_code) => {
    const lines = cartStore.cart.filter((i) => i.item_code === item_code && i.has_serial_no);
    const required = lines.reduce((sum, i) => sum + cartStore.requiredSerials(i), 0);
    const assigned = lines.reduce((sum, i) => sum + i.serials.length, 0);
    return { required, assigned, remaining: Math.max(0, required - assigned) };
  };

  const report = (data) => {
    last.value = { at: Date.now(), ...data, ...(data.item_code ? progress(data.item_code) : {}) };
    navigator.vibrate?.(data.ok ? [60] : [80, 40, 80]);
    return last.value;
  };

  // open the manager for an item that is already in the cart
  const openForItem = (item_code) => {
    const lines = cartStore.cart.filter((i) => i.item_code === item_code && i.has_serial_no);
    const line = lines.find((i) => i.serials.length < cartStore.requiredSerials(i)) || lines[0];
    if (line) open(line);
  };

  const kindOf = (product, type) => {
    if (product.has_serial_no && product.has_batch_no) return "serial_batch";
    if (product.has_serial_no) return "serial";
    if (product.has_batch_no) return "batch";
    return type === "barcode" ? "barcode" : "plain";
  };

  // an item code or a name that matches exactly one item (items with no barcode)
  const searchOne = async (code) => {
    const res = await getItems(code);
    const items = res?.items || [];
    const item = items.find((i) => i.item_code === code) || (items.length === 1 ? items[0] : null);
    if (!item) return null;
    products.set(cacheKey(item.item_code), item);
    return { ok: true, type: "item", item_code: item.item_code, item_name: item.item_name };
  };

  // find out what a code is, without touching the cart
  const lookup = async (code, { mode = "product", item_code = null, batch_no = "" } = {}) => {
    if (!shiftStore.isShiftOpen) return { ok: false, message: __("Please open the POS first") };
    try {
      let found = await call(API + "resolve_scan", {
        code,
        pos_profile: profile(),
        item_code,
        mode,
      });
      if (!found.ok && found.reason === "not_found" && mode === "product") {
        found = (await searchOne(code)) || found;
      }
      if (!found.ok) return found;

      if (found.type === "serial" && cartStore.serialsInCart.has(found.serial_no)) {
        return {
          ...found,
          ok: false,
          reason: "duplicate",
          message: __("Serial {0} already in cart", [found.serial_no]),
        };
      }
      // inside the manager, a serial of another batch cannot go on this line
      if (batch_no && found.type === "serial" && found.batch_no !== batch_no) {
        return {
          ...found,
          ok: false,
          message: __("Serial {0} belongs to batch {1}", [found.serial_no, found.batch_no || "-"]),
        };
      }

      const product = await fetchProduct(found.item_code, code);
      if (!product) return { ...found, ok: false, message: __("Item is not sold in this POS") };

      const uom = found.uom || product.stock_uom;
      const price = product.uom_prices?.[uom];
      const payload = {
        ...product,
        uom,
        rate: price?.rate || product.rate,
        conversion_factor: price?.conversion_factor || 1,
        serial_no: found.type === "serial" ? found.serial_no : "",
        batch_no: found.batch_no || "",
      };
      return { ...found, payload, kind: kindOf(product, found.type), message: __("Ready to add") };
    } catch (error) {
      console.error("Scan failed:", error);
      return {
        ok: false,
        message: error.messages?.[0] || __("Could not check the code. Check the connection."),
      };
    }
  };

  // put a looked up code in the cart
  const commit = (found, { openManager = true } = {}) => {
    const { payload } = found;
    const fail = () => report({ ...found, ok: false, message: __("Not enough stock") });

    // the barcode or code of a serialized item asks for serials, it does not add blindly
    if (found.type !== "serial" && payload.has_serial_no) {
      const added = openManager ? openForProduct(payload) : cartStore.addToCart(payload);
      return added
        ? report({ ...found, ok: true, message: __("Now scan the serial numbers") })
        : fail();
    }

    if (!cartStore.addToCart(payload)) return fail();
    const message = cartStore.pendingBatch ? __("Choose a batch") : __("Added to cart");
    return report({ ...found, ok: true, message });
  };

  const handle = async (code, options) => {
    const found = await lookup(code, options);
    return found.ok ? commit(found, options) : report(found);
  };

  // one scan at a time, in order, so fast scanning drops nothing
  let queue = Promise.resolve();
  const scan = (code, options = {}) => {
    const run = () => handle(code.trim(), options);
    queue = queue.then(run, run);
    return queue;
  };

  return {
    target,
    isOpen,
    autoCamera,
    last,
    open,
    openScanner,
    close,
    finishBatch,
    openForProduct,
    openForItem,
    scan,
    lookup,
    commit,
    report,
    progress,
    profile,
  };
});
