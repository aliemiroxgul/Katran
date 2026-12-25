"""python araclar/bolum/yap.py 6 [goster]: b/bNN.py -> scenes/level_NN.tscn + plan"""
import importlib, os, sys
D = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [D, os.path.join(D, "b")]
for a in [x for x in sys.argv[1:] if x.isdigit()]:
    b = importlib.import_module(f"b{int(a):02d}").kur()
    print(a, b.ad, b.kaydet())
    if "goster" in sys.argv: print("\n".join(b.cizim))
