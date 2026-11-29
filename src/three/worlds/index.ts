import type { Theme } from '../../store';
import type { WorldDef } from '../types';
import { arctic } from './arctic';
import { sea } from './sea';
import { sky } from './sky';
import { space } from './space';
import { volcano } from './volcano';

export const WORLD_DEFS: Record<Theme, WorldDef> = { sea, space, sky, volcano, arctic };
