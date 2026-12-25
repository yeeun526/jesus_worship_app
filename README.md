# 📅 jesus light: 일정 관리 캘린더 앱
율동 팀을 위한 **일정 및 출석 관리 앱** 
이 앱을 통해 카톡으로 번거롭게 일정을 공유해야 했던 문제,  
또한 일정이 모두에게 전달되지 않아 생겼던 착오 및 각종 자료 정리를 위해 제작

## ✨ 주요 기능
- 📆 **행사 및 공연 일정 캘린더**  
- 👥 **출석 관리 페이지**  
- 🎥 **영상 / 음원 자료 관리**  

개발 환경 설정과 실행·테스트 방법은 [앱 README](jesus_light_calendar_app/README.md)를 참고하세요.
  
## 📷 화면 (와이어프레임)
새로 만드는 앱의 화면입니다. 휴대폰에는 **예빛**이라는 이름으로 나옵니다. 교사 화면 162개와 학생 화면 81개를 앱을 쓰는 순서대로 놓았습니다.
파란 점선은 새로 만들거나 바꿀 부분이고, 이름과 자료는 모두 예시입니다.

**전체 보기:** [docs/wireframe/index.html](docs/wireframe/index.html)을 내려받아 브라우저로 열어 주세요. GitHub에서는 화면 대신 코드가 보입니다.

| 로그인 | 캘린더 | 출석부 | 음원 |
| --- | --- | --- | --- |
| <img src="docs/wireframe/images/login.png" width="200" alt="로그인 화면"/> | <img src="docs/wireframe/images/calendar.png" width="200" alt="캘린더 화면"/> | <img src="docs/wireframe/images/attendance.png" width="200" alt="출석부 화면"/> | <img src="docs/wireframe/images/audio.png" width="200" alt="음원 재생 화면"/> |

| 연습 영상 (교사) | 보관함 (교사) | 영상 재생 (학생) |
| --- | --- | --- |
| <img src="docs/wireframe/images/practice_video.png" width="200" alt="연습 영상 목록"/> | <img src="docs/wireframe/images/archive.png" width="200" alt="보관함"/> | <img src="docs/wireframe/images/student_video.png" width="200" alt="학생의 영상 재생 화면"/> |

## 📝 개발 및 테스트 기록
- 2025-09-11: app-debug.apk 생성, 갤럭시에서 실행 확인
- 기능 테스트: 로그인/캘린더/출석/자료 확인 정상 동작
- 발견 이슈: 음원 실행 시 딜레이 발생, 동영상 업로드 안 됨, 홈화면에서 뒤로가기 버튼 생성됨
- 추가 기록: debug APK 실행 불가

