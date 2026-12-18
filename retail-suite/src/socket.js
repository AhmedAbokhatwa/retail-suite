import { io } from "socket.io-client";

let socket = null;

export function initSocket() {
  try {
    if (socket) return socket;
    const { protocol, hostname, port } = window.location;
    const socketPort = import.meta.env.VITE_SOCKETIO_PORT; // اختياري
    const target =
      port && socketPort ? `${protocol}//${hostname}:${socketPort}` : window.location.origin;

    socket = io(target, {
      path: `/socket.io`,
      withCredentials: true,
      reconnectionAttempts: 5,
      autoConnect: false,
      transports: ["polling", "websocket"],
    });
    console.log("[socket] connecting to", target);
    socket.on("connect", () => console.log("[socket] connected"));
    socket.on("connect_error", (err) => console.warn("[socket] error:", err.message));
    socket.on("disconnect", () => console.log("[socket] disconnected"));
    return socket;
  } catch (err) {
    console.error("[socket] init failed:", err);
    return {
      on: () => {},
      off: () => {},
      emit: () => {},
      connect: () => {},
      disconnect: () => {},
    };
  }
}
