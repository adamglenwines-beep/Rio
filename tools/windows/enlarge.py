#!/usr/bin/env python3
"""K8 (26 Dec 2026): enlarges Adam's two sheets of rooms before make_rooms.py cuts them up, since the chat had made them small (one metre of a room was 55 dots
on the first sheet and 31 on the second; the game shows about 102).

Uses Real-ESRGAN x4plus (BSD licence), a trained enlarger that keeps edges clean, on the processor; about ten minutes. Not needed for the game or for
make_rooms.py: its results lie beside the sheets as gemini-rooms-1-enlarged.webp and gemini-rooms-2-enlarged.webp. Run it again only for another small sheet;
sheets that are large enough (make_rooms.py says when) need no enlarging.
  pip install ncnn; the two model files realesrgan-x4plus.param and .bin lie in the wheel of the package realesrgan-ncnn-py
  python3 tools/windows/enlarge.py SHEET OUT.webp FOLDER_OF_THE_MODEL [WIDTH_OF_THE_RESULT]
"""
import sys
import numpy as np
import ncnn
from PIL import Image

SHARE = 0.75                                                      # how much of the enlarger's picture is taken; the rest is a plain enlargement, so that nothing looks painted


def nd_blur(a):
    """The mean of each square of 16 dots."""
    h, w = a.shape[0] // 16, a.shape[1] // 16
    return a[:h * 16, :w * 16].reshape(h, 16, w, 16, 3).mean(axis=(1, 3))


def main(src, out, model, width):
    im = np.array(Image.open(src).convert("RGB"))
    net = ncnn.Net()
    net.opt.num_threads = 4
    net.opt.use_winograd_convolution = False                      # (less memory)
    net.opt.use_fp16_packed = net.opt.use_fp16_storage = net.opt.use_fp16_arithmetic = net.opt.use_bf16_storage = False    # (half numbers overflow: white patches)
    net.load_param(model + "/realesrgan-x4plus.param")
    net.load_model(model + "/realesrgan-x4plus.bin")
    h, w, _ = im.shape
    big = np.array(Image.fromarray(im).resize((w * 4, h * 4), Image.BICUBIC)).astype(np.float32)
    tile, pad = 64, 10                                          # (small pieces: each needs about 0.5 GB)
    for y in range(0, h, tile):
        for x in range(0, w, tile):
            y0, x0, y1, x1 = max(0, y - pad), max(0, x - pad), min(h, y + tile + pad), min(w, x + tile + pad)
            t = im[y0:y1, x0:x1]
            if t.max() < 24:                                      # (the black part of the sheet)
                continue
            keep = np.ascontiguousarray(t.transpose(2, 0, 1).astype(np.float32) / 255.0)      # (ncnn only borrows it: it must live until the piece is done)
            m = ncnn.Mat(keep)
            ex = net.create_extractor()
            ex.input("data", m)
            _, r = ex.extract("output")
            r = np.array(r).transpose(1, 2, 0).clip(0, 1) * 255.0
            ye, xe = min(h, y + tile), min(w, x + tile)
            a = r[(y - y0) * 4:(ye - y0) * 4, (x - x0) * 4:(xe - x0) * 4]
            big[y * 4:ye * 4, x * 4:xe * 4] = a * SHARE + big[y * 4:ye * 4, x * 4:xe * 4] * (1 - SHARE)
        print("row", y, "of", h, flush=True)
    plain = np.array(Image.fromarray(im).resize((w * 4, h * 4), Image.BICUBIC)).astype(np.float32)
    off = np.abs(nd_blur(big) - nd_blur(plain)).max()
    print('largest difference in tone from the plain enlargement: %.1f of 255' % off)
    assert off < 60, 'the enlarger went wrong'
    q = Image.fromarray(big.clip(0, 255).astype(np.uint8))
    if width:
        q = q.resize((width, round(h * width / w)), Image.LANCZOS)
    q.save(out, quality=92, method=6)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2], sys.argv[3], int(sys.argv[4]) if len(sys.argv) > 4 else 0)
