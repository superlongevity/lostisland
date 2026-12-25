from PIL import Image, ImageDraw
import os, shutil, iso
art=Image.open("src/icon.jpg").convert("RGB"); k=art.width/1024
art=art.crop(tuple(round(v*k) for v in (163,163,861,861))).resize((824,824),Image.LANCZOS)
m=Image.new("L",(3296,3296),0); ImageDraw.Draw(m).rounded_rectangle((0,0,3295,3295),760,fill=255)
im=Image.new("RGBA",(1024,1024),(0,0,0,0)); im.paste(art,(100,100),m.resize((824,824),Image.LANCZOS)); im.save("out/icon.icns"); im.resize((256,256),Image.LANCZOS).save("/tmp/ic.png")
VERSION="0.31.0"
shutil.rmtree("out/dmg",ignore_errors=True); C="out/dmg/Lost Island.app/Contents"; os.makedirs(C+"/MacOS"); os.makedirs(C+"/Resources")
shutil.copy("out/Lost Island",C+"/MacOS/Lost Island"); os.chmod(C+"/MacOS/Lost Island",0o755)
for f in ("out/icon.icns","src/setup.sh","src/fogra.bin",*(f"src/art/{n}.png" for n in ("bottle","glow","deep","mid","near","bubble"))): shutil.copy(f,C+"/Resources/"+os.path.basename(f)); os.chmod(C+"/Resources/"+os.path.basename(f),0o644)
open(C+"/PkgInfo","w").write("APPL????")
open(C+"/Info.plist","w").write('''<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>Lost Island</string>
<key>CFBundleIdentifier</key><string>io.github.superlongevity.lostisland</string>
<key>CFBundleName</key><string>Lost Island</string>
<key>CFBundleDisplayName</key><string>Lost Island</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
<key>CFBundleShortVersionString</key><string>VERSIONE</string>
<key>CFBundleVersion</key><string>VERSIONE</string>
<key>CFBundleIconFile</key><string>icon</string>
<key>LSMinimumSystemVersion</key><string>10.14</string>
<key>LSUIElement</key><true/>
<key>NSHumanReadableCopyright</key><string>© 2026 Superlongevity</string>
<key>NSHighResolutionCapable</key><true/>
<key>NSPrincipalClass</key><string>NSApplication</string>
</dict></plist>
'''.replace("VERSIONE",VERSION))
open("out/dmg/Come installare - How to install.txt","w",encoding="utf-8-sig").write(open("src/install.txt",encoding="utf-8").read())
os.symlink("/Applications","out/dmg/Applications")
iso.build("out/dmg","Lost-Island.dmg","Lost Island")
