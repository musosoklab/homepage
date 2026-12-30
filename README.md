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

## 포트폴리오 사진 넣기

사진을 `docs/assets/images/portfolio/`에 넣고, 해당 글의 JSON에서 `gallery`의 `{ "type": "drive" }`를 다음처럼 바꿉니다.
`drive`로 남아 있는 글은 사진이 Google Drive에만 있다는 뜻이며, 대표 이미지를 대신 보여 줍니다.

```json
{
  "type": "images",
  "images": [
    { "src": "portfolio/4173-01.jpg", "width": 1612, "height": 1075 }
  ]
}
```

`type`을 `slider`로 하면 좌우로 넘기는 방식이 됩니다. `thumb`가 없는 글은 포트폴리오 목록에 나오지 않습니다.

## GitHub Pages 설정

저장소의 Settings → Pages에서 Branch를 `main`, 폴더를 `/docs`로 선택합니다.
