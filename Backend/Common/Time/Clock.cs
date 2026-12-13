namespace ReVive.Common.Time;

public interface IClock
{
    DateTime UtcNow { get; }
}

public sealed class UtcClock : IClock
{
    public DateTime UtcNow => DateTime.UtcNow;
}
