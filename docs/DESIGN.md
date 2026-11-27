# TwodayNote — Design plan

Ghi chú nhanh task, ý tưởng, ghi chú cho hôm nay và ngày mai, sống trên
thanh menu macOS.

## Archetype

Menu bar extra + popover + cửa sổ Cài đặt. Không có cửa sổ chính, không có
icon trên Dock (`LSUIElement`). Popover là một bảng "quick capture": nó là
nơi duy nhất để gõ, nên ô nhập được focus ngay khi mở.

## Information architecture

Một trang, hai ngày: **Hôm nay · Ngày mai**, và **Xem sau**, chọn bằng
segmented control dài bằng ô nhập (ba nút chia đều). Mỗi ngày là một danh
sách khối (block). Khối mới nằm trên cùng danh sách; kéo thả để xếp lại:

| Loại | Hiển thị | Gõ nhanh |
| --- | --- | --- |
| Task | checkbox | mặc định, hoặc `[] ` |
| Ghi chú | biểu tượng văn bản | `- ` |
| Ý tưởng | bóng đèn | `* ` |
| Tiêu đề | chữ đậm, không thẻ | `# ` |

Mỗi khối có thể kèm ảnh dán bằng ⌘V, hiện thành hàng thumbnail dưới chữ.
Khối chỉ có ảnh, không chữ, vẫn được giữ.

Task chưa xong của những ngày trước tự chuyển sang hôm nay (bật/tắt trong
Cài đặt) và có dấu quá hạn màu cam bên phải: biểu tượng chấm than và "từ T4",
hoặc "trễ 3 ngày" khi đã dời hơn một ngày. Đánh dấu xong thì dấu đó mất.

## Xem sau

Tab thứ ba, sau hai ngày: chỗ để những thứ không quan trọng, vô tình gặp
(link, đoạn trích, ảnh chụp màn hình) và muốn xem lại khi rảnh. Không thuộc
ngày nào, không có hạn, không bao giờ tự chuyển sang hôm nay. Khối mới ở đây
mặc định là Ghi chú (ngày vẫn mặc định Task), và ghi ngày lưu ("5/11") ở bên
phải. Dời qua lại bằng menu chuột phải > Dời sang.

Dán link GitHub hoặc YouTube vào Xem sau thì khối tự vào ngay dưới tiêu đề
"GitHub" hoặc "YouTube", trên các link cũ (chưa có tiêu đề thì tự tạo, ở cuối
danh sách; ghi chú mới nằm trên cùng, phía trên các mục này). Khối link hiện thẻ thay cho chữ: repo GitHub có tên,
nhãn Repo, owner/repo, số sao, ngôn ngữ, mô tả và topic; video YouTube có
thumbnail ở đầu, tiêu đề và kênh. Thông tin lấy từ API công khai của GitHub
và oEmbed của YouTube (không cần key), lưu cùng khối nên vẫn hiện khi offline;
lỗi mạng thì thử lại khi mở popover. Ở các ngày, link cũng có thẻ nhưng không
gom nhóm.

## Command map

| Hành động | Ở đâu | Phím tắt |
| --- | --- | --- |
| Mở / đóng TwodayNote | icon thanh menu | ⌃⌥N (toàn cục) |
| Thêm khối | ô nhập | Return |
| Đổi loại khối mới | menu cạnh ô nhập | gõ tiền tố |
| Chọn ngày | segmented control | ⌘1 ⌘2 |
| Mở Xem sau | tab cuối của segmented control | ⌘3 |
| Đánh dấu xong | checkbox | — |
| Sửa nội dung | bấm vào chữ | Return để xong |
| Dán ảnh | vào khối đang sửa, hoặc chờ dưới ô nhập tới khi Return; menu chuột phải > Dán ảnh | ⌘V |
| Xem ảnh lớn | bấm vào thumbnail; phủ kín popover | Esc đóng, ← → chuyển ảnh |
| Phóng to / thu nhỏ ảnh | pinch trên trackpad, ⌃ + lăn chuột (quanh con trỏ), nhấp đúp vào ảnh, nút − % + dưới ảnh | ⌘= ⌘- ⌘0 (vừa khung) |
| Kéo ảnh khi đã phóng to | kéo bằng chuột, hoặc cuộn hai ngón | — |
| Sao chép / xoá ảnh / mở bằng Xem trước | menu chuột phải trên ảnh, thanh trên trình xem ảnh | — |
| Đổi loại / dời ngày / cất vào Xem sau / xoá | menu chuột phải | — |
| Đặt / sửa / bỏ nhắc nhở | menu chuột phải > Nhắc nhở… (mọi khối trừ tiêu đề, ở cả 3 tab); bấm nhãn chuông dưới khối | Return lưu, Esc huỷ |
| Xong / nhắc lại sau 10 phút từ thông báo | nút trên thông báo của macOS; bấm thông báo mở popover ở tab của khối | — |
| Mở link / sao chép link / sửa chữ của khối link | bấm vào tên hoặc thumbnail; menu chuột phải | — |
| Sắp xếp lại | kéo thả | — |
| Xoá việc đã xong | menu ••• | — |
| Hoàn tác xoá | thông báo nhỏ trên thanh Focus | — |
| Tập trung (Pomodoro) | thanh Focus dưới đáy: chọn 15/25/45/60 phút, Bắt đầu, Tạm dừng, Tiếp tục, Dừng | — |
| Hướng dẫn sử dụng | menu •••; tự mở lần đầu | ← → lật trang, Return tiếp, Esc đóng |
| Cập nhật lên bản mới | menu ••• (có chấm trên nút ••• khi có bản mới), Cài đặt > Cập nhật | — |
| Cài đặt | menu ••• | ⌘, |
| Thoát | menu ••• | ⌘Q |

## Hướng dẫn sử dụng

Lần đầu mở app, popover tự mở với phần hướng dẫn phủ lên trên: 8 trang trượt
ngang (vuốt trackpad, ← →, hoặc nút Tiếp), chấm trang ở dưới, nút đóng ở trên.
Mỗi trang có một demo nhỏ chạy lặp, dựng bằng chính các control của app,
không dùng ảnh tĩnh: ô nhập tự gõ và Return thành khối, Picker tự chuyển ngày,
checkbox tự tick, menu chuột phải mở ra, đồng hồ Focus đếm ngược cạnh icon.
Demo chỉ chạy khi trang đang hiện; Reduce Motion và snapshot thấy một khung
đứng yên. Đóng hay bấm "Bắt đầu dùng" ở trang cuối thì không tự mở lại nữa
(`guide.seen`); mở lại bằng ••• > Hướng dẫn sử dụng.

## Nhắc nhở

Mỗi khối (task, ghi chú, ý tưởng; không phải tiêu đề) ở Hôm nay, Ngày mai hay
Xem sau đặt được một nhắc nhở: chuột phải > Nhắc nhở… mở một lớp phủ kín
popover với ba lựa chọn nhanh (Sau 1 giờ, Tối nay, Sáng mai), lịch, giờ, và
"Báo trước" (Chỉ khi tới hạn, 1, 2, 3 ngày, 1 tuần). Báo trước N ngày là thêm
một thông báo sớm N ngày, cùng giờ. Dưới chữ của khối có nhãn chuông
("Ngày mai 10:00"), màu nhấn; tới hạn mà chưa xong thì chuyển cam. Bỏ nhắc nhở
có Hoàn tác. Task đã xong thì không báo nữa.

Thông báo là của macOS (UNUserNotificationCenter), lên lịch sẵn nên vẫn tới
đúng giờ dù popover đóng. Sau mỗi lần lưu, app so danh sách cần có
(`Reminders.alerts` trong Kit) với danh sách đang chờ và thêm/bớt phần chênh;
id thông báo chứa giờ, chữ và âm thanh nên sửa gì cũng tự thay. macOS giữ 64
thông báo gần nhất: app giữ 60, bổ sung khi qua ngày và khi Mac thức dậy.
Thông báo của task có nút Đánh dấu xong; thông báo tới hạn có Nhắc lại sau 10 phút.

Cài đặt > Nhắc nhở: bật/tắt, âm thanh (Chuông TwodayNote, mặc định của macOS,
không âm thanh) với nút nghe thử, và Báo trước mặc định cho nhắc nhở mới (1
ngày). Chuông TwodayNote là `Sounds/TwodayNote-Reminder.wav` do
`tools/make_sound.swift` tạo: hai lượt bốn nốt chuông đi lên (G5 C6 E6 G6),
khác hẳn tiếng một nốt của macOS để dễ nhận ra. Xin quyền thông báo lần đầu
đặt nhắc nhở; bị chặn thì Cài đặt hiện nút mở Cài đặt hệ thống.

## Cập nhật

Cài đặt > Cập nhật hiện phiên bản ("0.4 (202611051659)") và công tắc "Tự kiểm
tra bản mới mỗi ngày" (mặc định bật). Mỗi ngày một lần (lúc mở app, mỗi giờ
xem đã đủ một ngày chưa, và sau khi Mac thức dậy), app đọc release mới nhất
của GitHub `blakenguyen97/twoday-note`. Mất mạng thì giờ sau thử lại.

Có bản mới: chấm màu nhấn trên nút •••, mục "Cập nhật lên bản …" đầu menu
•••, và trong Cài đặt có "Có gì mới" (trang release) với "Cập nhật và mở lại".
Bấm là app tải DMG của release, kiểm tra app bên trong (cùng bundle id, đúng
số phiên bản, chữ ký hợp lệ, cùng team nếu bản đang chạy có team), thay vào
đúng chỗ bản đang chạy và tự mở lại. Ghi chú không bị đụng tới. Không ghi được
vào thư mục app thì báo lỗi kèm nút "Mở trang tải".

## Ngôn ngữ và giao diện

Cài đặt > Chung > Ngôn ngữ: Tiếng Việt (mặc định) hoặc English. Đổi là popover,
Cài đặt và menu đổi ngay, không cần mở lại app; ghi chú của người dùng giữ
nguyên. Mọi chữ của app đi qua `L("…")` (TwodayNoteKit/Language.swift): khoá là
câu tiếng Việt, bảng `Strings.en` có câu tiếng Anh, `{}` là chỗ điền số hoặc tên.
LanguageTests báo lỗi nếu một `L("…")` chưa có tiếng Anh.

Cài đặt > Giao diện > Chế độ: Theo hệ thống, Sáng, hoặc Tối, đổi ngay cho
popover và cửa sổ.

Cài đặt > Giao diện > Liquid Glass: tắt thì app dùng giao diện cổ điển như
trước macOS 26 (popover, tab, nút, menu), và thanh Hoàn tác là thanh thường
thay vì kính. macOS chọn giao diện lúc app mở (khoá
UIDesignRequiresCompatibility), nên đổi xong có nút "Mở lại" ngay dưới.

Số việc còn lại hôm nay luôn hiện trong icon thanh menu (không có công tắc).

## Focus

Đếm ngược kiểu Pomodoro ở đáy popover. Thời gian còn lại chạy cạnh icon
trên thanh menu (mờ khi tạm dừng), nên không cần mở popover. Hết giờ: tiếng
"Glass", thanh menu ghi "Hết giờ" cho tới khi bắt đầu phiên mới hoặc đóng.
Không lưu qua lần mở lại app.

## Ảnh

Ảnh lưu thành file trong `Images/` cạnh `notes.json`; khối chỉ giữ tên file.
Đánh dấu xong một task là xoá ảnh của nó, có Hoàn tác. File chỉ bị xoá thật
khi không còn khối, ảnh chờ, hay Hoàn tác nào dùng tới.

## Empty states

- Hôm nay trống: "Hôm nay chưa có gì" + gợi ý gõ ở ô phía trên.
- Ngày mai trống: "Ngày mai còn trống" + cùng gợi ý.
- Xem sau trống: "Chưa có gì để xem sau" + nó dùng để làm gì.

## Feeling

**Nhanh và nhẹ.** Mở bằng một phím tắt, gõ, Return, đóng bằng Esc. Không
spinner, không hỏi xác nhận: xoá có Hoàn tác ngay tại chỗ.
