
using System;
using System.Security.Claims;
using System.Text;
using Microsoft.Extensions.Options;
using Microsoft.IdentityModel.JsonWebTokens;
using Microsoft.IdentityModel.Tokens;
using ReVive.Common.Time;
using ReVive.Configuration;
using ReVive.Entities;

namespace ReVive.Services;

public sealed class TokenService : ITokenService
{
    private readonly JwtSettings _jwt;
    private readonly IClock _clock;
    private readonly SigningCredentials _credentials;
    private readonly JsonWebTokenHandler _handler = new();

    public TokenService(IOptions<JwtSettings> options, IClock clock)
    {
        _jwt = options.Value;
        _clock = clock;

        _credentials = new SigningCredentials(
            new SymmetricSecurityKey(
                Encoding.UTF8.GetBytes(_jwt.SigningKey)),
            SecurityAlgorithms.HmacSha256);
    }

    public TokenResult CreateToken(User user)
    {
        var now = _clock.UtcNow;
        var expires = now.AddHours(_jwt.AccessTokenLifetimeHours);

        var descriptor = new SecurityTokenDescriptor
        {
            Subject = new ClaimsIdentity(new[]
            {
                new Claim(JwtRegisteredClaimNames.Sub, user.Id.ToString()),
                new Claim(JwtRegisteredClaimNames.Jti, Guid.NewGuid().ToString())
            }),
            Issuer = _jwt.Issuer,
            Audience = _jwt.Audience,
            NotBefore = now,
            IssuedAt = now,
            Expires = expires,
            SigningCredentials = _credentials
        };

        return new TokenResult(
            _handler.CreateToken(descriptor), expires);
    }
}
