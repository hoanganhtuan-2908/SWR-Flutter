# DISA Smart Travel Planner — Agent & Developer Notes

## Required Setup After Pull / Merge
1. **Database migration (REQUIRED after pulling `feature/partner-voucher`):**
   ```powershell
   dotnet ef database update --project .\DISA.Backend
   ```
   This applies migration `20261215030116_AddPartnerAndVoucher` (adds `Users.RewardPoints` and 5 tables: `PartnerProfiles`, `PartnerPlaces`, `Vouchers`, `UserVouchers`, `ModerationRequests`).
   *(In `Development`, `Program.cs` also runs `db.Database.MigrateAsync()` on startup as a safety fallback.)*

2. **Local SQL Server & JWT Key:**
   - Do **not** commit personal SQL Server instance names in `DISA.Backend/appsettings.json`. Override locally via `$env:ConnectionStrings__DefaultConnection` or local edits left unstaged.
   - Set JWT secret once via User Secrets:
     ```powershell
     dotnet user-secrets set "Jwt:Key" "<at-least-32-chars-secret>" --project .\DISA.Backend
     ```

3. **Running Backend + Flutter Web (single origin on port 5046):**
   - Build Flutter web bundle: `cd DISA_Flutter_V4_Group_GPS\DISA_Group_GPS; flutter build web`
   - Run backend: `dotnet run --project .\DISA.Backend --launch-profile http`
   - `DISA.Backend` serves `build/web` directly on `http://localhost:5046` with Brotli/Gzip compression.

4. **Development Seed Accounts (password: `123456789`):**
   - Partner (approved): `partner@disa.local`
   - Manager: `manager@disa.local`
   - Admin: `admin@disa.local`
   - Traveler: register via UI (starts with `500` reward points).

5. **Tests to Run Before Pushing:**
   - Backend: `dotnet build .\DISA.Backend`
   - Flutter: `cd DISA_Flutter_V4_Group_GPS\DISA_Group_GPS; flutter test`
   - Note: `test/api_contract_test.dart` enforces 1-to-1 route parity between `DISA.Backend/Controllers/*.cs` and `lib/disa_api.dart`. Any new backend endpoint must be added to both `disa_api.dart` and `api_contract_test.dart`.
