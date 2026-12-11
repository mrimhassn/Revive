
using ReVive.DTOs.Assessment;

namespace ReVive.Services;

public interface IAssessmentService
{
    Task<AssessmentResponse> CreateAsync(
        Guid userId,
        CreateAssessmentRequest request,
        CancellationToken cancellationToken = default);
}
