[README.md](https://github.com/user-attachments/files/30884583/README.md)
# 🧮 계산기 (Streamlit)

일반 계산기처럼 버튼을 눌러 쓰는 웹 계산기입니다. 사칙연산에 모듈러·지수·로그 기능을 더했습니다.

## 기능

- **사칙연산** `+ − × ÷` — 연산자 우선순위와 괄호 지원
- **모듈러 연산** `mod` — 나머지 계산
- **지수 연산** `xʸ`, `√` — 거듭제곱과 제곱근
- **로그 연산** `log`(상용로그), `ln`(자연로그), `log₂`(이진로그), `log(x, b)`(밑이 b인 로그)
- 상수 `π`, `e` 와 직전 결과를 불러오는 `Ans`
- 입력하는 동안 중간 결과를 미리 보여주고, 최근 20건을 사이드바에 기록

계산은 `eval` 대신 `ast` 로 식을 파싱해 허용된 연산만 직접 처리하므로 임의 코드가 실행되지 않습니다.

## 파일 구성

```
├── app.py            # 앱 전체 코드
├── requirements.txt  # 의존성
└── README.md
```

## 로컬 실행

```bash
pip install -r requirements.txt
streamlit run app.py
```

브라우저에서 `http://localhost:8501` 로 접속합니다.

## 깃허브에 올리기

```bash
git init
git add app.py requirements.txt README.md
git commit -m "Streamlit 계산기 앱 추가"
git branch -M main
git remote add origin https://github.com/<사용자명>/<저장소명>.git
git push -u origin main
```

## Streamlit Community Cloud 배포

1. [share.streamlit.io](https://share.streamlit.io) 에서 깃허브 계정으로 로그인합니다.
2. **Create app → Deploy a public app from GitHub** 을 선택합니다.
3. 저장소와 브랜치(`main`), Main file path 에 `app.py` 를 지정합니다.
4. **Deploy** 를 누르면 `https://<앱이름>.streamlit.app` 주소가 만들어집니다.

저장소는 공개(public)여야 하며, `requirements.txt` 가 저장소 루트에 있어야 배포 시 패키지가 설치됩니다.
