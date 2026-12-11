using System.Text;
using DISA.Backend.Data;
using DISA.Backend.Hubs;
using DISA.Backend.Repositories;
using DISA.Backend.Services;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.EntityFrameworkCore;
using Microsoft.IdentityModel.Tokens;
using Microsoft.OpenApi.Models;

var builder = WebApplication.CreateBuilder(args);

// ==============================
// CONTROLLERS
// ==============================

builder.Services.AddControllers();

var flutterOrigins = builder.Configuration
    .GetSection("Cors:AllowedOrigins").Get<string[]>() ?? Array.Empty<string>();

builder.Services.AddCors(options => options.AddPolicy("Flutter", policy =>
    policy.WithOrigins(flutterOrigins)
        .WithMethods("GET", "POST", "PUT", "DELETE")
        .AllowAnyHeader()));

// ==============================
// DATABASE
// ==============================

builder.Services.AddDbContext<AppDbContext>(options =>
{
    options.UseSqlServer(
        builder.Configuration.GetConnectionString(
            "DefaultConnection"));
});

// ==============================
// REPOSITORIES
// ==============================

builder.Services.AddScoped<UserRepository>();

builder.Services.AddScoped<ItineraryRepository>();

builder.Services.AddScoped<GroupTripRepository>();

builder.Services.AddScoped<LocationRepository>();

// ==============================
// SERVICES
// ==============================

builder.Services.AddScoped<JwtService>();

builder.Services.AddScoped<AuthService>();

builder.Services.AddScoped<ItineraryService>();

builder.Services.AddScoped<GroupTripService>();

builder.Services.AddScoped<LocationService>();

builder.Services.AddSingleton<DistanceService>();

// ==============================
// JWT AUTHENTICATION
// ==============================

var jwtKey = builder.Configuration["Jwt:Key"]
    ?? throw new InvalidOperationException(
        "JWT Key is missing.");

builder.Services
    .AddAuthentication(JwtBearerDefaults.AuthenticationScheme)
    .AddJwtBearer(options =>
    {
        options.TokenValidationParameters =
            new TokenValidationParameters
            {
                ValidateIssuer = true,
                ValidateAudience = true,
                ValidateLifetime = true,
                ValidateIssuerSigningKey = true,

                ValidIssuer =
                    builder.Configuration["Jwt:Issuer"],

                ValidAudience =
                    builder.Configuration["Jwt:Audience"],

                IssuerSigningKey =
                    new SymmetricSecurityKey(
                        Encoding.UTF8.GetBytes(jwtKey)),

                ClockSkew = TimeSpan.Zero
            };

        // JWT FOR SIGNALR
        options.Events = new JwtBearerEvents
        {
            OnMessageReceived = context =>
            {
                var path =
                    context.HttpContext.Request.Path;

                var accessToken =
                    context.Request.Query["access_token"];

                if (!string.IsNullOrEmpty(accessToken) &&
                    path.StartsWithSegments(
                        "/hubs/group-trip"))
                {
                    context.Token = accessToken;
                }

                return Task.CompletedTask;
            }
        };
    });

builder.Services.AddAuthorization();

// ==============================
// SIGNALR
// ==============================

builder.Services.AddSignalR();

// ==============================
// SWAGGER
// ==============================

builder.Services.AddEndpointsApiExplorer();

builder.Services.AddSwaggerGen(options =>
{
    options.SwaggerDoc("v1", new OpenApiInfo
    {
        Title = "DISA Backend API",
        Version = "v1",
        Description =
            "Smart Travel Planner and Group GPS API"
    });

    options.AddSecurityDefinition(
        "Bearer",
        new OpenApiSecurityScheme
        {
            Name = "Authorization",
            Type = SecuritySchemeType.Http,
            Scheme = "bearer",
            BearerFormat = "JWT",
            In = ParameterLocation.Header,
            Description = "Enter your JWT access token."
        });

    options.AddSecurityRequirement(
        new OpenApiSecurityRequirement
        {
            {
                new OpenApiSecurityScheme
                {
                    Reference = new OpenApiReference
                    {
                        Type =
                            ReferenceType.SecurityScheme,

                        Id = "Bearer"
                    }
                },
                Array.Empty<string>()
            }
        });
});

// ==============================
// BUILD APP
// ==============================

var app = builder.Build();

if (app.Environment.IsDevelopment())
{
    app.UseSwagger();

    app.UseSwaggerUI();
}

app.UseCors("Flutter");

app.UseAuthentication();

app.UseAuthorization();

app.MapControllers();

// SIGNALR ENDPOINT
app.MapHub<GroupTripHub>("/hubs/group-trip",
    options =>
    {
        options.CloseOnAuthenticationExpiration = true;
    });

app.Run();
