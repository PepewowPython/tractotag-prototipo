"""Pasa a JPG los cuadros que graba la app, para que el video se arme rápido. Uso: a_jpg.py clips salida"""
import glob
import os
import shutil
import sys
from multiprocessing import Pool

from PIL import Image

entra, sale = sys.argv[1:3]


def pasar(p):
    Image.open(p).convert('RGB').save(os.path.join(sale, os.path.relpath(p, entra))[:-3] + 'jpg', quality=93, subsampling=0)


if __name__ == '__main__':
    for d in os.listdir(entra):
        os.makedirs(os.path.join(sale, d), exist_ok=True)
        shutil.copy(os.path.join(entra, d, 'pasos.json'), os.path.join(sale, d))
    with Pool() as p:
        p.map(pasar, glob.glob(entra + '/*/*.png'))
