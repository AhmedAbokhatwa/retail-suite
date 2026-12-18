// vite.config.js
import { defineConfig } from "vite";
import { writeFileSync } from "fs";
import vue from "@vitejs/plugin-vue";
import { resolve } from "path";
import svgLoader from "vite-svg-loader";
import vuetify from "vite-plugin-vuetify";
import path from "path";
import Icons from "unplugin-icons/vite";
import { fileURLToPath } from "url";
import { dirname } from "path";
import dotenv from "dotenv";
import frappeui from "frappe-ui/vite";
const __filename = fileURLToPath(import.meta.url);
const __dirname = dirname(__filename);

dotenv.config({ path: path.resolve(__dirname, ".env") });
function versionPlugin() {
	return {
		name: "generate-version-file",
		closeBundle() {
			const buildVersion = process.env.RETAIL_BUILD_VERSION || Date.now().toString();
			const versionData = {
				version: buildVersion,
				timestamp: new Date().toISOString(),
				buildDate: new Date().toLocaleDateString("en-US", {
					year: "numeric",
					month: "long",
					day: "numeric",
				}),
			};

			const outputPath = resolve(__dirname, "../retail/public/retail_suite/version.json");
			writeFileSync(outputPath, JSON.stringify(versionData, null, 2));
			console.log(`✓ Generated version.json: ${buildVersion}`);
		},
	};
}

export default defineConfig({
	optimizeDeps: {
		include: ["feather-icons", "highlight.js/lib/core", "interactjs", "qz-tray"],
		exclude: ["@iconify-json/lucide"],
		esbuildOptions: {
			plugins: [
				{
					name: "ignore-icons",
					setup(build) {
						build.onResolve({ filter: /^~icons\// }, (args) => ({
							path: args.path,
							namespace: "ignore-icons",
						}));
						build.onLoad({ filter: /.*/, namespace: "ignore-icons" }, () => ({
							contents: "export default {}",
							loader: "js",
						}));
					},
				},
			],
		},
	},

	plugins: [
		frappeui({
			frappeProxy: false, // عندك proxy يدوي
			jinjaBootData: true,
			buildConfig: {
				indexHtmlPath: "../retail/www/pos.html",
				outDir: "../retail/public/retail_suite",
				emptyOutDir: true,
			},
		}),
		vue(),
		vuetify({ autoImport: true }),
		svgLoader(),
		Icons({ compiler: "vue3", autoInstall: true }),
		versionPlugin(),
	],

	resolve: {
		alias: { "@": resolve(__dirname, "src") },
	},

	server: {
		allowedHosts: true,
		port: 5173,
		proxy: {
			"^/(app|api|assets|files|printview)": {
				target: "http://127.0.0.1:8008",
				ws: true,
				changeOrigin: true,
				secure: false,
				cookieDomainRewrite: "localhost",
				router: (req) => {
					const site_name = req.headers.host.split(":")[0];
					// Support both localhost and 127.0.0.1
					const isLocalhost = site_name === "localhost" || site_name === "127.0.0.1";
					const targetHost = isLocalhost ? "127.0.0.1" : site_name;
					return `http://${targetHost}:8008`;
				},
			},
		},
	},

	build: {
		outDir: path.resolve(__dirname, "../retail/public/retail_suite"),
		emptyOutDir: true,
		assetsDir: "assets",
		rollupOptions: {
			external: (id) => id.startsWith("~icons/"),
			output: {
				manualChunks: {
					vendor: ["vue", "vue-router", "pinia"],
					utils: ["idb"],
				},
			},
		},
	},
});
