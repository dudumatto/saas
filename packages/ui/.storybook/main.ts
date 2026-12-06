import type { StorybookConfig } from '@storybook/react-vite';
import tailwindcss from '@tailwindcss/vite';
const config: StorybookConfig = {
  stories: ['../stories/**/*.stories.ts'],
  addons: ['@storybook/addon-a11y'],
  framework: '@storybook/react-vite',
  async viteFinal(config) { config.plugins?.push(tailwindcss()); return config; },
};
export default config;
