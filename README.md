# Project_Artemis
Artemis application for Astrocamp

## Editing lunar exhibits

Add entries to the `pois` array in `Artemis_Main/data/moon_facts.json`. Give each new entry a unique, stable `id`, a display `name`, and numeric `latitude` and `longitude` in degrees. Use −90 to 90 for latitude and −180 to 180 for longitude. North and east are positive.

| Optional field | Format |
| --- | --- |
| `facts` | Array of strings, one short paragraph per item. |
| `timeline` | Array of objects with `date` and `event` strings. List events in chronological order. |
| `statistics` | Array of objects with `label` and `value` strings. Include units and qualifiers in the value where appropriate. |
| `minigame` | Object with a `name` and a `scene` path such as `res://Scenes/example.tscn`. Use a scene that can run inside a resizable viewport. The exhibit shows a Play button and provides a Back to Moon control in the game view. Include the JSON and linked scenes when choosing files for export. |

Missing or empty educational sections are hidden. Invalid content entries are skipped with a warning in Godot's Output panel.

## Possible additions after project completion

- **Exhibit image pilot.** Trial an orbital close-up in Tycho Crater and an Apollo 11 mission photo in Sea of Tranquility. Place the image below the title and coordinates with a caption and credit, then check readability and scrolling in Godot before adding images to more exhibits.
