
using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;

namespace ReVive.Common.Extensions;

public static class DbUpdateExceptionExtensions
{
    public static bool IsUniqueConstraintViolation(
        this DbUpdateException exception)
        => exception.InnerException is SqlException
        {
            Number: 2601 or 2627
        };
}
