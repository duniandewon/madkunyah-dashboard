import react from '@vitejs/plugin-react';
import { defineConfig } from 'vitest/config';

const layerThreshold = { statements: 85, branches: 85, functions: 85, lines: 85, perFile: true };

export default defineConfig({
  plugins: [react()],
  resolve: { tsconfigPaths: true },
  test: {
    environment: 'jsdom',
    setupFiles: ['./vitest.setup.ts'],
    include: ['**/*.test.{ts,tsx}'],
    exclude: ['node_modules/**', '.next/**', 'out/**', 'e2e/**'],
    css: false,
    coverage: {
      provider: 'v8',
      reportsDirectory: 'coverage',
      include: ['app/**', 'components/**', 'lib/**', 'domain/**', 'data/**', 'di/**', 'presentation/**'],
      exclude: ['**/*.test.{ts,tsx}', '**/*.d.ts'],
      // Every file in these layers must reach 85% on its own, not just the average.
      thresholds: {
        'domain/**': layerThreshold,
        'data/**': layerThreshold,
        'presentation/controllers/**': layerThreshold,
      },
    },
  },
});
