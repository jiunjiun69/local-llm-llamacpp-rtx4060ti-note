@echo off
chcp 65001 >nul

set LLAMA_DIR=F:\llama-b9305-bin-win-cuda-13.1-x64
set MODEL_FILE=models\Qwen3.6-35B-A3B-Uncensored-HauhauCS-Aggressive-IQ3_M.gguf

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
