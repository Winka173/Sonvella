# Prompt triển khai Sonvella · Thư viện âm thanh, bản phối và chủ đề nghe

Bạn là agent triển khai tính năng trong repo Sonvella. Hãy sửa mã nguồn, tích hợp nội dung đủ điều kiện, chạy kiểm thử và lưu bằng chứng. Hoàn thành các phần độc lập ngay cả khi một số bản thu gốc hoặc môi trường kiểm thử cần chủ dự án hỗ trợ.

> **Đã chốt 6/12/2026:** làm theo [quyết định đã chốt](LISTENING_EXPANSION_DECISIONS.md) trước. File đó quy định thứ tự (bản phối và chủ đề trước, âm mới sau), chính sách nguồn, lô nhập đầu tiên, các âm cần bổ sung và cách làm từ giờ.

## Mục tiêu

1. **Âm thanh.** Rà lại âm trong bản cài cơ bản, âm trong các pack và ứng viên trong kho nguồn. Đưa **Tiếng chim** thành nhóm dễ tìm bằng bản thu đã có. Bổ sung **giọt nước thu trong hang thật** và các âm có giá trị sử dụng rõ ràng, theo thứ tự ưu tiên dưới đây.
2. **Bản phối.** Giữ các bản phối sẵn hiện có, thêm bản phối có thể phát và chỉnh từng lớp. Cho phép **một cảnh có nhiều bản phối**, đổi được ngay trong Thư viện và lưu lại bản đang chỉnh bằng luồng lưu mix hiện có.
3. **Chủ đề theo mục đích nghe.** Thêm lối vào **Ngủ · Tập trung · Thư giãn** trong Thư viện. Người nghe có thể chọn mục đích rồi phát một bản phối ngay. Kết nối với hẹn giờ ngủ, phiên tập trung và bài thở hiện có.

Ưu tiên Android và iPhone về trải nghiệm. Trên desktop dùng bố cục rộng của Sonvella. Web, Windows và các bản Apple dùng thư viện đi kèm vẫn phải có trải nghiệm nghe theo mục đích hoạt động offline.

Đặt tên các cảnh theo trải nghiệm môi trường dễ hiểu ở mọi thị trường, chẳng hạn Mưa trên lều hoặc Sóng trên sỏi. Giữ địa điểm thu trong provenance và credits. Dùng [nghiên cứu nguồn âm môi trường](AMBIENT_SOURCE_RESEARCH.md) làm hàng chờ mở rộng sau các ưu tiên bên dưới.

## Bối cảnh và trình tự

- Đọc [AGENTS.md](../AGENTS.md), [chỉ mục](CONTEXT_INDEX.md), [checkpoint](NEXT_ACTIONS.md), [quy trình tiết kiệm token](../TOKEN_OPTIMIZATION.md) và tra [bảng truy vết](REQUIREMENT_TRACEABILITY.md). Với master gốc, tập trung §§6–7, §15, §§17–19, §25 và §41. Áp dụng [Audio V2](../SONVELLA_MASTER_PROMPT_2.md) cho chất lượng âm thanh và [Master V3](../SONVELLA_MASTER_PROMPT_3.md) cho phân phối. Kiểm tra và giữ nguyên từng byte của các master, giữ các thay đổi đã có trong working tree.
- Baseline đã rà ngày 5/12/2026. Starter có 6 bản mưa, gió núi và Goldberg Aria. Kế hoạch pack có 983 bản trong 50 pack. Thiên nhiên hiện hiển thị Mưa, Rừng, Biển và Sấm. Có ba bản phối sẵn **Trước cơn giông**, **Bên suối trong rừng**, **Bờ đá lúc chiều muộn**. Ba bản phối từng phát thành công trong bài test Android API 36 dùng bundletool local. Đối chiếu lại với nhánh hiện hành. [Catalog](CONTENT_CATALOG.md) · [Kiểm thử](CONTENT_TEST_REPORT.md)
- Làm theo lát cắt có thể kiểm thử. Bắt đầu từ **một nhóm âm Tiếng chim và một cảnh dùng hai bản phối**, nối qua luồng phát thật. Mở rộng các chủ đề và nhóm âm bằng catalog hiện có. Sau đó tích hợp các nguồn mới đã qua kiểm tra vào cùng luồng. Tiến hành khảo sát và lấy các bản gốc có thể truy cập hợp lệ song song với phần mã.

## 1. Duyệt và bổ sung âm thanh

### Dùng nội dung hiện có trước

- Thêm **Tiếng chim** trong Thư viện hoặc phần Thiên nhiên. Dùng ít nhất `evening_birds` trong gói miễn phí và thêm một số lựa chọn hiện có từ catalog, chẳng hạn `nps-sounds-dawnchorus_bryce` hoặc `oga-park-ambiences-park-ambience-birds`. Ghi rõ âm đơn ngắn và cảnh nền dài khi người nghe cần phân biệt. Giữ clip ngắn làm lớp điểm xuyết nếu chúng lặp gây khó chịu.
- Tạo cách tìm rõ ràng cho **Nước & hang động**, ở vị trí phù hợp với phân nhóm Thiên nhiên hiện hành. Khi chưa có bản thu hang thật đủ điều kiện, vẫn dùng được các âm suối, sóng và nước sẵn có. Nếu giới thiệu `bsb-2135`, `bsb-2136` hay `dungeon_drips` thì ghi đúng đây là không gian dựng sẵn kiểu hang.
- Tận dụng suối, gió qua cây, dế, lò sưởi, quạt, noise, các bản thu phương tiện, tiếng giấy và chuông thiền đang có. Rà mỗi ứng viên theo ID nguồn, bản thu, hash và mức khác biệt khi nghe để tránh nhân bản hàng loạt. Tìm kiếm theo tên Việt và Anh, hỗ trợ gõ không dấu bằng logic hiện có. Các bản thu hiện diện trong catalog phải dẫn được đến hành động phù hợp như Phát, Tải gói hoặc Xem yêu cầu Premium.

### Ứng viên bổ sung

Ưu tiên lấy bản gốc và nghe thử bảy bản ở bảng đầu. Mỗi ứng viên đạt tiêu chí phải xuất hiện trong đúng nhóm âm và phát qua luồng chính. Một bản thu được đưa vào bản build với đúng chất lượng và quyền tương ứng với loại build. Trên môi trường cục bộ, dùng build phát triển và chứng cứ chờ duyệt theo quy trình có sẵn. Khi không lấy được bản gốc hoặc bản thu không đạt, ghi lý do cụ thể hoặc tìm bản thu tương đương cùng tiêu chuẩn. Các bản ở bảng sau vào hàng chờ nghe so sánh và chỉ bổ sung khi thực sự tăng độ đa dạng. Các bảng ghi **ứng viên**, chưa phải danh sách asset phát hành.

| Ưu tiên | Âm cần thử | Mục đích và lưu ý | Nguồn |
|---|---|---|---|
| 1 | Giọt nước trong hang thật | Bản stereo 1:30 có dòng nước xa và giọt rơi. Nghe mức đỉnh của cú giọt và chỗ nối vòng lặp. Ưu tiên một cảnh thư giãn yên tĩnh. | [Freesound 417631](https://freesound.org/people/aurelien.leveque/sounds/417631/) |
| 2 | Mèo rừ rừ | Bản mono 1:32 dành riêng cho tiếng mèo rừ rừ. Phối với mưa trong nhà hoặc lò sưởi. Theo dõi độ gắt và tạp âm cận mic. | [BigSoundBank 1010](https://bigsoundbank.com/cat-purring-3-s1010.html) |
| 3 | Sóng nhỏ ven hồ | Bản thu Lake Ontario stereo 1:34. So sánh với sóng biển hiện có. Thử làm lớp nền Ngủ hoặc Tập trung. | [Freesound 573191](https://freesound.org/people/TRP/sounds/573191/) |
| 4 | Mưa trên tán lá | Bản thu Réunion stereo 1:02. Thử cho Ngủ và Thư giãn. | [Freesound 615747](https://freesound.org/people/nyoz/sounds/615747/) |
| 5 | Khoang thuyền neo | Bản stereo 3:40 có sóng, tiếng gỗ và ve xa. Kiểm tra các cú va và tiếng rít trước khi dùng làm nền thư giãn. | [Freesound 627067](https://freesound.org/people/KaleidacousticsAudio/sounds/627067/) |
| 6 | Suối thu dưới mặt nước | Bản mono 1:00 thu bằng hydrophone. Dùng cho phối cảnh dưới mặt nước riêng hoặc lớp âm nhỏ bên cạnh suối thu từ bờ. Giữ đúng mô tả mono. | [Freesound 733812](https://freesound.org/people/Salom%C3%A9_Lubczanski/sounds/733812/) |
| 7 | Bút chì viết trong sổ | Bản khoảng 1:05. Dùng như lớp tùy chọn cho cảnh Bàn viết. Nếu chỉ phù hợp làm hiệu ứng ngắn, chỉ dùng khi runtime hỗ trợ phát sự kiện. | [Freesound 816927](https://freesound.org/people/MeanRaccoon/sounds/816927/) |

| Ứng viên sau | Điểm cần so sánh | Nguồn |
|---|---|---|
| Chim bình minh dài | So sánh với chim chiều và các clip NPS. Bản dài khoảng 10 phút. | [Freesound 639984](https://freesound.org/people/SamsterBirdies/sounds/639984/) |
| Gió qua rặng tre | Chọn đoạn liên tục. Bản gốc có khoảng ngắt, tiếng thân tre va và sóng xa. | [Freesound 615748](https://freesound.org/people/nyoz/sounds/615748/) |
| Đài phun trong vườn | Nghe kỹ tiếng người, chim và âm nền trước khi dùng như lớp độc lập. | [Freesound 460559](https://freesound.org/people/nickmaysoundmusic/sounds/460559/) |
| Mưa trong nhà kính | So sánh với mưa cửa kính và mưa mái đi kèm. Dùng bản gốc của richwise. | [Freesound 724263](https://freesound.org/people/richwise/sounds/724263/) |
| Đồng lúa với tiếng côn trùng | Tiếng ếch, côn trùng, tắc kè. Thử ở mục Thư giãn khi âm hoạt động ở mức nghe dễ chịu. | [Freesound 244717](https://freesound.org/people/plymrphx/sounds/244717/) |
| Đêm tuyết ven cửa sổ | Kiểm tra gió giật và xe xa. | [Freesound 845502](https://freesound.org/people/TSP-Talk/sounds/845502/) |
| Rót trà | Sự kiện ngắn khoảng 15 giây cho cảnh đọc sách hoặc bên lò sưởi. Dùng khi đã có luồng phát một lần phù hợp. | [Freesound 395615](https://freesound.org/people/BeeProductive/sounds/395615/) |

### Nhập nguồn và phát hành

- Các trang nguồn trên công bố CC0 khi khảo sát. Kiểm tra lại **đúng bản thu và đúng file gốc** trước khi sử dụng. Lưu URL nguồn, tác giả, giấy phép, ngày kiểm tra, quyền thương mại, quyền phân phối offline, hash gốc và bằng chứng cho bản nhúng. Bản WAV gốc trên Freesound có thể yêu cầu đăng nhập. Dùng bản gốc lấy hợp lệ hoặc do chủ dự án cung cấp. BigSoundBank có phương án tải không cần tài khoản. Bản preview chỉ dùng để đánh giá. Sáu bản tra cứu đầu và tám bản tra cứu sau đều chưa được nhập chính thức tại thời điểm lập prompt. Ba MP3 đợt sau đã đo thử, năm lượt còn lại hết thời gian chờ. [Hồ sơ nguồn](SOURCE_ARCHIVE.md#listening-candidates--5-december-2026) · [Chính sách quyền](LICENSE_POLICY.md)
- Chỉ dùng bản thu đã tồn tại từ nguồn hợp lệ. Đặt media và evidence nhạy cảm đúng nơi ngoài Git và ngoài gói phân phối. Bảo toàn nguồn gốc và nội dung quarantine. Sử dụng pipeline hiện có để cắt, nối vòng lặp, cân gain, đo, chuyển format, cập nhật manifest, registry, credits, catalog và pack khi cần. Nhập thêm theo cách giữ nguyên ID, mapping và byte đã phát hành. Kiểm tra peak, loudness, độ ổn định và mối nối. Nghe A/B ở độ to cảm nhận tương đương, bằng tai nghe và mono khi phù hợp. Ghi riêng kết quả đo tự động, kết quả nghe và duyệt của nhà phát hành.
- Phân phối bằng Play Asset Delivery trên Android, Apple-hosted Background Assets trên Apple OS và cấu hình store đủ điều kiện. Giữ starter/bundle theo quy định cho các mục tiêu còn lại. Tái sử dụng hành vi xác nhận tải, kiểm tra hash, entitlement và giải quyết đường dẫn local. Playback offline sau khi có file. Giữ mã quyền và cấu hình giá hiện hành. Giữ các cổng asset, credits, chất lượng và phê duyệt trước mọi artifact đưa lên store. Phạm vi bàn giao là triển khai và xác minh cục bộ. Việc đăng ký tài khoản, chấp nhận điều khoản, chi phí, ký và tải lên store thuộc chủ dự án.

## 2. Cảnh và nhiều bản phối

- Dùng mô hình dữ liệu rõ ràng cho **cảnh → các bản phối**. Cảnh và bản phối có ID ổn định độc lập locale. Mỗi bản phối có tên, mô tả ngắn, ít nhất một mục đích nghe và cấu hình lớp có thể ánh xạ qua `SavedMix`. Cấu hình gồm đúng bản mưa, góc nghe, mức từng lớp tích hợp và các ID/mức lớp tải thêm. Tận dụng `maxDownloadLayers`, kiểm tra gain và số lớp qua quy tắc có sẵn. Các biến thể cùng cảnh dùng lại file khi có cùng lớp nguồn.
- Mỗi cảnh có thể phát nhanh một bản phối mặc định và có thao tác rõ để xem các bản phối khác. Mỗi bản phối hiện tên và thành phần chính. Chuyển bản phối qua `ListeningSession` và đường phát hiện tại. Sau khi phát, mở mixer với đúng các lớp và mức, để người nghe chỉnh, lưu hoặc chia sẻ bằng luồng sẵn có. Mở/phát một preset không ghi đè mix, mục yêu thích hoặc dữ liệu đã lưu của người nghe. Mix đã lưu/thay đổi là ảnh chụp cấu hình lớp và phải còn dùng được khi preset biên tập thay đổi.
- Giữ ba bản phối cũ và hành vi tương thích. Khi thiếu gói hoặc một lớp không thể dùng, xác định đúng lý do và gói cần thiết. Tải theo xác nhận của người nghe. Họ có thể quay lại phát sau khi đủ gói. Nếu có phiên bản offline riêng, hiện tên của phiên bản đó. Giữ mix đang phát và các cài đặt khi không thể nạp bản phối mới. Kiểm thử bấm nhanh liên tiếp, tải hoặc xóa pack trong lúc chuyển, lỗi mở file và trạng thái quyền đổi giữa lúc chọn và phát.
- Dùng một playback owner. Chuyển bản phối theo cơ chế fade/ramp hiện hành và kiểm tra đầu ra thật. Giữ gain an toàn, tránh tiếng bật, lệch trạng thái media session hoặc lớp cũ còn phát. Các trường dữ liệu phiên cũ, mix code, yêu thích và đồng bộ tùy chọn phải tiếp tục đọc được. Ưu tiên mở rộng lớp preset biên tập mà không đổi schema lưu cá nhân.

### Bộ phối ban đầu

Đích cho đợt này là **ít nhất sáu bản phối dùng được**, mỗi mục đích có ít nhất hai bản khi có catalog phù hợp và ít nhất một bản dùng toàn âm đi kèm trên mọi nền tảng. Một cảnh phải có ít nhất hai biến thể khác nhau về lớp hoặc phối cảnh, với **Mưa bên cửa sổ** là ví dụ ưu tiên. Bảng dưới là điểm xuất phát. Điều chỉnh layer và gain sau khi nghe thực tế. Giữ các phiên bản phụ thuộc asset mới ở trạng thái chờ cho đến khi tích hợp được bản thật.

| Mục đích | Bản dùng âm đi kèm | Bản dùng nội dung tải thêm hiện có |
|---|---|---|
| **Ngủ** | **Mưa bên cửa sổ · Đêm yên**, mưa cửa sổ và gió núi rất nhẹ. | **Biển đêm**, sóng nhỏ bãi biển `bsb-1446` với gió xa. |
| **Tập trung** | **Mưa dưới mái · Nền đều**, dùng bản thu mái nhà và cân lớp gió để giữ nền ổn định. | **Mưa bên cửa sổ · Làm việc**, dùng cùng bản thu mưa cửa sổ và thêm Pink Noise `fs-165057` ở mức thấp. |
| **Thư giãn** | **Mưa bên cửa sổ · Piano**, cùng bản thu mưa cửa sổ, thêm Goldberg Aria nhỏ. | **Bên suối trong rừng · Chim chiều**, giữ phối `bsb-2714` + `evening_birds`. |

Sau khi có nguồn đủ điều kiện, mở rộng bằng **Hang yên tĩnh**, **Khoang thuyền neo**, **Sóng ven hồ**, **Lò sưởi và mèo rừ rừ**, **Bàn viết** hoặc **Bên suối · Dưới mặt nước**. Ưu tiên cảnh khác nhau rõ khi nghe. Lò sưởi và mưa có thể dùng lại trong nhiều cảnh bằng phối khác nhau.

## 3. Chủ đề Ngủ, Tập trung, Thư giãn

- Đặt ba mục đích nghe ở đoạn đầu của Thư viện để người dùng thấy trên điện thoại và desktop. Từ Thư viện, chạm mục đích rồi chạm **Phát** trên bản phối đã sẵn sàng. Tìm kiếm và duyệt âm riêng vẫn có lối vào quen thuộc. Với nội dung tải thêm, thể hiện trạng thái **Nghe được offline**, **Cần tải** hoặc **Cần Premium** dựa trên trạng thái thật. Không bắt buộc tải thêm để bắt đầu bất kỳ mục đích nào.
- **Ngủ.** Ưu tiên các bản thu đều, tránh sấm, tiếng kêu rõ và hiệu ứng đột ngột ở bản mặc định. Dùng lại hẹn giờ, giảm âm và màn hình tối hiện có. Đổi chủ đề hoặc phát nhạc không tự khởi động, đặt lại hay hủy hẹn giờ. Hẹn giờ là tùy chọn được người nghe chọn.
- **Tập trung.** Ưu tiên bản không lời, có lớp nền vừa phải. Cho mở cấu hình phiên Focus/Pomodoro từ chủ đề. Mở cấu hình và khởi động phiên là hai hành động có ý nghĩa riêng. Giữ trạng thái phiên Focus và lịch sử hiện có.
- **Thư giãn.** Đưa các bản phối chim, suối và piano nhẹ lên trước theo nội dung có sẵn. Có lối mở bài thở trong Rituals. Người nghe có thể phát một bản phối mà không mở bài thở.
- Dùng artwork, typography và motion hiện có. Có thể gợi sắc thái đêm, gọn nhẹ, thiên nhiên qua hình sẵn có và màu nhấn của chủ đề. Giữ dark mode, giảm chuyển động, tương phản, kích thước vùng chạm, điều hướng bàn phím và nhãn screen reader. Dùng đúng ngôn ngữ Việt/Anh. Chủ đề trong yêu cầu này là mục đích nghe. Mục tiêu 30 giao diện hình ảnh trong master được theo dõi trong phạm vi riêng.

## Mã nguồn và kiểm thử

Điểm vào chính gồm [định nghĩa Thiên nhiên](../lib/content/nature_listening.dart), [Library](../lib/ui/library.dart), [catalog](../lib/content/catalog.dart), [Downloads](../lib/content/shelf.dart), [session](../lib/session.dart), [lớp tải thêm](../lib/downloaded_layers.dart), [hẹn giờ](../lib/controls.dart), [Rituals](../lib/rituals/rituals_view.dart), [mix code](../lib/mix_code.dart) và [chuỗi bản địa hóa](../assets/l10n/). Dùng API và design system hiện hành. Khi đụng tới pack, đọc [kiến trúc phân phối](CONTENT_DELIVERY_ARCHITECTURE.md), [cài đặt](STORE_CONTENT_SETUP.md) và [bộ công cụ audio](../tools/audio/).

| Kiểm tra | Điều kiện chấp nhận |
|---|---|
| Catalog và tìm kiếm | Tìm được chim và các nhóm đã bổ sung bằng tên Việt, Anh và tiếng Việt không dấu. Lọc theo catalog thực tế của từng nền tảng. Bản thu mới có quyền, hash, credits và dữ liệu xử lý tương ứng. |
| Nhiều bản phối | Một cảnh có ít nhất hai biến thể. Phát từng biến thể cho đúng lớp/gain và cập nhật mixer. Lưu và mở lại bản đã sửa, kể cả khi preset biên tập đổi. Ba preset cũ vẫn phát. |
| Chủ đề và starter | Mỗi chủ đề có một bản phát offline từ bundle mà không cần tài khoản hoặc pack. Trên catalog đầy đủ, mỗi chủ đề có ít nhất hai bản. Thao tác hẹn giờ, Focus và bài thở hoạt động khi người nghe chủ động chọn. |
| Gói nội dung | Gói vừa tải chơi được offline sau xác minh. Kiểm tra thiếu gói, gói lỗi hoặc bị xóa, Premium hết hạn và hủy tải. Không thay đổi mix đang nghe khi chọn một bản chưa sẵn sàng. |
| Tương thích | Kiểm tra mix code, bản lưu cũ, yêu thích, sync và chuyển nhanh qua nhiều bản phối. Màn hình hẹp/rộng, text scaling, nhãn trợ năng và reduced motion vẫn đúng. |
| Audio thật | Kiểm tra nối vòng, chuyển, pause/resume và hoạt động khi app ra nền ở môi trường có thể test. Tách widget test, emulator, browser, thiết bị thật và nghe duyệt của người. |

Chọn Flutter/Dart phù hợp `pubspec.yaml`, hướng dẫn hiện tại dùng Flutter 3.50.1/Dart 3.14.0 và Python 3.14. Có thể dùng SDK tương thích đã cài thay cho executable trên PATH. Chạy các lệnh tương đương theo hệ điều hành và ghi lại phiên bản thực tế.

```powershell
flutter analyze
flutter test test/ui_flow_test.dart test/download_layers_test.dart test/content_delivery_test.dart test/mix_code_test.dart test/sleep_timer_test.dart test/rituals_test.dart
flutter test test/sync_devices_test.dart test/drive_sync_test.dart
py -3.14 -m unittest discover -s tools/audio -p test_content_release.py
py -3.14 tools/project/build.py web --development
py -3.14 tools/project/build.py apk --development
py -3.14 tools/project/trace.py
py -3.14 tools/project/trace.py --check
```

Chạy test audio/PAD trên Android API 36 với bundletool local theo [quy trình pack](STORE_CONTENT_SETUP.md) nếu thay pack hoặc luồng tải. Dùng Chrome hoặc Safari trên starter Web để kiểm tra phát offline sau khi cache sẵn. Với iOS/macOS, cần Mac/Xcode và app group đúng cấu hình. Ghi chính xác trường hợp thiếu môi trường. Dùng thiết bị thật cho sign-off routing, khóa màn hình, phát qua đêm và hiệu năng pin/nhiệt. Engine giả và screenshot có giá trị trong đúng phạm vi của chúng. Giữ log đầy đủ trong khu vực QA local, đưa kết quả ngắn vào tài liệu.

## Bàn giao

- Cập nhật catalog, asset/credits, bằng chứng kiểm thử, trạng thái, backlog, quyết định có thay đổi và checkpoint tương ứng với phần đã làm. Regenerate trace sau khi đổi evidence. Dùng trạng thái master §41 có platform, phạm vi và kết quả cụ thể.
- Chốt **bảng âm tái sử dụng, âm mới đã nhập, ứng viên còn chờ, lý do cụ thể**, kèm tên bản phối, chủ đề và khả năng phát offline theo nền tảng. Giữ các bộ đếm ứng viên, đã review và đã phát hành riêng biệt.
- Xác minh đủ cả ba yêu cầu qua luồng UI chính và kiểm tra diff cuối. Nếu còn chặn bởi bản gốc, duyệt quyền/nghe, thiết bị hay store, chỉ rõ phần nào cần chủ dự án và phần nào đã hoàn thành cục bộ.
