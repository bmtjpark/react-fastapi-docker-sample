import os
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from fastapi.staticfiles import StaticFiles

def create_app() -> FastAPI:
    # FastAPI 애플리케이션 인스턴스 생성
    app = FastAPI()

    # CORS(Cross-Origin Resource Sharing) 설정
    origins = [
        "http://localhost:5173",
        "http://127.0.0.1:5173",
    ]

    app.add_middleware(
        CORSMiddleware,
        allow_origins=origins,
        allow_credentials=True,
        allow_methods=["*"],
        allow_headers=["*"],
    )

    # "/api/hello" 경로에 대한 GET 요청 처리
    @app.get("/api/hello")
    def read_hello(name: str = "World"):
        return {"message": f"{name}님 안녕하세요"}

    # 정적 파일 서빙 설정 (Frontend 빌드 결과물)
    # 현재 파일(main.py)의 상위 디렉토리를 기준으로 frontend/dist 경로를 찾습니다.
    current_dir = os.path.dirname(os.path.abspath(__file__))
    dist_dir = os.path.join(current_dir, "..", "frontend", "dist")

    if os.path.exists(dist_dir):
        app.mount("/", StaticFiles(directory=dist_dir, html=True), name="static")

    return app

app = create_app()
