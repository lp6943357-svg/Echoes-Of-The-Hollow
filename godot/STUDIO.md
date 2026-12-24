# ECHOES OF THE HOLLOW — Studio operating model

## Operating mode
Full studio workflow: workstreams progress independently where their files do not overlap, and the technical direction integrates changes into `dev/combat-feedback-polish`. The Godot project under `godot/` is the source of truth for the Android game. The Phaser prototype on `main` remains preserved as a separate reference.

## Teams and ownership

| Team | Mission | Primary ownership |
|---|---|---|
| Technical direction | Architecture, priorities, integration, release gates | project configuration, shared interfaces, integration |
| Gameplay & controls | Movement feel, combat, touch/controller input, player abilities | `godot/scripts/player.gd`, control-related sections of `main.gd`, player tests |
| Art & animation | Character/environment presentation, animation, VFX, HUD visual language | `godot/assets/art/`, `godot/scenes/` visual resources |
| World & narrative | Regions, traversal, enemies, bosses, lore and progression | `godot/scripts/enemy.gd`, `forest_boss.gd`, world content |
| Audio | Music, ambience, combat and UI sound feedback | `godot/assets/audio/`, audio buses and audio integration notes |
| QA & Android | Automated tests, device performance, persistence, export readiness | `godot/tests/`, Android export documentation and validation workflow |

## Integration rules
1. Check the current branch head before every change; never overwrite concurrent commits.
2. Avoid simultaneous edits to the same file. Teams propose changes through isolated files or clearly scoped commits.
3. Gameplay-facing features require smoke tests; changes that affect saves require migration/backward-compatibility checks.
4. Art and audio assets must be original or properly licensed, compressed for mobile, and documented with source/license.
5. Keep Android landscape, Godot 4, Compatibility renderer and touch-first usability as release constraints.
6. Never report a test, device run, APK or release as successful unless the corresponding result exists.

## Current production priorities
1. Stabilize simultaneous touch controls and validate input action wiring.
2. Improve the first-region combat/traversal feedback and make the vertical slice cohesive.
3. Establish asset pipelines for illustrated art, animation and audio.
4. Expand automated regression coverage and measure Android frame-time/memory before adding heavy effects.
5. Build the next playable milestone: a complete, readable Floresta dos Ecos loop from entry through the Forest Warden encounter.

## Current handoff
- Gameplay & controls: touch input reliability and responsive movement.
- Art & animation: define a consistent illustrated 2D character/environment pipeline; do not replace working gameplay art until assets are ready.
- World & narrative: prepare the next region design brief while keeping the forest slice playable.
- Audio: define ambience/music/SFX cue sheet and mobile audio budget before asset production.
- QA & Android: keep CI green and prepare a repeatable Android export checklist.
