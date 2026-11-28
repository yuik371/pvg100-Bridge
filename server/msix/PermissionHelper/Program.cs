using System.Diagnostics;
using System.Drawing;
using System.Windows.Forms;
using Windows.UI.Notifications.Management;

namespace PVG100Bridge.PermissionHelper;

internal static class Program
{
    [STAThread]
    private static void Main()
    {
        ApplicationConfiguration.Initialize();
        Application.Run(new PermissionForm());
    }
}

internal sealed class PermissionForm : Form
{
    private readonly Label _status;
    private readonly Button _requestButton;
    private readonly Button _settingsButton;

    public PermissionForm()
    {
        Text = "PVG100 Bridge - Windows 알림 접근 권한";
        StartPosition = FormStartPosition.CenterScreen;
        ClientSize = new Size(520, 230);
        FormBorderStyle = FormBorderStyle.FixedDialog;
        MaximizeBox = false;

        var description = new Label
        {
            Text = "PC 카카오톡 알림을 Palm PVG100으로 전달하려면 Windows 알림 접근 권한이 필요합니다.",
            AutoSize = false,
            Location = new Point(20, 20),
            Size = new Size(480, 55)
        };

        _status = new Label
        {
            Text = "아래 버튼을 눌러 Windows 권한 요청을 진행하세요.",
            AutoSize = false,
            Location = new Point(20, 85),
            Size = new Size(480, 45)
        };

        _requestButton = new Button
        {
            Text = "알림 접근 권한 요청",
            Location = new Point(20, 150),
            Size = new Size(220, 38)
        };
        _requestButton.Click += RequestAccessClicked;

        _settingsButton = new Button
        {
            Text = "Windows 알림 설정 열기",
            Location = new Point(260, 150),
            Size = new Size(220, 38)
        };
        _settingsButton.Click += (_, _) => OpenNotificationSettings();

        Controls.AddRange([description, _status, _requestButton, _settingsButton]);
    }

    private async void RequestAccessClicked(object? sender, EventArgs e)
    {
        _requestButton.Enabled = false;
        _status.Text = "Windows 권한 응답을 기다리는 중입니다...";
        try
        {
            // This call is intentionally made from the WinForms UI thread.
            var listener = UserNotificationListener.Current;
            var access = await listener.RequestAccessAsync();
            _status.Text = $"권한 상태: {access}";
            if (access == UserNotificationListenerAccessStatus.Allowed)
            {
                MessageBox.Show(
                    this,
                    "알림 접근이 허용되었습니다. PVG100 Bridge 서버를 다시 실행하세요.",
                    "권한 허용 완료",
                    MessageBoxButtons.OK,
                    MessageBoxIcon.Information);
            }
            else if (access == UserNotificationListenerAccessStatus.Denied)
            {
                _status.Text += " - Windows 설정에서 직접 허용해야 합니다.";
            }
        }
        catch (Exception ex)
        {
            _status.Text = $"권한 요청 실패: {ex.Message}";
        }
        finally
        {
            _requestButton.Enabled = true;
        }
    }

    private void OpenNotificationSettings()
    {
        try
        {
            Process.Start(new ProcessStartInfo("ms-settings:notifications") { UseShellExecute = true });
        }
        catch (Exception ex)
        {
            _status.Text = $"설정 앱을 열지 못했습니다: {ex.Message}";
        }
    }
}
