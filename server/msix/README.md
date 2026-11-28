# Windows 알림 리스너 패키징 요구사항

`UserNotificationListener`는 임의의 비패키지 Python 콘솔 앱에서 권한만으로 바로 사용할 수 있는 API가 아닙니다. Windows 앱 패키지의 manifest에 `userNotificationListener` capability가 선언되어야 하고, 사용자가 Windows에서 해당 앱의 알림 접근을 허용해야 합니다.

이 폴더의 `Package.appxmanifest`는 그 capability를 선언하는 MSIX manifest 템플릿입니다. 실제 패키지를 만들 때는 다음이 필요합니다.

1. `server` 폴더를 Windows 10/11 PC에 복사합니다.
2. Python 3.11 이상(x64 권장)을 설치하고 `setup_windows.bat`을 실행합니다.
3. .NET 8 SDK와 Windows 10/11 SDK를 설치합니다. `.env`와 `serviceAccountKey.json`을 준비한 다음, 아래 명령으로 런타임 설정을 현재 사용자 프로필에 복사합니다.

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\msix\prepare_msix_config.ps1
   ```

4. `msix` 폴더의 `build_msix.ps1`을 실행합니다. 스크립트는 PyInstaller로 `PVG100Bridge.exe`를 만들고, .NET WinForms 기반 `PermissionHelper.exe`를 빌드한 다음 Windows SDK의 `MakeAppx.exe`/`signtool.exe`를 찾아 테스트 인증서로 MSIX를 서명합니다. 권한 보조 앱은 UI 스레드에서 `RequestAccessAsync`를 호출합니다.

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\msix\build_msix.ps1 -Install
   ```

5. PyInstaller에서 WinRT 모듈을 찾지 못하거나 패키지 실행 후 `ImportError`가 발생하면 PyInstaller의 hidden-import / collect-submodules 구성을 해당 Windows/PyWinRT 환경에 맞게 조정해야 합니다.
6. Windows 설정에서 **개인 정보 및 보안 → 알림** 또는 **앱 알림 접근 관련 설정**을 열어 PVG100 Bridge의 알림 접근을 허용합니다. Windows 빌드별 설정 화면 이름은 다를 수 있습니다.
7. 패키지로 실행된 프로세스가 현재 로그인한 데스크톱 세션에서 동작하는지 확인합니다. 패키지된 실행 파일은 `.env`와 서비스 계정 키를 `%LOCALAPPDATA%\PVG100Bridge`에서 읽습니다.

중요:

- 이 manifest는 패키징 원본 템플릿입니다. `build_msix.ps1`가 테스트 인증서를 생성해 서명하지만, 배포용으로는 신뢰할 수 있는 코드 서명 인증서를 사용하세요.
- Microsoft 문서는 알림 접근 capability와 사용자 승인 절차를 요구하며, `RequestAccessAsync`는 UI 스레드에서 호출해야 한다고 명시합니다. 이 프로젝트는 별도 WinForms `PermissionHelper.exe`를 같은 MSIX에 포함하고, 권한이 없으면 이 보조 앱을 실행해 사용자가 허용하도록 구성했습니다. 권한을 허용하지 않으면 알림 수집은 시작되지 않습니다.
- Python 서버를 Windows 서비스(Session 0)로 설치하지 마세요. pywinauto로 카카오톡 창을 제어하려면 로그인 사용자의 실제 데스크톱 세션이 필요합니다.
- Windows 10/11의 알림 표시 설정, 카카오톡 버전, PC 알림 미리보기 설정에 따라 토스트 본문 구조가 달라질 수 있습니다. `KAKAO_APP_NAME_MATCH` 값과 파서 결과를 실제 알림으로 확인해야 합니다.
