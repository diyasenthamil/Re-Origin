# RE:ORIGIN 
### Every world has a beginning. Every player creates its destiny.

> "What if an entire universe could begin with just one block?"

**RE:ORIGIN** is a 3D adventure game prototype developed using Godot Engine. It explores a world built around discovery, progression, restoration and storytelling.

Players begin in a fragmented world and gradually uncover its mysteries through exploration, interactions, challenges and evolving environments.

---
Live Demo Link: https://diyasenthamil.itch.io/reorigin

## 🌍 About the Project

RE:ORIGIN is built around the idea that a world is not defined by how it begins, but by what we choose to make of it.

The game brings together environmental storytelling, fantasy exploration and interactive gameplay.

Its underlying philosophy is:

**A second chance is not a promise. It is a responsibility.**

The experience encourages players to explore the relationship between their actions, the world around them and the possibility of rebuilding something meaningful.

## ✨ Core Features

- **3D Exploration:** Explore a floating island and discover its environment.
- **Origin Core:** A central element connected to the world's progression and restoration.
- **Interactive Characters:** Encounter characters and engage with dialogue and interactions.
- **Quest-based Progression:** Discover objectives and progress through the game.
- **Echo Flight:** Experience a flight-based gameplay sequence.
- **Realm Exploration:** Discover the foundations of a larger world built around multiple realms.
- **Cross-platform Prototype:** Builds available for Windows Desktop and Web browsers.
- **Touch Controls:** On-screen joystick and action buttons for supported gameplay sections.

## 🎮 Gameplay Experience

The prototype is designed around an exploration and progression loop:

1. Awaken in the world.
2. Explore the environment.
3. Discover characters, interactions and challenges.
4. Progress through the available gameplay sequences.
5. Uncover more of the world's story.

The larger vision includes multiple realms, evolving environments and stories that develop as the player progresses.

## 🛠️ Technology Stack

| Component | Technology |
|---|---|
| Game Engine | Godot Engine 4.7.2 |
| Programming Language | GDScript |
| Game Development | Godot 3D, Scenes and Physics |
| User Interface | Godot Control Nodes and CanvasLayer |
| Input Handling | Keyboard, Mouse and Touch |
| Version Control | Git and GitHub |
| Desktop Export | Windows |
| Web Export | HTML5 / WebAssembly |
| Distribution | itch.io |

## 📁 Project Structure

The project is organised around Godot scenes and scripts.

```text
ReOrigin/
│
├── scenes/
│   ├── main.tscn
│   ├── touch_controls.tscn
│   └── verdant_hollow.tscn
│
├── scripts/
│   ├── player.gd
│   ├── echo_flight_player.gd
│   └── touch_controls.gd
│
├── project.godot
├── export_presets.cfg
└── README.md
```

*This is a simplified overview of the project structure, not an exhaustive file listing.*

## 🚀 Getting Started

### Prerequisites

- Godot Engine 4.7.2
- Git
- A compatible Windows or Web environment

### Clone the Repository

```bash
git clone https://github.com/diyasenthamil/Re-Origin.git
```

### Open the Project

1. Launch Godot Engine.
2. Select **Import**.
3. Navigate to the cloned repository.
4. Select `project.godot`.
5. Open the project.
6. Run the main scene using the Play button.

### Playing the Web Build

The Web export should be served through a local web server rather than opened directly as a local HTML file.

For example:

```bash
python -m http.server 8000
```

Then visit:

```text
http://localhost:8000
```

Run this command from the directory containing the exported `index.html` and its supporting files.

## 🎮 Controls

The prototype supports keyboard and mouse input, along with on-screen touch controls.

- Keyboard and mouse: Desktop gameplay.
- Virtual joystick: Supported mobile exploration.
- Jump button: Touch-based jumping in supported gameplay sections.
- Interaction button: Interacting with available game elements.

**Note:** Touch joystick support is not yet implemented for every gameplay sequence, including Echo Flight.

## 🌱 Vision & Impact

RE:ORIGIN connects interactive entertainment with environmental awareness.

The project draws inspiration from:

- **SDG 15 – Life on Land:** Ecosystem restoration and biodiversity.
- **SDG 12 – Responsible Consumption and Production:** Responsible resource use.
- **SDG 13 – Climate Action:** Environmental responsibility and awareness.

Rather than simply communicating environmental messages, the goal is to make restoration part of the player's experience.

## 🔭 Future Scope

The larger vision for RE:ORIGIN includes:

- Expansion into multiple distinct realms.
- More interactive characters and evolving storylines.
- Additional exploration and challenge-based gameplay.
- Deeper world-building and progression systems.
- Expanded mobile gameplay support.

These represent the broader development vision and are not all part of the current playable prototype.

## 👩‍💻 Created By

**Diya Senthamil**

Concept, Game Design & Development

## 📜 Project Status

RE:ORIGIN is an evolving game prototype developed for hackathon presentation and demonstration.

---

**You enter with nothing but an origin. You leave having created a universe.**
