// The five product kinds the scanner can return
export const typeLabels = {
  plain: "Standard Item",
  barcode: "Barcode",
  serial: "Serial No",
  batch: "Batch No",
  serial_batch: "Serial + Batch",
};
export const typeStyles = {
  plain: { icon: "🛒" },
  barcode: { icon: "▐▌" },
  serial: { icon: "🔖" },
  batch: { icon: "📦" },
  serial_batch: { icon: "🧩" },
};
export const typeAccent = {
  plain: "var(--focus-ring)",
  barcode: "var(--focus-ring)",
  serial: "#7c3aed",
  batch: "#d97706",
  serial_batch: "#0d9488",
};
