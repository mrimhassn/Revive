using Microsoft.OpenApi;
using System.Text.Json;
using Microsoft.EntityFrameworkCore;
using ReVive.Common.Errors;
using ReVive.Common.Json;
using ReVive.Data;
using ReVive.Infrastructure;

var builder = WebApplication.CreateBuilder(args);

builder.Services.AddDbContext<ReViveDbContext>(options =>
    options.UseSqlServer(
        builder.Configuration.GetConnectionString("DefaultConnection")));

builder.Services
    .AddControllers()
    .AddJsonOptions(options =>
    {
        options.AllowInputFormatterExceptionMessages = false;

        options.JsonSerializerOptions.PropertyNamingPolicy =
            JsonNamingPolicy.SnakeCaseLower;

        options.JsonSerializerOptions.Converters.Add(
            new UtcDateTimeJsonConverter());
    })
    .ConfigureApiBehaviorOptions(options =>
        options.InvalidModelStateResponseFactory =
            ValidationProblemResponseFactory.Create);

builder.Services.AddReViveErrorHandling();
builder.Services.AddReViveAuthentication(builder.Configuration);
builder.Services.AddReViveServices();

builder.Services.AddReViveMl(builder.Configuration);

builder.Services.AddEndpointsApiExplorer();


builder.Services.AddSwaggerGen(options =>
{
    options.AddSecurityDefinition("Bearer", new OpenApiSecurityScheme
    {
        Name = "Authorization",
        Description = "Enter your JWT token.",
        Type = SecuritySchemeType.Http,
        Scheme = "bearer",
        BearerFormat = "JWT"
    });

    options.AddSecurityRequirement(document =>
        new OpenApiSecurityRequirement
        {
            [new OpenApiSecuritySchemeReference("Bearer", document)] = []
        });
});

var app = builder.Build();

app.UseExceptionHandler();
app.UseStatusCodePages();

if (app.Environment.IsDevelopment())
{
    app.UseSwagger();
    app.UseSwaggerUI();
}

if (!app.Environment.IsDevelopment())
{
    app.UseHttpsRedirection();
}

app.UseAuthentication();
app.UseAuthorization();

app.MapControllers();

app.Run();
