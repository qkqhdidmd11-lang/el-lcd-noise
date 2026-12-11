# EL LCD 노이즈 플레이어

EL LCD 감성과 노이즈 사운드를 재생하는 Flutter 앱 프로젝트입니다.

## 프로젝트 구조

- `lib/`: 앱 소스 코드
- `assets/sounds/`: 노이즈 재생용 사운드 에셋
- `pubspec.yaml`: 패키지 의존성 및 에셋 경로 설정
- `SETUP.md`: 초기 환경 설정 및 실행 안내

## 사운드 파일 구성

`assets/sounds/` 폴더에 재생할 오디오 파일들을 배치하고, `pubspec.yaml`의 `flutter.assets` 항목에 경로가 등록되어 있는지 확인합니다.

- 예: `assets/sounds/example_noise.wav` (실제 파일명과 설명으로 수정해 주세요)

## 실행 및 빌드 방법

1. 저장소를 내려받습니다.
2. 터미널에서 프로젝트 루트 폴더로 이동한 뒤 의존성을 설치합니다.
   ```
   flutter pub get
   flutter run
   flutter build apk
   ```
