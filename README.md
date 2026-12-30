# 무소속연구소 홈페이지

GitHub Pages에 올리는 정적 사이트입니다. 서버와 데이터베이스가 필요 없습니다.

| 폴더 | 내용 |
| --- | --- |
| `content/portfolio/` | 포트폴리오 글. 한 건이 `번호.json`(제목, 날짜, 분류, 사진)과 `번호.html`(본문)로 구성됩니다. |
| `content/site.json` | 분류 이름, Now 페이지의 인스타그램 게시물 |
| `templates/` | About us, Now, Contact와 공통 머리글·바닥글 |
| `docs/` | 공개되는 완성본. `assets/` 안의 이미지, CSS, JS는 직접 수정하고, HTML은 자동으로 만들어지므로 수정하지 않습니다. |
| `tools/` | 사이트 생성과 미리보기 |

## 수정하는 방법

1. `content/` 또는 `templates/`의 파일을 고칩니다.
2. 사이트를 다시 만듭니다.

   ```powershell
   powershell -ExecutionPolicy Bypass -File tools/build.ps1
   ```

3. 미리보기를 켜고 http://localhost:8080 을 엽니다.

   ```powershell
   powershell -ExecutionPolicy Bypass -File tools/serve.ps1
   ```

## 포트폴리오 본문 형식

본문(`content/portfolio/글번호.html`)은 문단마다 `<p>`를 씁니다. 행사, 일시, 장소, 주최 같은 정보는 한 줄에 하나씩 `<p>■ 이름 : 내용</p>`으로, 소제목은 `<h3>`으로 적습니다.

## 한글과 영문

한글 페이지는 그대로의 주소에, 영문 페이지는 `en/` 아래에 만들어집니다. 글마다 한글 본문 `글번호.html`과 영문 본문 `글번호.en.html`이 있고, 영문 제목은 JSON의 `titleEn`입니다. 메뉴와 버튼, 링크 이름의 번역은 `content/text.json`에, 소개·소식·연락처의 영문은 `templates/*.en.html`에 있습니다.

## 작업 연도

목록의 연도는 제목에 있는 연도를 쓰고, 없으면 등록일(`date`)의 연도를 씁니다. 실제 작업 연도가 다르면 JSON 파일에 `"year": 2023,`처럼 적습니다.

## 포트폴리오 사진 넣기

글에 쓰는 사진은 `docs/assets/images/photos/글번호/`에 있습니다. 한 장마다 큰 사진(`001.jpg`, 긴 변 1400px)과 목록용 작은 사진(`001-s.jpg`, 높이 480px)이 한 쌍입니다.
해당 글의 JSON에서 `gallery`에 다음처럼 적습니다. `width`와 `height`는 큰 사진의 크기입니다.

```json
{
  "type": "photos",
  "images": [
    { "src": "photos/4173/001.jpg", "thumb": "photos/4173/001-s.jpg", "width": 1400, "height": 933 }
  ]
}
```

- `photos`: 여러 장을 줄 맞춰 보여 줍니다.
- `images`: 한 장씩 크게 보여 줍니다. `slider`: 좌우로 넘깁니다.
- `video`: 유튜브 주소(`url`). `file`: 영상 파일(`src`).

`thumb`(대표 이미지)가 없는 글은 포트폴리오 목록에 나오지 않습니다.
`musosok-photos/` 폴더는 원본 사진 보관용이며 GitHub에 올라가지 않습니다.

## GitHub Pages 설정

저장소의 Settings → Pages에서 Branch를 `main`, 폴더를 `/docs`로 선택합니다.
