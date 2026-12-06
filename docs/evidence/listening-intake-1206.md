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
