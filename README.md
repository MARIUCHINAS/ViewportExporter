<h1 align="center">
  Viewport Exporter
  <br>
</h1>

<h4 align="center">A simple addon to export SubViewport Renders for <a href="https://godotengine.org/" target="_blank">Godot engine 4.2+</a> that adds an Image Export section to the top of the inspector whenever you select a SubViewport node.</h4>

<p align="center">
  <a href="https://godotengine.org/">
    <img src="https://img.shields.io/badge/GODOT-%23000000.svg?style=for-the-badge&logo=godot-engine"
         alt="Godot">
  </a>
</p>

<div align="center">
  <!-- half size: use 50% -->
  <img src="https://github.com/MARIUCHINAS/ViewportExporter/blob/main/screenshots/screenshot.webp?raw=true" alt="screenshot" width="50%">
</div>   

## Features
- Folder picker with a browse button (or type the path directly)
- File name field
- PNG export of the viewport's current render
- Folder and file name are saved with the scene as node metadata
- Exports at the SubViewport's own `size`
- Transparent background supported (enable `transparent_bg` on the SubViewport)
- Works with 2D and 3D content

## Usage
1. Copy the `addons/viewport_exporter` folder into your project.
2. Enable it under Project > Project Settings > Plugins.
3. Select a SubViewport, find the Image Export section, set a folder and file name, and click Export Image.

## Notes
- Needs Godot 4.2 or newer.
- 3D content needs a Camera3D inside the SubViewport.
- Output format is PNG (more options coming soon).
