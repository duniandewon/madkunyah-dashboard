import type { NextConfig } from 'next';

const nextConfig: NextConfig = {
  output: 'export',
  // The default image optimizer needs a server.
  images: { unoptimized: true },
  experimental: {
    agentFeedback: true,
  },
  turbopack: {
    rules: {
      '*.css': {
        loaders: ['@tailwindcss/turbopack'],
        as: '*.css',
      },
    },
  },
};

export default nextConfig;
