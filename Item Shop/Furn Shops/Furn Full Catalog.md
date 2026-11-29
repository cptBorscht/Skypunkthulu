---
shop: Furn Full Catalog (Steampunk Compendium)
sources: [SC]
stall: [furn-limbs, furn-limbs-back, furn-orrery, furn-orrery-back, furn-armory, furn-armory-back]
excludeMechanics: []
stock: 0
markup: 1
dg-publish: false
---

DM reference: every Steampunk Compendium magic item (pp. 65-70), the power
armor (p. 80), and every prosthetic (pp. 82-84), split across three Furn
shops. Each shop has a back room that is closed to customers (`locked: true`).
Magic items show `~` rarity estimates because the Compendium doesn't price them.

| Shop | Back room (locked) | What it carries |
|------|--------------------|-----------------|
| [[Hinge & Hook]] | [[Hinge & Hook Backrooms]] | Front: basic, cosmetic, intermediate, and everyday mechanical limbs, plus Hargrave's Helping Hand and the Plague Doctor mask. Back: combat limbs, magical limbs, and the expensive mechanical ones. |
| [[The Orrery]] | [[The Orrery Backrooms]] | Front: common to rare rings, cloaks, and gadgets. Back: very rare and legendary pieces, including the cursed Ring of the Ripper. |
| [[The Armory]] | [[The Armory Backrooms]] | Front: magic firearms, ammunition, clockwork wings, and the power armor with its battery crystal. Back: very rare and legendary guns, plus the power armor options. |

Items marked **\*** have a full write-up in `_Descriptions/`. Items with the
⚙ `madness` tag use the Compendium's madness rules; see
[[Furn Shops/_Descriptions/Madness (Steampunk Compendium)|Madness (Steampunk Compendium)]].

Not included: the Artifacts chapter (pp. 71-72), 3-Dimensional Maneuver Gear
and Jet Pack (pp. 78-79), and the adventurer's gear and tools (p. 77).

```dataviewjs
await dv.view("Item Shop/itemshop")
```
