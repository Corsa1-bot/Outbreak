// Armoury guns (vault/armoury.md): one Claude Design file per gun, merged into one KIT for kit_to_parts.
// Run: node tools/design/kit_to_parts.mjs assets/design/OutbreakGuns/armoury-kit.js > src/server/Build/ArmouryKit.luau
// Sub-groups the viewmodel moves on their own (Shell1, Shell2 inside Shells) are lifted to the top level,
// because the converter only keeps top-level groups; their parts get the group's name as a prefix.
import { KIT as Coachgun } from './coachgun-kit.js';
import { KIT as Ranger } from './ranger-kit.js';
import { KIT as Patriot } from './patriot-kit.js';
import { KIT as Speakeasy } from './speakeasy-kit.js';
import { KIT as MysteryBox } from './box-kit.js';
import { KIT as Nova } from './nova-kit.js';
import { KIT as ArcCoil } from './arccoil-kit.js';
import { KIT as Gale } from './gale-kit.js';
import { KIT as Hammer } from './hammer-kit.js';
import { KIT as Brigand } from './brigand-kit.js';
import { KIT as Longbow } from './longbow-kit.js';
import { KIT as Warden } from './warden-kit.js';
import { KIT as Mauler } from './mauler-kit.js';
import { KIT as Rattler } from './rattler-kit.js';
import { KIT as Thumper } from './thumper-kit.js';
// Armoury II (design/armoury2 kits, own palette + tools per file)
import { KIT as Kestrel } from './kestrel-kit.js';
import { KIT as Bulwark } from './bulwark-kit.js';
import { KIT as Vandal } from './vandal-kit.js';
import { KIT as Sovereign } from './sovereign-kit.js';
import { KIT as Quarrel } from './quarrel-kit.js';

const LIFT = /^Shell\d+$/;

function lifted(build) {
  return (THREE) => {
    const root = build(THREE);
    root.updateMatrixWorld(true);
    const groups = [];
    root.traverse((o) => {
      if (LIFT.test(o.name) && o.parent !== root) groups.push(o);
    });
    for (const g of groups) {
      g.traverse((m) => {
        if (m.isMesh) m.name = g.name + m.name;
      });
      root.attach(g);
    }
    for (const c of [...root.children]) {
      if (!c.isMesh && c.children.length === 0 && c.name === 'Shells') root.remove(c);
    }
    return root;
  };
}

export const KIT = Object.fromEntries(
  Object.entries({ ...Coachgun, ...Ranger, ...Patriot, ...Speakeasy, ...MysteryBox, ...Nova, ...ArcCoil, ...Gale, ...Hammer, ...Brigand, ...Longbow, ...Warden, ...Mauler, ...Rattler, ...Thumper, ...Kestrel, ...Bulwark, ...Vandal, ...Sovereign, ...Quarrel }).map(([name, build]) => [name, lifted(build)]),
);
