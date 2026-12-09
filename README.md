# Whisker Haven: Adopt Me Too! (Roblox Studio Project)

A 3D **Roblox Cat Shelter Dating Sim** where you play as a customizable shelter cat exploring **Whisker Haven Animal Shelter**. Your goal is to fall in love with your favorite **Cat Bachelor** (`75+ ♥`) **AND** win over the **same Visiting Human Adopter** (`75+ ★`) who wants to adopt them—so you both go home together as a **Bonded Pair**!

## How to Open & Play in Roblox Studio
1. Double-click **`WhiskerHaven.rbxlx`** (or open it via **File -> Open from File...** in Roblox Studio).
2. Press **F5** (or click **Play**) in Roblox Studio!
3. Customize your cat's name, coat (with unique markings), and wearable accessory (`Velvet Bowtie`, `Gold Crown`, `Knit Scarf`, `Star Bandana`, `Golden Bell`), then explore all four wings of the shelter!

## What's New & Key Features
- **Animated Cat Morph & Emotes**: Procedural 4-paw trot, wagging tail, Loaf tuck `[G]`, Slow-Blink eye squish `[F]`, Meow tilt `[Q]`, and neon **Zoomies Trail** `[R]`.
- **3-Phase Adoption Day**: Transitions smoothly from **Morning Open House** → **Golden Hour Showcase** → **Twilight Last Call (+50% Bond Gains!)**.
- **Dynamic Shelter Events & Rival**: Catch 2x **Spotlight Moments** in specific wings or out-charm **Duchess Cleo** (the posh rival show-cat) for bonus Human Match & treats!
- **Two Romance Mini-Games**:
  - **Slow-Blink Duet** (Stage 4 with each Cat Bachelor — dynamic shifting golden rhythm zone).
  - **Paws & Pose Showcase** (Stage 3 with each Human Adopter — fast-paced 4-round emote callout challenge!).
- **Interactive Shelter World**: Sip at the **Warm Milk Bar** (`+35% Bond Buff`), pounce the zipping **Red Laser Dot**, leap for the **Golden Butterfly**, push **Giant Yarn Balls** in the Playroom, and follow your **3D Guiding Beam** to your tracked pair!
- **2-Tab Paw-folio & 8 Endings**: Visual affinity bars, `📍 Track` pair pinning, smart gift preference hints, **Soulmate Pair (`95+ ♥ & ★`)** honors, and a full **Endings Gallery** including the secret **8th Heartbreaker Ending**.

## Controls
- **WASD / Arrow Keys**: Walk around the 3D shelter
- **Space**: Jump (climb the Playroom Cat Tree & Catio wall shelves!) / Slow-Blink Mini-Game hit
- **E**: Interact with Cat Bachelors, Human Adopters, Duchess Cleo, Gifts, Toys, Milk Bar & Adoption Desk
- **Q**: Meow ♪
- **F**: Slow-Blink ♥
- **R**: Zoomies ⚡ (temporary speed boost + neon trail!)
- **G**: Loaf Mode 🍞

## The 4 Bonded Pairs
1. **Sir Barnaby Fluffington III** ↔ **Lady Evelyn** *(North Wing — Sunroom Sill)*
   - Loves Velvet Yarn Balls, Golden Sardines, Charm, and Slow-Blinks `[F]`.
2. **Biscuit** ↔ **Chef Marco** *(East Wing — Cozy Blanket Nook)*
   - Loves Cardboard Castle Boxes, Golden Sardines, Cozy vibes, and Loaf Mode `[G]`.
3. **Nyx** ↔ **Maya** *(South Wing — Catio Garden)*
   - Loves Silvervine Sticks, Crinkle Feathers, Chaos, and Zoomies `[R]`.
4. **Miso** ↔ **Leo** *(West Wing — Playroom Jungle)*
   - Loves Sparkly Catnip, Crinkle Feathers, Cardboard Boxes, Chaos/Charm, and Meows `[Q]` / Zoomies `[R]`.

## Project Structure & Rebuilding
- `WhiskerHaven.rbxlx` — Standalone Roblox Studio place file ready to open and play
- `src/ReplicatedStorage/Shared/GameData.luau` — Coats, Accessories, Cats, Humans, Gifts, Day Phases, Spotlights, Rival, Pose Prompts & 8 Endings
- `src/ServerScriptService/ShelterBuilder.server.luau` — Procedural 3D shelter world, outdoor scenery, animated NPCs, Duchess Cleo & moving toys
- `src/ServerScriptService/GameManager.server.luau` — Welded cat morph, emotes, dialogue progression, gifts, events, rival & endings
- `src/StarterPlayer/StarterPlayerScripts/DatingClient.client.luau` — Customizer, cinematic dialogue camera, Slow-Blink & Paws & Pose mini-games, 2-tab Paw-folio & Endings UI
- `src/StarterPlayer/StarterPlayerScripts/FeedbackEffects.client.luau` — Procedural cat animation, 3D guiding beam, live overhead NPC meters, ambient particles & bursts
- `default.project.json` — Rojo project mapping (optional if using Rojo)
- `build_rbxlx.ps1` — Rebuilds `WhiskerHaven.rbxlx` from `src/`
- `verify_project.ps1` — Validates XML structure, referents, Luau syntax checks, and RemoteEvent contracts

To rebuild and validate after editing any `.luau` file in `src/`:
```powershell
powershell -ExecutionPolicy Bypass -File .\build_rbxlx.ps1
powershell -ExecutionPolicy Bypass -File .\verify_project.ps1
```
