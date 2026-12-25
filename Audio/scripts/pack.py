"""Packs what the app needs into Audio/out/app-sounds.zip: AAC music and ambience, WAV effects and sounds.json."""
import json
import zipfile

import ambience
import music
from build import OUT

with zipfile.ZipFile(OUT / "app-sounds.zip", "w", zipfile.ZIP_DEFLATED) as pack:
    for entry in json.loads((OUT / "sounds.json").read_text()):
        kind, end = ("aac", "m4a") if entry["name"] in {**music.THEMES, **ambience.PLACES} else ("wav", "wav")
        file = f"{entry['name']}.{end}"
        pack.write(OUT / kind / file, f"Sounds/{file}")
    pack.write(OUT / "sounds.json", "Sounds/sounds.json")
