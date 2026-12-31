import { defineStore } from "pinia";
import { ref, computed, toRaw, watch } from "vue";
import { call } from "frappe-ui";
import { __ } from "@/i18n/index";

const DISCOUNT_ON = {
  NET_TOTAL: "Net Total",
  GRAND_TOTAL: "Grand Total",
};

export const useCartStore = defineStore("cart", () => {
  /* ============================================================
     STATE
  ============================================================ */
  const cart = ref([]);
  const cash = ref(0);
  const isProcessing = ref(false);

  // ── Payments ───────────────────────────────────────────────
  // [{ mode_of_payment, amount }]
  const payments = ref([]);

  // ── Mode ───────────────────────────────────────────────────
  // 'sale'   → normal selling
  // 'return' → creating a return from an existing invoice
  // 'draft'  → editing a saved-but-not-submitted invoice
  const mode = ref("sale");

  // ── References ─────────────────────────────────────────────
  const returnAgainst = ref(null);
  const currentDraftName = ref(null);
  const currentCustomer = ref(null);
  const pos_profile_name = ref(null);
  const returndoc = ref(null);

  const returnInvoiceData = ref(null);

  // ── Tax ────────────────────────────────────────────────────
  const taxLines = ref([]);
  const taxesAndCharges = ref(null);
  const taxCategory = ref(null);

  // ── Discount ───────────────────────────────────────────────
  const applyDiscountOn = ref(DISCOUNT_ON.GRAND_TOTAL);
  const additionalDiscountPercentage = ref(0);
  const discountAmount = ref(0);

  const moneys = [2000, 5000, 10000, 20000, 50000, 100000];

  /* ============================================================
     MODE FLAGS
  ============================================================ */
  const isSaleMode = computed(() => mode.value === "sale");
  const isReturnMode = computed(() => mode.value === "return");
  const isDraftMode = computed(() => mode.value === "draft");
  const isReadOnly = computed(() => isReturnMode.value);

  /* ============================================================
     GETTERS
  ============================================================ */
  const itemsCount = computed(() =>
    cart.value.reduce((total, item) => total + Math.abs(item.qty), 0)
  );

  const netTotal = computed(() =>
    cart.value.reduce((total, item) => total + item.rate * item.qty, 0)
  );

  const subtotal = netTotal;

  const taxAmount = computed(() => taxLines.value.reduce((sum, t) => sum + (t.amount || 0), 0));

  const computedDiscountAmount = computed(() => {
    if (discountAmount.value > 0) return discountAmount.value;
    if (additionalDiscountPercentage.value <= 0) return 0;

    const base =
      applyDiscountOn.value === DISCOUNT_ON.NET_TOTAL
        ? netTotal.value
        : netTotal.value + taxAmount.value;

    return Math.round(base * (additionalDiscountPercentage.value / 100) * 100) / 100;
  });

  const totalPrice = computed(
    () => netTotal.value
      + taxLines.value.reduce((sum, t) => sum + (t.included_in_print_rate ? 0 : t.amount || 0), 0)
      - computedDiscountAmount.value
  );

  const totalPaid = computed(() =>
    payments.value.reduce((sum, p) => sum + (Number(p.amount) || 0), 0)
  );

  const changeAmount = computed(() => totalPaid.value - totalPrice.value);

  const canSubmit = computed(
    () => cart.value.length > 0 && totalPaid.value >= totalPrice.value && !isProcessing.value
  );

  const isEmpty = computed(() => cart.value.length === 0);

  const cartSummary = computed(() => ({
    itemsCount: itemsCount.value,
    netTotal: netTotal.value,
    subtotal: netTotal.value,
    taxAmount: taxAmount.value,
    taxLines: taxLines.value,
    discountAmount: computedDiscountAmount.value,
    applyDiscountOn: applyDiscountOn.value,
    additionalDiscountPercentage: additionalDiscountPercentage.value,
    total: totalPrice.value,
    payments: payments.value,
    cash: totalPaid.value,
    change: changeAmount.value,
    mode: mode.value,
    customer: currentCustomer.value,
    taxesAndCharges: taxesAndCharges.value,
    taxCategory: taxCategory.value,
  }));

  /* ============================================================
     CART ACTIONS
  ============================================================ */
  const addToCart = (product, barcode = null) => {
    if (isReadOnly.value) {
      window.$toast?.warning(__("Cannot add items in return mode"));
      return false;
    }

    if (product.has_serial_no) return addSerialItem(product);

    // batch-only item without a batch yet: every add path ends up here
    if (product.has_batch_no && !product.batch_no) {
      const batches = product.batch_no_data || [];
      if (batches.length === 1) {
        product = { ...product, batch_no: batches[0].batch_no };
      } else if (batches.length > 1) {
        pendingBatch.value = product;
        return true;
      }
      // none loaded: POS auto set batch, or ERPNext, decides on submit
    }

    const cf = product.conversion_factor || 1;
    const totalStock = product.actual_qty;

    const usedQtyInStockUom = cart.value
      .filter((i) => i.item_code === product.item_code)
      .reduce((sum, i) => sum + i.qty * (i.conversion_factor || 1), 0);

    const newQtyInStockUom = (product.qty || 1) * cf;

    if (totalStock != null && usedQtyInStockUom + newQtyInStockUom > totalStock) {
      const available = totalStock - usedQtyInStockUom;
      window.$toast?.warning(
        __("Not enough stock. Available: {0} {1}", [available, product.stock_uom])
      );
      return false;
    }

    if (product.serial_no) {
      const alreadyInCart = cart.value.find((i) => i.serial_no === product.serial_no);
      if (alreadyInCart) {
        window.$toast?.warning(__("Serial {0} already in cart", [product.serial_no]));
        return false;
      }
    }

    const existing = cart.value.find(
      (i) =>
        i.item_code === product.item_code &&
        i.uom === product.uom &&
        i.serial_no === (product.serial_no || "") &&
        i.batch_no === (product.batch_no || "")
    );

    if (existing) {
      existing.qty += product.qty || 1;
    } else {
      cart.value.push({
        item_code: product.item_code,
        item_name: product.item_name,
        rate: product.rate,
        original_rate: product.original_rate || product.rate,
        image: product.image || "",
        barcode: product.barcode || barcode?.code || "",
        category: product.item_group || "",
        qty: product.qty || 1,
        uom: product.uom || product.stock_uom,
        conversion_factor: cf,
        stock_uom: product.stock_uom,
        actual_qty: product.actual_qty,
        serial_no: product.serial_no || "",
        batch_no: product.batch_no || "",
        addedAt: new Date().toISOString(),
      });
    }

    return true;
  };

  const pendingBatch = ref(null); // product waiting for the cashier to pick a batch

  /* ── Serialized items: one line per item + UOM, serials listed on it ── */
  const requiredSerials = (line) => Math.round(line.qty * (line.conversion_factor || 1));

  const serialsInCart = computed(() => new Set(cart.value.flatMap((i) => i.serials || [])));

  const incompleteSerialLines = computed(() =>
    isReturnMode.value
      ? []
      : cart.value.filter((i) => i.has_serial_no && i.serials.length !== requiredSerials(i))
  );

  const _syncSerials = (line, serials) => {
    line.serials = serials;
    line.serial_no = serials.join("\n");
  };

  // returns how many serials were accepted
  const addSerials = (line, serials) => {
    const free = requiredSerials(line) - line.serials.length;
    const fresh = [...new Set(serials)]
      .filter((s) => !serialsInCart.value.has(s))
      .slice(0, Math.max(0, free));
    _syncSerials(line, [...line.serials, ...fresh]);
    return fresh.length;
  };

  // open the batch list for a line already in the cart
  const changeBatch = async (line, posProfile) => {
    const rows = await call("retail.retail.api.serial.get_available_batches", {
      pos_profile: posProfile,
      item_code: line.item_code,
    });
    pendingBatch.value = {
      item_name: line.item_name,
      stock_uom: line.stock_uom,
      batch_no_data: rows.map((r) => ({ ...r, batch_qty: r.qty })),
      line,
    };
  };

  const removeSerial = (line, serial) => {
    _syncSerials(line, line.serials.filter(s => s !== serial))
    // on a return, the quantity is the serials still being returned
    if (line.isReturn) {
      line.qty = -line.serials.length
      if (!line.qty) removeFromCart(line)
    }
  }

  const addSerialItem = (product) => {
    const serial = product.serial_no || "";
    if (serial && serialsInCart.value.has(serial)) {
      window.$toast?.warning(__("Serial {0} already in cart", [serial]));
      return false;
    }

    const lines = cart.value.filter((i) => i.item_code === product.item_code);
    // with Serial + Batch, one line holds serials of one batch only
    const batch = product.batch_no || "";
    const sameBatch = (i) =>
      !product.has_batch_no ||
      !batch ||
      i.batch_no === batch ||
      (!i.batch_no && !i.serials.length);
    // a scanned serial first fills a line that is still waiting for one
    if (serial) {
      const open = lines.find((i) => i.serials.length < requiredSerials(i) && sameBatch(i));
      if (open) {
        if (batch) open.batch_no = batch;
        return addSerials(open, [serial]) > 0;
      }
    }

    const uom = serial ? product.stock_uom : product.uom || product.stock_uom;
    const price = product.uom_prices?.[uom];
    const cf =
      price?.conversion_factor || (uom === product.uom ? product.conversion_factor : 1) || 1;
    const used = lines.reduce((sum, i) => sum + requiredSerials(i), 0);

    if (product.actual_qty != null && used + cf > product.actual_qty) {
      window.$toast?.warning(
        __("Not enough stock. Available: {0} {1}", [product.actual_qty - used, product.stock_uom])
      );
      return false;
    }

    let line = lines.find((i) => i.uom === uom && sameBatch(i));
    if (line) {
      line.qty += 1;
    } else {
      const rate = price?.rate || product.rate;
      cart.value.push({
        item_code: product.item_code,
        item_name: product.item_name,
        rate,
        original_rate: product.original_rate || rate,
        image: product.image || "",
        barcode: product.barcode || "",
        category: product.item_group || "",
        qty: 1,
        uom,
        conversion_factor: cf,
        stock_uom: product.stock_uom,
        actual_qty: product.actual_qty,
        has_serial_no: 1,
        has_batch_no: product.has_batch_no ? 1 : 0,
        serials: [],
        serial_no: "",
        batch_no: product.batch_no || "",
        addedAt: new Date().toISOString(),
      });
      line = cart.value[cart.value.length - 1];
    }

    if (serial) {
      if (batch) line.batch_no = batch;
      addSerials(line, [serial]);
    }
    return true;
  };

  // accepts a cart line, or an item_code
  const findLine = (target) =>
    typeof target === "object" ? target : cart.value.find((i) => i.item_code === target);

  const removeFromCart = (target) => {
    if (isReadOnly.value) return;
    const index = cart.value.indexOf(findLine(target));
    if (index !== -1) cart.value.splice(index, 1);
  };

  const updateQuantity = (target, newQty) => {
    if (isReadOnly.value) {
      window.$toast?.warning(__("Quantity is locked in return mode"));
      return;
    }

    const item = findLine(target);
    if (!item) return;
    const item_code = item.item_code;

    if (newQty <= 0) {
      removeFromCart(item);
      return;
    }

    // Stock check (only when we know actual_qty for this item)
    if (item.actual_qty != null) {
      const otherUsage = cart.value
        .filter((i) => i.item_code === item_code && i !== item)
        .reduce((sum, i) => sum + i.qty * (i.conversion_factor || 1), 0);

      const newQtyInStockUom = newQty * (item.conversion_factor || 1);

      if (otherUsage + newQtyInStockUom > item.actual_qty) {
        const available = item.actual_qty - otherUsage;
        window.$toast?.warning(
          __("Not enough stock. Available: {0} {1}", [available, item.stock_uom || ""])
        );
        return;
      }
    }

    item.qty = newQty;
    if (item.has_serial_no && item.serials.length > requiredSerials(item)) {
      _syncSerials(item, item.serials.slice(0, requiredSerials(item)));
    }
  };

  const addQuantity = (item_code, amount) => {
    if (isReadOnly.value) return;
    const item = cart.value.find((i) => i.item_code === item_code);
    if (!item) return;
    const newQty = item.qty + amount;
    newQty <= 0 ? removeFromCart(item_code) : updateQuantity(item_code, newQty);
  };

  const getCartItem = (item_code) => cart.value.find((i) => i.item_code === item_code);
  const isInCart = (item_code) => cart.value.some((i) => i.item_code === item_code);

  const getProductQuantity = (item_code, uom = null) => {
    if (uom) return cart.value.find((i) => i.item_code === item_code && i.uom === uom)?.qty ?? 0;
    return cart.value
      .filter((i) => i.item_code === item_code)
      .reduce((sum, i) => sum + i.qty * (i.conversion_factor || 1), 0);
  };

  /* ============================================================
     CASH / PAYMENTS ACTIONS
  ============================================================ */
  const setCash = (amount) => {
    cash.value = Math.max(0, amount);
    if (payments.value.length === 0) {
      payments.value = [{ mode_of_payment: "Cash", amount: cash.value }];
    } else {
      payments.value[0].amount = cash.value;
    }
  };

  const addCash = (amount) => {
    setCash(cash.value + amount);
  };

  const updateCashFromString = (str) => {
    const amount = parseFloat(str.replace(/[^\d.]/g, "")) || 0;
    setCash(amount);
  };

  const setPayments = (newPayments) => {
    payments.value = newPayments.map((p) => ({
      mode_of_payment: p.mode_of_payment,
      amount: Number(p.amount) || 0,
    }));
    cash.value = totalPaid.value;
  };

  /* ============================================================
     TAX ACTIONS
  ============================================================ */
  const profileTax = ref(null);      // kept so a cleared cart gets its taxes back
  const taxesEdited = ref(false);    // only then are tax rows sent to the server

  const applyPOSProfileTax = (taxData) => {
    if (!taxData) return;
    profileTax.value = taxData;
    taxesEdited.value = false;

    taxesAndCharges.value = taxData.taxes_and_charges || null;
    taxCategory.value = taxData.tax_category || null;

    taxLines.value = (taxData.taxes || []).map((t) => ({
      account_head: t.account_head,
      description: t.description || t.account_head,
      rate: t.rate || 0,
      charge_type: t.charge_type || "On Net Total",
      amount: t.amount ?? 0,
      included_in_print_rate: t.included_in_print_rate || 0,
    }));

    recalcTaxLines();
  };

  const recalcTaxLines = () => {
    let runningTotal = netTotal.value;
    let previousRowAmount = 0;

    taxLines.value = taxLines.value.map((t) => {
      let amount = 0;

      switch (t.charge_type) {
        case "Actual":
          amount = t.amount || 0;
          break;
        case "On Net Total":
          amount = t.included_in_print_rate
            ? Math.round((netTotal.value * t.rate / (100 + t.rate)) * 100) / 100
            : Math.round(netTotal.value * (t.rate / 100) * 100) / 100;
          break;
        case "On Previous Row Amount":
          amount = Math.round(previousRowAmount * (t.rate / 100) * 100) / 100;
          break;
        case "On Previous Row Total":
          amount = Math.round(runningTotal * (t.rate / 100) * 100) / 100;
          break;
        case "On Item Quantity":
          amount = Math.round(itemsCount.value * t.rate * 100) / 100;
          break;
        default:
          amount = Math.round(netTotal.value * (t.rate / 100) * 100) / 100;
      }

      previousRowAmount = amount;
      runningTotal += amount;

      return { ...t, amount };
    });
  };

  const loadTaxLines = (invoiceTaxes = []) => {
    taxLines.value = invoiceTaxes.map((t) => ({
      account_head: t.account_head,
      description: t.description || t.account_head,
      rate: t.rate || 0,
      amount: t.tax_amount ?? t.amount ?? 0,
      charge_type: t.charge_type || "On Net Total",
      included_in_print_rate: t.included_in_print_rate || 0,
    }));
  };

  // taxes follow the cart: recalculate on every change of lines or quantities
  watch(() => [netTotal.value, itemsCount.value], () => recalcTaxLines());

  const _editTaxes = (lines) => {
    taxLines.value = lines;
    taxesEdited.value = true;
    recalcTaxLines();
  };
  const addTax = (tax) => {
    if (taxLines.value.some((t) => t.account_head === tax.account_head)) return;
    _editTaxes([...taxLines.value, { charge_type: "On Net Total", description: tax.account_head, rate: 0, amount: 0, ...tax }]);
  };
  const updateTaxRate = (index, rate) =>
    _editTaxes(taxLines.value.map((t, i) => (i === index ? { ...t, rate: Number(rate) || 0 } : t)));
  const removeTax = (index) => _editTaxes(taxLines.value.filter((_, i) => i !== index));

  /* ============================================================
     DISCOUNT ACTIONS
  ============================================================ */
  const setDiscountPercentage = (pct) => {
    additionalDiscountPercentage.value = Math.max(0, Math.min(100, pct));
    discountAmount.value = 0;
  };

  const setDiscountAmount = (amount) => {
    discountAmount.value = Math.max(0, amount);
    additionalDiscountPercentage.value = 0;
  };

  const setApplyDiscountOn = (value) => {
    if (Object.values(DISCOUNT_ON).includes(value)) {
      applyDiscountOn.value = value;
    }
  };

  const clearDiscount = () => {
    additionalDiscountPercentage.value = 0;
    discountAmount.value = 0;
    applyDiscountOn.value = DISCOUNT_ON.GRAND_TOTAL;
  };

  /* ============================================================
     DRAFT MODE ACTIONS
  ============================================================ */
  // one shape for draft and return lines, with serial / batch kept
  const _invoiceLine = (item, qty) => ({
    row: item.row,
    item_code: item.item_code,
    item_name: item.item_name,
    rate: item.rate,
    original_rate: item.price_list_rate || item.rate,
    image: item.image || "",
    category: item.item_group || "",
    barcode: item.barcode || "",
    qty,
    uom: item.uom || item.stock_uom,
    stock_uom: item.stock_uom,
    conversion_factor: item.conversion_factor || 1,
    actual_qty: item.actual_qty,
    has_serial_no: item.has_serial_no ? 1 : 0,
    has_batch_no: item.has_batch_no ? 1 : 0,
    serials: (item.serial_no || "").split("\n").filter(Boolean),
    serial_no: item.serial_no || "",
    batch_no: item.batch_no || "",
    addedAt: new Date().toISOString(),
  });

  const _loadDiscount = (invoice) => {
    additionalDiscountPercentage.value = invoice.additional_discount_percentage || 0;
    discountAmount.value = invoice.additional_discount_percentage ? 0 : Math.abs(invoice.discount_amount || 0);
    applyDiscountOn.value = invoice.apply_discount_on || DISCOUNT_ON.GRAND_TOTAL;
  };

  const loadDraftInvoice = (invoice) => {
    _resetCartState();
    mode.value = "draft";
    currentDraftName.value = invoice.name;
    currentCustomer.value = invoice.customer || null;

    payments.value = (invoice.payments || []).map((p) => ({
      mode_of_payment: p.mode_of_payment,
      amount: Number(p.amount) || 0,
    }));
    cash.value = payments.value.reduce((sum, p) => sum + p.amount, 0);
    cart.value = (invoice.items || []).map((item) => _invoiceLine(item, item.qty));

    // a draft without taxes keeps the POS Profile taxes
    if (invoice.taxes?.length) loadTaxLines(invoice.taxes);
    _loadDiscount(invoice);
  };

  const clearDraftMode = () => {
    mode.value = "sale";
    currentDraftName.value = null;
  };

  const _fetchInvoice = (name, forReturn) =>
    call("retail.retail.api.cart_invoice.get_invoice_for_cart", { invoice_name: name, for_return: forReturn ? 1 : 0 });

  const openDraft = async (name) => loadDraftInvoice(await _fetchInvoice(name));
  const openReturn = async (name) => loadReturnInvoice(await _fetchInvoice(name, true), pos_profile_name.value);

  /* ============================================================
     RETURN MODE ACTIONS
  ============================================================ */
  const loadReturnInvoice = (invoice, profile = null) => {
    _resetCartState();
    mode.value = "return";
    if (profile) pos_profile_name.value = profile;

    returnInvoiceData.value = { ...invoice };
    returnAgainst.value = invoice;
    currentCustomer.value = invoice.customer || null;

    cart.value = (invoice.items || []).map((item) => ({
      ..._invoiceLine(item, -Math.abs(item.qty)),
      originalQuantity: Math.abs(item.qty),
      isReturn: true,
    }));

    // the return carries the taxes of the original, also when it had none
    loadTaxLines(
      (invoice.taxes || []).map((t) =>
        t.charge_type === "Actual" ? { ...t, tax_amount: -Math.abs(t.tax_amount) } : t
      )
    );
    _loadDiscount(invoice);
  };

  const loadReturnItems = (items = []) => {
    if (mode.value !== "return") mode.value = "return";
    items.forEach((it) => {
      cart.value.push({
        item_code: it.item_code || it.id,
        item_name: it.item_name || it.name,
        rate: it.rate || it.price || 0,
        image: it.image || "",
        category: it.category || "",
        qty: -Math.abs(it.qty),
        originalQuantity: it.qty || it.quantity || 1,
        isReturn: true,
      });
    });
  };

  const createSalesReturn = async (invoice_name) => {
    // only what is in the cart goes back
    const items = cart.value.map((line) => ({
      row: line.row,
      qty: Math.abs(line.qty),
      serial_no: line.serial_no,
    }));
    try {
      console.log("🔍 createSalesReturn");
      console.log("🔍 invoice_name", invoice_name);
      const result = await call("retail.retail.api.invoice.create_sales_return", { invoice_name, items });
      console.log("🔍 result", result);
      return result;
    } catch (error) {
      console.error("Error creating sales return:", error);
      throw error;
    }
  };

  /* ============================================================
     TRANSACTION ACTIONS
  ============================================================ */
  const processTransaction = async (originalInvoice = null) => {
    isProcessing.value = true;
    try {
      const transactionData = {
        draftName: isDraftMode.value ? currentDraftName.value : undefined,
        items: toRaw(cart.value),
        summary: cartSummary.value,
        timestamp: new Date().toISOString(),
        transactionId: _generateTransactionId(),
        customer: currentCustomer.value,
        mode: mode.value,
        originalInvoice,
      };
      await _saveTransaction(transactionData);
      return transactionData;
    } catch (error) {
      console.error("Transaction failed:", error);
      throw error;
    } finally {
      isProcessing.value = false;
    }
  };

  /* ============================================================
     CLEAR & RESET
  ============================================================ */
  const _resetCartState = () => {
    cart.value = [];
    cash.value = 0;
    payments.value = [];
    isProcessing.value = false;
    taxLines.value = [];
    taxesAndCharges.value = null;
    taxCategory.value = null;
    taxesEdited.value = false;
    if (profileTax.value) applyPOSProfileTax(profileTax.value);
    additionalDiscountPercentage.value = 0;
    discountAmount.value = 0;
    applyDiscountOn.value = DISCOUNT_ON.GRAND_TOTAL;
    returnInvoiceData.value = null;
    currentCustomer.value = null;
  };

  const clearCart = () => {
    _resetCartState();
    mode.value = "sale";
    currentDraftName.value = null;
  };

  const resetCart = () => {
    clearCart();
    returnAgainst.value = null;
    pos_profile_name.value = null;
    returndoc.value = null;
  };

  /* ============================================================
     UTILITIES
  ============================================================ */
  const getChangeBreakdown = () => {
    let remaining = changeAmount.value;
    const denominations = [
      100000, 50000, 20000, 10000, 5000, 2000, 1000, 500, 100, 50, 25, 10, 5, 1,
    ];
    const breakdown = [];
    for (const denom of denominations) {
      if (remaining >= denom) {
        const count = Math.floor(remaining / denom);
        breakdown.push({ denomination: denom, count });
        remaining -= count * denom;
      }
    }
    return breakdown;
  };

  /* ============================================================
     PRIVATE HELPERS
  ============================================================ */
  const _generateTransactionId = () => {
    const random = Math.floor(Math.random() * 1000)
      .toString()
      .padStart(3, "0");
    return `TXN${Date.now()}${random}`;
  };

  const _saveTransaction = async (transactionData) => {
    return new Promise((resolve) => {
      setTimeout(() => resolve(transactionData), 500);
    });
  };

  /* ============================================================
     EXPOSE
  ============================================================ */
  return {
    // State
    cart,
    cash,
    payments,
    isProcessing,
    mode,
    currentDraftName,
    currentCustomer,
    returnAgainst,
    pos_profile_name,
    returndoc,
    moneys,
    returnInvoiceData,

    // Tax
    taxLines,
    taxesAndCharges,
    taxCategory,

    // Discount
    applyDiscountOn,
    additionalDiscountPercentage,
    discountAmount,

    // Mode flags
    isSaleMode,
    isReturnMode,
    isDraftMode,
    isReadOnly,

    // Getters
    itemsCount,
    netTotal,
    subtotal,
    taxAmount,
    computedDiscountAmount,
    totalPrice,
    totalPaid,
    changeAmount,
    canSubmit,
    cartSummary,
    isEmpty,

    // Cart
    addToCart,
    removeFromCart,
    requiredSerials,
    serialsInCart,
    incompleteSerialLines,
    addSerials,
    removeSerial,
    pendingBatch,
    changeBatch,
    updateQuantity,
    addQuantity,
    getCartItem,
    isInCart,
    getProductQuantity,

    // Cash / Payments
    setCash,
    addCash,
    updateCashFromString,
    setPayments,

    // Tax
    taxesEdited,
    addTax,
    updateTaxRate,
    removeTax,
    applyPOSProfileTax,
    recalcTaxLines,
    loadTaxLines,

    // Discount
    setDiscountPercentage,
    setDiscountAmount,
    setApplyDiscountOn,
    clearDiscount,

    // Draft
    loadDraftInvoice,
    openDraft,
    openReturn,
    clearDraftMode,

    // Return
    // setReturnAgainst,
    loadReturnInvoice,
    loadReturnItems,
    createSalesReturn,

    // Transaction
    processTransaction,

    // Clear
    clearCart,
    resetCart,

    // Utilities
    getChangeBreakdown,

    // Constants
    DISCOUNT_ON,
  };
});
