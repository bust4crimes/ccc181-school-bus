@echo off
cd /d C:\Users\Admin\Pictures\CCC181\sb_backend
python -m uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
