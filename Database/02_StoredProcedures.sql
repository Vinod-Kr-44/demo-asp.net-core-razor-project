-- Stored Procedures for EduTrack
-- Run this script after creating the database and tables

USE EduTrackDB;
GO

-- =============================================
-- Stored Procedure: sp_CreateUser
-- Description: Creates a new user in the system
-- =============================================
IF EXISTS (SELECT * FROM sys.objects WHERE type = 'P' AND name = 'sp_CreateUser')
    DROP PROCEDURE sp_CreateUser;
GO

CREATE PROCEDURE [dbo].[sp_CreateUser]
    @Username NVARCHAR(50),
    @Email NVARCHAR(255),
    @PasswordHash NVARCHAR(500),
    @FirstName NVARCHAR(50),
    @LastName NVARCHAR(50),
    @Role NVARCHAR(20) = 'User',
    @NewId INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY
        INSERT INTO [dbo].[Users] (Username, Email, PasswordHash, FirstName, LastName, Role, IsActive, CreatedAt)
        VALUES (@Username, @Email, @PasswordHash, @FirstName, @LastName, @Role, 1, GETUTCDATE());

        SET @NewId = SCOPE_IDENTITY();
    END TRY
    BEGIN CATCH
        SET @NewId = 0;
        THROW;
    END CATCH
END
GO

-- =============================================
-- Stored Procedure: sp_GetUserById
-- Description: Gets a user by their ID
-- =============================================
IF EXISTS (SELECT * FROM sys.objects WHERE type = 'P' AND name = 'sp_GetUserById')
    DROP PROCEDURE sp_GetUserById;
GO

CREATE PROCEDURE [dbo].[sp_GetUserById]
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT Id, Username, Email, PasswordHash, FirstName, LastName, Role, IsActive,
           CreatedAt, UpdatedAt, RefreshToken, RefreshTokenExpiryTime
    FROM [dbo].[Users]
    WHERE Id = @Id;
END
GO

-- =============================================
-- Stored Procedure: sp_GetUserByEmail
-- Description: Gets a user by their email address
-- =============================================
IF EXISTS (SELECT * FROM sys.objects WHERE type = 'P' AND name = 'sp_GetUserByEmail')
    DROP PROCEDURE sp_GetUserByEmail;
GO

CREATE PROCEDURE [dbo].[sp_GetUserByEmail]
    @Email NVARCHAR(255)
AS
BEGIN
    SET NOCOUNT ON;

    SELECT Id, Username, Email, PasswordHash, FirstName, LastName, Role, IsActive,
           CreatedAt, UpdatedAt, RefreshToken, RefreshTokenExpiryTime
    FROM [dbo].[Users]
    WHERE Email = @Email;
END
GO

-- =============================================
-- Stored Procedure: sp_GetUserByUsername
-- Description: Gets a user by their username
-- =============================================
IF EXISTS (SELECT * FROM sys.objects WHERE type = 'P' AND name = 'sp_GetUserByUsername')
    DROP PROCEDURE sp_GetUserByUsername;
GO

CREATE PROCEDURE [dbo].[sp_GetUserByUsername]
    @Username NVARCHAR(50)
AS
BEGIN
    SET NOCOUNT ON;

    SELECT Id, Username, Email, PasswordHash, FirstName, LastName, Role, IsActive,
           CreatedAt, UpdatedAt, RefreshToken, RefreshTokenExpiryTime
    FROM [dbo].[Users]
    WHERE Username = @Username;
END
GO

-- =============================================
-- Stored Procedure: sp_UpdateUser
-- Description: Updates user information
-- =============================================
IF EXISTS (SELECT * FROM sys.objects WHERE type = 'P' AND name = 'sp_UpdateUser')
    DROP PROCEDURE sp_UpdateUser;
GO

CREATE PROCEDURE [dbo].[sp_UpdateUser]
    @Id INT,
    @Username NVARCHAR(50),
    @Email NVARCHAR(255),
    @FirstName NVARCHAR(50),
    @LastName NVARCHAR(50),
    @Role NVARCHAR(20),
    @IsActive BIT
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE [dbo].[Users]
    SET Username = @Username,
        Email = @Email,
        FirstName = @FirstName,
        LastName = @LastName,
        Role = @Role,
        IsActive = @IsActive,
        UpdatedAt = GETUTCDATE()
    WHERE Id = @Id;
END
GO

-- =============================================
-- Stored Procedure: sp_UpdatePassword
-- Description: Updates user password
-- =============================================
IF EXISTS (SELECT * FROM sys.objects WHERE type = 'P' AND name = 'sp_UpdatePassword')
    DROP PROCEDURE sp_UpdatePassword;
GO

CREATE PROCEDURE [dbo].[sp_UpdatePassword]
    @Id INT,
    @PasswordHash NVARCHAR(500)
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE [dbo].[Users]
    SET PasswordHash = @PasswordHash,
        UpdatedAt = GETUTCDATE()
    WHERE Id = @Id;
END
GO

-- =============================================
-- Stored Procedure: sp_UpdateRefreshToken
-- Description: Updates the refresh token for a user
-- =============================================
IF EXISTS (SELECT * FROM sys.objects WHERE type = 'P' AND name = 'sp_UpdateRefreshToken')
    DROP PROCEDURE sp_UpdateRefreshToken;
GO

CREATE PROCEDURE [dbo].[sp_UpdateRefreshToken]
    @UserId INT,
    @RefreshToken NVARCHAR(500),
    @RefreshTokenExpiryTime DATETIME2
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE [dbo].[Users]
    SET RefreshToken = @RefreshToken,
        RefreshTokenExpiryTime = @RefreshTokenExpiryTime,
        UpdatedAt = GETUTCDATE()
    WHERE Id = @UserId;
END
GO

-- =============================================
-- Stored Procedure: sp_RevokeRefreshToken
-- Description: Revokes the refresh token for a user
-- =============================================
IF EXISTS (SELECT * FROM sys.objects WHERE type = 'P' AND name = 'sp_RevokeRefreshToken')
    DROP PROCEDURE sp_RevokeRefreshToken;
GO

CREATE PROCEDURE [dbo].[sp_RevokeRefreshToken]
    @UserId INT
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE [dbo].[Users]
    SET RefreshToken = NULL,
        RefreshTokenExpiryTime = NULL,
        UpdatedAt = GETUTCDATE()
    WHERE Id = @UserId;
END
GO

-- =============================================
-- Stored Procedure: sp_DeleteUser
-- Description: Soft deletes a user (deactivates)
-- =============================================
IF EXISTS (SELECT * FROM sys.objects WHERE type = 'P' AND name = 'sp_DeleteUser')
    DROP PROCEDURE sp_DeleteUser;
GO

CREATE PROCEDURE [dbo].[sp_DeleteUser]
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE [dbo].[Users]
    SET IsActive = 0,
        UpdatedAt = GETUTCDATE()
    WHERE Id = @Id;
END
GO

-- =============================================
-- Stored Procedure: sp_GetAllUsers
-- Description: Gets all active users with pagination
-- =============================================
IF EXISTS (SELECT * FROM sys.objects WHERE type = 'P' AND name = 'sp_GetAllUsers')
    DROP PROCEDURE sp_GetAllUsers;
GO

CREATE PROCEDURE [dbo].[sp_GetAllUsers]
    @PageNumber INT = 1,
    @PageSize INT = 10,
    @SearchTerm NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @Offset INT = (@PageNumber - 1) * @PageSize;

    SELECT Id, Username, Email, FirstName, LastName, Role, IsActive, CreatedAt, UpdatedAt
    FROM [dbo].[Users]
    WHERE IsActive = 1
        AND (@SearchTerm IS NULL
            OR Username LIKE '%' + @SearchTerm + '%'
            OR Email LIKE '%' + @SearchTerm + '%'
            OR FirstName LIKE '%' + @SearchTerm + '%'
            OR LastName LIKE '%' + @SearchTerm + '%')
    ORDER BY CreatedAt DESC
    OFFSET @Offset ROWS
    FETCH NEXT @PageSize ROWS ONLY;

    -- Return total count
    SELECT COUNT(*) AS TotalCount
    FROM [dbo].[Users]
    WHERE IsActive = 1
        AND (@SearchTerm IS NULL
            OR Username LIKE '%' + @SearchTerm + '%'
            OR Email LIKE '%' + @SearchTerm + '%'
            OR FirstName LIKE '%' + @SearchTerm + '%'
            OR LastName LIKE '%' + @SearchTerm + '%');
END
GO

PRINT 'All stored procedures created successfully!';
GO
