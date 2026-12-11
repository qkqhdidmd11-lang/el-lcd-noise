# EL LCD 노이즈 플레이어 - Flutter 1단계 프로토타입

## 1. 프로젝트 만들기
```bash
cd el_lcd_noise
flutter create . --platforms=android,ios   # android/, ios/ 폴더 생성 (lib/, pubspec.yaml 은 유지됨)
rm test/widget_test.dart                   # 기본 테스트 파일은 이 앱과 맞지 않아 삭제
flutter pub get
```

## 2. Android 설정 (백그라운드 재생 필수)
`android/app/src/main/AndroidManifest.xml`

```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:tools="http://schemas.android.com/tools">
    <uses-permission android:name="android.permission.WAKE_LOCK"/>
    <uses-permission android:name="android.permission.FOREGROUND_SERVICE"/>
    <uses-permission android:name="android.permission.FOREGROUND_SERVICE_MEDIA_PLAYBACK"/>
    <uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>

    <application ...>
        <!-- 기존 activity 의 android:name 은 그대로 두고, 아래 MainActivity.kt 만 바꾼다 -->

        <service android:name="com.ryanheise.audioservice.AudioService"
            android:foregroundServiceType="mediaPlayback"
            android:exported="true" tools:ignore="Instantiatable">
            <intent-filter>
                <action android:name="android.media.browse.MediaBrowserService"/>
            </intent-filter>
        </service>
        <receiver android:name="com.ryanheise.audioservice.MediaButtonReceiver"
            android:exported="true" tools:ignore="Instantiatable">
            <intent-filter>
                <action android:name="android.intent.action.MEDIA_BUTTON"/>
            </intent-filter>
        </receiver>
    </application>
</manifest>
```

`android/app/src/main/kotlin/.../MainActivity.kt`

```kotlin
import com.ryanheise.audioservice.AudioServiceActivity
class MainActivity : AudioServiceActivity()
```
(패키지 선언 줄은 기존 것을 그대로 둡니다.)

## 3. iOS 설정
`ios/Runner/Info.plist` 에 추가:
```xml
<key>UIBackgroundModes</key>
<array><string>audio</string></array>
```

## 4. 실행
```bash
flutter run                  # 연결된 폰에서 디버그 실행 (타이머 시트에 'TEST 70초' 버튼이 보여요)
flutter build apk --release  # APK
```

## 5. 폰에서 확인할 것
- 안드로이드 13 이상은 처음 실행 시 **알림 허용**을 해야 잠금화면/알림창 컨트롤이 보여요.
- 삼성 One UI: 설정 > 배터리 > 백그라운드 사용 제한에서 이 앱을 **제한 없음**으로 두면 화면이 꺼진 뒤에도 소리와 수면 타이머가 안정적으로 유지돼요.
- 수면 타이머가 끝나면 소리 정지 후 안드로이드는 앱이 종료되고, iOS는 POWER OFF 화면만 남아요.

## 6. 자연음(CC0 음원) 꽂는 법
1. 심리스 루프로 편집한 파일(mp3/ogg/wav)을 `assets/sounds/` 에 넣어요.
2. `assets/sounds/manifest.json` 에 한 줄 추가해요.
```json
[
  {"id": "rain_01", "name": "RAIN", "asset": "assets/sounds/rain_01.ogg",
   "credit": "CC0, freesound.org/people/○○○"}
]
```
3. 앱을 다시 실행하면 MIXER 화면에 슬라이더가 자동으로 생겨요. `credit` 문구는 슬라이더 아래에 표시돼요(나중에 라이선스 페이지의 재료가 돼요).
- 코드로 직접 추가하려면 `lib/audio/sound_track.dart` 의 `SoundTrack` 을 구현하면 돼요.
- 임시 합성음 RAIN/FIRE/COUNTRY 는 실제 음원을 넣은 뒤 `SoundRegistry` 에서 지워도 돼요.

## 구조
```
lib/audio/noise_synth.dart    노이즈·임시 자연음 합성, 심리스 루프 WAV
lib/audio/sound_track.dart    SoundTrack(소리 1개) + 레지스트리 + manifest 로더
lib/audio/mixer_engine.dart   트랙별 플레이어/볼륨, 최대 4개, 수면 타이머·페이드아웃·종료
lib/audio/mixer_handler.dart  audio_service 연결: 잠금화면 컨트롤, 백그라운드, 앱 종료
lib/ui/                       LCD 플레이어, 도트 EQ, 마키, 타이머 시트, 믹서 화면, 스킨
```

## 알려진 한계 (1단계)
- 이퀄라이저는 볼륨에 맞춰 움직이는 연출이에요. 실제 주파수 분석은 아니에요.
- 배터리 아이콘은 4칸 고정이에요. 실제 배터리 연동은 다음 단계예요.
- 스킨 보관함, 설정, 광고, 인앱결제, 프리셋 저장은 아직 없어요.
