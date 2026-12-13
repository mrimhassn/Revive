
using ReVive.Entities;

namespace ReVive.Services;

public sealed record TokenResult(string Token, DateTime ExpiresAtUtc);

public interface ITokenService
{
    TokenResult CreateToken(User user);
}
