
using System.Threading;
using System.Threading.Tasks;
using ReVive.DTOs.Auth;

namespace ReVive.Services;

public interface IAuthService
{
    Task<AuthResponse> RegisterAsync(
        RegisterRequest request,
        CancellationToken cancellationToken);

    Task<AuthResponse> LoginAsync(
        LoginRequest request,
        CancellationToken cancellationToken);
}
