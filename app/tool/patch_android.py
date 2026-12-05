"""Run after `flutter create`: adds the permissions the app needs and the app name."""
import re, sys
from pathlib import Path

m = Path("android/app/src/main/AndroidManifest.xml")
x = m.read_text()
perms = """    <uses-permission android:name="android.permission.INTERNET"/>
    <uses-permission android:name="android.permission.CAMERA"/>
    <uses-permission android:name="android.permission.RECORD_AUDIO"/>
    <queries>
        <intent><action android:name="android.speech.RecognitionService"/></intent>
        <intent><action android:name="android.intent.action.TTS_SERVICE"/></intent>
    </queries>
"""
if "android.permission.INTERNET" not in x:
    x = x.replace("<application", perms + "    <application", 1)
x = re.sub(r'android:label="[^"]*"', 'android:label="FarmGuide"', x, count=1)
m.write_text(x)
print("patched", m)
