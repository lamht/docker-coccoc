# docker-coccoc --- Yêu cầu triển khai dự án

## 1. Mục tiêu

Xây dựng một dự án Docker Compose chạy trình duyệt **Cốc Cốc** trong môi
trường desktop Linux có thể truy cập từ trình duyệt web. File tải xuống
phải được lưu trực tiếp vào một thư mục trên máy Linux host, không bị
mất khi container được tạo lại.

**Tên repository GitHub:** `docker-coccoc`

**Mô tả repository đề xuất:**

> Dockerized Cốc Cốc browser with a web-accessible desktop, persistent
> browser profile, and host-mounted downloads directory.

## 2. Yêu cầu chức năng

### Bắt buộc

-   Chạy bằng Docker Compose.
-   Truy cập desktop từ xa qua trình duyệt web trong mạng LAN.
-   Chạy **đúng trình duyệt Cốc Cốc**, không tự động thay bằng
    Chromium/Chrome nếu Cốc Cốc chưa cài được.
-   Tự động cài Cốc Cốc trong quá trình build image; không yêu cầu người
    dùng cài thủ công mỗi lần container khởi động.
-   Giữ nguyên profile trình duyệt qua các lần restart/recreate
    container.
-   Map thư mục tải xuống từ host vào container.
-   Lưu cấu hình XFCE trong repository theo bố cục Mint: thanh menu tối ở
    phía trên, thanh tác vụ ở phía dưới, theme GTK tối, biểu tượng Adwaita
    và hình nền tím; đặt nút cửa sổ ở bên phải. Đảm bảo panel, nút và mục
    menu có vùng chạm tối thiểu 44px. Áp dụng bố cục cho profile `/config`
    đã tồn tại nhưng giữ nguyên các tùy chọn profile không liên quan.
-   Đặt thư mục download mặc định của Cốc Cốc thành `/downloads` nếu
    phiên bản Cốc Cốc hỗ trợ chính sách này; nếu không, cung cấp hướng
    dẫn đặt trong phần Settings của trình duyệt.
-   Khởi động lại tự động khi Docker host reboot.
-   Có README tiếng Anh hoặc tiếng Việt với hướng dẫn build, chạy, cập
    nhật và xử lý lỗi.
-   Có lệnh kiểm tra trạng thái, log và dung lượng image.

### Nên có

-   Cấu hình UID/GID của user host qua biến môi trường.
-   Múi giờ cấu hình được, mặc định `Asia/Ho_Chi_Minh`.
-   Dùng `shm_size` đủ cho trình duyệt.
-   Health check hoặc hướng dẫn kiểm tra dịch vụ.
-   Không chạy container ở chế độ privileged.
-   Không mount Docker socket vào container.
-   Không đưa mật khẩu, token hoặc thông tin cá nhân vào Git.
-   Pin phiên bản base image khi cần tái lập build; có hướng dẫn cập
    nhật image định kỳ.

## 3. Lựa chọn nền tảng

### Nền tảng khuyến nghị: LinuxServer Webtop Ubuntu XFCE

Dùng image nền:

``` dockerfile
FROM lscr.io/linuxserver/webtop:ubuntu-xfce
```

Lý do: - Webtop cung cấp desktop truy cập qua trình duyệt web. -
Ubuntu/Debian tương thích với định dạng gói `.deb` mà Cốc Cốc Linux phân
phối. - XFCE thường nhẹ hơn môi trường KDE đầy đủ.

### Không chọn Alpine làm nền tảng chính

Cốc Cốc Linux được phân phối dưới dạng gói `.deb`; Alpine dùng `apk` và
musl libc. Vì vậy không được giả định rằng gói `.deb` có thể cài hoặc
chạy trực tiếp trên Alpine. Chỉ chọn Alpine nếu đã có phương án tương
thích được kiểm thử và có kiểm thử tự động xác nhận Cốc Cốc thực sự khởi
chạy.

### Nguồn tham khảo

-   Webtop: https://github.com/linuxserver/docker-webtop
-   Tài liệu Webtop: https://docs.linuxserver.io/images/docker-webtop/
-   Trang tải Cốc Cốc: https://coccoc.com/download/linux

Trước khi triển khai, phải xác minh URL repository/gói `.deb` chính thức
và hướng dẫn cài đặt Linux mới nhất. Không tự đoán URL file `.deb`, tên
package, signing key hoặc repository.

## 4. Cấu trúc repository mong muốn

``` text
docker-coccoc/
├── Dockerfile
├── docker-compose.yml
├── .dockerignore
├── .gitignore
├── .env.example
├── README.md
├── scripts/
│   └── healthcheck.sh
└── docs/
    └── TROUBLESHOOTING.md
```

Thư mục runtime được tạo trên host, không commit vào Git:

``` text
config/       # profile và cấu hình Webtop/trình duyệt
downloads/    # file tải xuống
```

Không commit nội dung của `config/`, `downloads/`, cache, cookie,
profile hoặc file tải về.

## 5. Docker Compose

Compose phải có service `browser` và các yêu cầu sau:

-   `container_name`: `coccoc-browser`
-   Compose project name: `coccoc`
-   Build image từ `Dockerfile` trong repository.
-   Publish HTTPS Webtop bằng cổng host mặc định `3002`, map tới TLS
    listener nội bộ `3001`. Không publish HTTP không mã hóa.
-   Volume profile: `./config:/config`
-   Volume tải file: `./downloads:/downloads`
-   `restart: unless-stopped`
-   `shm_size` mặc định `1gb` hoặc cao hơn nếu kiểm thử cho thấy cần.
-   Cho phép user namespace để sandbox tích hợp của Cốc Cốc hoạt động;
    cho phép GTK tạo mount namespace cho image-loader sandbox; không chạy
    trình duyệt với `--no-sandbox`.
-   Múi giờ mặc định `Asia/Ho_Chi_Minh`.
-   Cho phép cấu hình `PUID` và `PGID` qua `.env`.
-   Không bật `privileged: true`.

Ví dụ cấu hình mong muốn:

``` yaml
name: coccoc

services:
  browser:
    build:
      context: .
      dockerfile: Dockerfile
    container_name: coccoc-browser
    environment:
      PUID: "${PUID:-1000}"
      PGID: "${PGID:-1000}"
      TZ: "${TZ:-Asia/Ho_Chi_Minh}"
    ports:
      - "${WEBTOP_HTTPS_PORT:-3002}:3001"
    volumes:
      - ./config:/config
      - ${DOWNLOAD_DIR:-./downloads}:/downloads
    # Cốc Cốc và GTK image-loader sandbox cần namespace lồng nhau.
    security_opt:
      - seccomp=unconfined
      - apparmor=unconfined
    shm_size: "1gb"
    restart: unless-stopped
```

## 6. Yêu cầu đối với Dockerfile

Dockerfile hoàn chỉnh phải:

1.  Dùng Webtop Ubuntu XFCE làm base.
2.  Cài các công cụ cần thiết để tải và xác minh gói Cốc Cốc.
3.  Lấy Cốc Cốc từ nguồn chính thức đã xác minh.
4.  Xác minh chữ ký hoặc checksum khi nhà phát hành cung cấp cơ chế
    tương ứng.
5.  Cài gói `.deb` cùng các dependency cần thiết.
6.  Dọn cache apt và file cài đặt tạm để giảm dung lượng layer.
7.  Đảm bảo Cốc Cốc chạy được trong desktop Webtop dưới user được hỗ trợ
    bởi image.
8.  Giữ nguyên cơ chế khởi động/init của Webtop; không ghi đè entrypoint
    hoặc command mặc định nếu không thật sự cần.
9.  Không tải binary từ URL không rõ nguồn gốc.
10. Build thất bại rõ ràng nếu không tải được gói hoặc cài đặt thất bại;
    không âm thầm tiếp tục với Chromium thay thế.

Trang Cốc Cốc Linux hiện hướng dẫn cài Ubuntu/Debian qua APT:

``` text
Key: https://browser-linux.coccoc.com/deb/public.gpg
Repository: https://browser-linux.coccoc.com/deb/ stable main
Package: coccoc-browser-stable
```

Dockerfile phải lấy key và package metadata từ repository HTTPS chính
thức, cấu hình key bằng `signed-by`, và để APT xác minh chữ ký repository.
Không cần truyền URL `.deb` thủ công hoặc đoán URL tải trực tiếp.

## 7. Cấu hình download

-   Đường dẫn bên trong container: `/downloads`.
-   Đường dẫn host mặc định trong dự án: `./downloads`.
-   Cho phép đổi đường dẫn host bằng `COCCOC_DOWNLOAD_DIR`.
-   Tiếp tục hỗ trợ `DOWNLOAD_DIR` như biến tương thích ngược.
-   Tạo thư mục trước khi chạy.
-   Đảm bảo user trình duyệt có quyền ghi.
-   Đặt quyền `/downloads` thành `777` ở mỗi lần container khởi động để
    khắc phục quyền ghi trên bind mount; thao tác này cũng cho phép mọi
    user trên host ghi vào thư mục.
-   Không đặt download vào `/config` hoặc filesystem tạm của container.
-   Nếu có thể áp dụng policy quản lý download của Cốc Cốc/Chromium, cấu
    hình download mặc định là `/downloads` và tắt hộp thoại chọn vị trí.
-   Áp dụng managed policy `DownloadDirectory=/downloads` và
    `PromptForDownloadLocation=false`.
-   Nếu policy không được phiên bản Cốc Cốc hỗ trợ, hướng dẫn người dùng
    vào Settings → Downloads và đặt `/downloads`.
-   Kiểm thử tải file nhỏ, file lớn và file có tên Unicode; xác nhận
    file xuất hiện ở host.

Ví dụ kiểm tra:

``` bash
ls -lah ./downloads
docker exec coccoc-browser sh -lc 'test -w /downloads && echo writable'
```

## 8. Profile và dữ liệu

-   Profile phải tồn tại sau `docker compose restart`.
-   Profile phải tồn tại sau khi recreate container.
-   Không xóa `./config` khi cập nhật image.
-   Cung cấp hướng dẫn backup trước khi cập nhật.
-   Giải thích rằng profile có cookie/session và dữ liệu nhạy cảm; bảo
    vệ quyền truy cập thư mục này.
-   Không chia sẻ hoặc commit profile lên GitHub.

## 9. Bảo mật mạng

-   Mặc định chỉ khuyến nghị truy cập trong LAN hoặc qua VPN.
-   Không mở trực tiếp Webtop ra Internet nếu chưa có lớp xác thực và
    HTTPS phù hợp.
-   `seccomp=unconfined` và `apparmor=unconfined` nới lỏng các bộ lọc của
    Docker để sandbox riêng của Cốc Cốc và GTK tạo namespace cần thiết.
    Chỉ dùng trên host đáng tin cậy, giới hạn Webtop vào LAN/VPN; không
    thêm `privileged: true` hoặc `--no-sandbox`.
-   Nếu cần truy cập từ xa, đề xuất reverse proxy có TLS và
    authentication, hoặc VPN.
-   Không đưa mật khẩu vào Dockerfile hoặc Git.
-   Ghi rõ rằng người có quyền truy cập desktop có thể dùng trình duyệt
    và các ứng dụng trong container.
-   Cân nhắc bind cổng vào `127.0.0.1` nếu chỉ truy cập qua reverse
    proxy trên cùng host.
-   Không dùng `privileged: true`, không mount `/var/run/docker.sock`.

## 10. Tài liệu README cần có

README phải giải thích:

1.  Dự án làm gì và không làm gì.
2.  Lý do chọn Ubuntu XFCE thay vì Alpine.
3.  Yêu cầu hệ thống: Docker Engine và Docker Compose plugin.
4.  Cách clone repository.
5.  Cách cấu hình `.env`.
6.  Cách tạo thư mục `config` và `downloads`.
7.  Cách build và chạy.
8.  URL truy cập giao diện.
9.  Vị trí file download trên host.
10. Cách đặt thư mục download trong Cốc Cốc.
11. Cách xem log, restart, stop và cập nhật.
12. Cách backup profile.
13. Cách xử lý lỗi package, quyền ghi, trình duyệt không khởi động,
    blank screen và thiếu shared memory.
14. Các lưu ý bảo mật.

Các lệnh cơ bản cần được ghi:

``` bash
cp .env.example .env
mkdir -p config downloads
docker compose build
docker compose up -d
docker compose logs -f browser
docker compose ps
docker compose restart
docker compose down
```

Không dùng `docker compose down -v` trong hướng dẫn thông thường vì có
thể xóa dữ liệu volume được quản lý bởi Docker.

## 11. Biến môi trường

Tạo `.env.example` tối thiểu gồm:

``` dotenv
PUID=1000
PGID=1000
TZ=Asia/Ho_Chi_Minh
WEBTOP_HTTPS_PORT=3002
DOWNLOAD_DIR=./downloads
```

`.env` thật phải được thêm vào `.gitignore`.

## 12. Kiểm thử nghiệm thu

Chỉ coi dự án hoàn thành khi tất cả các kiểm tra sau đạt:

-   [ ] `docker compose config` chạy thành công.
-   [ ] Docker image build thành công trên kiến trúc mục tiêu.
-   [ ] Container khởi động và Webtop truy cập được.
-   [ ] Cốc Cốc thực sự được cài và mở được; không chỉ có Chromium.
-   [ ] Không có lỗi thư viện hệ thống nghiêm trọng khi khởi động trình
    duyệt.
-   [ ] Download mặc định vào `/downloads`.
-   [ ] File tải xuống xuất hiện trong thư mục host đã map.
-   [ ] User container có quyền ghi và tạo thư mục con.
-   [ ] Profile và cài đặt vẫn còn sau restart.
-   [ ] Profile và cài đặt vẫn còn sau recreate container.
-   [ ] Cấu hình XFCE do repository quản lý được áp dụng sau recreate mà vẫn
    giữ các tùy chọn profile không liên quan.
-   [ ] Container tự khởi động sau Docker restart.
-   [ ] README phản ánh đúng các lệnh và cổng đang dùng.
-   [ ] Không chứa secret, profile hoặc file download trong Git.
-   [ ] Dung lượng image cuối được đo bằng `docker image ls` hoặc
    `docker system df -v`, không chỉ ước lượng.
-   [ ] Đã kiểm tra cập nhật Cốc Cốc và base image.

## 13. Lệnh kiểm tra và bảo trì

``` bash
# Xem trạng thái
docker compose ps

# Xem log
docker compose logs --tail=200 browser

# Build lại sau khi thay Dockerfile
docker compose build --pull

# Khởi chạy bản build mới
docker compose up -d

# Xem dung lượng image và layer
docker image ls
docker system df -v

# Kiểm tra thư mục tải xuống
find ./downloads -maxdepth 2 -type f -printf '%p (%s bytes)\n'
```

Trước khi cập nhật, sao lưu profile:

``` bash
tar -czf "config-backup-$(date +%F-%H%M%S).tar.gz" config
```

## 14. Những điều không được giả định

-   Không khẳng định Cốc Cốc Linux hoạt động trên Alpine nếu chưa kiểm
    thử.
-   Không giả định URL `.deb`, tên package, signing key hoặc apt
    repository là cố định nếu chưa xác minh từ nguồn chính thức.
-   Không tuyên bố image có dung lượng chính xác trước khi build và đo
    thực tế.
-   Không khẳng định download policy hoạt động nếu chưa kiểm thử trên
    phiên bản Cốc Cốc được cài.
-   Không âm thầm chuyển sang Chromium nếu cài Cốc Cốc thất bại.
-   Không tuyên bố dịch vụ được bảo vệ an toàn khi chỉ publish cổng
    Webtop.

## 15. Kết quả bàn giao

Repository `docker-coccoc` được xem là sẵn sàng khi có:

-   `Dockerfile` cài Cốc Cốc từ nguồn chính thức đã xác minh.
-   `docker-compose.yml` chạy được.
-   `.env.example`, `.gitignore`, `.dockerignore`.
-   `README.md` đầy đủ.
-   Hướng dẫn backup, cập nhật và troubleshooting.
-   Kết quả build và kiểm thử thực tế, gồm dung lượng image.
-   Xác nhận file tải xuống được ghi vào thư mục host.

## 16. Build Docker trên GitHub Actions

-   Workflow build image trên pull request, push lên `main`, tag `v*`
    và khi được chạy thủ công; chỉ push image cho các sự kiện không phải
    pull request.
-   Tự cài Cốc Cốc từ APT repository được hướng dẫn trên
    [trang tải Linux chính thức](https://coccoc.com/download/linux), không
    yêu cầu URL hoặc checksum nhập thủ công.
-   Push image lên GitHub Container Registry tại
    `ghcr.io/lamht/docker-coccoc`; gắn tag branch, version, commit SHA và
    `latest` cho nhánh mặc định.
-   `docker-compose.yml` phải tham chiếu image đã publish để người dùng
    có thể kéo image và chạy service mà không cần build cục bộ.
-   Nếu cần tải image không đăng nhập, đặt package trên GHCR thành
    public sau lần publish đầu tiên; nếu để private, người dùng phải đăng
    nhập GHCR trước khi chạy Compose.
