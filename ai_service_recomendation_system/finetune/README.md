# Fine-tune & Local LLM Tooling (`finetune/`)

Thư mục này chứa **công cụ ngoại tuyến (offline tooling)** phục vụ đề tài NCKH `TSV2026-122` — **tách biệt hoàn toàn** khỏi runtime chính của `ai_service_recomendation_system` (`run_ai.py`, `api/`, `core/`, `detectors/`, `rag/`).

## Cấu trúc thư mục

| File | Vai trò |
|------|---------|
| `generate_dataset.py` | Sinh tập dữ liệu SFT (~2.596 mẫu từ 96 công thức trong `../rag/data_book.json`) |
| `formatters.py` | Định dạng câu trả lời chuẩn Markdown cho tập SFT |
| `templates.py` | Bộ mẫu prompt đa dạng (hỏi công thức, gợi ý nguyên liệu, mẹo nấu, RAG, từ chối ngoài phạm vi) |
| `serve_docker.py` | FastAPI server độc lập (`PORT=8001`) chạy model Qwen3-4B + LoRA adapter nội bộ |
| `train_modal.py` | Script huấn luyện QLoRA `Qwen2.5-7B-Instruct` trên Modal GPU (A10G) và xuất GGUF (`q4_k_m`) |
| `serve_modal_llm.py` | Deploy trực tiếp `.gguf` từ Modal Volume lên GPU T4 (không tốn ổ đĩa máy local) |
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

## 4. Tự Fine-tune `Qwen2.5-7B-Instruct` trên Modal GPU & chạy qua Ollama

1. Đảm bảo đã sinh tập dữ liệu `finetune/data/nckh_sft_train.json` (Mục 1) và đăng nhập Modal CLI (`modal setup`).
2. Chạy huấn luyện QLoRA trên Modal (GPU mặc định `A10G`, xuất sẵn GGUF `q4_k_m` ~4.7 GB và biểu đồ loss):

```powershell
cd ai_service_recomendation_system
modal run finetune/train_modal.py
```

3. Tải file `.gguf` và biểu đồ `training_loss.png` từ Modal Volume `bep-que-qwen-lora` về máy:

```powershell
modal volume get bep-que-qwen-lora qwen25-7b-bepque/training_loss.png finetune/training_loss.png
modal volume get bep-que-qwen-lora qwen25-7b-bepque/gguf/bep-que-qwen25-7b-q4_k_m.gguf models_weights/bep-que-qwen25-7b-q4_k_m.gguf
```

4. Nạp vào Ollama bằng `Modelfile` có sẵn ở thư mục gốc `ai_service_recomendation_system/`:

```powershell
ollama create bep-que-lora -f Modelfile
```

5. Cấu hình `ai_service_recomendation_system/.env` và chạy lại `py -3.13 run_ai.py`:

```env
LLM_PROVIDER=ollama
OLLAMA_BASE_URL=http://localhost:11434/v1
OLLAMA_CHAT_MODEL=bep-que-lora
LLM_TIMEOUT_SECONDS=120
```

## 5. Deploy `.gguf` trực tiếp trên Modal GPU (Khuyên dùng cho laptop nhẹ / ổ C chật)

Không cần cài Ollama hay tải file 4.4 GB về máy:

1. Deploy endpoint từ `ai_service_recomendation_system/`:

```powershell
modal deploy finetune/serve_modal_llm.py
```

2. Lấy URL in ra từ Modal (kèm đuôi `/chat`) điền vào `ai_service_recomendation_system/.env`:

```env
LLM_PROVIDER=qwen
QWEN_API_URL=https://<workspace>--bep-que-qwen25-7b-serve-qwenllmserver-web.modal.run/chat
QWEN_MODEL=bep-que-qwen25-7b-q4_k_m
QWEN_REQUEST_TIMEOUT=120
```

3. Chạy lại `py -3.13 run_ai.py` tại máy local — AI Service sẽ gọi thẳng endpoint Modal GPU này.
