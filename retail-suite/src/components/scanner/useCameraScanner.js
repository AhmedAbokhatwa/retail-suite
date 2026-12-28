import { ref, nextTick, onUnmounted } from "vue";

// a label held in front of the camera must not be read again at once
const REPEAT_MS = 3000;

export function useCameraScanner({ scannerEl, fastMode, onCode, onReady }) {
  const isScanning = ref(false);
  const cameraError = ref("");
  let lastCode = "";
  let lastTime = 0;

  const onBarcodeDetected = (result) => {
    const code = result?.codeResult?.code;
    if (!code) return;
    const now = Date.now();
    if (code === lastCode && now - lastTime < REPEAT_MS) return;
    lastCode = code;
    lastTime = now;
    onCode(code);
  };

  const loadQuagga = () =>
    new Promise((resolve, reject) => {
      if (window.Quagga) {
        resolve();
        return;
      }
      const s = document.createElement("script");
      s.src = "https://cdn.jsdelivr.net/npm/quagga@0.12.1/dist/quagga.min.js";
      s.onload = resolve;
      s.onerror = () => reject(new Error("Failed to load QuaggaJS"));
      document.head.appendChild(s);
    });

  const startScanner = async () => {
    cameraError.value = "";
    if (!scannerEl.value) return;
    try {
      await loadQuagga();
      await nextTick();
      // eslint-disable-next-line no-undef
      Quagga.init(
        {
          inputStream: {
            name: "Live",
            type: "LiveStream",
            target: scannerEl.value,
            constraints: {
              width: { ideal: fastMode.value ? 640 : 1280 },
              height: { ideal: fastMode.value ? 480 : 720 },
              facingMode: "environment",
            },
          },
          decoder: {
            readers: [
              "ean_reader",
              "ean_8_reader",
              "code_128_reader",
              "code_39_reader",
              "upc_reader",
              "upc_e_reader",
            ],
            multiple: false,
          },
          locate: true,
          numOfWorkers: navigator.hardwareConcurrency || 4,
          frequency: fastMode.value ? 15 : 10,
        },
        (err) => {
          if (err) {
            cameraError.value = err.message || "Camera access denied";
            isScanning.value = false;
            return;
          }
          // eslint-disable-next-line no-undef
          Quagga.start();
          isScanning.value = true;
          onReady?.();
        }
      );
      // eslint-disable-next-line no-undef
      Quagga.offDetected?.(); // one handler only, however often the camera restarts
      // eslint-disable-next-line no-undef
      Quagga.onDetected(onBarcodeDetected);
    } catch (err) {
      cameraError.value = err.message;
    }
  };

  const stopScanner = () => {
    if (!window.Quagga) return;
    try {
      window.Quagga.stop();
    } catch {
      /* stopped */
    }
    isScanning.value = false;
  };

  onUnmounted(stopScanner);

  return { isScanning, cameraError, startScanner, stopScanner };
}
