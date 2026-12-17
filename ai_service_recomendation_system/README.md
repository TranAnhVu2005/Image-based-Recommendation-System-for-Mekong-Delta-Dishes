# Food AI Service — Bếp Quê (`TSV2026-122`)

Microservice AI (FastAPI) phục vụ tầng suy luận cho hệ thống 3 tầng **Bếp Quê** (*Hệ thống gợi ý công thức nấu ăn dựa trên hình ảnh cho các món ăn truyền thống khu vực Đồng bằng sông Cửu Long — Trường CNTT&TT, Đại học Cần Thơ*).

## Kiến trúc Module

```text
ai_service_recomendation_system/
├── run_ai.py                 # Entrypoint FastAPI (lifespan, /health, optional API Key guard)
├── modal_app.py              # Triển khai Serverless GPU trên Modal (RF-DETR-Medium v5 & YOLO26)
├── serve_modal.py            # CLI launcher cho Modal GPU
├── core/
│   ├── config.py             # Cấu hình tập trung có kiểu dữ liệu (AppSettings, LLMSettings)
│   ├── text_utils.py         # Chuẩn hóa tiếng Việt Unicode NFD & định dạng định lượng
│   └── torch_utils.py        # Nạp checkpoint PyTorch 2.6+ an toàn (dùng chung)
├── detectors/                # Strategy + Registry Pattern (32 lớp nguyên liệu NCKH)
│   ├── base.py               # EXIF orientation, bbox clamping [x1,y1,x2,y2], image_size metadata
│   ├── mapping.py            # Ánh xạ 32 lớp tiếng Anh <-> tiếng Việt chuẩn khớp MySQL Backend
│   ├── registry.py           # @register_detector, get_detector, list_available_detectors
│   ├── rfdetr_detector.py    # RF-DETR-Medium v5 (WIoU-v3 + EMA Soup, conf=0.55)
│   ├── yolo_detector.py      # YOLO26 (có sẵn trọng số local models_weights/yolo_best.pt)
│   └── rtdetr_detector.py    # RT-DETR (Ultralytics đối chứng)
├── rag/                      # Grounded RAG & Trợ lý nấu ăn (Zero-Hallucination)
│   ├── food_db.py            # 96 công thức chuẩn (`data_book.json`) + adapter dữ liệu MySQL từ Backend
│   ├── retriever.py          # Hybrid Retriever (từ đồng nghĩa vùng miền ĐBSCL + text relevance)
│   ├── llm_client.py         # Unified httpx LLM Client (Gemini/OpenAI/HF/Ollama/Qwen + offline mode)
│   ├── qwen_service.py       # Suy luận cục bộ Qwen 2.5 trên GPU (lazy import)
│   ├── prompt_builder.py     # Prompt chống ảo giác bám sát CSDL
│   ├── service.py            # RAG Recipe Suggestion (hỗ trợ recipes động từ Spring Boot)
│   ├── chat_service.py       # Trợ lý Chat RAG (trích xuất nguyên liệu <1ms, pantry-aware, SSE)
│   └── data_book.json        # Tập dữ liệu chuẩn 96 công thức
├── api/
│   ├── schemas.py            # Pydantic v2 contracts
│   ├── detection_router.py   # /api/v1/models, /api/v1/ingredients/detect, /api/ai/analyze-image
│   ├── rag_router.py         # /api/v1/recipes/suggest, /api/ai/recipe-suggest
│   └── chat_router.py        # /api/ai/chat/sessions/* & SSE /messages/stream
├── models_weights/           # Chứa yolo_best.pt local; hướng dẫn RF-DETR best_soup.pth
├── finetune/                 # Pipeline sinh dữ liệu SFT từ rag/data_book.json
└── tests/                    # Bộ kiểm thử pytest độc lập, không cần API key bên ngoài
```

## Khởi chạy nhanh (Local)

```powershell
cd ai_service_recomendation_system
copy .env.example .env
py -3.13 run_ai.py
```

- Health check: `http://127.0.0.1:8000/health`
- Swagger UI: `http://127.0.0.1:8000/docs`

> Mặc định `.env.example` cấu hình `INGREDIENT_MODEL=yolo26` (dùng trọng số `models_weights/yolo_best.pt` có sẵn trong repo) và `LLM_PROVIDER=none` (chạy RAG xác định hoàn toàn offline, không cần API key). Để bật LLM (Gemini / HuggingFace / Ollama / OpenAI / Qwen) hoặc chuyển sang `INGREDIENT_MODEL=rfdetr`, chỉ cần cập nhật `.env`.

## Kiểm thử tự động

```powershell
cd ai_service_recomendation_system
py -3.13 -m pytest -v
```

## Triển khai Modal Serverless GPU (`RF-DETR-Medium v5`)

```powershell
py -3.13 serve_modal.py --test   # Smoke test trên GPU T4
py -3.13 serve_modal.py          # Chạy dev server HTTPS tạm thời (Ctrl+C tự tắt, 0$)
```
