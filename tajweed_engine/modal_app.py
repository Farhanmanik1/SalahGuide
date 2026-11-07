"""
Modal.com 1-Click Serverless GPU Deployment for Faaris Tajweed Engine
Runs obadx/muaalem-model-v3_2 with Multi-Level CTC on serverless GPU (T4 / A10G)
"""

import modal

app = modal.App("faaris-tajweed-engine")

image = (
    modal.Image.debian_slim(python_version="3.11")
    .apt_install("ffmpeg", "libsndfile1")
    .pip_install(
        "fastapi>=0.115.0",
        "uvicorn>=0.30.0",
        "python-multipart>=0.0.12",
        "torch>=2.2.0",
        "librosa>=0.10.2",
        "transformers==4.55.0",
        "quran-transcript>=0.6.4",
        "quran-muaalem==0.3.0",
    )
    .add_local_file("tajweed_diff.py", remote_path="/root/tajweed_diff.py")
    .add_local_file("server.py", remote_path="/root/server.py")
)

@app.function(
    image=image,
    gpu="T4", # or "A10G" for ultra-fast sub-100ms inference
    scaledown_window=300, # keeps warm for 5 minutes of idle time
    min_containers=0
)
@modal.asgi_app()
def fastapi_app():
    import sys
    sys.path.append("/root")
    from server import app as web_app
    return web_app

