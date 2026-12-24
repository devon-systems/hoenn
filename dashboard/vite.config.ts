import { defineConfig } from "vite";
import tailwind from "@tailwindcss/vite";
import react from "@vitejs/plugin-react";
export default defineConfig({
  build: { assetsInlineLimit: 0 },
  plugins: [react(), tailwind()],
  resolve: { tsconfigPaths: true },
  server: { proxy: { "/api": "http://127.0.0.1:3040" } },
});
