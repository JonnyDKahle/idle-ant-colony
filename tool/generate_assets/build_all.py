"""Regenerate every bundled asset for the Idle Ant Colony app.

Usage (from the repo root)::

    python tool/generate_assets/build_all.py

Requires Pillow (``pip install Pillow``). Audio uses only the stdlib.
Outputs into ``assets/`` and the iOS AppIcon set.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))

import generate_sprites          # noqa: E402
import generate_background       # noqa: E402
import generate_illustrations    # noqa: E402
import generate_audio            # noqa: E402


def main():
    print("=== Idle Ant Colony :: asset generation ===")
    generate_background.main()
    generate_sprites.main()
    generate_illustrations.main()
    generate_audio.main()
    print("=== All assets generated ===")


if __name__ == "__main__":
    main()
