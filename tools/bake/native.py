"""編譯並載入 C 寫的部分。第一次用會自動編譯，改了 .c 也會重編。需要 gcc（Windows 用 MinGW-w64 或 WSL）。"""
import ctypes,os,shutil,subprocess,sys
from pathlib import Path
HERE=Path(__file__).resolve().parent;ROOT=HERE.parent.parent;ART=ROOT/'art'
def load(name):
    src=HERE/f'{name}.c';lib=HERE/f'lib{name}{".dll" if os.name=="nt" else ".so"}';newest=max(p.stat().st_mtime for p in HERE.glob('*.c'))
    if not lib.exists() or lib.stat().st_mtime<newest:
        if not shutil.which('gcc'): sys.exit('找不到 gcc：請先安裝（Windows 可用 MinGW-w64 或 WSL）')
        subprocess.run(['gcc','-O3','-ffast-math','-fopenmp','-shared','-fPIC','-o',str(lib),str(src),'-lm'],check=True)
    if os.name=='nt' and shutil.which('gcc'): os.add_dll_directory(os.path.dirname(shutil.which('gcc'))) # 它的執行階段函式庫放在 gcc 旁邊
    return ctypes.CDLL(str(lib))
