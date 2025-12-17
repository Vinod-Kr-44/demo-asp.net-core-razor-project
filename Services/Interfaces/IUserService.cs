using EduTrack.Models.Entities;
using EduTrack.Models.ViewModels;

namespace EduTrack.Services.Interfaces;

public interface IUserService
{
    Task<AuthResponse> RegisterAsync(RegisterViewModel model);
    Task<AuthResponse> LoginAsync(LoginViewModel model);
    Task<AuthResponse> RefreshTokenAsync(RefreshTokenRequest request);
    Task<User?> GetByIdAsync(int id);
    Task<User?> GetByEmailAsync(string email);
    Task<bool> RevokeTokenAsync(int userId);
}
