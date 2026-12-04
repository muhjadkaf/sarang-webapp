import { defineConfig } from 'vite';
import { resolve } from 'path';

export default defineConfig({
  base: '/theater/',
  build: {
    rollupOptions: {
      input: {
        main: resolve(__dirname, 'index.html'),
        console: resolve(__dirname, 'console.html'),
        quote: resolve(__dirname, 'quote.html'),
      },
    },
  },
});
