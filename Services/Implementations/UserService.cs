using Dapper;
using EduTrack.Data;
using EduTrack.Infrastructure.Security;
using EduTrack.Models.Entities;
using EduTrack.Models.ViewModels;
using EduTrack.Services.Interfaces;
using Microsoft.Extensions.Options;
using System.Data;

namespace EduTrack.Services.Implementations;

public class UserService : IUserService
{
    private readonly IDbContext _dbContext;
    private readonly IJwtTokenService _jwtTokenService;
    private readonly IPasswordHasher _passwordHasher;
    private readonly JwtSettings _jwtSettings;
    private readonly ILogger<UserService> _logger;

    public UserService(
        IDbContext dbContext,
        IJwtTokenService jwtTokenService,
        IPasswordHasher passwordHasher,
        IOptions<JwtSettings> jwtSettings,
        ILogger<UserService> logger)
    {
        _dbContext = dbContext;
        _jwtTokenService = jwtTokenService;
        _passwordHasher = passwordHasher;
        _jwtSettings = jwtSettings.Value;
        _logger = logger;
    }

    public async Task<AuthResponse> RegisterAsync(RegisterViewModel model)
    {
        try
        {
            using var connection = _dbContext.CreateConnection();

            // Check if user already exists
            var existingUser = await connection.QueryFirstOrDefaultAsync<User>(
                "sp_GetUserByEmail",
                new { Email = model.Email },
                commandType: CommandType.StoredProcedure);

            if (existingUser != null)
            {
                return new AuthResponse
                {
                    Success = false,
                    Message = "User with this email already exists"
                };
            }

            // Hash password
            var passwordHash = _passwordHasher.HashPassword(model.Password);

            // Create user
            var parameters = new DynamicParameters();
            parameters.Add("@Username", model.Username);
            parameters.Add("@Email", model.Email);
            parameters.Add("@PasswordHash", passwordHash);
            parameters.Add("@FirstName", model.FirstName);
            parameters.Add("@LastName", model.LastName);
            parameters.Add("@Role", "User");
            parameters.Add("@NewId", dbType: DbType.Int32, direction: ParameterDirection.Output);

            await connection.ExecuteAsync(
                "sp_CreateUser",
                parameters,
                commandType: CommandType.StoredProcedure);

            var newUserId = parameters.Get<int>("@NewId");

            var user = await GetByIdAsync(newUserId);
            if (user == null)
            {
                return new AuthResponse
                {
                    Success = false,
                    Message = "Failed to create user"
                };
            }

            // Generate tokens
            var accessToken = _jwtTokenService.GenerateAccessToken(user);
            var refreshToken = _jwtTokenService.GenerateRefreshToken();

            // Save refresh token
            await UpdateRefreshTokenAsync(user.Id, refreshToken);

            _logger.LogInformation("User {Email} registered successfully", model.Email);

            return new AuthResponse
            {
                Success = true,
                Message = "Registration successful",
                Token = accessToken,
                RefreshToken = refreshToken,
                User = MapToUserDto(user)
            };
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Error during registration for {Email}", model.Email);
            return new AuthResponse
            {
                Success = false,
                Message = "An error occurred during registration"
            };
        }
    }

    public async Task<AuthResponse> LoginAsync(LoginViewModel model)
    {
        try
        {
            using var connection = _dbContext.CreateConnection();

            var user = await connection.QueryFirstOrDefaultAsync<User>(
                "sp_GetUserByEmail",
                new { Email = model.Email },
                commandType: CommandType.StoredProcedure);

            if (user == null || !_passwordHasher.VerifyPassword(model.Password, user.PasswordHash))
            {
                return new AuthResponse
                {
                    Success = false,
                    Message = "Invalid email or password"
                };
            }

            if (!user.IsActive)
            {
                return new AuthResponse
                {
                    Success = false,
                    Message = "Account is deactivated"
                };
            }

            // Generate tokens
            var accessToken = _jwtTokenService.GenerateAccessToken(user);
            var refreshToken = _jwtTokenService.GenerateRefreshToken();

            // Save refresh token
            await UpdateRefreshTokenAsync(user.Id, refreshToken);

            _logger.LogInformation("User {Email} logged in successfully", model.Email);

            return new AuthResponse
            {
                Success = true,
                Message = "Login successful",
                Token = accessToken,
                RefreshToken = refreshToken,
                User = MapToUserDto(user)
            };
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Error during login for {Email}", model.Email);
            return new AuthResponse
            {
                Success = false,
                Message = "An error occurred during login"
            };
        }
    }

    public async Task<AuthResponse> RefreshTokenAsync(RefreshTokenRequest request)
    {
        try
        {
            var principal = _jwtTokenService.GetPrincipalFromExpiredToken(request.Token);
            if (principal == null)
            {
                return new AuthResponse
                {
                    Success = false,
                    Message = "Invalid token"
                };
            }

            var userIdClaim = principal.FindFirst(System.Security.Claims.ClaimTypes.NameIdentifier)?.Value;
            if (!int.TryParse(userIdClaim, out var userId))
            {
                return new AuthResponse
                {
                    Success = false,
                    Message = "Invalid token"
                };
            }

            var user = await GetByIdAsync(userId);
            if (user == null || user.RefreshToken != request.RefreshToken || user.RefreshTokenExpiryTime <= DateTime.UtcNow)
            {
                return new AuthResponse
                {
                    Success = false,
                    Message = "Invalid or expired refresh token"
                };
            }

            var newAccessToken = _jwtTokenService.GenerateAccessToken(user);
            var newRefreshToken = _jwtTokenService.GenerateRefreshToken();

            await UpdateRefreshTokenAsync(user.Id, newRefreshToken);

            return new AuthResponse
            {
                Success = true,
                Message = "Token refreshed successfully",
                Token = newAccessToken,
                RefreshToken = newRefreshToken,
                User = MapToUserDto(user)
            };
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Error during token refresh");
            return new AuthResponse
            {
                Success = false,
                Message = "An error occurred during token refresh"
            };
        }
    }

    public async Task<User?> GetByIdAsync(int id)
    {
        using var connection = _dbContext.CreateConnection();
        return await connection.QueryFirstOrDefaultAsync<User>(
            "sp_GetUserById",
            new { Id = id },
            commandType: CommandType.StoredProcedure);
    }

    public async Task<User?> GetByEmailAsync(string email)
    {
        using var connection = _dbContext.CreateConnection();
        return await connection.QueryFirstOrDefaultAsync<User>(
            "sp_GetUserByEmail",
            new { Email = email },
            commandType: CommandType.StoredProcedure);
    }

    public async Task<bool> RevokeTokenAsync(int userId)
    {
        try
        {
            using var connection = _dbContext.CreateConnection();
            await connection.ExecuteAsync(
                "sp_RevokeRefreshToken",
                new { UserId = userId },
                commandType: CommandType.StoredProcedure);
            return true;
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Error revoking token for user {UserId}", userId);
            return false;
        }
    }

    private async Task UpdateRefreshTokenAsync(int userId, string refreshToken)
    {
        using var connection = _dbContext.CreateConnection();
        var expiryTime = DateTime.UtcNow.AddDays(_jwtSettings.RefreshTokenExpirationInDays);

        await connection.ExecuteAsync(
            "sp_UpdateRefreshToken",
            new { UserId = userId, RefreshToken = refreshToken, RefreshTokenExpiryTime = expiryTime },
            commandType: CommandType.StoredProcedure);
    }

    private static UserDto MapToUserDto(User user)
    {
        return new UserDto
        {
            Id = user.Id,
            Username = user.Username,
            Email = user.Email,
            FirstName = user.FirstName,
            LastName = user.LastName,
            Role = user.Role
        };
    }
}
