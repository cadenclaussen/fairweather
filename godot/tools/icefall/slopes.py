"""The game's noise with its slopes beside it, for shaders/icefall.gdshader: one reading of it then gives the bumps of the ice.
   python slopes.py <noise.png>     the picture of noise_tex (scripts/wreck_night.gd), 512 x 512. Writes assets/made/ice_noise.bin"""
import sys, os
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
h = np.asarray(Image.open(sys.argv[1]).convert('L'), float) / 255
h = gaussian_filter(h, 1.4, mode='wrap')  # it has only 256 steps, which would show in the slopes
n = h.shape[0]
out = np.zeros((n, n, 4), np.float16)
out[..., 0] = h
out[..., 1] = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * n / 2
out[..., 2] = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * n / 2
out[..., 3] = 1
out.tofile(os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets/made/ice_noise.bin'))
print('slopes at most %.1f' % np.abs(out[..., 1:3]).max())
