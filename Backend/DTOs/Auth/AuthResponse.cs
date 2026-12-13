
using System;

namespace ReVive.DTOs.Auth;

public sealed record AuthResponse(
    string Token,
    DateTime ExpiresAt,
    AuthUserResponse User);

public sealed record AuthUserResponse(
    Guid Id,
    string FullName,
    string Email);
