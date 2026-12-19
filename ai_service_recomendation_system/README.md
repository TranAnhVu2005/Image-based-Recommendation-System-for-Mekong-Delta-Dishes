# Food AI Service — Bếp Quê (`TSV2026-122`)

Microservice AI (FastAPI) phục vụ tầng suy luận cho hệ thống 3 tầng **Bếp Quê** (*Hệ thống gợi ý công thức nấu ăn dựa trên hình ảnh cho các món ăn truyền thống khu vực Đồng bằng sông Cửu Long — Trường CNTT&TT, Đại học Cần Thơ*).

## Kiến trúc Module

```text
ai_service_recomendation_system/
├── run_ai.py                 # Entrypoint FastAPI (lifespan, /health, optional API Key guard)
├── modal_app.py              # Triển khai Serverless GPU trên Modal (RF-DETR-Medium v5)
├── serve_modal.py            # CLI launcher cho Modal GPU
├── core/
│   ├── config.py             # Cấu hình tập trung có kiểu dữ liệu (AppSettings, LLMSettings)
│   ├── text_utils.py         # Chuẩn hóa tiếng Việt Unicode NFD & định dạng định lượng
│   └── torch_utils.py        # Nạp checkpoint PyTorch 2.6+ an toàn (dùng chung)
├── detectors/                # Strategy + Registry Pattern (32 lớp nguyên liệu NCKH)
│   ├── base.py               # EXIF orientation, bbox clamping [x1,y1,x2,y2], image_size metadata
│   ├── mapping.py            # Ánh xạ 32 lớp tiếng Anh <-> tiếng Việt chuẩn khớp MySQL Backend
│   ├── registry.py           # @register_detector, get_detector, list_available_detectors
│   ├── rfdetr_detector.py    # RF-DETR-Medium v5 (WIoU-v3 + EMA Soup, conf=0.55, mặc định)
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
├── models_weights/           # Chứa rfdetr_best.pth (RF-DETR-Medium v5, gitignored)
├── finetune/                 # Sinh dữ liệu SFT (`generate_dataset.py`), train QLoRA (`train_modal.py`), deploy LLM (`serve_modal_llm.py`)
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

> Mặc định `.env.example` cấu hình `INGREDIENT_MODEL=rfdetr` (nạp `models_weights/rfdetr_best.pth`, `conf=0.55`) và `LLM_PROVIDER=none` (chạy RAG xác định hoàn toàn offline). Để nối vào **Trợ lý Opop (`Qwen2.5-7B-Instruct` QLoRA trên Modal GPU)**, đặt trong `.env`:
> ```env
> LLM_PROVIDER=qwen
> QWEN_API_URL=https://<workspace>--bep-que-qwen25-7b-serve-qwenllmserver-web.us-east.modal.run/chat
> QWEN_MODEL=bep-que-qwen25-7b-q4_k_m
> QWEN_REQUEST_TIMEOUT=120
> SUGGEST_USE_LLM=false
> ```
> Đặt `SUGGEST_USE_LLM=false` để tách luồng gợi ý khi quét ảnh (phản hồi nhanh ~1.4s không chờ Modal cold-start), còn Chatbox Opop vẫn dùng Qwen2.5-7B-Instruct trên GPU.

## Kiểm thử tự động

```powershell
cd ai_service_recomendation_system
py -3.13 -m pytest -v
```

## Triển khai Modal Serverless GPU (`RF-DETR-Medium v5` & `Qwen2.5-7B` QLoRA)

```powershell
py -3.13 serve_modal.py --test       # Smoke test Vision trên GPU T4
py -3.13 serve_modal.py              # Chạy dev server HTTPS Vision (Ctrl+C tự tắt, 0$)
modal run finetune/train_modal.py    # Fine-tune QLoRA Qwen2.5-7B-Instruct
modal deploy finetune/serve_modal_llm.py  # Deploy GGUF Q4_K_M trên Modal GPU T4
```
