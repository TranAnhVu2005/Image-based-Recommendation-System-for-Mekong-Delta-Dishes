# Fine-tune & Local LLM Tooling (`finetune/`)

Thư mục này chứa **công cụ ngoại tuyến (offline tooling)** phục vụ đề tài NCKH `TSV2026-122` — **tách biệt hoàn toàn** khỏi runtime chính của `ai_service_recomendation_system` (`run_ai.py`, `api/`, `core/`, `detectors/`, `rag/`).

## Cấu trúc thư mục

| File | Vai trò |
|------|---------|
| `generate_dataset.py` | Sinh tập dữ liệu SFT (~2.596 mẫu từ 96 công thức trong `../rag/data_book.json`) |
| `formatters.py` | Định dạng câu trả lời chuẩn Markdown cho tập SFT |
| `templates.py` | Bộ mẫu prompt đa dạng (hỏi công thức, gợi ý nguyên liệu, mẹo nấu, RAG, từ chối ngoài phạm vi) |
| `serve_docker.py` | FastAPI server độc lập (`PORT=8001`) chạy model Qwen3-4B + LoRA adapter nội bộ |
| `requirements-modal.txt` | Danh sách thư viện GPU cho việc phục vụ LoRA adapter |

## 1. Sinh dữ liệu huấn luyện SFT

```powershell
cd ai_service_recomendation_system/finetune
py -3.13 generate_dataset.py --stats --also-qwen
```

Kết quả sinh ra trong `finetune/data/` (được `.gitignore` bỏ qua khi commit):
- `data/nckh_sft_train.json` — Định dạng `messages` (TRL / HuggingFace)
- `data/nckh_sft_train_qwen.json` — Định dạng Qwen `conversations`

## 2. Chạy server Qwen LoRA độc lập (tùy chọn, cần GPU)

```powershell
cd ai_service_recomendation_system/finetune
$env:BASE_MODEL="Qwen/Qwen3-4B-Instruct-2507"
$env:LORA_ADAPTER="Maikhang/nckh-qwen3-4b-lora"
$env:PORT="8001"
py -3.13 serve_docker.py
```

## 3. Tích hợp với AI Service chính (`ai_service_recomendation_system`)

Cấu hình trong file `.env` của `ai_service_recomendation_system`:

```env
LLM_PROVIDER=qwen
QWEN_API_URL=http://localhost:8001/chat
```

Khi `serve_docker.py` không chạy hoặc không cấu hình API key, AI Service chính vẫn hoạt động bình thường với tầng **RAG nội bộ (deterministic fallback)** tại `rag/service.py` (`RAGService`).
