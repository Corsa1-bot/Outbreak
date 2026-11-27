// The five Armoury II melee kits as one KIT for tools/design/kit_to_parts.mjs (Tsukiyo's Saya is dropped at build).
import { KIT as A } from './knuckler-kit.js';
import { KIT as B } from './hawk-kit.js';
import { KIT as C } from './tsukiyo-kit.js';
import { KIT as D } from './firebreak-kit.js';
import { KIT as E } from './ripsaw-kit.js';
export const KIT = { ...A, ...B, ...C, ...D, ...E };
