<div align="center">

<img src="docs/banner.svg" alt="FarmGuide: AI crop doctor with expert knowledge" width="100%">

<br>

![Flutter](https://img.shields.io/badge/Flutter-Android-02569B?logo=flutter&logoColor=white)
![FastAPI](https://img.shields.io/badge/FastAPI-Railway-009688?logo=fastapi&logoColor=white)
![ONNX](https://img.shields.io/badge/Model-MobileNetV2%20·%20ONNX-005CED?logo=onnx&logoColor=white)
![Accuracy](https://img.shields.io/badge/PlantVillage%20test-99.73%25-2e8b57)
![Crops](https://img.shields.io/badge/crops-14-f2b84b)

**[Demo](#-demo) · [Features](#-features) · [How it works](#-how-it-works) · [Results](#-results) · [Run it](#-run-it) · [Limits](#-honest-limits)**

</div>

---

## 🌱 What is FarmGuide?

Small farmers often see a sick leaf and have no agriculture expert to ask. They guess, buy the wrong spray, and the disease spreads.

**FarmGuide is an AI crop doctor.** Take a photo of a leaf on your phone and the app tells you the disease, how sure it is, and what to do next. Every piece of advice comes from agriculture guides and shows its source.

> Built by **Maooz Gul** and **Sartaj Khan** for the Huawei HCCDA-AI program at AKTI Peshawar.

## 🎬 Demo

<div align="center">
  <img src="docs/demo.gif" alt="FarmGuide app slideshow" width="300">
  <br><sub>The app, screen by screen</sub>
</div>

<details open>
<summary><b>📱 Screenshots (click to open or close)</b></summary>
<br>

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/home.jpg" width="190"><br><b>Home</b><br><sub>Take a photo, speak, or check spray timing</sub></td>
    <td align="center"><img src="docs/screenshots/crops.jpg" width="190"><br><b>Pick a crop</b><br><sub>14 crops, with Urdu names</sub></td>
    <td align="center"><img src="docs/screenshots/voice.jpg" width="190"><br><b>Ask by voice</b><br><sub>Confirm what the app heard</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/spray.jpg" width="190"><br><b>Spray timing</b><br><sub>Hourly forecast: Avoid, Wait or Spray</sub></td>
    <td align="center"><img src="docs/screenshots/history.jpg" width="190"><br><b>History</b><br><sub>Stored on the phone only</sub></td>
    <td align="center"><img src="docs/screenshots/settings.jpg" width="190"><br><b>Settings</b><br><sub>Language, voice replies, text size</sub></td>
  </tr>
</table>

</details>

## ✨ Features

<details open>
<summary><b>What the app does</b></summary>

- 📷 **Photo diagnosis:** a fine-tuned MobileNetV2 names the crop and disease, with a confidence score and the top 3 guesses.
- 🔁 **Retake rule:** below **80% confidence** the app asks for a new photo instead of guessing.
- 📚 **Answers from guides only:** the server searches 27 agriculture guides and shows the source of each answer.
- 🎙️ **Voice questions and read-aloud:** ask follow-up questions by voice and listen to the answer.
- 🌦️ **Spray timing:** hourly wind, rain chance and temperature from Open-Meteo.
- 🌐 **Languages:** English and Urdu; Pashto is a beta and falls back to English.
- 🔒 **Private by default:** no accounts and no database. History stays on the phone.

</details>

## 🧠 How it works

<div align="center">
  <img src="docs/architecture.svg" alt="Animated architecture diagram" width="100%">
  <br><sub>Animated diagram: dots show the data moving between parts.</sub>
</div>

<details>
<summary><b>The same diagram as text (click to open)</b></summary>

```mermaid
flowchart LR
    A["📱 Flutter app<br/>Android"] -- "1 photo" --> B["⚙️ FastAPI server<br/>Railway · Docker"]
    B -- "2 classify" --> C["🧠 ONNX model<br/>MobileNetV2"]
    B -- "3 search" --> D["📚 27 guides<br/>TF-IDF"]
    B -. "4 write steps (optional)" .-> E["✍️ DeepSeek"]
    B -- "5 disease, confidence, steps, sources" --> A
    A -. "weather" .-> F["🌦️ Open-Meteo"]
```

</details>

<details>
<summary><b>Each part in a sentence (click to open)</b></summary>

| Part | What it does |
|---|---|
| **Flutter app** | Camera and gallery, crop picker, voice, spray timing, history and settings. Profile and history are stored on the phone. |
| **Photo model** | MobileNetV2 fine-tuned on PlantVillage (14 crops, 38 classes), exported to ONNX. Gives top-3 results and a confidence score. |
| **Guide search** | 27 short guides in `backend/guides`, searched with TF-IDF keyword search. If nothing matches, the app says so. |
| **DeepSeek (optional)** | Rewrites the retrieved guide text into short steps. Without a key, the app shows the guide text as written. |
| **Open-Meteo** | Free weather API, called directly by the phone for spray timing. |
| **Railway** | Hosts the FastAPI server. There is no database; the model and guides are files in the deployment. |

</details>

## 📊 Results

| Measure | Result |
|---|---|
| Top-1 accuracy | **99.73%** |
| Top-3 accuracy | **99.96%** |
| Top-1 with flip test-time augmentation | 99.77% |
| Macro-F1 | 99.46% |
| Test photos (never seen in training) | 8,146 |
| Crops / classes | 14 / 38 |

> ⚠️ **Read this before quoting the numbers.** These are results on **PlantVillage lab photos** with a random split, so near-duplicate leaves can appear in both train and test. **Accuracy on real field photos is not measured yet** and will be lower. The 0.80 retake threshold was set by hand, not tuned.

## 🚀 Run it

<details>
<summary><b>1. Run the server (click to open)</b></summary>

```bash
cd backend
pip install -r requirements.txt
python -m uvicorn app.main:app --host 0.0.0.0 --port 8000
```

Then open <http://localhost:8000/health>. It should show that the model is loaded.

- Put the exported `.onnx`, labels and model card files in `backend/models/`.
- Put your guides in `backend/guides/`.
- Optional: set `DEEPSEEK_API_KEY` as an environment variable on the **server** (never inside the app).

</details>

<details>
<summary><b>2. Run the app (click to open)</b></summary>

```bash
cd app
flutter pub get
flutter run --dart-define=API_BASE=http://YOUR-PC-IP:8000
```

Your phone and PC must be on the same Wi-Fi. With `API_BASE` left empty, the app runs in demo mode with sample data.

</details>

<details>
<summary><b>3. Build the Android APK (click to open)</b></summary>

```bash
cd app
flutter build apk --release --dart-define=API_BASE=https://YOUR-APP.up.railway.app
```

The APK is at `app/build/app/outputs/flutter-apk/app-release.apk`. You can also run the **Build Android APK** workflow in GitHub Actions.

</details>

<details>
<summary><b>4. Deploy the server on Railway (click to open)</b></summary>

1. Push this repository to GitHub (do not commit `.env` files or API keys).
2. On [railway.com](https://railway.com): **New Project → Deploy from GitHub repo**.
3. Set the service **root directory** to `backend`. Railway builds the `Dockerfile` there.
4. Optional: add `DEEPSEEK_API_KEY` under **Variables**.
5. Open `https://YOUR-APP.up.railway.app/health` and check that the model is loaded.

</details>

## 🗂️ Project structure

```text
farmguide/
├── app/                 Flutter mobile app (Android)
├── backend/
│   ├── app/             FastAPI server
│   ├── models/          ONNX model, labels, model card
│   ├── guides/          27 agriculture guides
│   ├── Dockerfile
│   └── requirements.txt
├── docs/                Banner, animated diagram, screenshots
└── .github/workflows/   Builds the Android APK
```

## 🧭 Honest limits

- **Field photos are harder** than lab photos, and have not been tested yet.
- **Advice comes from US and European guides.** A Pakistani agriculture officer should review it before farmers rely on it.
- **Urdu text needs a native-speaker review.** Pashto is a beta.
- **FarmGuide is a helper, not a doctor.** Always follow the product label and ask a local agriculture officer.
- Search is keyword-based (TF-IDF), not embeddings. There is no admin panel and no SMS login yet.

## 🔭 Next steps

- [ ] Field test on PlantDoc photos
- [ ] Add local crops: wheat, rice, cotton
- [ ] Agriculture-officer review of the guides
- [ ] Embedding-based search, a database and an admin panel

## 📦 Data

- **Images:** [PlantVillage](https://www.kaggle.com/datasets/abdallahalidev/plantvillage-dataset), 14 crops in 38 classes. Check the dataset licence before reuse.
- **Guides:** public agriculture extension guides. Check each source's terms.
- **Weather:** [Open-Meteo](https://open-meteo.com/).

## 👥 Team

**Maooz Gul** · **Sartaj Khan**: AKTI Peshawar · Huawei HCCDA-AI
