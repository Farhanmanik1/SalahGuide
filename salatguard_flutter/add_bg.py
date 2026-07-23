from PIL import Image
import sys

def add_background(input_path, output_path, color=(10, 17, 40)):
    try:
        img = Image.open(input_path).convert("RGBA")
        background = Image.new("RGBA", img.size, color + (255,))
        background.paste(img, mask=img)
        background.convert("RGB").save(output_path)
        print(f"Saved {output_path}")
    except Exception as e:
        print(f"Error: {e}")

add_background("assets/icon.png", "assets/icon_bg.png")
