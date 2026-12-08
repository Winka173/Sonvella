# Lô nghe mở rộng 1 · tải và đo (06/12/2026)

Nhánh `sounds-intake-1206`. Theo [quyết định đã chốt](../LISTENING_EXPANSION_DECISIONS.md) mục 3, hàng "Nhập trước (CC0)". Cả 12 bản đã có file gốc, hash, giấy phép CC0 kiểm ngày 06/12/2026 và trang nguồn lưu cục bộ. Hồ sơ: `content/provenance/catalog-intake/freesound/candidates-listening-1206.json` và `content/provenance/catalog-intake/bigsoundbank/candidates-listening-1206.json`.

Trạng thái: **ứng viên**. Chưa duyệt, chưa phát hành, chưa đụng pack nào. Bộ đếm: ứng viên 12, đã review 0, đã phát hành 0.

## Đo khách quan

| Mã | Âm | Giây | Kênh | Hz | LUFS | Đỉnh dBFS | Nối vòng (mức / phổ dB) | Nhịp âm tiết | Ghi chú |
|---|---|---|---|---|---|---|---|---|---|
| fs-417631 | Giọt nước trong hang thật | 90.057 | 2 | 48000 | -45.4 | -24.9 | -1.1 / 1.1 | 1.28 | Rất nhỏ (-45 LUFS), cần nâng khoảng 20 dB; kiểm tiếng nền khi nâng. |
| fs-573191 | Sóng nhỏ ven hồ | 94.39 | 2 | 96000 | -32.3 | -5.2 | +3.8 / 2.3 | 1.02 | Cuối to hơn đầu 3.8 dB; nối vòng cần cắt hoặc crossfade. |
| fs-615747 | Mưa trên tán lá | 61.76 | 2 | 48000 | -41.3 | -8.7 | -0.7 / 1.0 | 1.51 | Nối vòng tốt. |
| fs-484723 | Mưa trên lều | 86.55 | 2 | 44100 | -31.4 | -2.4 | +7.3 / 3.0 | 1.59 | Mưa dày dần (-43 lên -36 dB/giây); chọn đoạn sau hoặc crossfade dài. |
| fs-830769 | Nền rừng lúc sáng sớm | 300.0 | 2 | 44100 | -55.5 | -35.5 | +3.3 / 0.2 | 1.04 | Rất nhỏ (-55 LUFS), nâng 30 dB sẽ lộ tiếng nền máy thu; nghe kỹ. |
| fs-828795 | Ếch bên đầm về đêm | 46.869 | 2 | 48000 | -34.5 | -18.4 | -0.6 / 0.7 | 1.37 | Nối vòng tốt. |
| fs-547232 | Sóng nhỏ lăn trên sỏi | 116.704 | 2 | 44100 | -21.1 | 0.0 | -4.8 / 4.6 | 1.0 | Đỉnh chạm 0 dBFS (không méo); sóng thay đổi tự nhiên, cần crossfade. |
| fs-401161 | Sóng nghe từ cửa hang biển | 51.897 | 2 | 44100 | -21.7 | -1.1 | -6.5 / 2.3 | 1.29 | Cuối nhỏ hơn đầu 6.5 dB; cần crossfade. |
| fs-627067 | Khoang thuyền neo | 219.959 | 2 | 48000 | -34.6 | -8.5 | -24.4 / 10.3 | 1.49 | Giây đầu và cuối là đoạn mờ dần; cắt 1 giây mỗi đầu. Tiếng kẽo kẹt không đều. |
| fs-733812 | Suối thu dưới mặt nước | 59.927 | 1 | 96000 | -39.5 | -10.8 | -3.1 / 0.2 | 1.29 | Mono 96 kHz float; công cụ nhập chỉ nhận stereo. |
| bsb-1010 | Mèo rừ rừ | 91.355 | 1 | 48000 | -26.9 | -2.6 | +4.6 / 0.4 | 1.34 | Mono 48 kHz; công cụ nhập chỉ nhận stereo. |
| bsb-0660 | Nước sôi trong ấm | 148.94 | 1 | 48000 | -28.7 | -0.7 | -19.4 / 5.3 | 1.25 | Mono. Đầu là tiếng bật công tắc và lúc nước còn nguội, 6 giây cuối là lúc tắt; chỉ đoạn sôi đều (khoảng -34 dB) dùng làm vòng. |

- LUFS: độ to tích hợp (ITU-R BS.1770). Không file nào bị cắt đỉnh.
- Nối vòng: mức và phổ của 2 giây cuối so với 2 giây đầu. Trên 3 dB thì cần cắt hoặc crossfade.
- Nhịp âm tiết: tỉ lệ dao động 3 đến 6 Hz trong dải 300 đến 3400 Hz. Lời nói thường làm chỉ số này cao rõ rệt; cả 12 bản ở mức 1.0 đến 1.6, không có dấu hiệu lời nói. Đây chỉ là bước lọc, nghe duyệt vẫn quyết định.

## Còn chờ

1. **Chủ dự án nghe duyệt** từng bản (lời nói, tiếng máy thu, cảm giác). File nằm trên máy Windows ở `F:\HandyDev\Sonvella-sounds\content\sources\catalog-intake\`, có trang nghe `review-1206.html` cùng thư mục.
2. **Ba bản mono** (733812, BigSoundBank 1010 và 0660): `tools/audio/import_recording.py` chỉ nhận stereo. Cần quyết: nhân đôi kênh thành stereo (giữ nguyên âm, không rộng) hoặc bỏ.
3. **Manifest nguồn**: `tools/audio/source_manifest.py` cần đủ mọi file nguồn trên một máy. Máy Windows chỉ có 12 file của lô này, nên chạy lại manifest trên máy có đủ kho sau khi chép file sang (USB, không qua OneDrive).


## Xử lý và duyệt (08/12/2026)

Chủ dự án duyệt toàn bộ 12 bản theo lệnh ngày 08/12 và dặn xử lý trước khi đẩy. Bộ đếm: ứng viên 12, đã review 12 (chủ dự án duyệt cả lô, ghi trong registry), đã phát hành 0 (chưa vào pack nào, chưa dựng AAB).

Cách xử lý (công cụ `tools/audio/import_recording.py`, hồ sơ trong `content/import_profiles/`):

- Ba bản mono (733812, bsb-1010, bsb-0660): nhân kênh thành hai kênh giống hệt (chủ dự án chọn không bỏ). File gốc giữ nguyên hash, bản đã nhân đôi nằm ở `content/sources/catalog-intake/stereo/`.
- Năm bản bị trần đỉnh -10 dBTP kéo nhỏ (573191, 615747, 484723, 627067, 733812): bộ giới hạn đỉnh 3 ms, chỉ chạm 0,3% mẫu to nhất, rồi mới lấy vòng. Độ to ra khoảng -28 LUFS thay vì -33 đến -44.
- Mỗi bản lấy đoạn có độ to ổn định nhất (độ lệch chuẩn thấp nhất mỗi giây), vòng nối bằng crossfade công suất đều 3 đến 4 giây với phần đuôi thu thật. fs-627067 bỏ 1,5 giây mỗi đầu. bsb-0660 chỉ lấy đoạn nước sôi đều, tránh lúc bật và tắt.
- Cả 12 bản qua kiểm tra của công cụ (nối vòng, DC, đỉnh, nhịp âm tiết). Không bản nào có lời nói theo chỉ số nhịp âm tiết 1,0 đến 1,6.

| Id | Nguồn | Bắt đầu (s) | Dài (s) | Crossfade (s) | LUFS | TP dBTP | Nối vòng / giới hạn |
|---|---|---|---|---|---|---|---|
| cave_water_drops | fs-417631 | 0 | 85 | 4 | -32.0 | -10.13 | 0.013 / 0.076 |
| lake_ripples | fs-573191 | 0 | 89 | 4 | -27.99 | -14.22 | 0.001 / 0.147 |
| rain_on_leaves | fs-615747 | 0 | 58 | 3 | -28.01 | -14.31 | 0.004 / 0.122 |
| rain_on_tent | fs-484723 | 0 | 82 | 4 | -27.99 | -15.76 | 0.016 / 0.078 |
| forest_dawn_bed | fs-830769 | 120 | 100 | 4 | -33.0 | -11.94 | 0.001 / 0.117 |
| night_frogs_pond | fs-828795 | 0 | 43 | 3 | -28.0 | -11.89 | 0.024 / 0.079 |
| pebble_waves | fs-547232 | 3 | 100 | 4 | -30.64 | -10.0 | 0.005 / 0.084 |
| sea_cave_waves | fs-401161 | 0 | 48 | 3 | -30.85 | -10.0 | 0.005 / 0.091 |
| anchored_cabin | fs-627067 | 11.5 | 100 | 4 | -28.18 | -10.0 | 0.006 / 0.047 |
| stream_underwater | fs-733812 | 0 | 56 | 3 | -33.44 | -10.0 | 0.001 / 0.018 |
| cat_purring | bsb-1010 | 1 | 86 | 4 | -31.33 | -10.0 | 0.001 / 0.013 |
| kettle_boiling | bsb-0660 | 33 | 100 | 4 | -27.99 | -13.63 | 0.000 / 0.029 |

Cần nghe kỹ sau: forest_dawn_bed và cave_water_drops (bản gốc rất nhỏ, đã nâng; nghe tiếng nền máy thu), anchored_cabin (tiếng kẽo kẹt không đều), kettle_boiling. File âm thanh nằm trong `assets/audio/` (không đưa vào git); registry và hồ sơ nhập nằm trong nhánh.
