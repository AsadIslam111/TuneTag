import os
import io
from PIL import Image, ImageDraw, ImageFont
from mutagen.mp3 import MP3
from mutagen.id3 import (
    ID3, TIT2, TPE1, TALB, TDRC, TCON, TRCK, USLT, APIC
)

# MPEG 1 Layer 3 audio frame generator for realistic silence/tones
def create_silent_mp3_data(num_seconds=3):
    header = bytes([0xFF, 0xFB, 0x90, 0x04]) # 128kbps, 44.1kHz, stereo
    frame_len = 417
    frame = header + b'\x00' * (frame_len - 4)
    # Approx 38 frames per second
    total_frames = max(10, int(num_seconds * 38))
    return frame * total_frames

def generate_cover_image(title, artist, bg_color=(40, 30, 80), text_color=(230, 225, 255)):
    img = Image.new('RGB', (600, 600), color=bg_color)
    draw = ImageDraw.Draw(img)
    
    # Decorative shapes for album aesthetic
    draw.ellipse([80, 80, 520, 520], outline=(120, 110, 200), width=4)
    draw.ellipse([180, 180, 420, 420], fill=(60, 50, 110))
    draw.ellipse([270, 270, 330, 330], fill=text_color)
    
    # Text
    draw.text((300, 460), title, fill=text_color, anchor="mm")
    draw.text((300, 495), artist, fill=(196, 192, 255), anchor="mm")
    
    buf = io.BytesIO()
    img.save(buf, format='JPEG', quality=90)
    return buf.getvalue()

def setup_samples():
    sample_dir = os.path.join(os.path.dirname(__file__), "sample_music")
    os.makedirs(sample_dir, exist_ok=True)
    
    tracks_meta = [
        {
            "filename": "01 - Midnight City.mp3",
            "title": "Midnight City",
            "artist": "M83",
            "album": "Hurry Up, We're Dreaming",
            "year": "2011",
            "genre": "Synthwave / Electronic",
            "track_no": "1",
            "lyrics": "[00:00.00] Waiting in a car\n[00:03.00] Waiting for a ride in the dark\n[00:07.50] The night city grows\n[00:11.00] Look and see her eyes, they glow",
            "cover": generate_cover_image("Midnight City", "M83", bg_color=(25, 20, 50))
        },
        {
            "filename": "02 - Starboy.mp3",
            "title": "Starboy",
            "artist": "The Weeknd",
            "album": "Starboy",
            "year": "2016",
            "genre": "R&B / Pop",
            "track_no": "2",
            "lyrics": "I'm tryna put you in the worst mood, ah\nP1 cleaner than your church shoes, ah\nMilli point two just to hurt you, ah",
            "cover": generate_cover_image("Starboy", "The Weeknd", bg_color=(80, 20, 30))
        },
        {
            "filename": "track_03_needs_tags.mp3",
            "title": "", # Intentionally missing to test "Missing Tags" filter
            "artist": "",
            "album": "",
            "year": "",
            "genre": "",
            "track_no": "",
            "lyrics": "",
            "cover": None # Intentionally missing
        },
        {
            "filename": "04 - Blinding Lights.mp3",
            "title": "Blinding Lights",
            "artist": "The Weeknd", # Great for testing Batch Editor together with Starboy
            "album": "After Hours",
            "year": "2020",
            "genre": "Synthpop",
            "track_no": "9",
            "lyrics": "I said, ooh, I'm blinded by the lights\nNo, I can't sleep until I feel your touch",
            "cover": generate_cover_image("Blinding Lights", "The Weeknd", bg_color=(120, 30, 20))
        },
        {
            "filename": "05 - Resonator.mp3",
            "title": "Resonator",
            "artist": "Cybernetic Horizon",
            "album": "Neon Dreams",
            "year": "2024",
            "genre": "Ambient",
            "track_no": "5",
            "lyrics": "Floating through the frequencies\nEchoing in silicon memories",
            "cover": generate_cover_image("Resonator", "Cybernetic Horizon", bg_color=(15, 45, 60))
        }
    ]
    
    mp3_bytes = create_silent_mp3_data(3)
    
    for t in tracks_meta:
        fpath = os.path.join(sample_dir, t["filename"])
        with open(fpath, "wb") as f:
            f.write(mp3_bytes)
            
        audio = MP3(fpath)
        if audio.tags is None:
            audio.add_tags()
            
        tags = audio.tags
        if t["title"]:
            tags.add(TIT2(encoding=3, text=[t["title"]]))
        if t["artist"]:
            tags.add(TPE1(encoding=3, text=[t["artist"]]))
        if t["album"]:
            tags.add(TALB(encoding=3, text=[t["album"]]))
        if t["year"]:
            tags.add(TDRC(encoding=3, text=[t["year"]]))
        if t["genre"]:
            tags.add(TCON(encoding=3, text=[t["genre"]]))
        if t["track_no"]:
            tags.add(TRCK(encoding=3, text=[t["track_no"]]))
        if t["lyrics"]:
            tags.add(USLT(encoding=3, lang="eng", desc="", text=t["lyrics"]))
        if t["cover"]:
            tags.add(APIC(encoding=3, mime="image/jpeg", type=3, desc="Cover", data=t["cover"]))
            
        audio.save()
        print(f"Created sample track: {t['filename']}")

if __name__ == "__main__":
    setup_samples()
