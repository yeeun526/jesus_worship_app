# jesus light (앱 이름: 예빛) 작업 안내

교회 율동 팀의 일정, 출석, 음원, 영상을 관리하는 Flutter + Firebase 앱이다.
기존 앱을 새 기획에 맞춰 페이지별로 고쳐 나가는 중이고, QA 포트폴리오로도 쓴다.

## 먼저 읽을 것

`docs/planning/`은 git에 올리지 않는 로컬 폴더다. 검색에 안 나오면 경로로 직접 연다.

1. `docs/planning/HANDOFF.md`: 지금 상태, 다음 할 일, 이미 정한 것
2. `docs/planning/2_목표명세.md`: 만들 기능. 항목마다 ID가 있다(AUTH, CAL, ATT, MED, CMN)
3. `docs/planning/1_현재명세와_정책.md`: 정책(POL)과 기존 앱의 결함 후보(BUG)
4. `docs/wireframe/index.html`: 화면 그림 243개. 색, 문구, 배치의 기준

기획과 코드가 다르면 목표 명세와 와이어프레임을 따른다. 둘이 서로 다르면 사용자에게 묻는다.

## 사용자와 일하는 방식

- 한국어 존댓말로 짧고 쉽게 답한다. 확인하지 않은 것은 추정이라고 밝힌다.
- 페이지마다 이 순서를 지킨다: ① 지금 코드 설명 → ② 수정 계획 설명 → ③ 사용자가 OK하면 수정.
- 커밋과 push는 사용자가 요청할 때만 한다. 작업 브랜치는 `feature/jesus-light`이고 `main`은 건드리지 않는다.
- 기획을 바꾸면 정책, 목표 명세, 와이어프레임도 함께 고친다.
- 태블릿과 폴더블은 보류 중이다. 테스트 케이스 문서 작성도 사용자가 말하기 전에는 권하지 않는다.

## 폴더 구조

앱 코드는 `jesus_light_calendar_app/`에 있다. 화면의 모양과 기능을 나눈다.

| 위치 | 내용 |
| --- | --- |
| `lib/design/*_page_design.dart` | 화면의 모양. Firebase를 직접 부르지 않는다 |
| `lib/design/widgets/` | 여러 화면이 함께 쓰는 모양 |
| `lib/design/theme_design.dart` | 앱 전체의 색. 색은 여기 `AppColors`에만 적는다 |
| `lib/function/*_page_function.dart` | 화면의 기능과 판단. 위젯을 만들지 않는다 |
| `lib/function/auth_service.dart` | Firebase 로그인 |
| `lib/features/` | 아직 나누지 않은 예전 코드(캘린더, 출석부, 음원, 영상). 차례가 되면 위 구조로 옮긴다 |
| `test/function/`, `test/design/` | 기능과 화면 테스트 |

새 페이지를 나눌 때는 `login_page_design.dart`와 `login_page_function.dart`를 본보기로 쓴다.
기능 클래스는 서비스를 생성자로 받아, 테스트에서 가짜(`test/fake_auth_service.dart`)로 바꿀 수 있게 한다.

## 화면 규칙

- 색은 와이어프레임의 흰색, 회색, 검은색만 쓴다. 포인트 색은 아직 정하지 않았다. 보라색은 쓰지 않는다.
- 입력이 틀리면 그 칸 아래에 빨간 글씨, 동작이 실패하면 토스트, 불러오지 못하면 안내와 "다시 시도" 버튼을 보여준다.
- 화면에는 "관리자"가 아니라 "교사"라고 쓴다. 코드의 역할 값은 `admin`이다.

## 바꾸면 안 되는 것

- 안드로이드 앱 ID와 namespace(`com.jesusworship.jesus_worship_calendar_app`), 아이폰 번들 ID, Firebase 프로젝트 이름, 서명 키 이름과 환경 변수. 예전 이름이 남아 있는 것이 맞다.
- 코드는 **실제로 쓰는 Firebase**에 연결돼 있다. 규칙이나 함수를 배포하지 않고, 데이터를 쓰거나 지우는 시험도 하지 않는다.
- `docs/planning/`을 커밋하지 않는다. 저장소가 공개 상태다. 비밀번호와 키도 코드나 문서에 적지 않는다.
- `privacy-policy.html`은 앱의 처리방침 링크가 연결된 파일이라 옮기거나 지우지 않는다.

## 명령

`jesus_light_calendar_app/`에서 실행한다. Flutter가 PATH에 없으면 `C:\Flutter\flutter_windows_3.24.3-stable\flutter\bin`에 있다.

```powershell
flutter pub get
flutter analyze
flutter test
flutter build apk --debug --target-platform android-arm64
```

테스트 이름에는 명세 ID를 붙인다. 예: `AUTH-06 짧으면 새 비밀번호 칸만 빨갛다`
