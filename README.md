# SCHOOL PROJECT – HỆ THỐNG QUẢN LÝ ĐÀO TẠO ĐẠI HỌC THEO TÍN CHỈ

## 1. Giới thiệu dự án

SchoolProject là hệ thống hỗ trợ quản lý đào tạo đại học theo hệ thống tín chỉ, được xây dựng nhằm số hóa các nghiệp vụ quản lý đào tạo, đăng ký học phần, tổ chức giảng dạy, quản lý học phí và kết quả học tập của sinh viên.

Dự án `school_app_admin` là thành phần Frontend của hệ thống, được phát triển bằng Flutter và kết nối với Backend thông qua RESTful API.

**Thông tin tác giả**

- Sinh viên: Lê Văn Bình.
- Mã số sinh viên: 1150080086.
- Ngành: Công nghệ thông tin.
- Trường: Đại học Tài nguyên và Môi trường TP. Hồ Chí Minh.
- Giảng viên hướng dẫn: ThS. Từ Thanh Trí.

## 2. Chức năng chính

### 2.1. Phân hệ quản trị viên

- Quản lý tài khoản và phân quyền người dùng.
- Quản lý hồ sơ sinh viên, giảng viên.
- Quản lý ngành học, môn học và chương trình khung.
- Quản lý năm học và học kỳ.
- Quản lý lớp học phần.
- Quản lý thời khóa biểu và tiết học.
- Quản lý đăng ký học phần.
- Quản lý đơn giá tín chỉ và học phí.
- Theo dõi kết quả học tập của sinh viên.
- Thống kê và xuất báo cáo.

### 2.2. Phân hệ giảng viên

- Theo dõi lịch giảng dạy.
- Quản lý danh sách sinh viên trong lớp học phần.
- Quản lý điểm danh.
- Quản lý tài liệu học tập.
- Tạo bài tập và chấm điểm bài nộp.
- Cấu hình trọng số điểm.
- Quản lý và chốt điểm học phần.

### 2.3. Phân hệ sinh viên

- Xem thông tin cá nhân.
- Đăng ký và hủy đăng ký học phần.
- Theo dõi thời khóa biểu.
- Tra cứu công nợ học phí.
- Thanh toán học phí trực tuyến.
- Xem tài liệu học tập và nộp bài tập.
- Theo dõi kết quả điểm danh.
- Tra cứu điểm học phần và GPA.

## 3. Công nghệ sử dụng

| Thành phần | Công nghệ |
|---|---|
| Frontend | Flutter |
| Ngôn ngữ Frontend | Dart |
| Backend | ASP.NET Core 8 Web API |
| Ngôn ngữ Backend | C# |
| Cơ sở dữ liệu | MySQL, TiDB Cloud |
| ORM | Entity Framework Core |
| Quản lý trạng thái | Bloc/Cubit |
| Giao tiếp API | Dio |
| Điều hướng | GoRouter |
| Xác thực | ASP.NET Core Identity, JWT |
| Lưu trữ tệp tin | Cloudflare R2 |
| Thanh toán trực tuyến | SePay |
| Đóng gói Backend | Docker |
| Triển khai | Render |
| Quản lý mã nguồn | Git, GitHub |

## 4. Kiến trúc hệ thống

Hệ thống được xây dựng theo mô hình Client–Server, trong đó Frontend và Backend được phát triển độc lập.

- Frontend: Tiếp nhận thao tác của người dùng, hiển thị dữ liệu và gửi yêu cầu đến Backend.
- Backend: Xử lý nghiệp vụ, xác thực, phân quyền và truy xuất cơ sở dữ liệu.
- Database: Lưu trữ dữ liệu của hệ thống.
- Cloudflare R2: Lưu trữ tài liệu học tập và tệp tin.
- SePay: Hỗ trợ xử lý giao dịch thanh toán học phí.

Luồng giao tiếp:

Flutter Client → RESTful API → ASP.NET Core → Entity Framework Core → Database.

## 5. Yêu cầu môi trường cài đặt

### 5.1. Yêu cầu phần mềm

| Phần mềm | Phiên bản đề xuất |
|---|---|
| Hệ điều hành | Windows 10/11 |
| Flutter SDK | 3.38.3 hoặc tương thích |
| Dart SDK | Đi kèm Flutter SDK |
| Visual Studio Code | Phiên bản tương thích |
| Google Chrome | Phiên bản hiện hành |
| Git | 2.x |
| .NET SDK | 8.0 nếu chạy Backend |
| MySQL Server | 8.0 nếu sử dụng CSDL cục bộ |
| Docker Desktop | Nếu triển khai bằng Docker |

### 5.2. Yêu cầu phần cứng đề xuất

- CPU: Intel Core i3 hoặc tương đương trở lên.
- RAM: Tối thiểu 8 GB.
- Dung lượng trống: Tối thiểu 10 GB.
- Kết nối Internet để tải thư viện và kết nối API trực tuyến.

## 6. Hướng dẫn cài đặt môi trường Flutter

### Bước 1: Cài đặt Git

Truy cập:

https://git-scm.com/downloads

Tải xuống và cài đặt Git.

Kiểm tra kết quả cài đặt:

`git --version`

### Bước 2: Cài đặt Flutter SDK

Truy cập trang chủ Flutter:

https://docs.flutter.dev/install

Tải Flutter SDK và giải nén vào thư mục, ví dụ:

`C:\src\flutter`

Thêm đường dẫn sau vào biến môi trường PATH:

`C:\src\flutter\bin`

Mở Command Prompt hoặc PowerShell và kiểm tra:

`flutter --version`

### Bước 3: Cài đặt Visual Studio Code

Truy cập:

https://code.visualstudio.com/

Sau khi cài đặt, mở mục Extensions và cài đặt hai tiện ích:

- Flutter.
- Dart.

### Bước 4: Kiểm tra môi trường phát triển

Thực hiện lệnh:

`flutter doctor -v`

Đảm bảo Flutter SDK và Google Chrome đã được nhận diện.

Nếu chỉ chạy ứng dụng trên nền tảng Web, không bắt buộc phải cài đặt Android Studio hoặc Visual Studio C++.

## 7. Hướng dẫn cài đặt mã nguồn Frontend

### Bước 1: Tải mã nguồn

Tải mã nguồn từ kho lưu trữ GitHub của dự án hoặc sử dụng thư mục mã nguồn được cung cấp.

Nếu sử dụng Git, thực hiện:

`git clone <URL_REPOSITORY>`

Sau đó truy cập thư mục dự án:

`cd school_app_admin`

### Bước 2: Mở dự án

Mở thư mục dự án bằng Visual Studio Code:

`code .`

### Bước 3: Cài đặt thư viện

Mở Terminal tại thư mục chứa file `pubspec.yaml` và thực hiện:

`flutter pub get`

Lệnh này sẽ tải các thư viện được khai báo trong dự án.

### Bước 4: Kiểm tra mã nguồn

Thực hiện:

`flutter analyze`

Lệnh trên giúp kiểm tra các vấn đề về cú pháp và chất lượng mã nguồn.

## 8. Cấu hình kết nối Backend

Frontend giao tiếp với Backend thông qua RESTful API.

### 8.1. Sử dụng Backend trực tuyến

Địa chỉ Backend của dự án:

https://schoolproject-api.onrender.com

Kiểm tra trạng thái Backend:

https://schoolproject-api.onrender.com/health/live

Kiểm tra khả năng sẵn sàng phục vụ:

https://schoolproject-api.onrender.com/health/ready

Tìm vị trí khai báo `baseUrl` trong mã nguồn Flutter và cấu hình địa chỉ Backend phù hợp.

Ví dụ:

`https://schoolproject-api.onrender.com`

Khi sử dụng Backend trực tuyến, người dùng không cần cài đặt MySQL hoặc ASP.NET Core trên máy tính cá nhân.

### 8.2. Sử dụng Backend cục bộ

Nếu Backend được chạy trên máy tính cá nhân, thay đổi địa chỉ API thành địa chỉ tương ứng.

Ví dụ:

`http://localhost:8080`

Cổng kết nối phải phù hợp với cấu hình thực tế của Backend.

Backend cần được cấu hình CORS để cho phép Frontend gửi yêu cầu API.

## 9. Hướng dẫn chạy ứng dụng

### 9.1. Chạy ứng dụng trên trình duyệt Web

Kiểm tra danh sách thiết bị:

`flutter devices`

Chạy ứng dụng trên Google Chrome:

`flutter run -d chrome`

Hoặc chạy với cổng cố định:

`flutter run -d chrome --web-port=3000`

Sau khi biên dịch thành công, trình duyệt sẽ tự động mở giao diện ứng dụng.

### 9.2. Chạy ứng dụng bằng Visual Studio Code

1. Mở thư mục mã nguồn.
2. Mở file `lib/main.dart`.
3. Chọn thiết bị Chrome.
4. Nhấn F5 để chạy ứng dụng.
5. Chờ hệ thống hoàn thành quá trình biên dịch.

## 10. Hướng dẫn cài đặt Backend cục bộ

Phần này chỉ cần thực hiện khi không sử dụng Backend đã triển khai trực tuyến.

### 10.1. Cài đặt .NET SDK

Truy cập:

https://dotnet.microsoft.com/download/dotnet/8.0

Kiểm tra phiên bản:

`dotnet --version`

### 10.2. Khôi phục thư viện Backend

Mở Terminal tại thư mục mã nguồn Backend và thực hiện:

`dotnet restore`

### 10.3. Cấu hình môi trường

Cấu hình các thông tin cần thiết theo mã nguồn Backend:

- Chuỗi kết nối cơ sở dữ liệu.
- Khóa bí mật JWT.
- Địa chỉ Frontend được phép truy cập.
- Tài khoản quản trị viên khởi tạo.
- Thông tin kết nối SePay.
- Thông tin kết nối Cloudflare R2.

Không đưa mật khẩu, khóa API hoặc thông tin bí mật lên kho lưu trữ công khai.

### 10.4. Khởi tạo cơ sở dữ liệu

Nếu dự án sử dụng Entity Framework Core Migration và chưa tự động khởi tạo cơ sở dữ liệu, thực hiện:

`dotnet ef database update`

### 10.5. Chạy Backend

Thực hiện:

`dotnet run`

Kiểm tra địa chỉ API được hiển thị trong Terminal và cập nhật địa chỉ kết nối tương ứng tại Frontend.

## 11. Hướng dẫn chạy Backend bằng Docker

Cài đặt Docker Desktop tại:

https://www.docker.com/products/docker-desktop/

Mở Terminal tại thư mục chứa file Docker Compose.

Khởi động hệ thống:

`docker compose up -d --build`

Kiểm tra các container:

`docker compose ps`

Theo dõi nhật ký hoạt động:

`docker compose logs -f`

Dừng hệ thống:

`docker compose down`

Cần cấu hình đầy đủ các biến môi trường trước khi khởi động container.

## 12. Hướng dẫn đóng gói Frontend

### Bước 1: Làm sạch dự án

`flutter clean`

### Bước 2: Khôi phục thư viện

`flutter pub get`

### Bước 3: Biên dịch phiên bản Web

`flutter build web --release`

### Bước 4: Kiểm tra kết quả

Sau khi biên dịch thành công, các tệp triển khai được tạo tại thư mục:

`build/web/`

Thư mục này chứa các tài nguyên cần thiết để triển khai ứng dụng Flutter Web lên máy chủ.

## 13. Hướng dẫn triển khai Frontend trên Render

1. Đăng nhập vào https://render.com/.
2. Tạo dịch vụ Static Site.
3. Kết nối kho lưu trữ GitHub hoặc kho chứa bản Web đã biên dịch.
4. Cấu hình môi trường build có Flutter SDK nếu thực hiện biên dịch trực tiếp.
5. Sử dụng lệnh `flutter build web --release`.
6. Thiết lập Publish Directory là `build/web` nếu build từ mã nguồn.
7. Cấu hình Rewrite từ `/*` đến `/index.html` để hỗ trợ điều hướng Flutter Web.
8. Thực hiện triển khai.
9. Kiểm tra kết nối giữa Frontend và Backend.

Nếu môi trường Render không có Flutter SDK, có thể biên dịch ứng dụng tại máy tính cá nhân và triển khai các tệp trong thư mục `build/web`.

## 14. Hướng dẫn sử dụng hệ thống

### 14.1. Đăng nhập

Truy cập địa chỉ ứng dụng và nhập tài khoản được cung cấp.

Hệ thống xác thực thông tin đăng nhập và điều hướng người dùng đến phân hệ tương ứng với quyền hạn.

### 14.2. Quy trình quản lý đào tạo

1. Quản trị viên tạo năm học và học kỳ.
2. Thiết lập ngành học, môn học và đơn giá tín chỉ.
3. Tạo lớp học phần và phân công giảng viên.
4. Mở thời gian đăng ký học phần.
5. Sinh viên thực hiện đăng ký.
6. Quản trị viên xét duyệt và tổ chức thu học phí.
7. Sinh viên thực hiện thanh toán.
8. Quản trị viên xác nhận lớp học phần.
9. Giảng viên thực hiện giảng dạy, điểm danh và chấm điểm.
10. Giảng viên chốt điểm học phần.
11. Hệ thống tổng hợp kết quả học tập và GPA khi đáp ứng điều kiện.

## 15. Xử lý các lỗi thường gặp

| Lỗi | Cách khắc phục |
|---|---|
| Flutter is not recognized | Kiểm tra biến môi trường PATH |
| Không tải được thư viện | Kiểm tra Internet và chạy `flutter pub get` |
| Không tìm thấy Chrome | Cài đặt Chrome và chạy `flutter doctor` |
| Không kết nối được API | Kiểm tra baseUrl và trạng thái Backend |
| Lỗi CORS | Kiểm tra cấu hình CORS tại Backend |
| HTTP 401 | Đăng nhập lại và kiểm tra JWT |
| HTTP 403 | Kiểm tra quyền của tài khoản |
| HTTP 500 | Kiểm tra nhật ký Backend và cơ sở dữ liệu |
| Backend phản hồi chậm | Chờ dịch vụ Render khởi động nếu đang sử dụng gói có chế độ ngủ |
| Lỗi biên dịch Flutter | Chạy `flutter clean` và `flutter pub get` |

## 16. Lưu ý khi sử dụng

- Hệ thống được xây dựng phục vụ mục đích nghiên cứu và thực nghiệm đồ án tốt nghiệp.
- Dữ liệu sử dụng trong quá trình kiểm thử chủ yếu là dữ liệu mô phỏng.
- Không sử dụng tài khoản quản trị viên mặc định trong môi trường vận hành chính thức.
- Không công khai khóa JWT, mật khẩu cơ sở dữ liệu hoặc khóa API.
- Sao lưu dữ liệu định kỳ khi triển khai thực tế.
- Các nghiệp vụ đào tạo chuyên sâu cần tiếp tục được hoàn thiện theo quy chế của từng cơ sở giáo dục.

## 17. Tài liệu tham khảo

- Flutter: https://docs.flutter.dev/
- Dart: https://dart.dev/
- ASP.NET Core: https://learn.microsoft.com/aspnet/core/
- Entity Framework Core: https://learn.microsoft.com/ef/core/
- MySQL: https://dev.mysql.com/doc/
- Docker: https://docs.docker.com/
- Render: https://render.com/docs
- Cloudflare R2: https://developers.cloudflare.com/r2/
- SePay: https://sepay.vn/

## 18. Thông tin liên hệ

- Tác giả: Lê Văn Bình.
- MSSV: 1150080086.
- Đề tài: Xây dựng hệ thống quản lý đào tạo đại học theo hệ thống tín chỉ.
- Mục đích: Đồ án tốt nghiệp ngành Công nghệ thông tin năm 2026.
