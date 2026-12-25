import sys
import numpy as np
from PIL import Image, ImageCms as I

A, B = 25, 11
def turn(a, mode, src, dst, out):
    im = Image.fromarray(a.reshape(1, -1, a.shape[-1]).astype("uint8"), mode)
    t = I.buildTransform(src, dst, mode, out, renderingIntent=I.Intent.RELATIVE_COLORIMETRIC, flags=I.Flags.BLACKPOINTCOMPENSATION | I.Flags.HIGHRESPRECALC)
    return np.asarray(I.applyTransform(im, t)).reshape(-1, len(out))
def grid(n, k): return np.rint(np.stack(np.meshgrid(*[np.linspace(0, 255, n)] * k, indexing="ij"), -1).reshape(-1, k))

if __name__ == "__main__":
    ink, rgb = I.getOpenProfile(sys.argv[1]), I.createProfile("sRGB")
    open("src/fogra.bin", "wb").write(turn(grid(A, 3), "RGB", rgb, ink, "CMYK").tobytes() + turn(grid(B, 4), "CMYK", ink, rgb, "RGB").tobytes())
