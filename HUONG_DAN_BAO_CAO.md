# Hướng dẫn kiểm tra Tổng quan và Báo cáo

## Phạm vi thay đổi
- Chỉ thay đổi Flutter Web (không cần sửa API, database hay migration).
- Tổng quan: tách sinh viên, giảng viên, lớp học phần, học kỳ, trạng thái khoản phí, số tiền và dòng tiền.
- Báo cáo: Admin có 3 tab: Học phí, Học tập theo học kỳ, Học tập theo năm học. Toàn bộ báo cáo quản trị thuộc quyền Admin.
- Báo cáo học phí: tất cả hoặc chọn học kỳ. Báo cáo học tập: chọn học kỳ/năm học.
- Mỗi báo cáo: chọn tất cả mục hoặc một mục, xuất XLSX hoặc mở trang in A4.
- Mẫu trình bày trung tính trắng/đen: tiêu đề, phạm vi, thời gian (nếu API cung cấp), số thứ tự trong từng mục, chỉ tiêu, giá trị, đơn vị tính, ghi chú.
- Excel: cột giá trị là dữ liệu số chỉnh sửa được, phần trăm lưu đúng kiểu số, định dạng bảng, cố định phần tiêu đề, vùng in A4 dọc, vừa một trang theo chiều ngang và lặp phần tiêu đề báo cáo. Số trang dọc linh hoạt theo dữ liệu.
- Trang in web: bỏ toàn bộ menu/nút khi in, tránh ngắt giữa bảng khi bảng vừa trang, lặp đầu cột nếu bảng dài. Có thể lưu PDF từ hộp thoại in của Chrome/Edge.

## Chạy trên máy Windows
Giải nén bản mới vào thư mục riêng để đối chiếu. Giữ repo Git và cấu hình môi trường của bạn khi cập nhật mã nguồn.
Mở PowerShell tại thư mục FE_School_Publish:
```powershell
flutter pub get
flutter run -d chrome
```

## Kiểm tra từng bước
1. Đăng nhập Admin → Tổng quan. Kiểm tra các tiêu đề từng mục, đơn vị và giá trị.
2. Chọn một mục tại "Nội dung hiển thị / xuất / in". Kiểm tra chỉ hiển thị mục tương ứng; xuất Excel và mở file. Chọn lại "Tất cả các mục" để xuất đầy đủ.
3. Vào Báo cáo → Học phí, chọn Toàn trường rồi chọn một học kỳ. Kiểm tra phạm vi tiêu đề và các bảng tương ứng, các chỉ tiêu API không cung cấp không xuất hiện hoặc là dấu —.
4. Vào Báo cáo → Học tập theo học kỳ: chọn kỳ có điểm đã chốt, kiểm tra số lượt học phần và tỷ lệ đạt; thử kỳ chưa có điểm đã chốt.
5. Vào Báo cáo → Học tập theo năm học: chọn năm, kiểm tra bảng tổng hợp và từng học kỳ.
6. Thử "In / Lưu PDF": tab mới mở báo cáo riêng. Nhấn In / Lưu PDF trên tab đó. Chọn A4, lưu PDF hoặc máy in; bỏ tùy chọn Headers and footers nếu muốn bản in sạch hơn. Nếu trình duyệt chặn tab mới, cho phép popup của ứng dụng rồi thử lại.
7. Mở Excel → File → Print: kiểm tra khổ A4, vùng in, không bị cắt cột. Để giữ từng mục liền nhau, ưu tiên chức năng in trực tiếp trong ứng dụng. Có thể lọc một mục để xuất/in riêng.
8. Kiểm tra tải lại, báo cáo chưa có dữ liệu và đổi phạm vi trước khi xuất.

## Kiểm thử mã
```powershell
flutter test test/report_document_test.dart
flutter analyze
flutter build web
```

Lưu ý: Mẫu báo cáo là mẫu tổng hợp theo dữ liệu hiện có, không phải mẫu biểu bắt buộc của một trường. Học phí tổng quan có thể gồm khoản hủy, khác với báo cáo học phí. Báo cáo điểm dùng lượt đăng ký học phần đã chốt điểm và không phải GPA cá nhân/tích lũy. Không thay đổi nghiệp vụ tính điểm, học phí hay phân quyền backend.
