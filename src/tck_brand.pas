{ tCleanKit – hằng số thương hiệu tinsoftware (theo TS-SKILL / docs/BRAND.md).
  Màu logo chỉ dùng cho logo & nhận diện; màu nút / chữ giao diện dùng bộ màu UI bên dưới. }
unit tck_brand;

{$mode objfpc}{$H+}

interface

const
  AppName      = 'tCleanKit';
  AppNameRest  = 'CleanKit';               // phần sau chữ "t" (màu xanh #3d9bff)
  AppKey       = 'tck';                    // khoá tKit Link / tiền tố mã kích hoạt (TCK-…)
  AppVersion   = '0.1.0';
  { nguồn cập nhật, hỏi lần lượt – nguồn đầu tiên trả lời được thì dùng luôn (tck_update):
    1. kho chỉ chứa bản phát hành (công khai) · 2. kho mã nguồn (có thể private → bỏ qua) · 3. tệp JSON trên tinsoftware.net }
  UpdateRepo   = 'tinsoftware/tCleanKit-releases';
  UpdateRepo2  = 'tinsoftware/tCleanKit';
  UpdateJsonUrl = 'https://www.tinsoftware.net/tCleanKit-update.json';
  { bộ quy tắc dọn cập nhật qua mạng (có SHA-256 trong tệp kèm) – bản nhúng trong exe luôn dùng được khi không có mạng }
  RulesUrl     = 'https://github.com/tinsoftware/tCleanKit-releases/releases/latest/download/tCleanKit-rules.json';   {noi18n}
  AppUrl       = 'https://tinsoftware.net/app/tcleankit';
  ReleasesUrl  = 'https://github.com/' + UpdateRepo + '/releases/latest';
  { hướng dẫn sử dụng – CI chép docs/*.md sang kho phát hành (công khai) khi phát hành }
  GuideUrlVi   = 'https://github.com/' + UpdateRepo + '/blob/main/docs/huong-dan-su-dung.md';
  GuideUrlEn   = 'https://github.com/' + UpdateRepo + '/blob/main/docs/user-guide.md';
  AppTagline   = 'Dọn rác máy tính, rác AI & ứng dụng an toàn';
  AppTaglineFull = 'tCleanKit – Bộ công cụ dọn rác hệ thống, trình duyệt, Zalo, cache AI & lập trình';
  Developer    = 'tinsoftware';
  DeveloperUrl = 'https://tinsoftware.net';
  DeveloperEmail = 'tinsoftware89@gmail.com';
  PrivacyNote  = 'tCleanKit chạy hoàn toàn trên máy này. Kết quả quét, nhật ký dọn và thư mục cách ly chỉ lưu trên máy, không gửi về tinsoftware.';
  { lời cam kết an toàn – hiện ở Giới thiệu, hướng dẫn, trang Dọn dẹp }
  ScopeNote    = 'tCleanKit không dùng thủ thuật hù doạ: chỉ dọn mục bạn chọn, xem trước được từng tệp; mục Cân nhắc / Chuyên gia vào cách ly để hoàn tác được.';

  { Bộ màu nhận diện (hex) }
  HexTDark   = '#FDE047';  // chữ "t" / "tin" trên nền tối
  HexTLight  = '#F87171';  // chữ "t" / "tin" trên nền sáng
  HexBlue    = '#3d9bff';  // phần còn lại của tên app, chữ "software"
  HexLogoBlue = '#60A5FA';
  HexMy      = '#3E8C66';  // dữ liệu cá nhân (danh sách loại trừ, hồ sơ dọn người dùng tự đặt)

  { Màu giao diện }
  HexNavy    = '#0F172A';  // thanh đầu
  HexNavy2   = '#1E293B';
  HexInk     = '#0F172A';
  HexText    = '#334155';
  HexMuted   = '#64748B';
  HexLine    = '#E2E8F0';
  HexSoft    = '#F1F5F9';
  HexPrimary = '#2563EB';  // nút hành động chính
  HexWarn    = '#D97706';
  HexDanger  = '#DC2626';
  HexOk      = '#15803D';  // an toàn / đã dọn
  HexLive    = '#E11D48';  // rác mới phát hiện

  { mức an toàn của quy tắc dọn (tck_rules) }
  HexSafe    = '#15803D';  // An toàn
  HexCheck   = '#D97706';  // Cân nhắc
  HexExpert  = '#DC2626';  // Chuyên gia

  { Logo chính thức (SVG, assets/brand/tck-logo.svg) }
  LogoSvg =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 850.4 850.4"><defs><linearGradient id="tck1" gradientUnit' +
    's="userSpaceOnUse" x1="237.643" y1="100.3664" x2="612.7805" y2="750.1025"> <stop offset="0" stop-color="#FFFB5' +
    '9"/> <stop offset="0.05" stop-color="#EFF16A"/> <stop offset="0.21" stop-color="#C6D697"/> <stop offset="0.38"' +
    ' stop-color="#A3C0BD"/> <stop offset="0.54" stop-color="#88AFDA"/> <stop offset="0.69" stop-color="#75A3EE"/> ' +
    '<stop offset="0.85" stop-color="#6A9BFB"/> <stop offset="1" stop-color="#6699FF"/> </linearGradient><linearGra' +
    'dient id="tck2" gradientUnits="userSpaceOnUse" x1="377.4124" y1="343.8413" x2="536.5637" y2="619.5101"> <stop ' +
    'offset="0" stop-color="#FFFB59"/> <stop offset="0.05" stop-color="#EFF16A"/> <stop offset="0.21" stop-color="#' +
    'C6D697"/> <stop offset="0.38" stop-color="#A3C0BD"/> <stop offset="0.54" stop-color="#88AFDA"/> <stop offset="' +
    '0.69" stop-color="#75A3EE"/> <stop offset="0.85" stop-color="#6A9BFB"/> <stop offset="1" stop-color="#6699FF"/' +
    '> </linearGradient></defs><path fill="url(#tck1)" d="M748.3,178.7L477.1,22.1c-32.2-18.5-71.7-18.5-103.9,0L102.' +
    '1,178.7c-32.1,18.6-51.9,52.9-51.9,90v313.1 c0,37.1,19.8,71.4,51.9,90l271.2,156.5c32.2,18.5,71.7,18.5,103.9,0l2' +
    '71.2-156.5c32.1-18.6,51.9-52.9,51.9-90V268.6 C800.2,231.5,780.4,197.3,748.3,178.7z M734.2,581.8c0,13.5-7.2,26-' +
    '18.9,32.8L444.1,771.1c-11.7,6.7-26.1,6.7-37.9,0L208.4,656.9 h-0.9l0.1-0.4L135,614.6c-11.7-6.8-18.9-19.3-18.9-3' +
    '2.8V268.6c0-13.5,7.2-26,18.9-32.8L406.3,79.3c11.7-6.7,26.1-6.7,37.9,0 l195.8,113l0.2-0.1l-0.1,0.2l75.2,43.4c11' +
    '.7,6.8,18.9,19.3,18.9,32.8L734.2,581.8z"/><path fill="url(#tck2)" d="M587.1,339.8l53-147.4l-0.2-0.1L483.2,283c' +
    '9.9,23.5,15,48.8,15,74.3c0,105.6-85.6,191.1-191.1,191.1 c-19.4,0-38.7-2.9-57.2-8.7l-42.1,116.8l0.7,0.4h263.3l7' +
    '2-199.6H599l114.2-117.4H587.1V339.8z"/><circle fill="#FF6666" cx="307" cy="417.9" r="9.4"/> <path fill="#FF666' +
    '6" d="M307,166.2c-105.6,0-191.1,85.6-191.1,191.1S201.5,548.4,307,548.4s191.1-85.6,191.1-191.1 S412.6,166.2,307' +
    ',166.2z M255.9,473.3c10.3-7.4,17.8-16.5,17.8-29.9h66.6c0.2,11.5,4.9,21.8,17.8,29.9H255.9z M442,425.8 c0,4-3.3,' +
    '7.3-7.3,7.3H179.3c-4,0-7.3-3.3-7.3-7.3V256.7c0-4,3.3-7.3,7.3-7.3h255.3c4,0,7.3,3.3,7.3,7.3V425.8z"/> <path fil' +
    'l="#FF6666" d="M419.9,263.2H194.1c-3.6,0-6.5,2.9-6.5,6.5V396c0,3.6,2.9,6.5,6.5,6.5h225.9c3.6,0,6.5-2.9,6.5-6.5' +
    'V269.7 C426.4,266.1,423.5,263.2,419.9,263.2z M276.2,354c-9.6,0-18.1,3.6-25.3,10.8c-7.2,7.2-10.8,15.7-10.8,25.3' +
    'h-1.2 c0-9.6-3.6-18.1-10.8-25.3c-7.2-7.2-15.6-10.8-25.3-10.8v-1.2c9.6,0,18.1-3.6,25.3-10.8c7.2-7.2,10.8-15.7,1' +
    '0.8-25.3h1.2 c0,9.6,3.6,18.1,10.8,25.3c7.2,7.2,15.6,10.8,25.3,10.8V354z M234.5,295.8c-6.9-6.7-1.6-16.6,7.3-15.' +
    '1l59.2,26.6l-6.9,15.1 L234.5,295.8z M343.3,383.2l-40.5-44.9c-2.9-3-3.6-6.4-1.8-10.4l4.3-9.3l0.1-0.2l4.6-10.1c2' +
    '-2.9,4.5-3.9,7.5-3.5l0.2,0 c0.5,0.1,1.1,0.2,1.6,0.4c21.1,4.2,39.6-5.1,57.3-18.7C392.2,325.9,377,361.7,343.3,38' +
    '3.2z M420.5,369.9c-5.4,0-10.1,2-14.2,6.1 c-4.1,4-6.1,8.8-6.1,14.2h-0.7c0-5.4-2-10.1-6.1-14.2c-4-4-8.8-6.1-14.2' +
    '-6.1v-0.7c5.4,0,10.1-2,14.2-6.1c4-4.1,6.1-8.8,6.1-14.2 h0.7c0,5.4,2,10.1,6.1,14.2c4,4,8.8,6.1,14.2,6.1V369.9z ' +
    'M420.5,283.7c-3.7,0-6.9,1.4-9.6,4.1c-2.8,2.7-4.1,5.9-4.1,9.6h-0.5 c0-3.7-1.4-6.9-4.1-9.6c-2.7-2.7-5.9-4.1-9.6-' +
    '4.1v-0.5c3.7,0,6.9-1.4,9.6-4.1c2.7-2.8,4.1-6,4.1-9.6h0.5c0,3.7,1.4,6.9,4.1,9.6 c2.7,2.7,5.9,4.1,9.6,4.1V283.7z' +
    '"/></svg>';

  { Phông chữ hệ sinh thái: Chakra Petch (tiêu đề, số, nút) + Exo 2 (nội dung) }
  FontHead = 'Chakra Petch';
  FontBody = 'Exo 2';

implementation

end.
