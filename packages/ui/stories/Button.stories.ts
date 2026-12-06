import type { Meta, StoryObj } from '@storybook/react-vite';
import { Button } from '../src';
const meta = { component: Button, title: 'Fundação/Botão', args: { children: 'Continuar' } } satisfies Meta<typeof Button>;
export default meta;
type Story = StoryObj<typeof meta>;
export const Primário: Story = {};
export const Secundário: Story = { args: { variant: 'secondary' } };
