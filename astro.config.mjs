import { defineConfig } from 'astro/config';
import tailwindcss from '@tailwindcss/vite';

// https://astro.build/config
export default defineConfig({
  // Static Site Generation (no SSR adapter) — pure static output in ./dist
  vite: {
    plugins: [tailwindcss()],
  },
});
