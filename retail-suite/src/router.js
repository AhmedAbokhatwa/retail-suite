import { IconDeviceDesktopAnalytics, IconCreditCard, IconScan } from "@tabler/icons-vue"; // تم حذف IconBarcode غير المستخدم

import { createRouter, createWebHistory } from "vue-router";
import { session, checkSession } from "@/services/auth";
import POS from "@/pages/POS.vue";
import Pay from "@/pages/Pay.vue";
import NonPage from "@/pages/NonPage.vue";
import MobileScan from "@/pages/MobileScan.vue";
import Invoice from "@/components/modals/invoiceTemplate.vue";

const routes = [
  {
    path: "/",
    redirect: "/pos",
  },
  {
    path: "/pos",
    name: "POS",
    component: POS,
    meta: {
      title: "POS",
      requiresAuth: true,
      layout: "none",
      icon: IconDeviceDesktopAnalytics,
      keywords: ["pos", "cashier", "sale", "point of sale", "checkout"],
      section: "POS",
    },
  },
  {
    path: "/payment",
    name: "Payment",
    component: Pay,
    meta: {
      title: "Payment",
      layout: "none",
      requiresAuth: true,
      icon: IconCreditCard,
      keywords: ["payment", "pay", "cash", "reconcile", "settle"],
      section: "Payment",
    },
  },
  {
    path: "/mobile-scan",
    name: "MobileScan",
    component: MobileScan,
    meta: {
      title: "Mobile Scan",
      requiresAuth: true,
      layout: "none",
      icon: IconScan,
      keywords: ["scan", "barcode", "camera", "mobile", "qr"],
      section: "Inventory Dashboard",
    },
  },
  {
    path: "/invoices/:name",
    name: "Invoice",
    component: Invoice,
    meta: { requiresAuth: true }, // يفضل إضافتها لحماية الفواتير
  },
  {
    path: "/:pathMatch(.*)*",
    name: "NotFound",
    component: NonPage,
    meta: { requiresAuth: false },
  },
];

const router = createRouter({
  history: createWebHistory(),
  routes,
});

const redirectToLogin = () => {
  const baseUrl = import.meta.env.DEV ? import.meta.env.VITE_FRAPPE_URL : "";
  window.location.href = `${baseUrl}/login?redirect-to=${encodeURIComponent(
    window.location.href
  )}`;
};

let sessionChecked = false;

router.beforeEach(async (to, from, next) => {
  if (!sessionChecked) {
    await checkSession();
    sessionChecked = true;
  }

  const isAuth = !!session.user;

  if (to.meta.requiresAuth && !isAuth) {
    redirectToLogin();
    return next(false);
  }

  if (to.meta.roles?.length > 0) {
    const hasAccess = to.meta.roles.some((role) => (session.roles || []).includes(role));
    // تأكد من وجود صفحة Forbidden أو غير الوجهة لصفحة موجودة
    if (!hasAccess) return next({ name: "NotFound" });
  }

  next();
});

export default router;
