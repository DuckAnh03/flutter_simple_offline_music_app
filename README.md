# Flutter Simple Offline Music App

Ứng dụng nghe nhạc offline được xây dựng bằng Flutter. App tập trung vào việc quét nhạc trong thiết bị, import file audio thủ công, phát nhạc, quản lý playlist và lưu lại trạng thái nghe nhạc của người dùng.

## Demo

### Video
https://drive.google.com/file/d/10CCgUvQNrwZYHv9XP2yVTUNCUP0F9HYl/view?usp=sharing

### Giao diện
![alt text](screenshots/music_permission.png)
![alt text](screenshots/notification_permission.png)
![alt text](screenshots/home_screen.png)
![alt text](screenshots/now_playing_screen.png)
![alt text](screenshots/playlist_screen.png)
![alt text](screenshots/playlist_manager.png)
![alt text](screenshots/mini_play.png)
## Chức Năng Của App

### Quản lý thư viện nhạc

- Quét danh sách bài hát có sẵn trên thiết bị.
- Import nhiều file audio thủ công bằng trình chọn file.
- Hiển thị danh sách bài hát với thông tin tên bài hát, nghệ sĩ, album và ảnh bìa nếu có.
- Tìm kiếm bài hát theo tên bài hát, nghệ sĩ hoặc album.
- Tải lại thư viện nhạc bằng nút refresh.
- Xem thông tin chi tiết của bài hát, bao gồm nghệ sĩ, album và đường dẫn file.

### Phát nhạc offline

- Phát nhạc trực tiếp từ file audio trên thiết bị.
- Hỗ trợ các thao tác cơ bản: phát, tạm dừng, bài tiếp theo, bài trước đó.
- Tua bài hát theo thanh tiến trình.
- Điều chỉnh âm lượng trong màn hình đang phát.
- Hiển thị mini player ở màn hình chính khi có bài hát đang được chọn.
- Màn hình now playing hiển thị ảnh bìa, tên bài hát, nghệ sĩ, tiến trình và các nút điều khiển.

### Chế độ phát

- Phát ngẫu nhiên danh sách bài hát.
- Lặp lại danh sách phát.
- Lặp lại một bài hát.
- Tự động chuyển bài khi bài hát hiện tại kết thúc.

### Playlist cá nhân

- Tạo playlist mới.
- Thêm bài hát vào playlist.
- Xóa playlist.
- Xóa bài hát khỏi playlist.
- Mở playlist và phát toàn bộ danh sách bài hát trong playlist.

### Lưu trữ trạng thái

- Lưu danh sách playlist của người dùng.
- Lưu các file audio đã import.
- Lưu hàng đợi phát hiện tại.
- Lưu vị trí bài hát đang phát.
- Lưu bài hát đã phát gần nhất.
- Lưu trạng thái shuffle, repeat và âm lượng.
- Khôi phục trạng thái nghe nhạc khi mở lại app.

### Quyền truy cập

- Yêu cầu quyền truy cập nhạc trên thiết bị.
- Hiển thị giao diện hướng dẫn khi chưa cấp quyền.
- Cho phép mở cài đặt ứng dụng để cấp quyền lại.
- Vẫn có thể import file audio thủ công khi không quét được thư viện nhạc.

## Thư Viện Được Sử Dụng

### Dependencies

| Thư viện | Mục đích sử dụng |
| --- | --- |
| `flutter` | Framework chính để xây dựng giao diện và ứng dụng đa nền tảng. |
| `just_audio` | Phát file audio offline, điều khiển play, pause, seek, volume và loop mode. |
| `audio_service` | Chạy audio service, hỗ trợ media notification và điều khiển nhạc từ hệ thống. |
| `provider` | Quản lý state cho trình phát nhạc, playlist và giao diện. |
| `shared_preferences` | Lưu dữ liệu cục bộ như playlist, trạng thái phát, âm lượng, shuffle và repeat. |
| `path_provider` | Hỗ trợ truy cập các đường dẫn lưu trữ của ứng dụng khi cần. |
| `permission_handler` | Xin và kiểm tra quyền truy cập nhạc/bộ nhớ trên thiết bị. |
| `file_picker` | Chọn và import file audio thủ công. |
| `on_audio_query` | Quét và lấy metadata bài hát trong thư viện nhạc của thiết bị. |
| `audio_session` | Cấu hình audio session cho tác vụ nghe nhạc. |
| `rxdart` | Kết hợp các stream âm thanh để tạo playback state cho giao diện. |
| `palette_generator` | Trích xuất màu từ ảnh bìa bài hát, phục vụ hiển thị giao diện. |
| `cached_network_image` | Tải và cache ảnh từ network khi có nguồn ảnh trực tuyến. |

### Dev Dependencies

| Thư viện | Mục đích sử dụng |
| --- | --- |
| `flutter_test` | Viết và chạy test cho ứng dụng Flutter. |
| `flutter_lints` | Bộ quy tắc lint giúp code Dart/Flutter rõ ràng và nhất quán hơn. |

## Cấu Trúc Dự Án

```text
flutter_simple_offline_music_app/
|-- android/                     # Mã nguồn và cấu hình Android
|-- ios/                         # Mã nguồn và cấu hình iOS
|-- lib/
|   |-- main.dart                # Điểm khởi chạy app, khởi tạo AudioService và Provider
|   |-- models/
|   |   |-- playlist_model.dart  # Model playlist người dùng
|   |   `-- song_model.dart      # Model bài hát và metadata audio
|   |-- providers/
|   |   `-- audio_provider.dart  # State chính: phát nhạc, queue, playlist, shuffle, repeat
|   |-- screens/
|   |   |-- home_screen.dart     # Màn hình danh sách bài hát và playlist
|   |   `-- now_playing_screen.dart # Màn hình đang phát
|   |-- services/
|   |   |-- audio_player_service.dart # Xử lý phát nhạc bằng just_audio và audio_service
|   |   |-- permission_service.dart   # Xử lý xin quyền truy cập nhạc
|   |   |-- playlist_service.dart     # Quét bài hát và import file audio
|   |   `-- storage_service.dart      # Lưu/lấy dữ liệu cục bộ bằng SharedPreferences
|   `-- widgets/
|       |-- album_art.dart       # Widget hiển thị ảnh bìa bài hát
|       |-- mini_player.dart     # Thanh phát nhạc thu nhỏ
|       |-- player_controls.dart # Các nút điều khiển phát nhạc
|       |-- progress_bar.dart    # Thanh tiến trình bài hát
|       `-- song_tile.dart       # Item hiển thị một bài hát trong danh sách
|-- pubspec.yaml                 # Khai báo thông tin app và dependencies
|-- pubspec.lock                 # Khóa phiên bản dependencies
`-- README.md                    # Tài liệu mô tả dự án
```

## Cách Chạy Dự Án

```bash
flutter pub get
flutter run
```

Nếu chạy trên Android, hãy cấp quyền truy cập nhạc/bộ nhớ khi app yêu cầu để ứng dụng có thể quét thư viện nhạc trên thiết bị.
