# EdgeVitals Telemetry for Godot 4

EdgeVitals is a lightweight, non-intrusive runtime engine diagnostics logging tracker built specifically for game testing, optimization, and analytics pipeline management in Godot 4.x. 

It programmatically tracks real-time performance profiles—including frames per second (FPS), static memory utilization, and engine draw call counts—and packages them securely to communicate with your custom backend infrastructure over standard HTTP POST pipelines.

---

## 🚀 Features

- **Zero Global Overhead:** Runs dynamically inside your scene tree using a customized core node structure.
- **Automated Metric Ticking:** Automatically gathers performance snapshots (FPS, Static Memory usage in MB, and Total Draw Calls).
- **Custom Backend Flexibility:** Decoupled architecture allowing you to stream telemetry data to your own serverless infrastructure (like Cloudflare Workers) or any dedicated API endpoint.
- **Robust Error Handling:** Intercepts engine-level network drops and returns human-readable diagnostic status codes directly inside the Godot debugger console.
- **Configurable Controls:** Adjust reporting frequency intervals and target tracking domains instantly using the built-in Inspector panel.

---

## 📦 Installation Guide

### Step 1: Download or Clone the Repository
Download the source zip from the [Godot Asset Library]() or clone the project directly into your local machine:
```bash
git clone [https://github.com/XP02-Studio/EdgeVitals-Godot.git](https://github.com/XP02-Studio/EdgeVitals-Godot.git)
```
### Step 2: Add to Your Godot Project
1. Open your project directory on your computer.
2. Copy the addons folder from this repository.
3. Paste it directly into the root folder (res://) of your Godot project. Your final folder structure should look like this:
```bash
your-project-folder/
├── addons/
│   └── edge_vitals/
│       ├── edge_vitals_init.gd
│       ├── edge_vitals_node.gd
│       └── plugin.cfg
├── project.godot
```
### Step 3: Enable the Plugin
1. Open your project inside the Godot Editor.
2. Navigate to Project -> Project Settings in the top menu bar.
3. Click on the Plugins tab.
4. Locate EdgeVitals in the list and switch the Status checkbox to Enabled.

## 🛠️ How to Use
1. Once enabled, the plugin registers a brand new custom node type named EdgeVitals inside your engine environment.
2. Select your main scene (or a global auto-loaded scene layout).
3. Click the + (Add Child Node) button.
4. Search for EdgeVitals and add it to your scene tree.
5. Select the newly created node, and look at the Inspector Panel on the right side:
6. Production Api Domain: Enter your custom serverless endpoint routing link (e.g., https://your-api-endpoint.com). Note: This must begin with http:// or https://.
7. Reporting Frequency Secs: Choose how often the engine fires telemetry logs back to your system (defaults to every 5.0 seconds).
8. Run your project! The console will print system logs upon initialization and safely handle network communications in the background.

## 📄 License & Terms
This software is released under a Custom Proprietary License.
You are permitted to freely integrate and use this source code inside your own compiled public or commercial video game projects.
You are strictly prohibited from:
Reselling, sublicensing, or repackaging this source code as a standalone asset, plugin, or separate product distribution.
Distributing modified or unmodified versions of this source code standalone for commercial profit.
For the full text, see the accompanying LICENSE file in the root directory.
