using System.IO.Compression;
using System.Text;
using DISA.Backend.Data;
using DISA.Backend.Hubs;
using DISA.Backend.Repositories;
using DISA.Backend.Services;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.AspNetCore.ResponseCompression;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.FileProviders;
using Microsoft.IdentityModel.Tokens;
using Microsoft.OpenApi.Models;

var builder = WebApplication.CreateBuilder(args);

// ==============================
// CONTROLLERS
// ==============================

builder.Services.AddControllers();

builder.Services.AddResponseCompression(options =>
{
    options.EnableForHttps = true;
    options.Providers.Add<BrotliCompressionProvider>();
    options.Providers.Add<GzipCompressionProvider>();
    options.MimeTypes = ResponseCompressionDefaults.MimeTypes.Concat(
        new[]
        {
            "application/wasm",
            "application/javascript",
            "application/octet-stream",
            "font/otf",
            "font/ttf",
            "font/woff2"
        });
});

builder.Services.Configure<BrotliCompressionProviderOptions>(options =>
{
    options.Level = CompressionLevel.Fastest;
});

builder.Services.Configure<GzipCompressionProviderOptions>(options =>
{
    options.Level = CompressionLevel.Fastest;
});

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

builder.Services.AddScoped<PartnerService>();

builder.Services.AddScoped<VoucherService>();

builder.Services.AddScoped<ModerationAdminService>();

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

app.UseResponseCompression();

var flutterWebRoot = Path.GetFullPath(
    Path.Combine(
        app.Environment.ContentRootPath,
        "..",
        "DISA_Flutter_V4_Group_GPS",
        "DISA_Group_GPS",
        "build",
        "web"));

if (Directory.Exists(flutterWebRoot))
{
    var fileProvider = new PhysicalFileProvider(flutterWebRoot);
    app.UseDefaultFiles(new DefaultFilesOptions
    {
        FileProvider = fileProvider
    });
    app.UseStaticFiles(new StaticFileOptions
    {
        FileProvider = fileProvider,
        OnPrepareResponse = ctx =>
        {
            var name = ctx.File.Name;
            ctx.Context.Response.Headers.CacheControl =
                name is "index.html" or "flutter_bootstrap.js" or "flutter_service_worker.js"
                    ? "no-cache"
                    : "public,max-age=86400";
        }
    });
}

app.UseAuthentication();

app.UseAuthorization();

app.MapControllers();

// SIGNALR ENDPOINT
app.MapHub<GroupTripHub>("/hubs/group-trip",
    options =>
    {
        options.CloseOnAuthenticationExpiration = true;
    });

if (app.Environment.IsDevelopment())
{
    await SeedDevelopmentAccountsAsync(app.Services, app.Logger);
}

app.Run();

static async Task SeedDevelopmentAccountsAsync(IServiceProvider services, ILogger logger)
{
    try
    {
        using var scope = services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<AppDbContext>();
        if (!await db.Database.CanConnectAsync()) return;

        var now = DateTime.UtcNow;

        async Task<DISA.Backend.Models.User> EnsureUserAsync(string email, string fullName, string role, int points = 0)
        {
            var existing = await db.Users.FirstOrDefaultAsync(x => x.Email == email);
            if (existing != null) return existing;

            var user = new DISA.Backend.Models.User
            {
                Id = Guid.NewGuid(),
                FullName = fullName,
                Email = email,
                PasswordHash = BCrypt.Net.BCrypt.HashPassword("123456789", 12),
                Role = role,
                IsActive = true,
                RewardPoints = points,
                CreatedAt = now
            };
            db.Users.Add(user);
            await db.SaveChangesAsync();
            return user;
        }

        await EnsureUserAsync("admin@disa.local", "DISA Admin", "Admin");
        await EnsureUserAsync("manager@disa.local", "DISA Manager", "Manager");
        var partnerUser = await EnsureUserAsync("partner@disa.local", "Saigon Partner", "Partner");

        var partnerProfile = await db.PartnerProfiles.FirstOrDefaultAsync(x => x.UserId == partnerUser.Id);
        if (partnerProfile == null)
        {
            partnerProfile = new DISA.Backend.Models.PartnerProfile
            {
                Id = Guid.NewGuid(),
                UserId = partnerUser.Id,
                BusinessName = "Saigon Coffee & Tour",
                Description = "Đối tác dịch vụ du lịch & ẩm thực tại TP. Hồ Chí Minh.",
                Address = "Quận 1, TP. Hồ Chí Minh",
                ContactPhone = "0900000099",
                ApprovalStatus = "Approved",
                CreatedAt = now,
                ReviewedAt = now
            };
            db.PartnerProfiles.Add(partnerProfile);
            await db.SaveChangesAsync();
        }

        if (!await db.PartnerPlaces.AnyAsync(x => x.PartnerId == partnerProfile.Id))
        {
            var place = new DISA.Backend.Models.PartnerPlace
            {
                Id = Guid.NewGuid(),
                PartnerId = partnerProfile.Id,
                Name = "Cafe Xanh Nguyễn Huệ",
                Region = "TP. Hồ Chí Minh",
                Address = "42 Nguyễn Huệ, Quận 1",
                Description = "Quán cà phê đặc sản view phố đi bộ Nguyễn Huệ.",
                Category = "Ẩm thực",
                Latitude = 10.7744,
                Longitude = 106.7037,
                ModerationStatus = "Approved",
                CreatedAt = now
            };
            db.PartnerPlaces.Add(place);

            if (!await db.Vouchers.AnyAsync(x => x.Code == "DISA20"))
            {
                db.Vouchers.Add(new DISA.Backend.Models.Voucher
                {
                    Id = Guid.NewGuid(),
                    PartnerId = partnerProfile.Id,
                    PlaceId = place.Id,
                    Code = "DISA20",
                    Title = "Giảm 20% đồ uống tại Cafe Xanh",
                    Description = "Áp dụng cho toàn bộ thực đơn cà phê và trà.",
                    DiscountType = "Percent",
                    DiscountValue = 20,
                    PointsCost = 100,
                    QuantityTotal = 100,
                    ValidFrom = now.AddDays(-1),
                    ValidTo = now.AddMonths(6),
                    ModerationStatus = "Approved",
                    IsActive = true,
                    CreatedAt = now
                });
            }

            await db.SaveChangesAsync();
        }
    }
    catch (Exception ex)
    {
        logger.LogWarning(ex, "Skipped development seed (run database update first if tables are missing).");
    }
}
