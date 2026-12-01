import os, shutil
print(os.listdir("."))
if os.path.exists("m.sh"):
    shutil.copy("m.sh", "m_final.sh")
    os.replace("m_final.sh", "m.sh")
    print("m.sh ready, size:", os.path.getsize("m.sh"))