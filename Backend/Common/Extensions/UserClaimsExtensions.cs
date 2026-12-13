
using System;
using System.Security.Claims;
using Microsoft.IdentityModel.JsonWebTokens;
using ReVive.Common.Errors;

namespace ReVive.Common.Extensions;

public static class UserClaimsExtensions
{
    public static Guid GetUserId(this ClaimsPrincipal principal)
    {
        var value = principal.FindFirst(JwtRegisteredClaimNames.Sub)?.Value
                    ?? principal.FindFirst(ClaimTypes.NameIdentifier)?.Value;

        return Guid.TryParse(value, out var id)
            ? id
            : throw ApiException.Unauthorized();
    }
}
