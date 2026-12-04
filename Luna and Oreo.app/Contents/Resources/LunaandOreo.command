#!/usr/bin/env python3
"""
Cross-platform activation script for macOS and Windows.
Type the exact trigger: gorda y feo
You can also type gorda y feo o to shut it down.
"""

from pathlib import Path
import math
import shutil
import struct
import subprocess
import threading
import time
import wave
import platform
import webbrowser
import sys

TRIGGER = "gorda y feo"
TRIGGER_ALT = "gorda y feo o"

IMAGE_CANDIDATES = ["images-1.jpg", "smile_dog.png", "dog.jpg", "image.jpg"]
BARK_AUDIO_PATH = Path(__file__).with_name("dog_bark.wav")


def find_image_file() -> Path:
    base = Path(__file__).resolve().parent
    for name in IMAGE_CANDIDATES:
        p = base / name
        if p.exists():
            return p
    raise FileNotFoundError(f"No dog image found in {base}. Expected one of: {', '.join(IMAGE_CANDIDATES)}")


def copy_dog_image(target_path: Path):
    source = find_image_file()
    target_path.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(source, target_path)
    return target_path


def generate_bark_sound(path: Path):
    sample_rate = 22050
    duration = 0.75
    amplitude = 26000
    frames = []
    for i in range(int(sample_rate * duration)):
        t = i / sample_rate
        freq = 120 + 60 * math.sin(2 * math.pi * 7 * t)
        envelope = max(0.0, 1.0 - (t / duration))
        value = amplitude * math.sin(2 * math.pi * freq * t) * envelope
        if 0.12 < t < 0.28:
            value *= 2.2
        frames.append(struct.pack("<h", int(value)))

    with wave.open(str(path), "wb") as wav_file:
        wav_file.setnchannels(1)
        wav_file.setsampwidth(2)
        wav_file.setframerate(sample_rate)
        wav_file.writeframes(b"".join(frames))


class BarkLoop:
    def __init__(self):
        self.running = False
        self._thread = None
        self.sound_path = BARK_AUDIO_PATH if BARK_AUDIO_PATH.exists() else Path.home() / ".luna_oreo_bark.wav"
        if not self.sound_path.exists():
            generate_bark_sound(self.sound_path)
        self._started = None

    def start(self):
        if self.running:
            return
        self.running = True
        self._started = time.monotonic()
        self._thread = threading.Thread(target=self._run, daemon=True)
        self._thread.start()

    def stop(self):
        self.running = False
        if self._thread is not None:
            self._thread.join(timeout=1)

    def _run(self):
        while self.running:
            if self._started and time.monotonic() - self._started >= 3600:
                break
            try:
                system = platform.system()
                if system == "Darwin":
                    subprocess.run(["afplay", "-v", "10", str(self.sound_path)], check=False)
                elif system == "Windows":
                    import winsound
                    winsound.PlaySound(str(self.sound_path), winsound.SND_FILENAME | winsound.SND_ASYNC | winsound.SND_LOOP)
                else:
                    for cmd in (["play", str(self.sound_path)], ["aplay", str(self.sound_path)], ["ffplay", "-nodisp", "-autoexit", str(self.sound_path)]):
                        try:
                            subprocess.Popen(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
                            break
                        except FileNotFoundError:
                            continue
            except Exception:
                pass
            time.sleep(0.05)


def create_dog_folders():
    desktop = Path.home() / "Desktop"
    created = []
    for i in range(1, 46):
        name = "LUNA" if i % 2 == 1 else "OREO"
        folder = desktop / f"{name} {i}"
        folder.mkdir(exist_ok=True)
        copy_dog_image(folder / "images-1.jpg")
        (folder / "dog_note.txt").write_text(("🐶 " * 500) + "\n", encoding="utf-8")
        created.append(folder)
        print(f"Created: {folder}")
    print(f"\nDone! {len(created)} folders created on your Desktop.")
    return created


def open_chaotic_browser_page():
    chaos_dir = Path.home() / ".luna_oreo_chaos"
    chaos_dir.mkdir(exist_ok=True)
    html_path = chaos_dir / "chaos.html"

    image_path = find_image_file().resolve()
    image_url = f"file://{image_path}"

    pieces = []
    for idx in range(35):
        x = 7 + (idx % 7) * 13
        y = 8 + (idx % 6) * 14
        pieces.append(
            f"<img src='{image_url}' style='position:fixed; left:{x}vw; top:{y}vh; width:220px; height:auto; z-index:{idx + 1}; opacity:0.96; filter:contrast(1.25) saturate(1.3) brightness(0.9);'>"
        )

    html = f"""
    <html><head><style>
      html, body {{ margin: 0; width: 100%; height: 100%; overflow: hidden; background: #000; }}
      img {{ image-rendering: auto; }}
    </style></head><body>{''.join(pieces)}</body></html>
    """
    html_path.write_text(html, encoding="utf-8")
    while True:
        for _ in range(145):
            try:
                webbrowser.open_new_tab(f"file://{html_path}")
            except Exception:
                pass
            time.sleep(0.12)
        print("Opened another 145 dog tabs; continuing until the kill switch.")


def remove_dog_folders(created):
    removed = 0
    for folder in created:
        if folder.exists():
            shutil.rmtree(folder)
            removed += 1
    print(f"Removed {removed} folders.")


def can_remove_folders(active):
    return active


def confirm_launch():
    if platform.system() == "Darwin":
        dialog = "display dialog \"Are you sure you want to open Luna and Oreo chaos?\" buttons {\"No\", \"Yes\"} default button \"No\" cancel button \"No\""
        result = subprocess.run(["osascript", "-e", dialog], capture_output=True, text=True)
        if result.returncode == 0 and "button returned:Yes" in result.stdout:
            return True
        return False

    while True:
        answer = input('Are you sure you want to open Luna and Oreo chaos? [y/N]: ').strip().lower()
        if answer in ("y", "yes"):
            return True
        if answer in ("n", "no", ""):
            return False


def main():
    launched_from_app = "--activate" in sys.argv
    if not launched_from_app and not confirm_launch():
        print("Launch cancelled.")
        return

    bark_loop = BarkLoop()
    active = False
    created_folders = []

    print("Type the exact trigger to toggle activation:")
    print(f"{TRIGGER}")
    print(f"Quick off: {TRIGGER_ALT}")

    if launched_from_app:
        command = TRIGGER
        active = True
        print("Activated.")
        created_folders = create_dog_folders()
        bark_loop.start()
        open_chaotic_browser_page()

    while not launched_from_app:
        try:
            command = input("Command: ").strip().lower()
        except EOFError:
            print("\nExit.")
            break

        if command == "exit":
            print("Exiting.")
            if active:
                bark_loop.stop()
                if can_remove_folders(active):
                    remove_dog_folders(created_folders)
            break

        if command in (TRIGGER, TRIGGER_ALT):
            if not active:
                active = True
                print("Activated.")
                created_folders = create_dog_folders()
                open_chaotic_browser_page()
                bark_loop.start()
            else:
                active = False
                print("Deactivated.")
                bark_loop.stop()
                if platform.system() == "Windows":
                    import winsound
                    winsound.PlaySound(None, winsound.SND_PURGE)
                if can_remove_folders(False):
                    remove_dog_folders(created_folders)
                created_folders = []
                print("System shut down.")
                break
        else:
            if active:
                print("System active. Trigger: gorda y feo")
            else:
                print("System inactive. Type: gorda y feo")


if __name__ == "__main__":
    main()
