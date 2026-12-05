# FarmGuide: AI Crop Doctor with Expert Knowledge

Flutter Android app + FastAPI server.  AKTI Peshawar, Huawei HCCDA-AI. Maooz Gul and Sartaj Khan.

```
app/      Flutter app (all screens from the design)
backend/  FastAPI server: /diagnose (photo), /ask (guide questions), /health
.github/  Builds the APK in the cloud
```

## What works and what does not (read this first)
- **Tested here:** the server (photo endpoint, guide search, "I don't know" fallback) with a small FAKE model and a sample text guide.
- **NOT tested here:** the Flutter app. This workspace cannot run Flutter, so it has never been compiled. The first cloud build may show small errors; send them to me and I will fix them.
- **No real model yet:** train it with the notebook first, then copy the 3 files into `backend/models/`.
- **No guides yet:** add 30+ open guides to `backend/guides/`.
- **Login** is only a local profile (name, number) kept on the phone. Real SMS login needs a server database and is not built.
- **Pashto** is a beta: the screens fall back to English until translated. Urdu texts must be checked by a native speaker.
- **Voice:** uses the phone's Urdu speech engine. It depends on the phone; if it is missing the app says so and the farmer can type.
- **Spray rules** (wind, rain, temperature limits) in `app/lib/models.dart` are a starting point. Check them against your guides.

## 1. Get the APK (no Flutter needed on your PC)
1. Create a GitHub repository and upload this whole folder.
2. Repository Settings > Secrets and variables > Actions > New secret: `API_BASE` = your server address (step 2). Leave it empty to see the app in DEMO mode (sample data, shown with an amber banner).
3. Actions tab > "Build Android APK" > Run workflow. After about 10 minutes download `FarmGuide-apk`.
4. To publish: create a tag such as `v0.1.0`; the APK is attached to the GitHub Release.

## 2. Run the server on Railway
1. New project > Deploy from GitHub > choose the repo > set **Root Directory** to `backend` (it has a Dockerfile).
2. Variables: `DEEPSEEK_API_KEY` (optional; without it, answers show the best guide passage as written).
3. Put the model files and guides in `backend/models` and `backend/guides`, commit, and Railway redeploys.
4. Open `https://YOUR-APP.up.railway.app/health` to check it: it shows if the model and the guides were found.

## 3. Test the server on your PC
```
cd backend
pip install -r requirements.txt
uvicorn app.main:app --reload
```
Run the tests: `pip install pytest` then `MODEL_DIR=... GUIDE_DIR=... pytest tests`.
