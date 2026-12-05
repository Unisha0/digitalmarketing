import json
from pathlib import Path

from django.core.management.base import BaseCommand

from main.middleware import MEDIA_SIZES_FILE, _read_size

STATIC_DIR = Path(__file__).resolve().parents[2] / 'static'


class Command(BaseCommand):
    help = "Record width/height of every photo in static/main/images into main/media_sizes.json."

    def handle(self, *args, **options):
        sizes = {}
        for path in sorted((STATIC_DIR / 'main' / 'images').rglob('*')):
            if path.is_file() and path.suffix.lower() in ('.jpg', '.jpeg', '.png', '.gif', '.webp'):
                size = _read_size(path)
                if size:
                    sizes[path.relative_to(STATIC_DIR).as_posix()] = list(size)
        MEDIA_SIZES_FILE.write_text(json.dumps(sizes, indent=0, sort_keys=True) + '\n')
        self.stdout.write(f"{len(sizes)} image sizes written to {MEDIA_SIZES_FILE.name}")
