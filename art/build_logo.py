"""Build the 400px project icon. Requires Inkscape and Pillow."""
from pathlib import Path
from tempfile import TemporaryDirectory
import subprocess
from PIL import Image
p=Path(__file__).resolve().parent
with TemporaryDirectory() as temp:
    out=Path(temp)/'base.png'
    subprocess.run(['inkscape', str(p/'project-logo.svg'), '--export-type=png', f'--export-filename={out}', '--export-width=400', '--export-height=400'],check=True)
    image=Image.open(out).convert('RGBA')
    moon=Image.open(p/'BellaMoonStars.png').convert('RGBA')
    # Same upper-right identity mark as Quest Drops and Cartography.
    moon=moon.crop(moon.getbbox()); moon.thumbnail((98,98), Image.Resampling.LANCZOS)
    image.alpha_composite(moon,(278,15))
    image.convert('RGB').save(p/'project-logo-400.png')
