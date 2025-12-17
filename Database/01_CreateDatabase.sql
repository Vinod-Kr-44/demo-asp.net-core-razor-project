-- Create Database Script for EduTrack
-- Run this script in SQL Server Management Studio

-- Create Database
IF NOT EXISTS (SELECT name FROM sys.databases WHERE name = N'EduTrackDB')
BEGIN
    CREATE DATABASE EduTrackDB;
END
GO

USE EduTrackDB;
GO

-- Create Users Table
IF NOT EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[Users]') AND type in (N'U'))
BEGIN
    CREATE TABLE [dbo].[Users] (
        [Id] INT IDENTITY(1,1) PRIMARY KEY,
        [Username] NVARCHAR(50) NOT NULL UNIQUE,
        [Email] NVARCHAR(255) NOT NULL UNIQUE,
        [PasswordHash] NVARCHAR(500) NOT NULL,
        [FirstName] NVARCHAR(50) NOT NULL,
        [LastName] NVARCHAR(50) NOT NULL,
        [Role] NVARCHAR(20) NOT NULL DEFAULT 'User',
        [IsActive] BIT NOT NULL DEFAULT 1,
        [CreatedAt] DATETIME2 NOT NULL DEFAULT GETUTCDATE(),
        [UpdatedAt] DATETIME2 NULL,
        [RefreshToken] NVARCHAR(500) NULL,
        [RefreshTokenExpiryTime] DATETIME2 NULL
    );

    -- Create indexes
    CREATE NONCLUSTERED INDEX [IX_Users_Email] ON [dbo].[Users] ([Email]);
    CREATE NONCLUSTERED INDEX [IX_Users_Username] ON [dbo].[Users] ([Username]);
END
GO

PRINT 'Database and Users table created successfully!';
GO

-- Create AppSettings Table for Theme and other settings
IF NOT EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[AppSettings]') AND type in (N'U'))
BEGIN
    CREATE TABLE [dbo].[AppSettings] (
        [Id] INT IDENTITY(1,1) PRIMARY KEY,
        [SettingKey] NVARCHAR(100) NOT NULL UNIQUE,
        [SettingValue] NVARCHAR(MAX) NOT NULL,
        [UpdatedAt] DATETIME2 NOT NULL DEFAULT GETUTCDATE(),
        [UpdatedBy] INT NULL FOREIGN KEY REFERENCES [dbo].[Users](Id)
    );

    -- Insert default theme settings
    INSERT INTO [dbo].[AppSettings] (SettingKey, SettingValue)
    VALUES ('Theme', '{"PrimaryColor":"#4f46e5","SecondaryColor":"#0ea5e9","ThemeMode":"light","SidebarStyle":"default"}');
END
GO
