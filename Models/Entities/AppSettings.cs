namespace EduTrack.Models.Entities;

public class AppSettings
{
    public int Id { get; set; }
    public string SettingKey { get; set; } = string.Empty;
    public string SettingValue { get; set; } = string.Empty;
    public DateTime UpdatedAt { get; set; } = DateTime.UtcNow;
    public int? UpdatedBy { get; set; }
}

public class ThemeSettings
{
    public string PrimaryColor { get; set; } = "#4f46e5";
    public string SecondaryColor { get; set; } = "#0ea5e9";
    public string ThemeMode { get; set; } = "light"; // light, dark
    public string SidebarStyle { get; set; } = "default";
}
