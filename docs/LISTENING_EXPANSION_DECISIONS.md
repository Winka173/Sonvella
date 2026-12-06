# Quyết định đã chốt · Mở rộng thư viện nghe (6 tháng 12 năm 2026)

Chủ dự án đã chốt toàn bộ mục dưới đây sau khi rà [prompt triển khai](SONVELLA_LISTENING_EXPANSION_PROMPT.md), [nghiên cứu nguồn](AMBIENT_SOURCE_RESEARCH.md) và [kho ứng viên](SOURCE_ARCHIVE.md#listening-candidates--5-december-2026). Agent triển khai làm theo file này; khi mâu thuẫn với prompt thì theo file này.

## 1. Phạm vi và thứ tự

1. **Bản phối và chủ đề (làm ngay, không phụ thuộc nguồn mới).** Mô hình "cảnh → nhiều bản phối", lối vào Ngủ · Tập trung · Thư giãn ở đầu Thư viện. Các bản phối dùng âm đi kèm cài đặt chỉ dùng thứ đã có trong starter: sáu bản mưa, gió núi, Goldberg Aria. Mỗi chủ đề có ít nhất một bản phát offline ngay từ bản cài, không cần tải pack.
2. **Tiếng chim (làm ngay).** Làm nhóm dễ tìm bằng bản có sẵn: `evening_birds`, `nps-sounds-dawnchorus_bryce`, `oga-park-ambiences-park-ambience-birds`. Chỉ hiện mục khi có ít nhất ba bản thật phát được.
3. **Âm mới (sau, từng bản).** Chỉ nhập sau khi có file gốc, hash, giấy phép đã lưu và đã kiểm nối vòng. Bản nào thiếu bằng chứng thì ở trạng thái ứng viên, ghi lý do, không chặn các phần khác.

## 2. Chính sách nguồn (chốt)

- **Nhận:** CC0, public domain có chứng minh, hoặc CC BY có ghi công đầy đủ. Làm CC0 trước, CC BY sau (cần tác giả, nguồn, phiên bản giấy phép, thay đổi đưa vào credits). Hai bản CC BY hiện có: Freesound 849627 (CC BY 4.0) và Freesound 541033 (CC BY 3.0).
- **Loại:** USGS Artist Paintpots (chưa xác lập quyền phân phối lại), Wikimedia Cat_purring.ogg (share-alike), The Field Recording Project (cấm đóng gói lại), Pixabay Content License, BBC Sound Effects. Không nhập các nguồn này.
- **Theo từng file, không lấy cả kho:** Signature Sounds, Luftrum, NOAA Fisheries, USGS (chỉ các trang ghi Public Domain). Kiểm đúng file và đúng giấy phép trước khi chọn.
- **Không có lời nói nghe ra được** trong bất kỳ bản thu nào (đã bỏ bản máy rửa bát có người nói điện thoại). Quán cà phê chỉ dùng bản rì rầm không rõ lời.
- **Không tuyên bố sức khỏe** trong tên hay mô tả (ví dụ "cho em bé", "chữa mất ngủ").
- Giữ chính sách cũ: bằng chứng phải bao phủ đúng bản thu, bản nhạc nền bên dưới (nếu có), đầu ra đã xử lý và quyền phân phối offline trong app. Goldberg Aria: xác nhận lại quyền bản thu lẫn bản nhạc trong registry trước khi dùng cho bản phối nhúng trong starter.

## 3. Lô nhập đầu tiên (20 đến 30 bản)

Chọn từ 29 ứng viên (14 ở SOURCE_ARCHIVE, 15 ở AMBIENT_SOURCE_RESEARCH) và kho 999 bản, ưu tiên theo mục đích nghe. Không mở thêm nguồn mới trước khi lô này xong.

| Ưu tiên | Âm |
|---|---|
| Nhập trước (CC0) | Giọt nước trong hang thật (Freesound 417631), sóng nhỏ ven hồ (573191), mưa trên tán lá (615747), mưa trên lều (484723), nền rừng lúc sáng sớm (830769), ếch bên đầm về đêm (828795), sóng nhỏ lăn trên sỏi (547232), sóng nghe từ cửa hang biển (401161), khoang thuyền neo (627067), suối thu dưới mặt nước (733812), mèo rừ rừ (BigSoundBank 1010), nước sôi trong ấm (BigSoundBank 0660) |
| Nhập sau (CC0, cần nghe kỹ) | Chim bình minh dài (639984), gió qua rặng tre (615748), đài phun trong vườn (460559), mưa nhà kính (724263), đồng lúa côn trùng (244717), đêm tuyết (845502), rót trà (395615), bút chì (816927), hiss cassette (430974), mái chèo (509323) |
| CC BY (sau CC0, kèm credits) | Gió qua tán lá kim (849627), nước vòi sen đều (541033) |
| Giữ ngoài | Bùn sủi và suối địa nhiệt USGS cho tới khi xác lập được quyền từng file |

## 4. Âm cần bổ sung ngoài tiếng chim và nước hang động (chốt, theo thứ tự tìm)

1. **Cabin và xe cộ:** cabin máy bay, tàu hỏa, mưa trên mái ô tô.
2. **Tập trung:** đồng hồ tích tắc, gõ phím nhẹ, quán cà phê rì rầm không lời.
3. **Ồn gia dụng đều:** máy sấy tóc, máy hút bụi, máy sấy quần áo, quạt trần. Đặt tên theo âm, không ghi đối tượng người nghe.
4. **Gần người dùng Việt Nam và Đông Nam Á:** mưa trên mái tôn, mưa nhiệt đới ban đêm, ve sầu, chuông chùa và mõ.
5. **Lửa trại ngoài trời.**
6. **Sấm xa nhẹ, không giật mình** (khác sấm bão hiện có).
7. **Gió tuyết nhẹ.**
8. **Nhịp tim yên** (để sau, cần xem quyền thu và cách gọi).

## 5. Quy ước tên và nội dung

Tên theo thứ người nghe nhận ra, dễ hiểu ở mọi thị trường: Mưa trên lều, Gió qua tán cây, Sóng trên sỏi, Phòng yên, Nước chảy trong nhà. Địa điểm thu chỉ ghi trong provenance và credits.

## 6. Cách làm từ giờ (chốt)

- Claude tự mở trình duyệt bằng kỹ năng browse (chạy từ thư mục gốc repo), tìm đúng trang nguồn, tải file gốc, tính hash, lưu URL, tác giả, giấy phép, ngày kiểm tra, quyền thương mại và quyền offline vào registry, chạy pipeline cắt, nối vòng, cân gain, đo, và cập nhật catalog, credits, manifest.
- Chủ dự án chỉ làm những bước Claude không làm được: **đăng nhập Freesound** (bản WAV gốc yêu cầu đăng nhập; mật khẩu và mã xác thực không qua Claude) và **nghe duyệt cuối** (cổng quyền và duyệt chủ quan của chủ dự án vẫn đóng cho tới khi chủ dự án xác nhận). Claude vẫn đo khách quan: mức âm lượng, mối nối vòng, phát hiện lời nói, so sánh với bản đang có.
- Sau khi bản nào đủ bằng chứng và được duyệt: Claude cập nhật thẳng vào các pack tải thêm (Play Asset Delivery trên Android, Apple Background Assets trên iOS). Android: Claude dựng AAB, upload và rollout qua API. Cấu hình console (ảnh cửa hàng, nhóm thử) và bản iOS vẫn cần chủ dự án hoặc agent Mac.
- Mọi lô đi theo một nhánh riêng, không đụng pack đang phát hành cho tới khi lô được duyệt. Giữ riêng ba bộ đếm: ứng viên, đã review, đã phát hành.

## 7. Còn mở

- Quyền Goldberg Aria cho bản phối nhúng trong starter.
- Ngân sách dung lượng bản cài (bản phối âm đi kèm dùng lại âm đã có, nên không tăng).
- Xác minh từng file của Signature Sounds, Luftrum và NOAA khi cần dùng.
- Hai file của prompt (`SONVELLA_LISTENING_EXPANSION_PROMPT.md`, `AMBIENT_SOURCE_RESEARCH.md`) hiện chưa commit; commit cùng đợt đầu tiên.
