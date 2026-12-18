const PLACEHOLDER = "{{ csrf_token }}";
const ENDPOINT = "/api/method/retail.retail.api.utilities.get_csrf_token";

let pending = null;

function isValid(token) {
  return typeof token === "string" && token !== "" && token !== PLACEHOLDER;
}

export async function ensureCSRFToken({ force = false } = {}) {
  if (!force && isValid(window.csrf_token)) return true;
  if (pending) return pending;

  pending = (async () => {
    try {
      if (force) window.csrf_token = null;
      const res = await fetch(ENDPOINT, {
        credentials: "include",
        cache: "no-store",
        headers: { Accept: "application/json" },
      });
      if (!res.ok) return false; // 401/403 = مفيش session
      const data = await res.json();
      const token = data?.message?.csrf_token;
      if (!isValid(token)) return false;
      window.csrf_token = token;
      return true;
    } catch (e) {
      console.warn("[csrf] fetch failed:", e);
      return false;
    } finally {
      pending = null;
    }
  })();

  return pending;
}

function isCSRFError(err) {
  return (
    err?.exc_type === "CSRFTokenError" ||
    String(err?.message || "")
      .toLowerCase()
      .includes("csrf")
  );
}

export function withCSRFRetry(request) {
  return async function (...args) {
    try {
      return await request.apply(this, args);
    } catch (err) {
      if (isCSRFError(err) && (await ensureCSRFToken({ force: true }))) {
        return await request.apply(this, args);
      }
      throw err;
    }
  };
}
