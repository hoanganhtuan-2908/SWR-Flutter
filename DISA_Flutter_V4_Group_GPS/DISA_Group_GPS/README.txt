# DISA Flutter V3 + Group Trip Live GPS

Source được chỉnh sửa trực tiếp từ DISA_Flutter_4_Actors_UI_V3.rar. Các màn hình Traveler, Partner, Manager, Admin, đăng nhập demo và cảnh quan vẫn giữ nguyên. Thay phần nhóm demo bằng `lib/group_trip.dart`, có server đồng bộ GPS độc lập `server/server.py` (Python 3.10+ standard library, không cần pip). Không phải Expo/React Native.

## Chạy trên Windows + iPhone (Safari HTTPS)

1. Giải nén ZIP, vào thư mục có `pubspec.yaml` (ví dụ `D:\DISA_Group_GPS`).
2. Trong PowerShell:

```powershell
flutter pub get
flutter build web
py -3 server/server.py
```

Nếu không có lệnh `py` nhưng có Python, chạy `python server/server.py`. Server chạy cổng 8080; giữ cửa sổ mở. Trên laptop, mở http://localhost:8080 để kiểm tra giao diện. Không dùng `flutter run -d chrome` cho luồng này vì API và app cần cùng origin.

3. Cài cloudflared nếu chưa có: `winget install --id Cloudflare.cloudflared -e` (hoặc tải từ https://developers.cloudflare.com/tunnel/downloads/). Mở PowerShell mới rồi chạy:

```powershell
cloudflared tunnel --url http://localhost:8080
```

4. Mở URL HTTPS `https://....trycloudflare.com` thực tế do terminal cung cấp trên Safari iPhone. Hai điện thoại mở **cùng một URL**. Nếu tunnel báo lỗi, kiểm tra log và tài liệu Cloudflare; không sử dụng IP LAN HTTP cho GPS iPhone. Chỉ chia sẻ URL và mã nhóm với người thử nghiệm đáng tin cậy; đóng tunnel khi test xong.

## Test 2 điện thoại

- Đăng nhập Traveler: `customer@gmail.com` / `123456789` (tài khoản mock có sẵn, có thể dùng cùng tài khoản trên hai máy nhưng nhập tên hiển thị khác nhau).
- Máy A: Lập kế hoạch → tạo đề xuất → lưu → Tạo nhóm từ lịch trình gần nhất, hoặc mở Chuyến đi nhóm → nhập tên nhóm và lịch trình → Tạo chuyến đi nhóm.
- Máy B: Chuyến đi nhóm → nhập tên và mã mời của A → Tham gia nhóm.
- Máy A: Bắt đầu hành trình. Cả hai máy: Bật chia sẻ GPS → Đồng ý → Cho phép Safari truy cập vị trí chính xác. Giữ màn hình nhóm mở.
- Nhấn biểu tượng định vị bên cạnh từng thành viên để chuyển bản đồ đến vị trí tương ứng. Trưởng nhóm chọn ngưỡng 100/300/500/1000/5000 m. Khoảng cách đường chim bay tính đến trưởng nhóm, cảnh báo trong app khi dữ liệu còn mới và vượt ngưỡng kể cả sai số GPS. Không có thông báo push.
- Bấm Dừng chia sẻ để xóa vị trí trên server. Trưởng nhóm kết thúc chuyến đi để xóa vị trí toàn nhóm. Nếu tắt app, client dừng cập nhật và cố gắng thông báo server; server tự xóa tọa độ cũ sau 60 giây (sweep mỗi 5 giây).
- Nếu đóng trang nhóm hoặc tải lại trình duyệt, phiên nhóm trong bộ nhớ client sẽ mất. Hãy test trong cùng màn hình; tạo nhóm mới nếu mất phiên trưởng nhóm. Nhóm hết hạn sau 24 giờ hoặc server khởi động lại.

## Kiểm thử Android emulator (tùy chọn)

Giữ server Python chạy tại 127.0.0.1:8080 rồi `flutter run -d emulator-5554`. Debug manifest cho phép HTTP cục bộ. Android thật có thể dùng server HTTPS từ tunnel: `flutter run --dart-define=DISA_GPS_API=https://TEN-TUNNEL.trycloudflare.com -d ID_THIET_BI`. Không có project native iOS trong RAR gốc; Safari là phương án chạy trên iPhone từ Windows.

## Phạm vi và giới hạn

- Nhóm và GPS thực qua HTTP polling: xem danh sách mỗi 3 giây, yêu cầu GPS mỗi 5 giây khi đang mở trang và đã đồng ý. Thời gian thực tế phụ thuộc thiết bị, mạng và độ chính xác GPS. Không định vị nền, không bảo đảm chống lạc tuyệt đối.
- OpenStreetMap tiles cần Internet. Chỉ phù hợp demo nhỏ; sản phẩm thật cần dịch vụ tile phù hợp và tuân thủ chính sách sử dụng https://operations.osmfoundation.org/policies/tiles/.
- Server Python là bản demo độc lập, chưa nối IAM/.NET/SQL Server. Mã mời ngẫu nhiên và token phiên giới hạn xem vị trí trong nhóm; đăng nhập app cũ vẫn là mock, chưa có xác thực danh tính thực, rate limiting hoặc lưu trữ production. Không dùng với người lạ hay dữ liệu nhạy cảm. Không lưu lịch sử tọa độ. Người tham gia phải đồng ý chia sẻ.
- Đã chạy test API bằng 2 client HTTP giả lập: `cd server; py -3 -m unittest -v test_server`. Không phải test GPS thật. Flutter SDK không có trong môi trường tạo file nên chưa chạy `flutter analyze`, build hoặc test iPhone.
