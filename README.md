# Survive in the Horror Store

## Game concept
**Survive in the Horror Store** is a third-person survival horror game set inside a dark, foggy supermarket at night. The player explores dim aisles, scavenges shelves for food, manages health, stamina, and flashlight visibility, and defends themselves with a bat to survive the night.

## Current progress
- [x] Third-person movement (`W` to move, `A`/`D` to turn, `Shift` to jump)
- [x] Flashlight toggle (`F`) and foggy supermarket environment
- [x] Melee bat attack (`P`)
- [ ] Shelf scavenging and eating food (`E`) — *partial: `[укажи, что именно работает, например: кнопка/подсказка есть, но восстановление здоровья пока не подключено]`*
- [ ] Enemy AI, patrol, and damage loop
- [ ] Win/lose states, HUD polish, and audio

## Prototype screenshots
![Gameplay view 1](<img width="584" height="334" alt="screenshots:aisle" src="https://github.com/user-attachments/assets/7ba44ef8-7d60-4071-a395-3d666cf581df" />
)
*Third-person view in a dark supermarket aisle with fog, red ambient glow, bat equipped, and HUD indicators (health, stamina, `x5` item counter, controls).*

![Gameplay view 2](<img width="567" height="317" alt="screenshots:search-shelf" src="https://github.com/user-attachments/assets/3ecd71c4-7f35-4e28-bb69-c845a9513436" />
)
*Exploration near a shelf with the `[E] SEARCH SHELF` prompt, overhead lighting, and visible HUD.*

## How one feature works
- **File path:** `Scripts/Player/FlashlightController.cs` *(замени на реальный путь/скрипт)*
- **Function / component:** `ToggleFlashlight()` *(замени на реальное имя)*
- **Trigger & behavior:** Pressing `F` checks input and flips the enabled state of the spot light component attached to the player/camera, updating visibility in the foggy store.
- **What the player sees:** The beam immediately turns on or off, illuminating nearby shelves and threats or plunging the aisle back into darkness.
- **Predicted effect of one change:** Narrowing the spot angle and increasing range would turn the flashlight into a focused long-distance beam, making aisle checks easier while leaving flanking blind spots darker.

## Semester 2 roadmap
| Feature | Description | Priority |
| --- | --- | --- |
| Enemy AI & combat | Add patrolling store threats, hit detection for the bat (`P`), and knockback/damage feedback. | High |
| Scavenging & survival loop | Finish shelf loot tables, eating (`E`), and health/stamina drain and recovery balancing. | High |
| Diegetic UI & HUD | Add minimal indicators for health, stamina, flashlight battery, and interaction prompts. | Medium |
| Audio & atmosphere | Add footsteps, bat whooshes, shelf rummaging, ambient hum, and horror stingers. | Medium |
| Controls & camera polish | Add optional mouse/camera look alongside `A`/`D` turning and smoother jump landing. | Low |
