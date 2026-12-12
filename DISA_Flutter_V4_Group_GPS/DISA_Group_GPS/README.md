# DISA Smart Travel Planner

Flutter sử dụng Backend ASP.NET Core trong thư mục `../../DISA.Backend`. Tài khoản, lịch trình, nhóm và GPS dùng dữ liệu từ Backend. Các màn hình voucher, kiểm duyệt và quản trị hiện dùng dữ liệu mẫu vì Backend chưa cung cấp API cho các chức năng đó.

## Chạy với Backend .NET

Từ thư mục gốc của repo, mở PowerShell. Đặt `ConnectionStrings__DefaultConnection` thành chuỗi kết nối tới SQL Server của bạn nếu cấu hình trong `DISA.Backend/appsettings.json` không phù hợp. Khởi tạo cơ sở dữ liệu bằng migration EF Core với `dotnet ef database update --project .\DISA.Backend` nếu đã cài `dotnet-ef`.

```powershell
# Dùng dòng này nếu môi trường phát triển chưa có khóa JWT.
$env:Jwt__Key = [Convert]::ToHexString([System.Security.Cryptography.RandomNumberGenerator]::GetBytes(32))
dotnet run --project .\DISA.Backend --launch-profile http
```

Mở PowerShell thứ hai từ thư mục gốc của repo và chạy Flutter Web.

```powershell
cd .\DISA_Flutter_V4_Group_GPS\DISA_Group_GPS
flutter pub get
flutter run -d chrome --web-hostname localhost --web-port 8080 --dart-define=DISA_API_URL=http://localhost:5046
```

- Windows mặc định kết nối `http://localhost:5046`. Android Emulator mặc định kết nối `http://10.0.2.2:5046` ở chế độ debug.
- Khi dùng điện thoại thật, truyền `--dart-define=DISA_API_URL=https://<backend>` với địa chỉ HTTPS mà thiết bị có thể truy cập. Với Flutter Web, có thể bỏ biến này nếu phục vụ Flutter và Backend cùng origin. Nếu chạy khác origin, thêm origin của Flutter vào `Cors:AllowedOrigins` trong cấu hình Backend (ví dụ `Cors__AllowedOrigins__0=https://<frontend>`). Trình duyệt trên điện thoại cần trang HTTPS để cấp quyền GPS.

## Kiểm tra luồng chính

- Đăng ký hai tài khoản Traveler khác nhau. Kiểm tra đăng nhập và mở hồ sơ cá nhân.
- Tạo lịch trình nháp, mở chi tiết và chỉnh sửa. Bắt đầu rồi hoàn thành một lịch trình cá nhân, sau đó kiểm tra lịch sử. Có thể xóa lịch trình khi còn là bản nháp và chưa liên kết với nhóm.
- Tạo nhóm từ lịch trình nháp khác. Dùng mã mời để tham gia bằng tài khoản thứ hai. Trưởng nhóm bắt đầu hành trình khi có ít nhất hai thành viên và có thể thay đổi ngưỡng cảnh báo trong cài đặt nhóm.
- Cấp quyền GPS trên hai thiết bị, kiểm tra bản đồ và cảnh báo. `LocationChanged` từ SignalR báo cho Flutter tải lại vị trí và cảnh báo. Một lần làm mới định kỳ qua HTTP cũng cập nhật thông tin nhóm nếu kết nối hub bị gián đoạn.
- Kiểm tra Dừng chia sẻ, Rời nhóm của thành viên và Kết thúc chuyến đi của trưởng nhóm.

Chạy `flutter test` trong thư mục Flutter để so sánh các lời gọi REST với route được khai báo trong các controller .NET.
