https://docs.google.com/document/d/1yF8iJv31ZseyqSNpC5mhmo8Ef13T6ZftU5YLtq0tcsU/edit?tab=t.0#bookmark=id.9av1u6h4a3s2

## Lưu ý sau khi pull / merge (`feature/partner-voucher`)

- **Cập nhật Database (bắt buộc):** Chạy lệnh sau để cập nhật 5 bảng mới (`PartnerProfiles`, `PartnerPlaces`, `Vouchers`, `UserVouchers`, `ModerationRequests`) và cột `Users.RewardPoints` vào SQL Server:
  ```powershell
  dotnet ef database update --project .\DISA.Backend
  ```
  *(Ở môi trường Development, Backend cũng tự chạy `MigrateAsync()` khi khởi động).*
- **Tài khoản test có sẵn (mật khẩu `123456789`):** `partner@disa.local`, `manager@disa.local`, `admin@disa.local`.
- Xem thêm hướng dẫn chi tiết cho dev & AI agent tại `AGENTS.md`.
