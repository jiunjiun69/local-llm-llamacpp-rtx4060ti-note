# Local LLM Deployment Notes with llama.cpp on RTX 4060 Ti 8GB

這份筆記紀錄在 Windows 桌機上使用 `llama.cpp` + `GGUF` 模型部署本機 LLM 的測試流程，重點包含：

- 在本機啟動 `llama-server`
- RTX 4060 Ti 8GB 跑量化 35B MoE 模型的實測結果
- 後續調整 IQ2_M / IQ3_M / Q4_K_M 時可參考的參數
- 常見問題與 GitHub repo 整理方式

---

## 1. Test Environment

| Item | Spec |
|---|---|
| OS | Windows |
| GPU | NVIDIA GeForce RTX 4060 Ti 8GB |
| RAM | 80GB |
| Runtime | llama.cpp b9305 CUDA 13.1 |
| Model Format | GGUF |
| First Test Model | Qwen3.6-35B-A3B-Uncensored-HauhauCS-Aggressive-IQ2_M.gguf |

---

## 2. Downloaded Files

| Item | File |
|---|---|
| llama.cpp runtime | `llama-b9305-bin-win-cuda-13.1-x64.zip` |
| Model | `Qwen3.6-35B-A3B-Uncensored-HauhauCS-Aggressive-IQ2_M.gguf` |

Optional files for future testing:

| Purpose | File |
|---|---|
| Higher quality test | `Qwen3.6-35B-A3B-Uncensored-HauhauCS-Aggressive-IQ3_M.gguf` |
| Heavier quality test | `Qwen3.6-35B-A3B-Uncensored-HauhauCS-Aggressive-Q4_K_M.gguf` |
| Vision / image understanding | `mmproj-Qwen3.6-35B-A3B-Uncensored-HauhauCS-Aggressive-f16.gguf` |

---

## 3. Recommended Folder Structure

Example path:

```text
F:\llama-b9305-bin-win-cuda-13.1-x64\
│
├─ llama-server.exe
├─ llama-cli.exe
├─ start_iq2.bat
│
└─ models\
   └─ Qwen3.6-35B-A3B-Uncensored-HauhauCS-Aggressive-IQ2_M.gguf
```

Recommended practice:

- Keep llama.cpp runtime and models under the same main folder.
- Put all `.gguf` model files inside `models\`.
- Do not commit `.gguf` model files to GitHub because they are large.
- Keep only setup notes and `.bat` scripts in the repository.

---

## 4. Run IQ2_M Model

Create `start_iq2.bat` in the llama.cpp folder:

```bat
@echo off
chcp 65001 >nul

set LLAMA_DIR=F:\llama-b9305-bin-win-cuda-13.1-x64
set MODEL_FILE=models\Qwen3.6-35B-A3B-Uncensored-HauhauCS-Aggressive-IQ2_M.gguf

cd /d "%LLAMA_DIR%"

llama-server.exe ^
 -m "%MODEL_FILE%" ^
 -ngl 99 ^
 --n-cpu-moe 999 ^
 --flash-attn on ^
 --jinja ^
 -c 8192 ^
 -t 12 ^
 -b 512 ^
 -ub 128 ^
 --cache-type-k q4_0 ^
 --cache-type-v q4_0 ^
 --host 127.0.0.1 ^
 --port 8080

pause
```

After startup, open:

```text
http://127.0.0.1:8080
```

---

## 5. Parameter Notes

| Parameter | Purpose |
|---|---|
| `-m` | Model file path |
| `-ngl 99` | Offload as many layers as possible to GPU |
| `--n-cpu-moe 999` | Keep MoE experts on CPU side to reduce VRAM pressure |
| `--flash-attn on` | Enable Flash Attention when supported |
| `--jinja` | Use Jinja chat template handling |
| `-c 8192` | Context length |
| `-t 12` | CPU threads |
| `-b 512` | Batch size |
| `-ub 128` | Micro batch size |
| `--cache-type-k q4_0` | Quantized K cache |
| `--cache-type-v q4_0` | Quantized V cache |
| `--host 127.0.0.1` | Localhost only |
| `--port 8080` | Web UI / API port |

---

## 6. First Test Result

Benchmark prompt:

```text
請用條列方式整理：在 Windows 上用 llama.cpp 部署本機 LLM 時，需要注意哪些硬體、模型格式與參數設定？
```

Observed result:

| Model | Quantization | Output Tokens | Time | Speed |
|---|---:|---:|---:|---:|
| Qwen3.6-35B-A3B-Uncensored-HauhauCS-Aggressive | IQ2_M | 1848 | 2m16s | 13.53 tokens/s |

Notes:

- 13.53 tokens/s is acceptable for a 35B MoE model on RTX 4060 Ti 8GB.
- The total response time was long mainly because the model generated many tokens.
- For daily use, limiting output length can significantly improve perceived speed.

Example short prompt:

```text
請用 300 字以內說明：IQ2_M、IQ3_M、Q4_K_M 量化模型在速度與品質上的主要差異。
```

---

## 7. Suggested Testing Order

Recommended order for this hardware:

| Order | Model | Purpose |
|---:|---|---|
| 1 | IQ2_M | First successful run and daily experiment baseline |
| 2 | IQ3_M | Compare quality improvement against slower speed |
| 3 | Q4_K_M | Heavier experiment, not recommended as first test |
| 4 | 7B / 8B / 14B models | Faster daily usage and coding assistant experiments |

My current practical conclusion:

- `IQ2_M` is the most suitable starting point for RTX 4060 Ti 8GB.
- `IQ3_M` is worth testing if better response quality is needed.
- `Q4_K_M` may run, but it is more suitable for challenge/testing than comfortable daily use.
- For fast coding or daily Q&A, smaller 7B/8B/14B models may feel much smoother.

---

## 8. Optional Vision Test

Vision / image understanding requires an additional `mmproj` file.

Example only:

```bat
--mmproj "models\mmproj-Qwen3.6-35B-A3B-Uncensored-HauhauCS-Aggressive-f16.gguf"
```

Recommended testing sequence:

1. Run text-only model first.
2. Confirm `llama-server` starts successfully.
3. Confirm GPU is being used.
4. Add `--mmproj` only after text mode is stable.

If image upload is disabled or vision does not work, check whether the correct `mmproj` file is present and loaded.

---

## 9. Troubleshooting

### CUDA runtime or driver error

Try another llama.cpp CUDA build, such as CUDA 12.4, or update the NVIDIA driver.

### Out of memory

Try these adjustments:

```bat
-c 4096
-b 256
-ub 64
```

Also test without `--mmproj`.

### Model is too slow

Possible actions:

- Limit output length in prompts.
- Use IQ2_M instead of IQ3_M / Q4_K_M.
- Use a smaller 7B / 8B / 14B model for daily tasks.
- Avoid very long context unless needed.

### Browser cannot open the UI

Check whether the server is running and whether the port is correct:

```text
http://127.0.0.1:8080
```

If another service already uses port 8080, change to another port:

```bat
--port 8081
```

---

## 10. GitHub Repository Notes

Recommended `.gitignore`:

```gitignore
models/
*.gguf
*.bin
*.safetensors
*.zip
```

Reason:

- Model files are usually very large.
- Runtime zip files are also not necessary to commit.
- The repository should only keep notes, scripts, and test records.

---

## 11. Official / Data Source Links

- llama.cpp official repository: https://github.com/ggml-org/llama.cpp
- llama.cpp releases: https://github.com/ggml-org/llama.cpp/releases
- Hugging Face model page: https://huggingface.co/HauhauCS/Qwen3.6-35B-A3B-Uncensored-HauhauCS-Aggressive

---

## 12. Future Work

Possible next steps:

- Test IQ3_M and compare response quality.
- Test Q4_K_M as a heavier benchmark.
- Add a smaller 7B/8B coding model for daily use.
- Connect llama.cpp OpenAI-compatible API to a local Web UI.
- Test local coding assistant workflows.
