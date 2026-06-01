# AllDocViewer

A best-in-class universal document viewer for Android, built with Flutter.

## Features

- **Universal viewer** — Opens PDF, DOCX, DOC, XLSX, XLS, CSV, PPTX, PPT, TXT, MD, and all common image formats.
- **System integration** — Registers as a handler for all major document MIME types so it appears in Android's "Open With" dialog.
- **Beautiful onboarding** — 4-step animated walkthrough with permission flow.
- **Smart home screen** — Hero card, supported-format chips, category filters, and a polished recent files list.
- **Pinch-to-zoom & search** — In-PDF text search, page navigation, and zoom controls.
- **Interactive spreadsheets** — XLSX/CSV rendered as scrollable DataTables with sheet tabs.
- **Markdown rendering** — Beautiful `.md` rendering via `flutter_markdown`.
- **Dark/light mode** — Follows system theme.
- **Offline-first** — Everything works without internet (except DOCX/PPTX conversion).

## Architecture

```
lib/
├── main.dart                    # App entry, intent handling, permissions
├── screens/
│   ├── onboarding_screen.dart   # 4-step onboarding with permission step
│   ├── home_screen.dart         # File picker + recent files + categories
│   └── viewer_screen.dart       # Routes to correct viewer + share/info
├── viewers/
│   ├── pdf_viewer_clean.dart    # SfPdfViewer with zoom/search
│   ├── excel_viewer.dart        # DataTable with sheet tabs
│   ├── office_viewer.dart       # DOCX/PPTX → backend → PDF
│   ├── image_viewer.dart        # InteractiveViewer with controls
│   └── text_viewer.dart         # TXT/MD rendering
├── services/
│   ├── file_service.dart        # File picker + cache helpers
│   ├── conversion_service.dart  # POST to localhost:8000/convert
│   └── recent_files_service.dart # SharedPreferences-backed recents
├── widgets/
│   ├── file_icon_widget.dart    # Type-aware coloured icon
│   └── loading_shimmer.dart     # Shimmer + conversion loading
└── utils/
    ├── file_type_detector.dart  # Extension → ViewerType mapping
    └── app_theme.dart           # Material 3 light/dark themes
```

## DOCX/PPTX Conversion Backend

The Office viewer POSTs to `http://localhost:8000/convert` and expects PDF bytes back. Spin up a quick FastAPI server like this:

```python
# server.py
from fastapi import FastAPI, UploadFile, File
from fastapi.responses import Response
import subprocess
import tempfile
import os

app = FastAPI()

@app.post("/convert")
async def convert(file: UploadFile = File(...)):
    with tempfile.TemporaryDirectory() as tmp:
        src = os.path.join(tmp, file.filename)
        with open(src, "wb") as f:
            f.write(await file.read())

        # Use libreoffice headless to convert
        subprocess.run(
            ["libreoffice", "--headless", "--convert-to", "pdf",
             "--outdir", tmp, src],
            check=True,
        )

        pdf_name = os.path.splitext(file.filename)[0] + ".pdf"
        pdf_path = os.path.join(tmp, pdf_name)

        with open(pdf_path, "rb") as f:
            return Response(content=f.read(), media_type="application/pdf")
```

Run with:

```bash
pip install fastapi uvicorn python-multipart
uvicorn server:app --host 0.0.0.0 --port 8000
```

Make sure LibreOffice is installed on the host. For Android emulator, use `http://10.0.2.2:8000` instead of localhost.

## Build

```bash
flutter pub get
flutter build apk --release
```

## Permissions

Requested at end of onboarding:
- `READ_EXTERNAL_STORAGE` / `READ_MEDIA_*` (Android 13+)
- `MANAGE_EXTERNAL_STORAGE` (Android 11+)
- `INTERNET` (for conversion only)
