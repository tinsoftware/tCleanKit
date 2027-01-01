{ tCleanKit – cửa sổ chính (giao diện dựng bằng code theo tGKIT – docs/tGKIT.md).
  Thanh đầu (logo · Ngôn ngữ · Cỡ chữ · Hướng dẫn · Giới thiệu · Cài đặt) → hàng thẻ: Dọn dẹp (màn hình lớn – tck_stage) ·
  Chi tiết (quy tắc, chọn mục, cách tự dọn) · AI & Lập trình · Ứng dụng (Zalo) · Phần mềm · Lịch sử & cách ly · Cài đặt →
  thanh trạng thái (trạng thái · ô giới thiệu app tinsoftware).
  Luồng nền (TScanThread, TCleanThread, TBgTask, TUpdTask) không gọi ngược vào giao diện: đồng hồ 300 ms hỏi tiến độ. }
unit tck_main;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls, ExtCtrls, ComCtrls, Menus, LCLType, LCLIntf,
  Clipbrd, Math, StrUtils, tck_field, tck_ui, tck_combo, tck_menu, tck_subnav, tck_promo, tck_brand, tck_i18n, tck_sys,
  tck_rules, tck_scan, tck_clean, tck_model, tck_jobs, tck_zalo, tck_ai, tck_soft, tck_sched, tck_stage, tck_update,
  tck_guideform, tck_dialogs, tck_mcp, tck_license, tck_pro, tck_proform, tkit_link, tck_kitlink, tck_mcpclients,
  tck_relocate, tck_compact, tck_drive, tck_appsize, tck_installed, tck_sysapps, tck_report, tck_projscan, tck_vdisk, tck_procs, tck_clip, tck_clipform, tck_xmenu, tck_single, tkit_browser, tck_undelete, tck_restore, tck_upgready, tck_forecast, tck_sdks, tck_usbjunk, tck_policy, tck_uistate, tck_browserext, tck_hijack, tck_av, SyncObjs, Process, fpjson, jsonparser;

type
  { Dung lượng › Nén: một dòng thư mục }
  TCompRow = record
    Name, Dir: string;
    Admin, Measured: Boolean;
    St: TCompactStats;
  end;

  { TUpdTask – kiểm tra / tải bản mới }
  TUpdTask = class(TThread)
  public
    Download, Manual, Ok: Boolean;
    Info: TUpdateInfo;
    Zip, Err: string;
    constructor Create(ADownload, AManual: Boolean; const AInfo: TUpdateInfo);
  protected
    procedure Execute; override;
  end;

  { TRulesTask – tự tải bộ quy tắc mới ở nền (Cài đặt › Tự tải bộ quy tắc mới); chỉ tải tệp, kiểm tra & áp dụng ở luồng giao diện }
  TRulesTask = class(TThread)
  public
    FileName: string;
    Ok: Boolean;
  protected
    procedure Execute; override;
  end;

  { TBgTask – chạy một thủ tục của cửa sổ ở luồng nền (thủ tục chỉ ghi vào trường riêng, không đụng điều khiển) }
  TBgProc = procedure of object;
  TBgTask = class(TThread)
  private
    FProc: TBgProc;
  public
    Done: Boolean;
    Err: string;
    Tag: Integer;
    constructor Create(AProc: TBgProc; ATag: Integer);
  protected
    procedure Execute; override;
  end;

  { TMainForm }
  TMainForm = class(TForm)
  private
    { ===== TRƯỜNG GIAO DIỆN: mọi trường trỏ tới component do BuildUI tạo – CHỈ khai báo ở giữa FUiFirst và FUiLast,
      và CHỈ kiểu lớp TComponent (hoặc mảng tĩnh của chúng). Không string / mảng động / số / record / interface / đối tượng
      không phải component ở đây. DestroyUi (đổi ngôn ngữ / cỡ chữ) chỉ quét từ @FUiFirst tới @FUiLast và gán nil ô
      nào trỏ vào component vừa huỷ; CheckUiFields (chạy thử) kiểm tra mọi ô là nil hoặc component còn sống của form. ===== }
    FUiFirst: Pointer;
    Header: TTckHeader;
    HdrBar: TPanel;
    BtnVer, BtnAdmin, BtnLang, BtnZoom, BtnHelp, BtnAbout, BtnSettings: TTckButton;
    LangMenu, ZoomMenu, RepMenu, DriveMenu: TTckPopup;
    BtnInfoTfa: TTckButton;
    BtnReport: TTckButton;
    Pages: TPageControl;
    TabBar: TTabBar;
    TsClean, TsRules, TsStorage, TsAi, TsApps, TsSoft, TsHist, TsSettings: TTabSheet;
    StatusBar: TPanel;
    LblStatus: TLabel;
    Promo: TPromoSlot;
    // Dọn dẹp
    Stage: TStage;
    DiskBox: TPanel;
    DiskBars: array[0..3] of TDriveTile;
    LblMode: TLabel;
    // Chi tiết
    LvRules: TListView;
    ILRules: TImageList;
    EFilter: TEdit;
    BtnRScan, BtnRClean: TTckButton;
    LblSel: TLabel;
    InfoBox: TScrollBox;
    LblInfoTitle, LblInfoRisk, LblInfoDesc, LblInfoHow, LblInfoState: TLabel;
    MInfoPaths: TMemo;
    BtnInfoOpen, BtnInfoClean: TTckButton;
    // Dung lượng
    StoNav: TTckSubNav;
    LvReloc, LvComp, LvVd: TListView;
    BtnVdRun: TTckButton;
    LblReloc, LblOs, LblComp: TLabel;
    BtnOsOn, BtnOsOff, BtnCompRun, BtnCompStop: TTckButton;
    CAlgo: TTckCombo;
    // AI & Lập trình
    AiNav: TTckSubNav;
    LvStores, LvModels, LvDev: TListView;
    LblAi: TLabel;
    BtnAiScan, BtnAiDups, BtnAiDedup: TTckButton;
    // Ứng dụng
    AppNav: TTckSubNav;
    LvZPlaces, LvZAcc, LvApps: TListView;
    LblZalo: TLabel;
    // Phần mềm
    LvSoft: TListView;
    LblSoft: TLabel;
    // Phần mềm › Đã cài đặt
    SoftNav: TTckSubNav;
    LvInst, LvLeft: TListView;
    LblInst, LblLeft: TLabel;
    EInstFilter: TEdit;
    XAllPkgs: TCheckBox;
    LeftBox: TPanel;
    BtnInstStop, BtnLeftClean: TTckButton;
    BtnSoftCheck, BtnSoftUp: TTckButton;
    // Hệ thống
    PgInst, PgSysApps, PgStart, PgRun: TPanel;
    LvRun: TListView;
    LblRun: TLabel;
    XRunAll: TCheckBox;
    LvSys, LvStart: TListView;
    LblSys, LblStart: TLabel;
    ESysFilter: TEdit;
    XSysAll: TCheckBox;
    BtnSysStop: TTckButton;
    ILLevels: TImageList;
    // Lịch sử
    LvRuns: TListView;
    HistNav: TTckSubNav;                 // Lịch sử: Các lần dọn · Tìm & khôi phục · Tìm tệp đã xoá
    LvRest: TListView;
    ERestFind: TEdit;
    LblRest: TLabel;
    FUdBox: TScrollBox;
    LblUdDrive, LblUdCmd: TLabel;
    CUdSrc: TTckCombo;
    EUdDst, EUdFlt: TEdit;
    XUdExt: TCheckBox;
    MLog: TMemo;
    LblHist: TLabel;
    // Cài đặt
    SetNav: TTckSubNav;
    CLang, CZoom, CMode, CSchedKind: TTckCombo;
    XPromo, XAnim, XAutoUpd, XAutoInst, XRulesUpd, XSchedOn, XSchedIdle, XSchedAc, XMcpWrite: TCheckBox;
    XMenu: TCheckBox;                    // Cài đặt › Chung › Menu chuột phải (tck_xmenu)
    XSafeKeep: TCheckBox;                // mục An toàn cũng vào cách ly 1 ngày (Settings.SafeKeepDay)
    EProxy: TEdit;
    SQuarDays, SSchedDay, SSchedHour, SSchedFree: TTckSpin;
    MExcl, MAiDirs, MMcpCfg: TMemo;
    LblUpd, LblClean, LblPro, LblRules, LblSched: TLabel;
    FKitLbl: array[0..High(KIT_APPS)] of TLabel;
    FBrowserLbl: TLabel;   // Ứng dụng liên kết › Trình duyệt (extension tKit tinsoftware – tkit_browser, skill tkit-link mục 7d)
    FKitMove, FKitAbout: array[0..High(KIT_APPS)] of TTckButton;   // Di chuyển… (chỉ khi app đã có) · Giới thiệu dời sang trái khi ẩn
    LblInstDir: TLabel;   // Cài đặt › Bản quyền & cập nhật › Thư mục cài
    MMcpCode: TMemo;
    // Ứng dụng › Dung lượng ứng dụng
    LvAppSize: TListView;
    LblAppSize: TLabel;
    BtnAppStop: TTckButton;
    ILKinds: TImageList;
    // Sẵn sàng cập nhật · Dự báo dung lượng · USB & thẻ nhớ · Runtime & SDK
    LvReady, LvFc, LvUsb, LvSdk: TListView;
    LblFc: TLabel;
    CUsb: TTckCombo;
    // AI & Lập trình › Dự án ít dùng
    LvProj: TListView;
    LblProjInfo: TLabel;
    BtnProjStop, BtnProjClean: TTckButton;
    // Tiện ích trình duyệt · Trình duyệt bị đổi cài đặt · Phần mềm độc hại
    LvExt, LvExtJunk, LvHij, LvAvThr, LvAvSus: TListView;
    BtnExtJunk, BtnAvStop, BtnAvPua, BtnAvOffline, BtnAvApp: TTckButton;
    LblAv, LblAvSus: TLabel;
    PgExt, PgHij, PgAv: TPanel;
    FUiLast: Pointer;
    // ===== hết khối trường giao diện – dưới đây là trạng thái (giữ nguyên khi dựng lại giao diện) =====
    FVerFull, FVerShort, FVerDl: string;   // nút phiên bản (tGKIT mục 5): chữ đầy đủ / màn hình hẹp / tiến độ tải bản mới
    FDriveMenuPath: string;
    // Dọn dẹp / Dọn tuỳ chọn
    FDoneNotes, FDoneSize: TStringList;   // kết quả lần dọn gần nhất theo mục (id quy tắc=chữ): cột Ghi chú / Dung lượng khi chưa quét lại
    Timer: TTimer;   // giữ nguyên khi dựng lại giao diện (DestroyUi bỏ qua)
    FRowRule: array of Integer;     // mỗi dòng: chỉ số quy tắc · -1 - chỉ số nhóm (dòng tiêu đề nhóm)
    FRuleSortCol: Integer;          // Chi tiết: cột đang xếp (-1: thứ tự quy tắc) – xếp trong từng nhóm
    FRuleSortDesc: Boolean;
    FCollapsed: TStringList;        // Chi tiết dạng cây: nhóm đang thu gọn (id nhóm)
    FOneRes: TRuleResult;           // Chi tiết › Dọn mục này: mục đang dọn riêng (nil: dọn mục đã chọn)
    FOneSel: Boolean;
    FInfoRule: Integer;
    FUpdating: Boolean;
    // Dung lượng › Thu gọn ổ ảo
    FVd: TVDisks;
    FVdPath, FVdLog: string;
    FVdOk: Boolean;
    FVdBefore, FVdAfter: Int64;
    // Phần mềm
    FInst, FInstNew: TInstalledApps;
    FInstView: array of Integer;
    FInstSort: Integer;             // 0 dung lượng · 1 tên · 2 ngày cài
    FInstScanned, FInstCancel, FUninstOk: Boolean;
    FUninstApp, FPendingApp: TInstalledApp;
    FUninstErr, FLeftMsg: string;
    FLeft: TLeftovers;
    FLeftSel: array of Boolean;
    FRun: TRunApps;
    FRunShown: Boolean;
    FRunMemT, FRunMemA: Int64;
    FRunEnd: TRunApp;
    FRunForce, FRunEndOk: Boolean;
    FRunLeft: Integer;
    FRunErr: string;
    FClipBusyN: Integer;   // Phần mềm: Đã cài đặt · Ứng dụng cài sẵn · Khởi động cùng máy
    FSys, FSysNew: TSysApps;
    FSysView: array of Integer;
    FSysScanned, FSysCancel, FSysRemOk, FStartShown: Boolean;
    FSysErr: string;
    FSysRem: TSysApp;
    FStart: TStartupItems;
    // Lịch sử · Cài đặt
    FRest: TCleanedItems;
    XMenuCb: array of TCheckBox;         // từng lệnh, Tag = chỉ số trong XMenuItems (mảng động – ngoài khối; RebuildUI xoá trước khi dựng)
    FMcpCli: array of TLabel;   // Cài đặt › Trợ lý AI: trạng thái từng trợ lý AI (skill tkit-link mục 7a) – như XMenuCb
    // trạng thái
    FTick: Integer;
    FScanTh: TScanThread;
    FCleanTh: TCleanThread;
    FResults: TRuleResults;
    FScanned: Boolean;
    FLastRun: TRunInfo;
    FDemo: Boolean;
    FDemoT: Integer;          // demo: số nhịp đã chạy của lần quét / dọn giả
    FDemoMode: Integer;       // 0 không · 1 quét giả · 2 dọn giả
    FBg: TBgTask;
    FBgKind: Integer;
    // dữ liệu việc nền (chỉ đọc sau khi FBg.Done)
    FAiStores: TAiStores;
    FAiFiles: TAiFiles;
    FAiDups: TDupGroups;
    FAiSaved: Int64;
    FAiErr: string;
    FZalo: TZaloInfo;
    FSoft: TOutdatedArray;
    FSoftErr, FSoftIds, FSoftOut: string;
    FMoveSrc, FMoveDst, FMoveErr: string;
    FMoveOk: Boolean;
    FCancelAi: Boolean;
    FReloc: TRelocStates;
    FRelProcs: TStringArray;
    FRelApp: string;
    FRelScanned: Boolean;
    FRelWant: string;               // mục Chuyển sang ổ khác cần chọn sau khi đo xong (từ thẻ Ứng dụng)
    FOrph: TAppUse;
    FOrphMsg: string;
    FAppUse: TAppUses;
    FAppCancel, FAppScanned: Boolean;
    FProj: TProjects;
    FProjRoot, FProjMsg: string;
    // việc nền của Lịch sử (BG_UNDO / BG_PURGE / BG_RESTFIND / BG_RESTORE)
    FQRun: string;
    FQOk, FQFail, FQSkip: Integer;
    FQBytes: Int64;
    FQStage, FQSilent, FRestTr: Boolean;
    FRestQ, FRestDir: string;
    FRestNew: TCleanedItems;
    FRestIdx: array of Integer;
    FRestSearched: Boolean;
    FStartPurge: Boolean;
    FPrevStatus: string;
    FRulesDlOk: Boolean;
    FBgR: TBgTask;         // khe thứ hai: liệt kê chỉ đọc chạy song song với việc nền dài (chuyển, nén, cập nhật…)
    FBgRMsg: string;
    FProjCancel: Boolean;
    FReady, FReadyNew: TReadyChecks;
    FFc: TDriveForecasts;
    FUsbRes: TRuleResult;
    FUsbRoot, FUsbMsg: string;
    FUsbCancel, FSdkCancel, FSdkOk: Boolean;
    FSdks, FSdkNew: TSdkItems;
    FSdkSel: TSdkItem;
    FSdkErr, FFcWarn: string;
    // Tiện ích trình duyệt · Trình duyệt bị đổi cài đặt · Phần mềm độc hại
    FExts, FExtNew: TBrowserExts;
    FExtJunk, FExtJunkNew: TExtJunks;
    FExtJunkSel: array of Boolean;
    FExtCancel, FHijCancel, FAvCancel, FAvOk, FExtShown, FHijShown, FAvShown: Boolean;
    FExtMsg: string;
    FHij, FHijNew: THijackItems;
    FAv, FAvNew: TAvStatus;
    FAvThr, FAvThrNew: TAvThreats;
    FAvSus, FAvSusNew: TSuspects;
    FAvKind: TAvScanKind;
    FAvPath, FAvLog, FAvErr: string;
    FAvFound: Integer;
    FProjSel: array of Boolean;
    FComp: array of TCompRow;
    FCompExtra: TStringArray;
    FCompDir: string;
    FCompUndo, FCancelComp: Boolean;
    FCompAlgo: TCompactAlgo;
    FCompRes: TCompactStats;
    FOsState: Integer;
    FOsEnable, FOsOk: Boolean;
    FOsOut: string;
    // tiến độ việc nền (luồng nền ghi qua OnBgProg, đồng hồ đọc)
    FProgLock: SyncObjs.TCriticalSection;
    FProgCur, FBgMsg: string;
    FProgDone, FProgTotal: Int64;
    // cập nhật
    FUpd: TUpdTask;
    FRulesTh: TRulesTask;
    FUpdInfo: TUpdateInfo;
    FUpdZip, FApplyZip: string;
    FUpdReady, FRelaunch, FQuit: Boolean;
    // đổi ngôn ngữ / cỡ chữ áp dụng ngay: dựng lại giao diện trong cùng cửa sổ (RebuildUI), việc nền chạy tiếp
    FBuilt: Boolean;              // đã dựng giao diện lần đầu (BuildUI lần sau không đặt lại vị trí / kích thước cửa sổ)
    FRebuilding, FReliveQueued: Boolean;
    FRelivePending: Boolean;      // đổi lúc đang mở hộp thoại modal – áp dụng khi hộp thoại đóng
    FReliveSteps: TStringList;    // chạy thử: TCK_RELANG / TCK_REZOOM – mỗi dòng "ngôn ngữ|cỡ chữ"
    FReliveAt: QWord;
    FReliveLog: string;
    procedure QueueRelive;
    procedure ReliveAsync(Data: PtrInt);
    function CanRebuild: Boolean;
    function RebuildUI: Integer;
    procedure DestroyUi;
    function CheckUiFields: string;
    procedure RestoreBusyUi;
    procedure RelocalizeData;
    procedure ReliveTestTick;
    procedure ReliveRepaint(Data: PtrInt);
    procedure LoadLangZoomUI;
    function MkBtn(AParent: TWinControl; const Cap, AIcon: string; K: TBtnKind; Ev: TNotifyEvent): TTckButton;
    function MkBar(AParent: TWinControl): TPanel;
    function MkList(AParent: TWinControl; const Cols: array of string; const Widths: array of Integer): TListView;
    function MkNote(AParent: TWinControl; const Txt: string): TLabel;
    procedure BuildUI;
    procedure BuildCleanTab;
    procedure BuildRulesTab;
    procedure BuildAiTab;
    procedure BuildAppsTab;
    procedure BuildStorageTab;
    procedure BuildSoftTab;
    procedure BuildHistTab;
    procedure BuildSettingsTab;
    procedure LayoutHeader;
    procedure HeaderResize(Sender: TObject);
    procedure StatusResize(Sender: TObject);
    procedure DiskResize(Sender: TObject);
    procedure SetStatus(const Msg: string);
    procedure RefreshDisks;
    procedure RefreshIdle;
    // quét & dọn
    function ResultOf(RuleIdx: Integer): TRuleResult;
    function SelBytes: Int64;
    function SelFiles: Int64;
    procedure StartScan;
    procedure StopScan;
    procedure ScanFinished;
    procedure StartClean;
    procedure CleanFinished;
    procedure PushFound;
    function FoundGroups: TStageGroups;
    function ApplyCleanLog(const LogFile: string): TStageGroups;
    function DoneNote(i: Integer): string;
    function DoneSize(i: Integer): string;
    procedure StageMain(Sender: TObject);
    procedure StageDetails(Sender: TObject);
    procedure StageUndo(Sender: TObject);
    procedure StageRescan(Sender: TObject);
    procedure ScanClick(Sender: TObject);
    procedure CleanClick(Sender: TObject);
    procedure DemoTick;
    function DemoResults: TRuleResults;
    // Chi tiết
    procedure RefreshRules;
    function GroupOrder: TIntegerArray;
    procedure RulesSort(Lv: TListView; Col: Integer; Desc: Boolean);
    procedure SortRuleKids(var Kids: TIntegerArray);
    function RuleSizeCell(i: Integer): string;
    function RuleNoteCell(i: Integer): string;
    procedure RulesDrawPost(Sender: TCustomListView; Item: TListItem; State: TCustomDrawState;
      AStage: TCustomDrawStage; var DefaultDraw: Boolean);
    function GroupKids(GI: Integer): TIntegerArray;
    procedure ToggleGroup(GI: Integer);
    procedure ToggleGroupAsync(Data: PtrInt);
    procedure RulesMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure RulesDblClick(Sender: TObject);
    procedure RulesKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure ExpandAllClick(Sender: TObject);
    procedure CollapseAllClick(Sender: TObject);
    procedure RulesChecked(Sender: TObject; Item: TListItem);
    procedure RulesSelect(Sender: TObject; Item: TListItem; Selected: Boolean);
    procedure RulesDraw(Sender: TCustomListView; Item: TListItem; SubItem: Integer; State: TCustomDrawState;
      var DefaultDraw: Boolean);
    procedure RulesDrawItem(Sender: TCustomListView; Item: TListItem; State: TCustomDrawState; var DefaultDraw: Boolean);
    procedure FilterChange(Sender: TObject);
    procedure SelDefaultClick(Sender: TObject);
    procedure SelNoneClick(Sender: TObject);
    procedure ShowRuleInfo(Idx: Integer);
    procedure InfoOpenClick(Sender: TObject);
    procedure SetStageKits;
    procedure SBuyClick(Sender: TObject);
    procedure StageKit(Sender: TObject; Index: Integer);
    procedure InfoCleanClick(Sender: TObject);
    function CanCleanOne(Idx: Integer): Boolean;
    procedure InfoResize(Sender: TObject);
    procedure UpdateSelLabel;
    // Dung lượng
    procedure OsBoxResize(Sender: TObject);
    procedure OnBgProg(const Cur: string; Done, Total: Int64);
    procedure RelScanClick(Sender: TObject);
    procedure BgRelScan;
    procedure BgAppSize;
    procedure BgOrphClean;
    procedure BgRunList;
    procedure BgEndTask;
    procedure RunRefreshClick(Sender: TObject);
    procedure RunEndClick(Sender: TObject);
    procedure RunTaskMgrClick(Sender: TObject);
    procedure RunStartupClick(Sender: TObject);
    procedure ProcSelect(Sender: TObject; Item: TListItem; Selected: Boolean);
    procedure ShowRun;
    procedure DemoRun;
    function SelProc: Integer;
    procedure RefreshTray;
    procedure StageUptime(Sender: TObject);
    procedure StageRam(Sender: TObject);
    procedure StageClip(Sender: TObject);
    procedure StageShortcut(Sender: TObject; Index: Integer);
    procedure BgInstList;
    procedure BgUninst;
    procedure BgLeftClean;
    procedure InstScanClick(Sender: TObject);
    procedure InstStopClick(Sender: TObject);
    procedure InstUninstClick(Sender: TObject);
    procedure InstOpenClick(Sender: TObject);
    procedure InstFilterChange(Sender: TObject);
    procedure InstColumnClick(Sender: TObject; Column: TListColumn);
    procedure LeftCleanClick(Sender: TObject);
    procedure VdScanClick(Sender: TObject);
    procedure VdRunClick(Sender: TObject);
    procedure VdOpenClick(Sender: TObject);
    procedure BgVd;
    procedure ShowVd;
    procedure BuildExtPage(pg: TPanel);
    procedure BgExtScan;
    procedure ExtScanClick(Sender: TObject);
    procedure ShowExts;
    function SelExt: Integer;
    procedure ExtOpenClick(Sender: TObject);
    procedure ExtStoreClick(Sender: TObject);
    procedure ExtFolderClick(Sender: TObject);
    procedure BgExtJunkClean;
    procedure ExtJunkCleanClick(Sender: TObject);
    procedure BuildHijackPage(pg: TPanel);
    procedure BgHijack;
    procedure HijackScanClick(Sender: TObject);
    procedure ShowHijack;
    function SelHij: Integer;
    procedure HijackCopyClick(Sender: TObject);
    procedure HijackOpenClick(Sender: TObject);
    procedure BuildAvPage(pg: TPanel);
    procedure BgAvStatus;
    procedure AvRefreshClick(Sender: TObject);
    procedure ShowAv;
    procedure BgAvScan;
    procedure StartAvScan(K: TAvScanKind; const P, Msg: string);
    procedure AvQuickClick(Sender: TObject);
    procedure AvFullClick(Sender: TObject);
    procedure AvCustomClick(Sender: TObject);
    procedure AvStopClick(Sender: TObject);
    procedure BgAvUpdate;
    procedure AvUpdateClick(Sender: TObject);
    procedure AvPuaClick(Sender: TObject);
    procedure AvOfflineClick(Sender: TObject);
    procedure AvAppClick(Sender: TObject);
    procedure DemoSecurity;
    procedure BuildReadyPage(pg: TPanel);
    procedure BgReady;
    procedure ReadyCheckClick(Sender: TObject);
    procedure ShowReady;
    procedure ReadyScanClick(Sender: TObject);
    procedure StartScanIds(const Ids, Msg: string);
    procedure BuildForecastPage(pg: TPanel);
    procedure ForecastClick(Sender: TObject);
    procedure BuildUsbPage(pg: TPanel);
    procedure UsbRefreshClick(Sender: TObject);
    procedure UsbPickClick(Sender: TObject);
    procedure BgUsbScan;
    procedure UsbScanClick(Sender: TObject);
    procedure ShowUsb;
    procedure BgUsbClean;
    procedure UsbCleanClick(Sender: TObject);
    procedure BuildSdkPage(pg: TPanel);
    procedure BgSdkScan;
    procedure SdkScanClick(Sender: TObject);
    procedure ShowSdks;
    function SelSdk: Integer;
    procedure SdkCopyClick(Sender: TObject);
    procedure SdkOpenClick(Sender: TObject);
    procedure BgSdkRemove;
    procedure SdkRemoveClick(Sender: TObject);
    procedure DemoNewTools;
    procedure ProjScanClick(Sender: TObject);
    procedure ProjStopClick(Sender: TObject);
    procedure ProjCleanClick(Sender: TObject);
    procedure ProjOpenClick(Sender: TObject);
    procedure ProjSelect(Sender: TObject; Item: TListItem; Selected: Boolean);
    procedure BgProjScan;
    procedure BgUndo;
    procedure BgPurge;
    procedure BgRestFind;
    procedure BgRestore;
    procedure BgRulesDl;
    procedure RulesDlFinished;
    procedure BgProjClean;
    procedure ShowProj;
    procedure DemoProj;
    function ProjAt(Row: Integer; out I, J: Integer): Boolean;
    procedure LeftChecked(Sender: TObject; Item: TListItem);
    procedure ShowInst;
    procedure ShowLeft(const AppName: string);
    function SelInst: Integer;
    procedure DemoInst;
    procedure BuildSysPages;
    procedure SoftNavChange(Sender: TObject);
    procedure BgSysList;
    procedure BgSysRemove;
    procedure SysScanClick(Sender: TObject);
    procedure SysStopClick(Sender: TObject);
    procedure SysRemoveClick(Sender: TObject);
    procedure SysStoreClick(Sender: TObject);
    procedure SysFilterChange(Sender: TObject);
    procedure ShowSys;
    procedure SysSelect(Sender: TObject; Item: TListItem; Selected: Boolean);
    function SelSys: Integer;
    procedure DemoSys;
    procedure StartRefreshClick(Sender: TObject);
    procedure StartSettingsClick(Sender: TObject);
    procedure StartOpenClick(Sender: TObject);
    procedure ShowStartup;
    procedure AppScanCur(const Cur: string);
    procedure AppSizeScanClick(Sender: TObject);
    procedure AppSizeStopClick(Sender: TObject);
    procedure AppSizeCleanClick(Sender: TObject);
    procedure AppSizeMoveClick(Sender: TObject);
    procedure AppSizeOpenClick(Sender: TObject);
    procedure AppSizeSelect(Sender: TObject; Item: TListItem; Selected: Boolean);
    procedure ShowAppSize;
    function SelAppUse: Integer;
    procedure DemoAppSize;
    procedure ShowReloc;
    function SelReloc: Integer;
    procedure RelOpenClick(Sender: TObject);
    procedure RelMoveClick(Sender: TObject);
    procedure RelBackClick(Sender: TObject);
    procedure BgRelMove;
    procedure BgRelBack;
    procedure BgCompScan;
    procedure CompScanClick(Sender: TObject);
    procedure ShowComp;
    function SelComp: Integer;
    procedure CompAddClick(Sender: TObject);
    procedure CompOpenClick(Sender: TObject);
    procedure CompRunClick(Sender: TObject);
    procedure CompUndoClick(Sender: TObject);
    procedure CompStopClick(Sender: TObject);
    procedure BgComp;
    procedure OsOnClick(Sender: TObject);
    procedure OsOffClick(Sender: TObject);
    procedure BgOs;
    procedure DemoStorage;
    function WinLike: Boolean;
    // AI
    procedure AiScanClick(Sender: TObject);
    procedure AiStopClick(Sender: TObject);
    procedure AiDupsClick(Sender: TObject);
    procedure AiDedupClick(Sender: TObject);
    procedure AiAddDirClick(Sender: TObject);
    procedure AiOpenClick(Sender: TObject);
    procedure OpenInTfa(const Args: array of string; const Purpose: string);
    procedure InfoTfaClick(Sender: TObject);
    procedure AiTfaDupClick(Sender: TObject);
    procedure AppSizeTfaClick(Sender: TObject);
    procedure DriveClick(Sender: TObject);
    procedure DrivePick(Sender: TObject);
    procedure BgAiScan;
    procedure BgAiDups;
    procedure BgAiDedup;
    procedure ShowAi;
    procedure RefreshGroupList(Lv: TListView; const GroupIds: array of string);
    procedure GoDetailsGroup(Sender: TObject);
    // Zalo
    procedure ZaloScanClick(Sender: TObject);
    procedure BgZalo;
    procedure ShowZalo;
    function ZaloByDrive: string;
    function ZaloIdleNote: string;
    procedure ZaloOpenClick(Sender: TObject);
    procedure ZaloMoveClick(Sender: TObject);
    procedure ZaloBackClick(Sender: TObject);
    procedure ZaloNameClick(Sender: TObject);
    procedure ZaloAddDirClick(Sender: TObject);
    procedure ZaloDelDirClick(Sender: TObject);
    procedure ZaloCleanClick(Sender: TObject);
    procedure BgZaloMove;
    procedure BgZaloBack;
    // Phần mềm
    procedure SoftCheckClick(Sender: TObject);
    procedure SoftUpClick(Sender: TObject);
    procedure BgSoft;
    procedure BgSoftUp;
    procedure ShowSoft;
    // Lịch sử
    procedure RefreshHistory;
    procedure RunSelect(Sender: TObject; Item: TListItem; Selected: Boolean);
    procedure UndoClick(Sender: TObject);
    procedure BuildRestorePage(pg: TPanel);
    procedure BuildUndeletePage(pg: TPanel);
    procedure RestFindClick(Sender: TObject);
    procedure RestFindKey(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure RestRunClick(Sender: TObject);
    procedure RestRecycleClick(Sender: TObject);
    procedure ShowRest;
    procedure HistNavChange(Sender: TObject);
    procedure UdRefresh(Sender: TObject);
    procedure UdRecycleClick(Sender: TObject);
    procedure UdCloudClick(Sender: TObject);
    procedure UdPrevClick(Sender: TObject);
    procedure UdHistClick(Sender: TObject);
    procedure UdDstPickClick(Sender: TObject);
    procedure UdRunClick(Sender: TObject);
    procedure UdStoreClick(Sender: TObject);
    procedure PurgeClick(Sender: TObject);
    procedure PurgeOldClick(Sender: TObject);
    procedure OpenLogClick(Sender: TObject);
    procedure OpenQuarClick(Sender: TObject);
    procedure ReportClick(Sender: TObject);
    procedure ReportPick(Sender: TObject);
    function SelRun: Integer;
    // nền chung
    function StartBg(AProc: TBgProc; Kind: Integer; const Msg: string): Boolean;
    procedure BgFinished;
    procedure BgDone(t: TBgTask);
    function BgCanRun(Kind: Integer): Boolean;
    // cài đặt
    procedure LoadSettingsUI;
    procedure SaveSettingsClick(Sender: TObject);
    procedure SchedApplyClick(Sender: TObject);
    procedure SchedRemoveClick(Sender: TObject);
    procedure RulesUpdateClick(Sender: TObject);
    function InstallRulesFile(const FN: string; out Err: string): Boolean;
    procedure RulesAutoTick;
    procedure CopyMcpClick(Sender: TObject);
    procedure McpCliClick(Sender: TObject);
    procedure McpCliRefresh;
    procedure DataDirClick(Sender: TObject);
    procedure RefreshKitApps;
    procedure RefreshBrowser;
    procedure BrowserConnectClick(Sender: TObject);
    procedure BrowserRemoveClick(Sender: TObject);
    procedure KitActClick(Sender: TObject);
    procedure SInstOpenClick(Sender: TObject);
    procedure SMoveSelfClick(Sender: TObject);
    procedure MovedCheck;
    procedure SProActivate(Sender: TObject);
    procedure SCheckUpdate(Sender: TObject);
    procedure SCleanUpdates(Sender: TObject);
    procedure ShowLeftovers;
    // thanh đầu
    procedure LangClick(Sender: TObject);
    procedure LangPick(Sender: TObject);
    procedure ZoomClick(Sender: TObject);
    procedure ZoomPick(Sender: TObject);
    procedure HelpClick(Sender: TObject);
    procedure AboutClick(Sender: TObject);
    procedure SettingsClick(Sender: TObject);
    procedure ManualUpdCheck(Sender: TObject);
    procedure StartUpdCheck(Manual: Boolean);
    function AutoUpdDue: Boolean;
    procedure RefreshVerBtn;
    procedure BtnVerClick(Sender: TObject);
    procedure StartUpdDownload(Manual: Boolean);
    procedure UpdFinished;
    procedure UpdTick;
    procedure RestartToUpdate;
    procedure UpdateAdminButton;
    function NeedAdminCount: Integer;
    procedure AdminClick(Sender: TObject);
    function AskAdmin(const Why: string): Boolean;
    procedure UpdClick(Sender: TObject);
    procedure PromoHide(Sender: TObject);
    procedure PromoShowClick(Sender: TObject);
    procedure PagesChange(Sender: TObject);
    procedure TimerTick(Sender: TObject);
    procedure FormKey(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure FormCloseQuery(Sender: TObject; var CanClose: Boolean);
    procedure FormDestroy(Sender: TObject);
    procedure TestSetup;
    procedure OpenPageArg;
    procedure GoPage(const Pg: string);
    procedure HandleArgs(const Args: TStringArray);
    procedure StartScanDrive(const Drive: string);
  public
    constructor Create(AOwner: TComponent); override;
  end;

var
  MainForm: TMainForm;

implementation

var
  GAfterMoveMsg: string = '';

{ KitOnMoved của tCleanKit (skill tkit-link mục 6c): sửa phần riêng của app sau khi thư mục cài đổi chỗ –
  lịch dọn tự động (Task Scheduler / systemd / launchd trỏ vào exe dòng lệnh mới), trợ lý AI (MCP) đã thêm }
procedure TckAfterMove(const OldDir, NewDir: string);
var
  i, nm: Integer;
  ns: Integer;
  msg, err: string;
begin
  ns := 0;
  nm := 0;
  if SchedInstalled and SchedInstall(err) then
    ns := 1;
  XMenuRefresh(Store.Settings.XMenuOff);   // menu chuột phải trỏ tới exe ở chỗ mới
  KitBrowserRefresh('tck', CliPath);   // extension trình duyệt: ghi lại đường dẫn bản dòng lệnh mới   {noi18n}
  for i := 0 to High(MCP_CLIENTS) do
    if McpClientState(i).Configured and McpClientInstall(i, CliPath, [], msg) then
      Inc(nm);
  GAfterMoveMsg := Format(_('Đã sửa: %d lịch dọn tự động, %d trợ lý AI, lối tắt Desktop / Start menu.'), [ns, nm]);
end;

const
  BG_AI = 1;
  BG_DUPS = 2;
  BG_DEDUP = 3;
  BG_ZALO = 4;
  BG_MOVE = 5;
  BG_BACK = 6;
  BG_SOFT = 7;
  BG_SOFTUP = 8;
  BG_RELSCAN = 9;
  BG_RELMOVE = 10;
  BG_RELBACK = 11;
  BG_COMPSCAN = 12;
  BG_COMP = 13;
  BG_COMPOS = 14;
  BG_APPSIZE = 15;
  BG_INSTLIST = 16;
  BG_UNINST = 17;
  BG_LEFTCLEAN = 18;
  BG_SYSLIST = 19;
  BG_SYSREMOVE = 20;
  BG_PROJSCAN = 21;
  BG_PROJCLEAN = 22;
  BG_VDISK = 23;
  BG_ORPHCLEAN = 24;
  BG_RUNLIST = 25;
  BG_ENDTASK = 26;
  BG_UNDO = 27;       // hoàn tác một lần dọn (khác ổ → chép từng tệp, có thể lâu)
  BG_PURGE = 28;      // xả cách ly một lần dọn / mọi lần quá hạn (FQRun = '')
  BG_RESTFIND = 29;   // Lịch sử › Tìm & khôi phục – đọc nhật ký + bảng kê mọi lần dọn
  BG_RESTORE = 30;    // trả từng tệp đang cách ly
  BG_RULESDL = 31;
  BG_READY = 32;       // Dung lượng › Sẵn sàng cập nhật (chỉ đọc)
  BG_USBSCAN = 33;     // Dung lượng › USB & thẻ nhớ – quét (chỉ đọc)
  BG_USBCLEAN = 34;
  BG_SDKSCAN = 35;     // AI & Lập trình › Runtime & SDK (chỉ đọc)
  BG_SDKREMOVE = 36;
  BG_EXTSCAN = 37;     // Phần mềm › Tiện ích trình duyệt (chỉ đọc)
  BG_EXTCLEAN = 38;
  BG_HIJACK = 39;      // Phần mềm › Trình duyệt bị đổi cài đặt (chỉ đọc)
  BG_AVSTATUS = 40;    // Phần mềm › Phần mềm độc hại – trạng thái (chỉ đọc)
  BG_AVSCAN = 41;      // quét bằng Microsoft Defender / ClamAV
  BG_AVUPDATE = 42;    // Cài đặt › Tải bộ quy tắc mới (mất mạng không treo cửa sổ)

{ ---------- TUpdTask ---------- }

procedure TRulesTask.Execute;
var
  o: string;
begin
  Ok := RunCapture(CurlExe, ['-fsSL', '--max-time', '15', '-o', FileName, RulesUrl], o, 20000) = 0;
  if not Ok then
    DeleteFile(FileName);   // không để lại tệp tải dở
end;

constructor TUpdTask.Create(ADownload, AManual: Boolean; const AInfo: TUpdateInfo);
begin
  Download := ADownload;
  Manual := AManual;
  Info := AInfo;
  FreeOnTerminate := False;
  inherited Create(False);
end;

procedure TUpdTask.Execute;
begin
  try
    if Download then
      Ok := DownloadUpdate(Info, Zip, Err)
    else
    begin
      Info := CheckForUpdate;
      Ok := Info.Ok;
      Err := Info.Err;
    end;
  except
    on E: Exception do
    begin
      Ok := False;
      Err := E.Message;
    end;
  end;
end;

{ ---------- TBgTask ---------- }

constructor TBgTask.Create(AProc: TBgProc; ATag: Integer);
begin
  FProc := AProc;
  Tag := ATag;
  FreeOnTerminate := False;
  inherited Create(False);
end;

procedure TBgTask.Execute;
begin
  try
    FProc();
  except
    on E: Exception do
      Err := E.Message;
  end;
  Done := True;
end;

{ ---------- dựng giao diện ---------- }

function TMainForm.MkBtn(AParent: TWinControl; const Cap, AIcon: string; K: TBtnKind; Ev: TNotifyEvent): TTckButton;
begin
  Result := TTckButton.Create(Self);
  Result.Parent := AParent;
  Result.Kind := K;
  Result.Icon := AIcon;
  Result.Caption := Cap;
  Result.Height := S(34);
  Result.FitWidth;
  Result.OnClick := Ev;
  if (AParent is TPanel) and (AParent.Tag > 0) then
  begin
    Result.SetBounds(AParent.Tag, S(8), Result.Width, S(34));
    AParent.Tag := Result.Left + Result.Width + S(6);
  end;
end;

function TMainForm.MkBar(AParent: TWinControl): TPanel;
begin
  Result := TPanel.Create(Self);
  Result.Parent := AParent;
  Result.Align := alTop;
  Result.Height := S(50);
  Result.BevelOuter := bvNone;
  Result.Color := clWhite;
  Result.Tag := S(10);     // vị trí x của nút kế tiếp (xếp nút từ trái sang)
end;

function TMainForm.MkList(AParent: TWinControl; const Cols: array of string; const Widths: array of Integer): TListView;
var
  i: Integer;
  c: TListColumn;
begin
  Result := TListView.Create(Self);
  Result.Parent := AParent;
  Result.Align := alClient;
  Result.ViewStyle := vsReport;
  Result.ReadOnly := True;
  Result.RowSelect := True;
  Result.HideSelection := False;
  Result.MultiSelect := False;
  Result.BorderStyle := bsNone;
  Result.GridLines := False;
  Result.DoubleBuffered := True;
  for i := 0 to High(Cols) do
  begin
    c := Result.Columns.Add;
    c.Caption := Cols[i];
    c.Width := S(Widths[i]);
  end;
  WrapBox(Result);   // khung bo tròn + tiêu đề cột tự vẽ
end;

function TMainForm.MkNote(AParent: TWinControl; const Txt: string): TLabel;
begin
  Result := TLabel.Create(Self);
  Result.Parent := AParent;
  Result.Align := alTop;
  Result.AutoSize := False;
  Result.WordWrap := True;
  Result.ShowAccelChar := False;
  Result.Font.Color := ClrMuted;
  Result.BorderSpacing.Left := S(14);
  Result.BorderSpacing.Right := S(14);
  Result.BorderSpacing.Bottom := S(6);
  Result.Caption := Txt;
  Result.Height := S(40);
  Result.Top := 10000;   // dưới thanh nút (alTop xếp theo Top)
end;

constructor TMainForm.Create(AOwner: TComponent);
begin
  inherited CreateNew(AOwner, 1);
  FDemo := EnvUtf8('TCK_DEMO') <> '';
  FInfoRule := -1;
  FProgLock := SyncObjs.TCriticalSection.Create;
  KitOnMoved := @TckAfterMove;   // thư mục cài vừa đổi chỗ (Di chuyển…): sửa lịch dọn tự động, trợ lý AI
  // trạng thái của thẻ Dọn tuỳ chọn – tạo ở đây (không ở BuildUI) để dựng lại giao diện không mất / không rò
  FCollapsed := TStringList.Create;
  FCollapsed.Sorted := True;
  FDoneNotes := TStringList.Create;
  FDoneSize := TStringList.Create;
  FRuleSortCol := -1;
  BuildUI;
  LoadSettingsUI;
  RefreshRules;
  RefreshHistory;
  RefreshDisks;
  RefreshIdle;
  Timer := TTimer.Create(Self);
  Timer.Interval := 300;
  Timer.OnTimer := @TimerTick;
  Timer.Enabled := True;
  // xả cách ly quá hạn ở nền – ngày một lần dọn lớn hết hạn không làm cửa sổ mở chậm hàng chục giây
  if not FDemo then
  begin
    ForecastRecord;   // Dự báo dung lượng: chỗ trống mỗi ngày một dòng
    if ForecastWarning(FFcWarn) then
      SetStatus(FFcWarn);
  end;
  FStartPurge := not FDemo;   // xả quá hạn khi rảnh (TimerTick) – không chặn lệnh menu chuột phải / tKit Link lúc mở
  TestSetup;
  OpenPageArg;
  FBuilt := True;
end;

procedure TMainForm.BuildUI;
var
  i: Integer;
  mi: TMenuItem;
begin
  Caption := AppName + ' – ' + _(AppTagline);
  if not FBuilt then   // dựng lại (đổi ngôn ngữ / cỡ chữ): giữ vị trí, kích thước, trạng thái cửa sổ
  begin
    Position := poScreenCenter;
    Width := Min(S(1280), Screen.WorkAreaWidth - S(40));
    Height := Min(S(860), Screen.WorkAreaHeight - S(40));
  end;
  Constraints.MinWidth := S(900);
  Constraints.MinHeight := S(560);
  Font.Name := UIFontBody;
  Font.Size := FS(9);
  Color := ClrBg;
  KeyPreview := True;
  OnKeyDown := @FormKey;
  OnCloseQuery := @FormCloseQuery;
  OnDestroy := @FormDestroy;

  Header := TTckHeader.Create(Self);
  Header.Parent := Self;
  Header.Align := alTop;
  Header.OnResize := @HeaderResize;
  Header.OnLogoClick := @AboutClick;   // Chuẩn tKit 12/2026 (tGKIT mục 5): bấm logo = Giới thiệu
  Header.Hint := Format(_('Giới thiệu %s'), [AppName]);
  Header.ShowHint := True;
  HdrBar := TPanel.Create(Self);
  HdrBar.Parent := Header;
  HdrBar.Align := alRight;
  HdrBar.BevelOuter := bvNone;
  HdrBar.Color := ClrNavy;
  // thanh đầu đồng bộ tGKIT: nút nền tối chỉ có biểu tượng – Ngôn ngữ · Cỡ chữ · Hướng dẫn · Giới thiệu · Cài đặt
  // nút phiên bản cố định ở ĐẦU dãy nút bên phải (Chuẩn tKit 12/2026): xanh mới nhất · cam có bản mới / đang tải / chờ khởi động lại ·
  // đỏ đã cũ (bản mới đã ra ≥ 30 ngày hoặc cách ≥ 2 bản) · tối chưa kiểm tra – RefreshVerBtn
  BtnVer := MkBtn(HdrBar, AppVersion, 'refresh-cw', bkGhost, @BtnVerClick);
  BtnVer.ShowHint := True;
  // Chạy quyền quản trị: app KHÔNG BAO GIỜ tự nâng quyền – chỉ mở lại qua UAC khi người dùng bấm nút này (như tFolderAudit)
  BtnAdmin := MkBtn(HdrBar, '', 'shield-alert', bkWarn, @AdminClick);
  BtnAdmin.ShowHint := True;
  UpdateAdminButton;
  BtnLang := MkBtn(HdrBar, IfThen(IsVi, 'VI', 'EN'), 'languages', bkGhost, @LangClick);  {noi18n}
  BtnLang.Hint := 'Ngôn ngữ / Language';  {noi18n}
  BtnLang.ShowHint := True;
  BtnZoom := MkBtn(HdrBar, '', 'a-large-small', bkGhost, @ZoomClick);
  BtnZoom.IconOnly := True;
  BtnZoom.Hint := _('Cỡ chữ & giao diện') + ' (' + IntToStr(UiZoom) + '%)';
  BtnZoom.ShowHint := True;
  BtnHelp := MkBtn(HdrBar, '', 'book-open', bkGhost, @HelpClick);
  BtnHelp.IconOnly := True;
  BtnHelp.Hint := _('Hướng dẫn sử dụng tCleanKit (F1 – mở đúng mục của thẻ đang xem)');
  BtnHelp.ShowHint := True;
  BtnAbout := MkBtn(HdrBar, '', 'info', bkGhost, @AboutClick);
  BtnAbout.IconOnly := True;
  BtnAbout.Hint := _('Giới thiệu, kiểm tra bản mới, phím tắt');
  BtnAbout.ShowHint := True;
  BtnSettings := MkBtn(HdrBar, '', 'settings-2', bkGhost, @SettingsClick);
  BtnSettings.IconOnly := True;
  BtnSettings.Hint := _('Cài đặt (Ctrl+,)');
  BtnSettings.ShowHint := True;
  LangMenu := TTckPopup.Create(Self);
  for i := 0 to 2 do
  begin
    mi := TMenuItem.Create(LangMenu);
    case i of
      0: mi.Caption := 'Tiếng Việt';  {noi18n}
      1: mi.Caption := 'English';  {noi18n}
      2: mi.Caption := _('Theo hệ thống');
    end;
    mi.Tag := i;
    mi.RadioItem := True;
    mi.OnClick := @LangPick;
    LangMenu.Items.Add(mi);
  end;
  ZoomMenu := TTckPopup.Create(Self);
  for i := 0 to High(UI_ZOOMS) do
  begin
    mi := TMenuItem.Create(ZoomMenu);
    mi.Caption := IntToStr(UI_ZOOMS[i]) + '%' + IfThen(UI_ZOOMS[i] = UI_ZOOM_DEFAULT, ' · ' + _('mặc định'), '');
    mi.Tag := UI_ZOOMS[i];
    mi.RadioItem := True;
    mi.Checked := UI_ZOOMS[i] = UiZoom;
    mi.OnClick := @ZoomPick;
    ZoomMenu.Items.Add(mi);
  end;
  RefreshVerBtn;   // nút phiên bản theo lần kiểm tra trước (Store.Settings.UpdLatest) + bố cục thanh đầu

  // thanh trạng thái (1 dòng): trạng thái | ô giới thiệu app tinsoftware (góc phải)
  StatusBar := TPanel.Create(Self);
  StatusBar.Parent := Self;
  StatusBar.Align := alBottom;
  StatusBar.Height := S(30);
  StatusBar.BevelOuter := bvNone;
  StatusBar.Color := HexToColor('#E2E8F0');
  LblStatus := TLabel.Create(Self);
  LblStatus.Parent := StatusBar;
  LblStatus.ShowAccelChar := False;
  LblStatus.Font.Color := ClrText;
  Promo := TPromoSlot.Create(Self);
  Promo.Parent := StatusBar;
  Promo.Lines := 1;
  Promo.OnHideRequest := @PromoHide;
  Promo.Visible := Store.Settings.ShowPromo and Promo.HasApps;
  StatusBar.PopupMenu := TPopupMenu.Create(Self);
  StatusBar.PopupMenu.Items.Add(NewItem(_('Hiện ô giới thiệu app tinsoftware'), 0, False, True, @PromoShowClick, 0, ''));
  StatusBar.OnResize := @StatusResize;

  Pages := TPageControl.Create(Self);
  Pages.Parent := Self;
  Pages.Align := alClient;
  Pages.Font.Size := FS(9);
  Pages.ShowTabs := False;   // hàng thẻ tự vẽ (TTabBar) ở trên
  Pages.OnChange := @PagesChange;
  TabBar := TTabBar.Create(Self, Pages);
  TabBar.Icons := ['sparkles', 'list-checks', 'hard-drive', 'bot', 'app-window', 'package', 'history', 'settings'];
  TabBar.Parent := Self;
  TabBar.Align := alTop;
  TabBar.Top := 10000;
  TabBar.Font.Name := UIFontBody;
  TabBar.Font.Size := FS(10);

  BuildCleanTab;
  BuildRulesTab;
  BuildStorageTab;
  BuildAiTab;
  BuildAppsTab;
  BuildSoftTab;
  BuildHistTab;
  BuildSettingsTab;
  Pages.ActivePageIndex := 0;
  SetStatus(_('Sẵn sàng. Bấm QUÉT RÁC (F5) – quét chỉ xem, chưa xoá gì.'));
end;

procedure TMainForm.BuildCleanTab;
var
  i: Integer;
begin
  TsClean := Pages.AddTabSheet;
  TsClean.Caption := _('Dọn dẹp');
  // dải ổ đĩa trên cùng: dung lượng còn trống từng ổ + cách dọn đang dùng
  DiskBox := TPanel.Create(Self);
  DiskBox.Parent := TsClean;
  DiskBox.Align := alTop;
  DiskBox.Height := S(64);
  DiskBox.BevelOuter := bvNone;
  DiskBox.Color := clWhite;
  DiskBox.OnResize := @DiskResize;
  for i := 0 to High(DiskBars) do
  begin
    DiskBars[i] := TDriveTile.Create(Self);
    DiskBars[i].Parent := DiskBox;
    DiskBars[i].Color := clWhite;
    DiskBars[i].Visible := False;
    DiskBars[i].Cursor := crHandPoint;
    DiskBars[i].OnClick := @DriveClick;
  end;
  LblMode := TLabel.Create(Self);
  LblMode.Parent := DiskBox;
  LblMode.ShowAccelChar := False;
  LblMode.Font.Color := ClrMuted;
  Stage := TStage.Create(Self);
  Stage.Parent := TsClean;
  Stage.Align := alClient;
  Stage.OnMain := @StageMain;
  Stage.OnDetails := @StageDetails;
  Stage.OnUndo := @StageUndo;
  Stage.OnRescan := @StageRescan;
  Stage.OnKit := @StageKit;
  Stage.OnUptime := @StageUptime;
  Stage.OnRam := @StageRam;
  Stage.OnClip := @StageClip;
  Stage.OnShortcut := @StageShortcut;
  SetStageKits;
end;

const
  TBOX_URL = 'https://tbox.tinsoftware.net';   {noi18n}

{ lục giác app tKit hai bên màn hình lớn: trái tFolderAudit, tNetKit · phải tBox, tVideoAuto }
procedure TMainForm.SetStageKits;
const
  KEYS: array[0..3] of string = ('TFOLDERAUDIT', 'TNETKIT', 'TBOX', 'TVIDEOAUTO');   {noi18n}
  LINK: array[0..3] of string = ('tfa', 'tnk', '', 'tva');   {noi18n}
var
  k: array[0..3] of TStageKit;
  i, j: Integer;
begin
  for i := 0 to 3 do
  begin
    k[i] := Default(TStageKit);
    k[i].Key := KEYS[i];
    k[i].Right := i >= 2;
    if KEYS[i] = 'TBOX' then   {noi18n}
    begin
      k[i].Name := 'tBox';   {noi18n}
      k[i].Tag := _('Kho hơn 100 tiện ích trên trình duyệt');
      Continue;
    end;
    for j := 0 to High(SISTER_APPS) do
      if SISTER_APPS[j].Key = KEYS[i] then
      begin
        k[i].Name := SISTER_APPS[j].Name;
        if CurLang = 'en' then   {noi18n}
          k[i].Tag := SISTER_APPS[j].TagEn
        else
          k[i].Tag := SISTER_APPS[j].TagVi;
      end;
    k[i].Installed := not FDemo and KitFind(LINK[i]).Ok;
  end;
  if FDemo then
    k[0].Installed := True;   // ảnh mẫu: một app đã cài (chấm xanh)
  Stage.SetKits(k);
end;

procedure TMainForm.StageKit(Sender: TObject; Index: Integer);
const
  KEYS: array[0..3] of string = ('TFOLDERAUDIT', 'TNETKIT', 'TBOX', 'TVIDEOAUTO');   {noi18n}
var
  j: Integer;
begin
  if (Index < 0) or (Index > 3) then
    Exit;
  if KEYS[Index] = 'TBOX' then   {noi18n}
  begin
    OpenURL(TBOX_URL);
    Exit;
  end;
  for j := 0 to High(SISTER_APPS) do
    if SISTER_APPS[j].Key = KEYS[Index] then
    begin
      // app đã có trên máy (tKit Link) → mở app; chưa có → trang giới thiệu
      if not KitLaunchIfInstalled(SISTER_APPS[j].Name) then
        OpenURL(SISTER_APPS[j].Url);
      Exit;
    end;
end;

procedure TMainForm.BuildRulesTab;
var
  bar, right, body: TPanel;
  b: TTckButton;
  sp: TSplitter;
begin
  TsRules := Pages.AddTabSheet;
  TsRules.Caption := _('Dọn tuỳ chọn');
  bar := MkBar(TsRules);
  BtnRScan := MkBtn(bar, _('Quét'), 'scan-search', bkLight, @ScanClick);
  BtnRClean := MkBtn(bar, _('Dọn mục đã chọn'), 'brush-cleaning', bkPrimary, @CleanClick);
  BtnRClean.Upper := True;
  BtnRClean.FitWidth;
  BtnRClean.Hint := _('Dọn các mục đang đánh dấu (Ctrl+Enter) – hỏi lại trước khi dọn');
  BtnRClean.ShowHint := True;
  bar.Tag := BtnRClean.Left + BtnRClean.Width + S(16);
  b := MkBtn(bar, _('Chọn mặc định'), 'list-checks', bkLight, @SelDefaultClick);
  b.Hint := _('Chọn lại các mục An toàn theo bộ quy tắc');
  b.ShowHint := True;
  MkBtn(bar, _('Bỏ chọn hết'), 'square', bkLight, @SelNoneClick);
  b := MkBtn(bar, '', 'chevrons-up-down', bkLight, @ExpandAllClick);
  b.IconOnly := True;
  b.Hint := _('Mở hết các nhóm');
  b.ShowHint := True;
  b := MkBtn(bar, '', 'chevrons-down-up', bkLight, @CollapseAllClick);
  b.IconOnly := True;
  b.Hint := _('Thu gọn hết các nhóm');
  b.ShowHint := True;
  EFilter := TEdit.Create(Self);
  EFilter.Parent := bar;
  EFilter.TextHint := _('Lọc (Ctrl+F)');
  EFilter.SetBounds(bar.Tag + S(10), S(10), S(170), S(30));
  EFilter.OnChange := @FilterChange;
  LblSel := TLabel.Create(Self);
  LblSel.Parent := bar;
  LblSel.ShowAccelChar := False;
  LblSel.Font.Name := UIFontHead;
  LblSel.Font.Color := ClrInk;
  LblSel.SetBounds(EFilter.Left + EFilter.Width + S(16), S(16), S(400), S(22));

  body := TPanel.Create(Self);
  body.Parent := TsRules;
  body.Align := alClient;
  body.BevelOuter := bvNone;
  body.Color := clWhite;
  body.BorderSpacing.Around := S(10);
  // khung thông tin quy tắc bên phải
  right := TPanel.Create(Self);
  right.Parent := body;
  right.Align := alRight;
  right.Width := S(380);
  right.BevelOuter := bvNone;
  right.Color := clWhite;
  sp := TSplitter.Create(Self);
  sp.Parent := body;
  sp.Align := alRight;
  sp.Width := S(6);
  InfoBox := TScrollBox.Create(Self);
  InfoBox.Parent := right;
  InfoBox.Align := alClient;
  InfoBox.BorderStyle := bsNone;
  InfoBox.Color := ClrSoft;
  InfoBox.HorzScrollBar.Visible := False;
  InfoBox.VertScrollBar.Tracking := True;
  InfoBox.OnResize := @InfoResize;
  LblInfoTitle := TLabel.Create(Self);
  LblInfoTitle.Parent := InfoBox;
  LblInfoTitle.ShowAccelChar := False;
  LblInfoTitle.WordWrap := True;
  LblInfoTitle.AutoSize := False;
  LblInfoTitle.Font.Name := UIFontHead;
  LblInfoTitle.Font.Style := [fsBold];
  LblInfoTitle.Font.Size := FS(11);
  LblInfoTitle.Font.Color := ClrInk;
  LblInfoRisk := TLabel.Create(Self);
  LblInfoRisk.Parent := InfoBox;
  LblInfoRisk.ShowAccelChar := False;
  LblInfoRisk.Font.Name := UIFontHead;
  LblInfoRisk.Font.Style := [fsBold];
  LblInfoDesc := TLabel.Create(Self);
  LblInfoDesc.Parent := InfoBox;
  LblInfoDesc.ShowAccelChar := False;
  LblInfoDesc.WordWrap := True;
  LblInfoDesc.AutoSize := False;
  LblInfoDesc.Font.Color := ClrText;
  LblInfoState := TLabel.Create(Self);
  LblInfoState.Parent := InfoBox;
  LblInfoState.ShowAccelChar := False;
  LblInfoState.WordWrap := True;
  LblInfoState.AutoSize := False;
  LblInfoState.Font.Color := ClrWarn;
  MInfoPaths := TMemo.Create(Self);
  MInfoPaths.Parent := InfoBox;
  MInfoPaths.ReadOnly := True;
  MInfoPaths.ScrollBars := ssAutoVertical;
  MInfoPaths.WordWrap := True;   // đường dẫn dài xuống dòng – không cuộn ngang, không bị cắt
  MInfoPaths.Font.Size := FS(8);
  BtnInfoOpen := TTckButton.Create(Self);
  BtnInfoOpen.Parent := InfoBox;
  BtnInfoOpen.Kind := bkLight;
  BtnInfoOpen.Icon := 'folder-open';
  BtnInfoOpen.Caption := _('Mở thư mục');
  BtnInfoOpen.OnClick := @InfoOpenClick;
  BtnInfoClean := TTckButton.Create(Self);
  BtnInfoClean.Parent := InfoBox;
  BtnInfoClean.Kind := bkPrimary;
  BtnInfoClean.Icon := 'brush-cleaning';
  BtnInfoClean.Caption := _('Dọn mục này');
  BtnInfoClean.Hint := _('Chỉ dọn riêng mục đang xem (không đụng các mục khác đã chọn)');
  BtnInfoClean.ShowHint := True;
  BtnInfoClean.OnClick := @InfoCleanClick;
  BtnInfoTfa := TTckButton.Create(Self);
  BtnInfoTfa.Parent := InfoBox;
  BtnInfoTfa.Kind := bkLight;
  BtnInfoTfa.Icon := 'external-link';
  BtnInfoTfa.Caption := _('Xem từng mục bằng tFolderAudit');
  BtnInfoTfa.Hint := _('tFolderAudit liệt kê từng mục trong Thùng rác (tên, ngày xoá, chỗ cũ), khôi phục hoặc xoá riêng mục chọn');
  BtnInfoTfa.ShowHint := True;
  BtnInfoTfa.OnClick := @InfoTfaClick;
  LblInfoHow := TLabel.Create(Self);
  LblInfoHow.Parent := InfoBox;
  LblInfoHow.ShowAccelChar := False;
  LblInfoHow.WordWrap := True;
  LblInfoHow.AutoSize := False;
  LblInfoHow.Font.Color := ClrText;
  LvRules := MkList(body, [_('Mục'), _('Mức'), _('Dung lượng'), _('Tệp'), _('Ghi chú')], [330, 100, 150, 70, 260]);
  LvRules.Checkboxes := True;
  LvRules.OnItemChecked := @RulesChecked;
  LvRules.OnSelectItem := @RulesSelect;
  LvRules.OnCustomDrawSubItem := @RulesDraw;
  LvRules.OnCustomDrawItem := @RulesDrawItem;
  // vẽ tùy biến của bảng chỉ nhận màu chữ, không nhận chữ đậm (Windows, GTK) → vẽ đè tên nhóm đậm sau khi bảng vẽ xong dòng
  LvRules.OnAdvancedCustomDrawItem := @RulesDrawPost;
  ListHead(LvRules).OnSort := @RulesSort;
  // dạng cây: dòng nhóm có mũi tên mở / thu gọn (bấm mũi tên, bấm đúp, phím ← →) – FCollapsed tạo ở constructor
  ILRules := MakeImageList(Self, 16);
  AddIconToList(ILRules, 'chevron-right', 'M');
  AddIconToList(ILRules, 'chevron-down', 'M');
  LvRules.SmallImages := ILRules;
  LvRules.OnMouseDown := @RulesMouseDown;
  LvRules.OnDblClick := @RulesDblClick;
  LvRules.OnKeyDown := @RulesKeyDown;
  ShowRuleInfo(-1);
end;

procedure TMainForm.BuildAiTab;
var
  pg, bar, tp, bot: TPanel;
  sp: TSplitter;
  b: TTckButton;
begin
  TsAi := Pages.AddTabSheet;
  TsAi.Caption := _('AI & Lập trình');
  AiNav := TTckSubNav.CreateNav(Self, TsAi, True);
  pg := AiNav.AddPage(_('Kho model AI'), 'bot');
  bar := MkBar(pg);
  BtnAiScan := MkBtn(bar, _('Quét kho model'), 'scan-search', bkPrimary, @AiScanClick);
  BtnAiScan.Upper := True;
  BtnAiScan.FitWidth;
  bar.Tag := BtnAiScan.Left + BtnAiScan.Width + S(6);
  BtnAiDups := MkBtn(bar, _('Tìm model trùng'), 'layers', bkLight, @AiDupsClick);
  BtnAiDedup := MkBtn(bar, _('Gộp bản trùng') + ProSuffix, 'link', bkLight, @AiDedupClick);
  BtnAiDedup.Hint := _('Gộp các bản model giống hệt nhau bằng hard link: ổ đĩa chỉ giữ một bản, mọi ứng dụng vẫn thấy tệp ở chỗ cũ.');
  BtnAiDedup.ShowHint := True;
  b := MkBtn(bar, '', 'x', bkLight, @AiStopClick);
  b.IconOnly := True;
  b.Hint := _('Dừng so / gộp model (gộp xong nhóm đang làm rồi dừng)');
  b.ShowHint := True;
  MkBtn(bar, _('Thêm thư mục model…'), 'folder-plus', bkLight, @AiAddDirClick);
  b := MkBtn(bar, '', 'folder-open', bkLight, @AiOpenClick);
  b.IconOnly := True;
  b.Hint := _('Mở thư mục đang chọn');
  b.ShowHint := True;
  b := MkBtn(bar, '', 'external-link', bkLight, @AiTfaDupClick);
  b.IconOnly := True;
  b.Hint := _('Tìm tệp trùng bất kỳ (bộ dữ liệu, ảnh, video, bộ cài…) trong thư mục đang chọn – hoặc thư mục người dùng – bằng tFolderAudit');
  b.ShowHint := True;
  LblAi := MkNote(pg, _('Ollama, Hugging Face, LM Studio được tự tìm; thêm thư mục ComfyUI / Stable Diffusion… ở nút Thêm thư mục model. tCleanKit không tự xoá model – model nào không dùng nữa, bạn tự xoá trong ứng dụng AI đó.'));
  LblAi.Font.Color := ClrText;
  LblAi.BorderSpacing.Top := S(4);
  tp := TPanel.Create(Self);
  tp.Parent := pg;
  tp.Align := alTop;
  tp.Top := 10000;
  tp.Height := S(150);
  tp.BevelOuter := bvNone;
  tp.Color := clWhite;
  tp.BorderSpacing.Left := S(10);
  tp.BorderSpacing.Right := S(10);
  LvStores := MkList(tp, [_('Kho'), _('Thư mục'), _('Dung lượng'), _('Tệp model')], [140, 520, 110, 90]);
  sp := TSplitter.Create(Self);
  sp.Parent := pg;
  sp.Align := alTop;
  sp.Top := 10001;
  sp.Height := S(6);
  bot := TPanel.Create(Self);
  bot.Parent := pg;
  bot.Align := alClient;
  bot.BevelOuter := bvNone;
  bot.Color := clWhite;
  bot.BorderSpacing.Left := S(10);
  bot.BorderSpacing.Right := S(10);
  bot.BorderSpacing.Bottom := S(10);
  LvModels := MkList(bot, [_('Model'), _('Dung lượng'), _('Kho'), _('Trùng'), _('Đường dẫn')], [280, 100, 120, 120, 520]);

  pg := AiNav.AddPage(_('Bộ nhớ đệm AI & lập trình'), 'terminal');
  bar := MkBar(pg);
  b := MkBtn(bar, _('Quét'), 'scan-search', bkLight, @ScanClick);
  b := MkBtn(bar, _('Chọn & dọn ở thẻ Dọn tuỳ chọn'), 'list-checks', bkPrimary, @GoDetailsGroup);
  b.Tag := 1;
  MkNote(pg, _('Bộ nhớ đệm của pip / conda / PyTorch / Hugging Face, npm / yarn / pnpm, Gradle, NuGet, Go, Cargo, Docker… Tải lại được khi cần, nhưng lần build / cài đặt kế tiếp sẽ chậm hơn một chút.')).Font.Color := ClrText;
  bot := TPanel.Create(Self);
  bot.Parent := pg;
  bot.Align := alClient;
  bot.BevelOuter := bvNone;
  bot.Color := clWhite;
  bot.BorderSpacing.Around := S(10);
  LvDev := MkList(bot, [_('Mục'), _('Mức'), _('Dung lượng'), _('Tệp'), _('Ghi chú')], [330, 100, 110, 80, 300]);

  // Dự án ít dùng: thư mục dựng lại được (node_modules, .venv, target…) trong thư mục người dùng chọn – data/devjunk.json
  pg := AiNav.AddPage(_('Dự án ít dùng'), 'folder-code');
  bar := MkBar(pg);
  b := MkBtn(bar, _('Quét thư mục…'), 'scan-search', bkPrimary, @ProjScanClick);
  b.Upper := True;
  b.FitWidth;
  bar.Tag := b.Left + b.Width + S(6);
  BtnProjStop := MkBtn(bar, '', 'x', bkLight, @ProjStopClick);
  BtnProjStop.IconOnly := True;
  BtnProjStop.Hint := _('Dừng');
  BtnProjStop.ShowHint := True;
  BtnProjStop.Enabled := False;
  BtnProjClean := MkBtn(bar, _('Dọn mục đã chọn'), 'brush-cleaning', bkLight, @ProjCleanClick);
  b := MkBtn(bar, '', 'folder-open', bkLight, @ProjOpenClick);
  b.IconOnly := True;
  b.Hint := _('Mở thư mục đang chọn');
  b.ShowHint := True;
  MkNote(pg, Format(_('Tìm node_modules, .venv, target, build, obj, Pods… cạnh tệp dự án (package.json, Cargo.toml…) trong thư mục bạn chọn.') + ' ' +
    _('Dự án không sửa hơn %d ngày được chọn sẵn; dọn = vào cách ly, mã nguồn không bị đụng tới.'), [DevStaleDays])).Font.Color := ClrText;
  bot := TPanel.Create(Self);
  bot.Parent := pg;
  bot.Align := alClient;
  bot.BevelOuter := bvNone;
  bot.Color := clWhite;
  bot.BorderSpacing.Around := S(10);
  LblProjInfo := TLabel.Create(Self);
  LblProjInfo.Parent := bot;
  LblProjInfo.Align := alBottom;
  LblProjInfo.AutoSize := True;
  LblProjInfo.WordWrap := True;
  LblProjInfo.ShowAccelChar := False;
  LblProjInfo.Font.Color := ClrText;
  LblProjInfo.BorderSpacing.Top := S(8);
  LblProjInfo.Caption := ' ';
  LvProj := MkList(bot, [_('Dự án'), _('Thư mục'), _('Loại'), _('Dung lượng'), _('Sửa lần cuối'), _('Mức')],
    [330, 130, 130, 100, 190, 90]);
  LvProj.Checkboxes := True;
  LvProj.OnSelectItem := @ProjSelect;

  // Runtime & SDK cũ: nhiều bản .NET SDK / Node / Python / JDK / NDK / Rust – gỡ bằng công cụ chính thức
  BuildSdkPage(AiNav.AddPage(_('Runtime & SDK'), 'package'));
end;

procedure TMainForm.BuildAppsTab;
var
  v: string;
  pg, bar, tp, bot: TPanel;
  b: TTckButton;
  sp: TSplitter;
begin
  TsApps := Pages.AddTabSheet;
  TsApps.Caption := _('Dữ liệu ứng dụng');
  AppNav := TTckSubNav.CreateNav(Self, TsApps, True);
  // Dung lượng ứng dụng: tự tìm ứng dụng chiếm nhiều chỗ (danh mục + tự phát hiện)
  pg := AppNav.AddPage(_('Dung lượng ứng dụng'), 'hard-drive');
  bar := MkBar(pg);
  b := MkBtn(bar, _('Quét'), 'scan-search', bkPrimary, @AppSizeScanClick);
  b.Upper := True;
  b.FitWidth;
  bar.Tag := b.Left + b.Width + S(6);
  BtnAppStop := MkBtn(bar, '', 'x', bkLight, @AppSizeStopClick);
  BtnAppStop.IconOnly := True;
  BtnAppStop.Hint := _('Dừng');
  BtnAppStop.ShowHint := True;
  BtnAppStop.Enabled := False;
  b := MkBtn(bar, _('Dọn rác của ứng dụng'), 'brush-cleaning', bkLight, @AppSizeCleanClick);
  b.Hint := _('Mở thẻ Dọn tuỳ chọn, lọc sẵn các mục dọn của ứng dụng đang chọn');
  b.ShowHint := True;
  MkBtn(bar, _('Chuyển sang ổ khác…'), 'folder-input', bkLight, @AppSizeMoveClick);
  b := MkBtn(bar, '', 'folder-open', bkLight, @AppSizeOpenClick);
  b.IconOnly := True;
  b.Hint := _('Mở thư mục đang chọn');
  b.ShowHint := True;
  b := MkBtn(bar, '', 'external-link', bkLight, @AppSizeTfaClick);
  b.IconOnly := True;
  b.Hint := _('Xem trong tFolderAudit: thư mục nào, tệp nào của ứng dụng chiếm chỗ (cây thư mục, tệp lớn nhất)');
  b.ShowHint := True;
  LblAppSize := MkNote(pg, _('tCleanKit tự tìm ứng dụng đang chiếm nhiều chỗ: ứng dụng phổ biến (liên lạc, trò chơi, trình duyệt, diệt virus…) và thư mục dữ liệu lớn khác.') + ' ' +
    _('Chỉ đo, không xoá gì. Chọn một dòng để xem cách giảm dung lượng đúng cách.'));
  LblAppSize.Font.Color := ClrText;
  LblAppSize.BorderSpacing.Top := S(4);
  bot := TPanel.Create(Self);
  bot.Parent := pg;
  bot.Align := alClient;
  bot.BevelOuter := bvNone;
  bot.Color := clWhite;
  bot.BorderSpacing.Around := S(10);
  LvAppSize := MkList(bot, [_('Ứng dụng'), _('Loại'), _('Dung lượng'), _('Tệp'), _('Cách giảm dung lượng'), _('Thư mục')],
    [190, 150, 100, 70, 520, 330]);
  ILKinds := MakeImageList(Self, 16);
  for v in ['message-circle', 'clapperboard', 'gamepad-2', 'globe', 'shield-check', 'cloud-download', 'terminal', 'app-window'] do   {noi18n}
    AddIconToList(ILKinds, v, 'D');
  LvAppSize.SmallImages := ILKinds;
  LvAppSize.OnSelectItem := @AppSizeSelect;

  pg := AppNav.AddPage('Zalo', 'message-circle');  {noi18n}
  bar := MkBar(pg);
  b := MkBtn(bar, _('Quét Zalo'), 'scan-search', bkPrimary, @ZaloScanClick);
  b.Upper := True;
  b.FitWidth;
  bar.Tag := b.Left + b.Width + S(6);
  MkBtn(bar, _('Dọn bộ đệm Zalo'), 'brush-cleaning', bkLight, @ZaloCleanClick);
  MkBtn(bar, _('Chuyển sang ổ khác…'), 'arrow-right-left', bkLight, @ZaloMoveClick);
  b := MkBtn(bar, '', 'undo-2', bkLight, @ZaloBackClick);
  b.IconOnly := True;
  b.Hint := _('Đưa về chỗ cũ – chép dữ liệu đã chuyển về ổ cũ rồi bỏ liên kết');
  b.ShowHint := True;
  b := MkBtn(bar, '', 'tag', bkLight, @ZaloNameClick);
  b.IconOnly := True;
  b.Hint := _('Đặt tên gợi nhớ cho tài khoản đang chọn (chỉ lưu trên máy này)');
  b.ShowHint := True;
  b := MkBtn(bar, '', 'folder-plus', bkLight, @ZaloAddDirClick);
  b.IconOnly := True;
  b.Hint := _('Thêm thư mục Zalo ở chỗ khác (vị trí lưu trữ, thư mục lưu tệp tải về) mà tCleanKit chưa tự tìm thấy');
  b.ShowHint := True;
  b := MkBtn(bar, '', 'folder-minus', bkLight, @ZaloDelDirClick);
  b.IconOnly := True;
  b.Hint := _('Bỏ thư mục bạn đã thêm khỏi danh sách (không xoá gì trên ổ đĩa)');
  b.ShowHint := True;
  b := MkBtn(bar, '', 'folder-open', bkLight, @ZaloOpenClick);
  b.IconOnly := True;
  b.Hint := _('Mở thư mục đang chọn');
  b.ShowHint := True;
  LblZalo := MkNote(pg, _('Bấm Quét Zalo để xem Zalo PC chiếm bao nhiêu chỗ.'));
  LblZalo.Font.Color := ClrText;
  LblZalo.BorderSpacing.Top := S(4);
  tp := TPanel.Create(Self);
  tp.Parent := pg;
  tp.Align := alTop;
  tp.Top := 10000;
  tp.Height := S(170);
  tp.BevelOuter := bvNone;
  tp.Color := clWhite;
  tp.BorderSpacing.Left := S(10);
  tp.BorderSpacing.Right := S(10);
  LvZPlaces := MkList(tp, [_('Phần'), _('Dung lượng'), _('Tệp'), _('Thư mục'), _('Đang ở')], [260, 100, 80, 360, 380]);
  LvZPlaces.OnCustomDrawSubItem := @RulesDraw;
  LvZPlaces.OnCustomDrawItem := @RulesDrawItem;
  sp := TSplitter.Create(Self);
  sp.Parent := pg;
  sp.Align := alTop;
  sp.Top := 10001;
  sp.Height := S(6);
  bot := TPanel.Create(Self);
  bot.Parent := pg;
  bot.Align := alClient;
  bot.BevelOuter := bvNone;
  bot.Color := clWhite;
  bot.BorderSpacing.Left := S(10);
  bot.BorderSpacing.Right := S(10);
  bot.BorderSpacing.Bottom := S(10);
  LvZAcc := MkList(bot, [_('Tài khoản trên máy này'), _('Mã tài khoản'), _('Dung lượng'), _('Tệp'), _('Dùng gần nhất'),
    _('Lần cuối'), _('Dữ liệu ở')], [220, 170, 100, 80, 130, 190, 420]);
  LvZAcc.OnCustomDrawSubItem := @RulesDraw;
  LvZAcc.OnCustomDrawItem := @RulesDrawItem;

  pg := AppNav.AddPage(_('Rác ứng dụng'), 'brush-cleaning');
  bar := MkBar(pg);
  MkBtn(bar, _('Quét'), 'scan-search', bkLight, @ScanClick);
  b := MkBtn(bar, _('Chọn & dọn ở thẻ Dọn tuỳ chọn'), 'list-checks', bkPrimary, @GoDetailsGroup);
  b.Tag := 2;
  MkNote(pg, _('Bộ nhớ đệm ứng dụng liên lạc (Telegram, Discord, Teams), đa phương tiện (Spotify, Adobe, CapCut), trò chơi (Steam, Epic, shader) và Office. Tin nhắn, tài khoản, tệp bạn lưu không bị đụng tới.')).Font.Color := ClrText;
  bot := TPanel.Create(Self);
  bot.Parent := pg;
  bot.Align := alClient;
  bot.BevelOuter := bvNone;
  bot.Color := clWhite;
  bot.BorderSpacing.Around := S(10);
  LvApps := MkList(bot, [_('Mục'), _('Mức'), _('Dung lượng'), _('Tệp'), _('Ghi chú')], [330, 100, 110, 80, 300]);
end;

procedure TMainForm.BuildSoftTab;
var
  pg, bar, bot: TPanel;
  b: TTckButton;
  sp: TSplitter;
begin
  TsSoft := Pages.AddTabSheet;
  TsSoft.Caption := _('Phần mềm');
  SoftNav := TTckSubNav.CreateNav(Self, TsSoft, True);
  // Đã cài đặt: dung lượng, gỡ bằng trình gỡ chính thức, tệp còn sót
  pg := SoftNav.AddPage(_('Đã cài đặt'), 'package');
  PgInst := pg;
  bar := MkBar(pg);
  b := MkBtn(bar, _('Quét'), 'scan-search', bkPrimary, @InstScanClick);
  b.Upper := True;
  b.FitWidth;
  bar.Tag := b.Left + b.Width + S(6);
  BtnInstStop := MkBtn(bar, '', 'x', bkLight, @InstStopClick);
  BtnInstStop.IconOnly := True;
  BtnInstStop.Hint := _('Thôi chờ');
  BtnInstStop.ShowHint := True;
  BtnInstStop.Enabled := False;
  b := MkBtn(bar, _('Gỡ cài đặt…'), 'trash-2', bkLight, @InstUninstClick);
  b.Hint := _('Chạy trình gỡ chính thức của phần mềm; gỡ xong tCleanKit tìm tệp còn sót');
  b.ShowHint := True;
  BtnLeftClean := MkBtn(bar, _('Dọn tệp còn sót'), 'brush-cleaning', bkLight, @LeftCleanClick);
  BtnLeftClean.Enabled := False;
  b := MkBtn(bar, '', 'folder-open', bkLight, @InstOpenClick);
  b.IconOnly := True;
  b.Hint := _('Mở thư mục cài đặt');
  b.ShowHint := True;
  EInstFilter := TEdit.Create(Self);
  EInstFilter.Parent := bar;
  EInstFilter.TextHint := _('Lọc');
  EInstFilter.SetBounds(bar.Tag + S(10), S(10), S(170), S(30));
  EInstFilter.OnChange := @InstFilterChange;
  {$IFDEF LINUX}
  XAllPkgs := TCheckBox.Create(Self);
  XAllPkgs.Parent := bar;
  XAllPkgs.Caption := _('Cả gói hệ thống');
  XAllPkgs.Hint := _('Hiện cả thư viện, gói hệ thống (không có biểu tượng trong menu ứng dụng)');
  XAllPkgs.ShowHint := True;
  XAllPkgs.SetBounds(EInstFilter.Left + EInstFilter.Width + S(14), S(13), S(200), S(24));
  XAllPkgs.OnChange := @InstFilterChange;
  {$ENDIF}
  LblInst := MkNote(pg, _('Bấm Quét để xem phần mềm đã cài và dung lượng cài đặt.'));
  LblInst.Font.Color := ClrText;
  LblInst.BorderSpacing.Top := S(4);
  // tệp còn sót (dưới) – hiện sau khi gỡ
  LeftBox := TPanel.Create(Self);
  LeftBox.Parent := pg;
  LeftBox.Align := alBottom;
  LeftBox.Height := S(230);
  LeftBox.BevelOuter := bvNone;
  LeftBox.Color := clWhite;
  LeftBox.BorderSpacing.Left := S(10);
  LeftBox.BorderSpacing.Right := S(10);
  LeftBox.BorderSpacing.Bottom := S(10);
  LeftBox.Visible := False;
  LblLeft := TLabel.Create(Self);
  LblLeft.Parent := LeftBox;
  LblLeft.Align := alTop;
  LblLeft.ShowAccelChar := False;
  LblLeft.WordWrap := True;
  LblLeft.Font.Name := UIFontHead;
  LblLeft.Font.Style := [fsBold];
  LblLeft.Font.Color := ClrInk;
  LblLeft.BorderSpacing.Bottom := S(6);
  LvLeft := MkList(LeftBox, [_('Còn sót'), _('Dung lượng'), _('Tệp'), _('Vì sao')], [560, 100, 80, 360]);
  LvLeft.Checkboxes := True;
  LvLeft.OnItemChecked := @LeftChecked;
  sp := TSplitter.Create(Self);
  sp.Parent := pg;
  sp.Align := alBottom;
  sp.Height := S(6);
  bot := TPanel.Create(Self);
  bot.Parent := pg;
  bot.Align := alClient;
  bot.BevelOuter := bvNone;
  bot.Color := clWhite;
  bot.BorderSpacing.Left := S(10);
  bot.BorderSpacing.Right := S(10);
  bot.BorderSpacing.Bottom := S(10);
  LvInst := MkList(bot, [_('Phần mềm'), _('Nhà phát hành'), _('Phiên bản'), _('Dung lượng'), _('Ngày cài'), _('Nguồn')],
    [330, 200, 130, 110, 110, 100]);
  LvInst.OnColumnClick := @InstColumnClick;

  // Ứng dụng cài sẵn · Khởi động cùng máy (trước đây là thẻ Hệ thống)
  BuildSysPages;

  // Cập nhật (winget / apt / brew)
  pg := SoftNav.AddPage(_('Cập nhật'), 'download');
  bar := MkBar(pg);
  BtnSoftCheck := MkBtn(bar, _('Kiểm tra bản mới'), 'refresh-cw', bkPrimary, @SoftCheckClick);
  BtnSoftCheck.Upper := True;
  BtnSoftCheck.FitWidth;
  bar.Tag := BtnSoftCheck.Left + BtnSoftCheck.Width + S(6);
  BtnSoftUp := MkBtn(bar, _('Cập nhật mục đã tích'), 'download', bkLight, @SoftUpClick);
  LblSoft := MkNote(pg, {$IFDEF WINDOWS}_('Dùng winget (Trình quản lý gói Windows chính thức của Microsoft): tải bộ cài từ nguồn của nhà phát triển, kiểm tra mã băm. Phần mềm cũ hay có lỗ hổng bảo mật – nên cập nhật.'){$ELSE}_('Dùng trình quản lý gói chính thức của hệ điều hành (apt / Homebrew). Phần mềm cũ hay có lỗ hổng bảo mật – nên cập nhật.'){$ENDIF});
  LblSoft.Font.Color := ClrText;
  LblSoft.BorderSpacing.Top := S(4);
  bot := TPanel.Create(Self);
  bot.Parent := pg;
  bot.Align := alClient;
  bot.BevelOuter := bvNone;
  bot.Color := clWhite;
  bot.BorderSpacing.Around := S(10);
  LvSoft := MkList(bot, [_('Phần mềm'), _('Mã gói'), _('Đang dùng'), _('Bản mới'), _('Nguồn')], [300, 300, 140, 140, 100]);
  LvSoft.Checkboxes := True;
  SoftNav.OnChange := @SoftNavChange;
end;

{ Phần mềm › Ứng dụng cài sẵn, Khởi động cùng máy }
procedure TMainForm.BuildSysPages;
var
  pg, bar, bot: TPanel;
  b: TTckButton;
  v: string;
begin
  // Ứng dụng cài sẵn (Windows – Appx): lời khuyên từng mục, gỡ cho tài khoản hiện tại
  pg := SoftNav.AddPage(_('Ứng dụng cài sẵn'), 'package-minus');
  PgSysApps := pg;
  bar := MkBar(pg);
  b := MkBtn(bar, _('Quét'), 'scan-search', bkPrimary, @SysScanClick);
  b.Upper := True;
  b.FitWidth;
  bar.Tag := b.Left + b.Width + S(6);
  BtnSysStop := MkBtn(bar, '', 'x', bkLight, @SysStopClick);
  BtnSysStop.IconOnly := True;
  BtnSysStop.Hint := _('Dừng');
  BtnSysStop.ShowHint := True;
  BtnSysStop.Enabled := False;
  b := MkBtn(bar, _('Gỡ cho tài khoản này…'), 'trash-2', bkLight, @SysRemoveClick);
  b.Hint := _('Remove-AppxPackage của Windows, chỉ tài khoản đang đăng nhập – cài lại được từ Microsoft Store');
  b.ShowHint := True;
  b := MkBtn(bar, _('Mở trong Store'), 'store', bkLight, @SysStoreClick);
  b.Hint := _('Trang ứng dụng trong Microsoft Store – để cài lại ứng dụng đã gỡ');
  b.ShowHint := True;
  ESysFilter := TEdit.Create(Self);
  ESysFilter.Parent := bar;
  ESysFilter.TextHint := _('Lọc');
  ESysFilter.SetBounds(bar.Tag + S(10), S(10), S(170), S(30));
  ESysFilter.OnChange := @SysFilterChange;
  XSysAll := TCheckBox.Create(Self);
  XSysAll.Parent := bar;
  XSysAll.Caption := _('Hiện tất cả');
  XSysAll.Hint := _('Hiện cả mục Nên giữ (thành phần Windows, driver) và ứng dụng ngoài danh mục');
  XSysAll.ShowHint := True;
  XSysAll.SetBounds(ESysFilter.Left + ESysFilter.Width + S(14), S(13), S(160), S(24));
  XSysAll.OnChange := @SysFilterChange;
  if SysAppsSupported then
    v := _('Bấm Quét để xem ứng dụng Windows cài sẵn kèm lời khuyên: Gỡ được · Cân nhắc · Nên giữ. Gỡ chỉ cho tài khoản này, cài lại được từ Microsoft Store.')
  else
    v := _('Ứng dụng cài sẵn chỉ có trên Windows 10 / 11.') + ' ' +
      _('Trên Linux / macOS, ứng dụng cài sẵn là gói của hệ điều hành – gỡ bằng trình quản lý gói có thể làm hỏng môi trường máy tính, tCleanKit không làm việc này.');
  LblSys := MkNote(pg, v);
  LblSys.Font.Color := ClrText;
  LblSys.BorderSpacing.Top := S(4);
  bot := TPanel.Create(Self);
  bot.Parent := pg;
  bot.Align := alClient;
  bot.BevelOuter := bvNone;
  bot.Color := clWhite;
  bot.BorderSpacing.Around := S(10);
  LvSys := MkList(bot, [_('Ứng dụng'), _('Lời khuyên'), _('Dung lượng'), _('Vì sao'), _('Mã gói')], [280, 110, 100, 560, 280]);
  ILLevels := MakeImageList(Self, 16);
  AddIconToList(ILLevels, 'circle-check', 'O');   {noi18n}
  AddIconToList(ILLevels, 'circle-alert', 'G');   {noi18n}
  AddIconToList(ILLevels, 'lock', 'M');   {noi18n}
  AddIconToList(ILLevels, 'circle-help', 'M');   {noi18n}
  LvSys.SmallImages := ILLevels;
  LvSys.OnSelectItem := @SysSelect;

  // Khởi động cùng máy (chỉ xem)
  pg := SoftNav.AddPage(_('Khởi động cùng máy'), 'rocket');
  PgStart := pg;
  bar := MkBar(pg);
  b := MkBtn(bar, _('Làm mới'), 'refresh-cw', bkPrimary, @StartRefreshClick);
  b.Upper := True;
  b.FitWidth;
  bar.Tag := b.Left + b.Width + S(6);
  if StartupSettingsUrl <> '' then
    MkBtn(bar, {$IFDEF WINDOWS}_('Mở Cài đặt › Khởi động'){$ELSE}_('Mở Mục đăng nhập'){$ENDIF}, 'external-link', bkLight,
      @StartSettingsClick);
  b := MkBtn(bar, '', 'folder-open', bkLight, @StartOpenClick);
  b.IconOnly := True;
  b.Hint := _('Mở thư mục chứa');
  b.ShowHint := True;
  {$IFDEF WINDOWS}
  v := _('Chỉ xem: ứng dụng tự chạy khi bật máy làm máy khởi động chậm, tốn RAM. Tắt / bật trong Cài đặt › Ứng dụng › Khởi động hoặc Trình quản lý tác vụ (Ctrl+Shift+Esc) – tCleanKit không sửa registry.');
  {$ELSE}{$IFDEF DARWIN}
  v := _('Chỉ xem: ứng dụng tự chạy khi đăng nhập. Tắt / bật trong Cài đặt hệ thống › Chung › Mục đăng nhập.');
  {$ELSE}
  v := _('Chỉ xem: ứng dụng tự chạy khi đăng nhập (~/.config/autostart, /etc/xdg/autostart). Tắt / bật trong ứng dụng "Ứng dụng khởi động" của môi trường máy tính.');
  {$ENDIF}{$ENDIF}
  LblStart := MkNote(pg, v);
  LblStart.Font.Color := ClrText;
  LblStart.BorderSpacing.Top := S(4);
  bot := TPanel.Create(Self);
  bot.Parent := pg;
  bot.Align := alClient;
  bot.BevelOuter := bvNone;
  bot.Color := clWhite;
  bot.BorderSpacing.Around := S(10);
  LvStart := MkList(bot, [_('Ứng dụng'), _('Trạng thái'), _('Nơi ghi'), _('Lệnh')], [240, 100, 240, 640]);

  // Đang chạy (chỉ xem; kết thúc tác vụ chỉ khi người dùng bấm)
  pg := SoftNav.AddPage(_('Đang chạy'), 'activity');
  PgRun := pg;
  bar := MkBar(pg);
  b := MkBtn(bar, _('Làm mới'), 'refresh-cw', bkPrimary, @RunRefreshClick);
  b.Upper := True;
  b.FitWidth;
  bar.Tag := b.Left + b.Width + S(6);
  b := MkBtn(bar, _('Kết thúc tác vụ…'), 'circle-x', bkLight, @RunEndClick);
  b.Hint := _('Đóng ứng dụng đang chọn (mọi tiến trình của nó) – ứng dụng được hỏi lưu trước; không áp dụng cho tiến trình hệ thống');
  b.ShowHint := True;
  b := MkBtn(bar, {$IFDEF WINDOWS}_('Mở Trình quản lý tác vụ'){$ELSE}{$IFDEF DARWIN}_('Mở Giám sát hoạt động'){$ELSE}_('Mở Trình theo dõi hệ thống'){$ENDIF}{$ENDIF},
    'external-link', bkLight, @RunTaskMgrClick);
  b := MkBtn(bar, '', 'rocket', bkLight, @RunStartupClick);
  b.IconOnly := True;
  b.Hint := _('Xem ứng dụng khởi động cùng máy – bớt ứng dụng chạy ngầm là cách giảm RAM thật sự');
  b.ShowHint := True;
  XRunAll := TCheckBox.Create(Self);
  XRunAll.Parent := bar;
  XRunAll.Caption := _('Cả tiến trình hệ thống');
  XRunAll.Hint := _('Hiện cả thành phần hệ thống và tiến trình của tài khoản khác (chỉ xem)');
  XRunAll.ShowHint := True;
  XRunAll.SetBounds(b.Left + b.Width + S(14), S(13), S(240), S(24));
  XRunAll.OnChange := @RunRefreshClick;
  LblRun := MkNote(pg, _('Ứng dụng đang chạy, gộp như Trình quản lý tác vụ, kèm lời khuyên. Chỉ xem – tCleanKit không "dọn RAM": đẩy dữ liệu khỏi RAM chỉ làm số đẹp vài giây rồi máy chậm hơn.'));
  LblRun.Font.Color := ClrText;
  LblRun.BorderSpacing.Top := S(4);
  bot := TPanel.Create(Self);
  bot.Parent := pg;
  bot.Align := alClient;
  bot.BevelOuter := bvNone;
  bot.Color := clWhite;
  bot.BorderSpacing.Around := S(10);
  LvRun := MkList(bot, [_('Ứng dụng'), _('Bộ nhớ'), _('CPU'), _('Tiến trình'), _('Lời khuyên')], [260, 110, 80, 90, 760]);
  LvRun.OnSelectItem := @ProcSelect;

  // tham khảo cách làm của công cụ gỡ phần mềm quảng cáo – nhưng chỉ xem / dẫn tới cách chính thức, không sửa registry
  PgExt := SoftNav.AddPage(_('Tiện ích trình duyệt'), 'puzzle');
  BuildExtPage(PgExt);
  PgHij := SoftNav.AddPage(_('Trình duyệt bị đổi cài đặt'), 'globe');
  BuildHijackPage(PgHij);
  PgAv := SoftNav.AddPage(_('Phần mềm độc hại'), 'shield');
  BuildAvPage(PgAv);
end;

procedure TMainForm.BuildHistTab;
var
  bar, bot: TPanel;
  sp: TSplitter;
  tp, pg: TPanel;
begin
  TsHist := Pages.AddTabSheet;
  TsHist.Caption := _('Lịch sử & cách ly');
  HistNav := TTckSubNav.CreateNav(Self, TsHist, True);
  HistNav.OnChange := @HistNavChange;
  pg := HistNav.AddPage(_('Các lần dọn'), 'history');
  bar := MkBar(pg);
  MkBtn(bar, _('Hoàn tác'), 'undo-2', bkPrimary, @UndoClick).Hint :=
    _('Trả các tệp đang cách ly của lần dọn đã chọn về chỗ cũ');
  MkBtn(bar, _('Xả cách ly'), 'trash-2', bkLight, @PurgeClick).Hint :=
    _('Xoá hẳn các tệp đang cách ly của lần dọn đã chọn (không hoàn tác được nữa)');
  MkBtn(bar, _('Xả mục quá hạn'), 'eraser', bkLight, @PurgeOldClick);
  MkBtn(bar, _('Mở nhật ký'), 'file-text', bkLight, @OpenLogClick);
  MkBtn(bar, _('Thư mục cách ly'), 'folder-open', bkLight, @OpenQuarClick);
  BtnReport := MkBtn(bar, _('Xuất báo cáo…'), 'file-down', bkLight, @ReportClick);
  BtnReport.Hint := _('Báo cáo các lần dọn: HTML (mở bằng trình duyệt, in ra PDF được) hoặc CSV');
  LblHist := MkNote(pg, '');
  LblHist.Font.Color := ClrText;
  LblHist.BorderSpacing.Top := S(4);
  tp := TPanel.Create(Self);
  tp.Parent := pg;
  tp.Align := alTop;
  tp.Top := 10000;
  tp.Height := S(260);
  tp.BevelOuter := bvNone;
  tp.Color := clWhite;
  tp.BorderSpacing.Left := S(10);
  tp.BorderSpacing.Right := S(10);
  LvRuns := MkList(tp, [_('Thời gian'), _('Nguồn'), _('Đã dọn'), _('Giải phóng ngay'), _('Đang cách ly'), _('Tệp'),
    _('Bỏ qua'), _('Tình trạng'), _('Mã lần dọn')], [140, 80, 100, 120, 110, 70, 70, 140, 140]);
  LvRuns.OnSelectItem := @RunSelect;
  sp := TSplitter.Create(Self);
  sp.Parent := pg;
  sp.Align := alTop;
  sp.Top := 10001;
  sp.Height := S(6);
  bot := TPanel.Create(Self);
  bot.Parent := pg;
  bot.Align := alClient;
  bot.BevelOuter := bvNone;
  bot.Color := clWhite;
  bot.BorderSpacing.Left := S(10);
  bot.BorderSpacing.Right := S(10);
  bot.BorderSpacing.Bottom := S(10);
  MLog := TMemo.Create(Self);
  MLog.Parent := bot;
  MLog.Align := alClient;
  MLog.ReadOnly := True;
  MLog.ScrollBars := ssAutoBoth;
  MLog.WordWrap := False;
  {$IFDEF WINDOWS}
  MLog.Font.Name := 'Consolas';   {noi18n}
  {$ELSE}
  MLog.Font.Name := 'DejaVu Sans Mono';   {noi18n}
  {$ENDIF}
  MLog.Font.Size := FS(8);
  BuildRestorePage(HistNav.AddPage(_('Tìm & khôi phục'), 'undo-2'));
  BuildUndeletePage(HistNav.AddPage(_('Tìm tệp đã xoá'), 'life-buoy'));
end;

function MkBtnAt(P: TWinControl; const Cap, Ico: string; K: TBtnKind; Ev: TNotifyEvent; X, Y: Integer): TTckButton;
begin
  Result := TTckButton.Create(P.Owner);
  Result.Parent := P;
  Result.Kind := K;
  Result.Icon := Ico;
  Result.Caption := Cap;
  Result.Height := S(32);
  Result.FitWidth;
  Result.SetBounds(X, Y, Result.Width, S(32));
  Result.OnClick := Ev;
end;

{$IFDEF WINDOWS}
{ chỗ lệnh menu chuột phải hiện – ghi sau tên lệnh trong Cài đặt }
function XMenuWhere(const It: TXMenuItem): string;
var
  w: string;
begin
  w := '';
  if xsDrive in It.Scopes then
    w := _('ổ đĩa');
  if (xsDir in It.Scopes) or (xsBack in It.Scopes) then
    w := w + IfThen(w <> '', ' · ', '') + _('thư mục');
  Result := '  (' + w + ')';
end;
{$ENDIF}

procedure TMainForm.BuildSettingsTab;
var
  box: TScrollBox;
  bar: TPanel;
  b: TTckButton;
  y, lx, fx, fw, i: Integer;
  ka: TKitAction;
  its: TXMenuItemArray;

  function KitNote(const T: string; H: Integer): TLabel;
  begin
    Result := TLabel.Create(Self);
    Result.Parent := box;
    Result.AutoSize := False;
    Result.WordWrap := True;
    Result.ShowAccelChar := False;
    Result.Font.Color := ClrMuted;
    Result.Caption := T;
    Result.SetBounds(lx, y - S(4), S(760), S(H));
    Inc(y, S(H) + S(4));
  end;

  procedure Page(const ACap, AIcon: string);
  var
    pg: TPanel;
  begin
    if box <> nil then
      with TLabel.Create(Self) do
      begin
        Parent := box;
        Caption := ' ';
        SetBounds(lx, y + S(16), S(10), S(10));
      end;
    if ACap = '' then
      Exit;
    pg := SetNav.AddPage(ACap, AIcon);
    box := TScrollBox.Create(Self);
    box.Parent := pg;
    box.Align := alClient;
    box.BorderStyle := bsNone;
    box.Color := clWhite;
    box.HorzScrollBar.Visible := False;
    box.VertScrollBar.Tracking := True;
    y := S(6);
  end;

  procedure Sec(const T: string);
  var
    l: TLabel;
  begin
    Inc(y, S(10));
    l := TLabel.Create(Self);
    l.Parent := box;
    l.ShowAccelChar := False;
    l.Caption := T;
    l.Font.Name := UIFontHead;
    l.Font.Style := [fsBold];
    l.Font.Size := FS(10);
    l.Font.Color := ClrInk;
    l.SetBounds(lx, y, S(600), S(22));
    Inc(y, S(30));
  end;

  procedure Lb(const T: string);
  var
    l: TLabel;
  begin
    l := TLabel.Create(Self);
    l.Parent := box;
    l.Caption := T;
    l.ShowAccelChar := False;
    l.Font.Color := ClrText;
    l.AutoSize := False;
    l.WordWrap := True;
    l.SetBounds(lx, y + S(4), fx - lx - S(12), S(40));
  end;

  procedure Note(const T: string);
  var
    l: TLabel;
  begin
    l := TLabel.Create(Self);
    l.Parent := box;
    l.AutoSize := False;
    l.WordWrap := True;
    l.ShowAccelChar := False;
    l.Caption := T;
    l.Font.Size := FS(8);
    l.Font.Color := ClrMuted;
    l.SetBounds(fx, y - S(4), fw, S(18) * (1 + Length(T) div 90));
    Inc(y, l.Height + S(4));
  end;

  function Ed(const T: string; const N: string = ''): TEdit;
  begin
    Lb(T);
    Result := TEdit.Create(Self);
    Result.Parent := box;
    Result.SetBounds(fx, y, fw, S(28));
    Inc(y, S(36));
    if N <> '' then
      Note(N);
  end;

  function Me(const T: string; H: Integer; const N: string = ''): TMemo;
  begin
    Lb(T);
    Result := TMemo.Create(Self);
    Result.Parent := box;
    Result.ScrollBars := ssAutoVertical;
    Result.SetBounds(fx, y, fw, S(H));
    Inc(y, S(H) + S(8));
    if N <> '' then
      Note(N);
  end;

  function Co(const T: string; const Items: array of string; const N: string = ''): TTckCombo;
  var
    it: string;
  begin
    Lb(T);
    Result := TTckCombo.Create(Self);
    Result.Parent := box;
    Result.Style := csDropDownList;
    for it in Items do
      Result.Items.Add(it);
    Result.SetBounds(fx, y, S(360), S(28));
    Inc(y, S(36));
    if N <> '' then
      Note(N);
  end;

  function Sp(const T: string; AMin, AMax: Integer; const N: string = ''): TTckSpin;
  begin
    Lb(T);
    Result := TTckSpin.Create(Self);
    Result.Parent := box;
    Result.MinValue := AMin;
    Result.MaxValue := AMax;
    Result.SetBounds(fx, y, S(140), S(28));
    Inc(y, S(36));
    if N <> '' then
      Note(N);
  end;

  function Cb(const T: string; const N: string = ''): TCheckBox;
  begin
    Result := TCheckBox.Create(Self);
    Result.Parent := box;
    Result.Caption := T;
    Result.SetBounds(fx, y, fw, S(24));
    Inc(y, S(30));
    if N <> '' then
      Note(N);
  end;

  { nút + nhãn trạng thái bên phải }
  procedure UpdRow(const Cap, Ico: string; Ev: TNotifyEvent; out L: TLabel);
  var
    bt: TTckButton;
  begin
    bt := TTckButton.Create(Self);
    bt.Parent := box;
    bt.Kind := bkLight;
    bt.Icon := Ico;
    bt.Caption := Cap;
    bt.Height := S(32);
    bt.FitWidth;
    bt.SetBounds(fx, y, Max(bt.Width, S(190)), S(32));
    bt.OnClick := Ev;
    L := TLabel.Create(Self);
    L.Parent := box;
    L.ShowAccelChar := False;
    L.AutoSize := False;
    L.WordWrap := True;
    L.Font.Size := FS(8);
    L.Font.Color := ClrMuted;
    L.SetBounds(fx + bt.Width + S(12), y, fw - bt.Width - S(12) + S(200), S(34));
    Inc(y, S(40));
  end;

  procedure Wide(const T: string; Clr: TColor; H: Integer);
  begin
    Lb('');
    with TLabel.Create(Self) do
    begin
      Parent := box;
      AutoSize := False;
      WordWrap := True;
      ShowAccelChar := False;
      Caption := T;
      Font.Color := Clr;
      SetBounds(lx, y, fx + fw - lx, S(H));
    end;
    Inc(y, S(H) + S(8));
  end;

begin
  TsSettings := Pages.AddTabSheet;
  TsSettings.Caption := _('Cài đặt');
  bar := MkBar(TsSettings);
  b := MkBtn(bar, _('Lưu cài đặt'), 'check', bkPrimary, @SaveSettingsClick);
  b.Upper := True;
  SetNav := TTckSubNav.CreateNav(Self, TsSettings, True);
  box := nil;
  lx := S(24);
  fx := S(300);
  fw := S(480);
  y := S(6);

  Page(_('Chung'), 'settings-2');
  Sec(_('Giao diện'));
  CLang := Co(_('Ngôn ngữ'), [_('Theo hệ thống'), 'Tiếng Việt', 'English'],  {noi18n}
    _('Đổi nhanh bằng nút trên thanh đầu. Áp dụng ngay, không cần mở lại app.'));
  CZoom := Co(_('Cỡ chữ & giao diện'), []);
  for i := 0 to High(UI_ZOOMS) do
    CZoom.Items.Add(IntToStr(UI_ZOOMS[i]) + '%');
  XAnim := Cb(_('Hiệu ứng thẻ Dọn dẹp (màn hình bừa bộn, robot dọn rác)'),
    _('Tắt nếu máy yếu hoặc bạn muốn giao diện tĩnh – số liệu vẫn y nguyên.'));
  XPromo := Cb(_('Hiện ô giới thiệu app tinsoftware ở thanh trạng thái'));
  // menu chuột phải "t C l e a n K i t ▸" của trình quản lý tệp (skill tkit-link mục 7c) – mỗi lệnh chỉ mở app đúng chỗ, không xoá gì
  if XMenuSupported then
  begin
    Sec(_('Menu chuột phải'));
    XMenu := Cb(Format(_('Thêm %s vào menu chuột phải của ổ đĩa và thư mục'), [XMenuTitle]),
      {$IFDEF WINDOWS}_('Explorer (Windows 11: Hiện thêm tuỳ chọn), chỉ tài khoản này, không cần quyền quản trị. Mỗi lệnh chỉ mở tCleanKit đúng chỗ, không xoá gì.'){$ELSE}_('Nautilus, Dolphin, Nemo – chỉ lệnh cho thư mục. Mỗi lệnh chỉ mở tCleanKit đúng chỗ, không xoá gì.'){$ENDIF});
    its := XMenuItems;
    SetLength(XMenuCb, 0);
    for i := 0 to High(its) do
    begin
      {$IFNDEF WINDOWS}
      if its[i].WinOnly or not (xsDir in its[i].Scopes) then
        Continue;
      {$ENDIF}
      SetLength(XMenuCb, Length(XMenuCb) + 1);
      XMenuCb[High(XMenuCb)] := Cb(its[i].Caption{$IFDEF WINDOWS} + XMenuWhere(its[i]){$ENDIF});
      XMenuCb[High(XMenuCb)].Tag := i;
      XMenuCb[High(XMenuCb)].Left := XMenuCb[High(XMenuCb)].Left + S(26);   // lệnh con thụt vào dưới ô chính
    end;
  end;

  Page(_('Dọn dẹp & an toàn'), 'shield-check');
  // chính sách của tổ chức (GPO / Intune – tck_policy): hiện cho người dùng biết cài đặt nào do IT đặt
  if Policy.Loaded or (Policy.Err <> '') then
  begin
    Sec(_('Chính sách của tổ chức'));
    Wide(PolicySummary, IfThen(Policy.Err <> '', ClrDanger, ClrText), 20 * (1 + WordCount(PolicySummary, [#10])));
  end;
  Sec(_('Cách dọn'));
  CMode := Co(_('Tệp đã chọn sẽ'), [_('Theo mức an toàn (khuyên dùng)'), _('Luôn cách ly trước'), _('Vào Thùng rác của hệ điều hành'),
    _('Xoá hẳn')], _('Theo mức an toàn: mục An toàn (bộ nhớ đệm, tệp tạm) xoá hẳn; mục Cân nhắc / Chuyên gia vào cách ly để hoàn tác được.'));
  SQuarDays := Sp(_('Giữ cách ly (ngày)'), 1, 90, _('Quá hạn thì tự xả (xoá hẳn) để lấy lại chỗ. Trước đó bấm Hoàn tác ở thẻ Lịch sử & cách ly.'));
  XSafeKeep := Cb(_('Giữ cả mục An toàn trong cách ly 1 ngày'),
    _('Bộ nhớ đệm, tệp tạm vào cách ly thay vì xoá hẳn – lấy lại được trong 24 giờ (Lịch sử › Tìm & khôi phục), sau đó tự xả. Chỗ trống có sau 1 ngày.'));
  Sec(_('Loại trừ'));
  MExcl := Me(_('Không bao giờ quét / dọn'), 110, _('Mỗi dòng một thư mục hoặc tệp (VD dự án đang làm, thư mục bộ đệm bạn muốn giữ). Dữ liệu cá nhân – chỉ lưu trên máy này.'));
  MExcl.Font.Color := HexToColor(HexMy);
  MAiDirs := Me(_('Thư mục model AI tự thêm'), 80, _('ComfyUI, Stable Diffusion WebUI, thư mục model riêng… mỗi dòng một thư mục.'));
  MAiDirs.Font.Color := HexToColor(HexMy);
  Sec(_('Cam kết an toàn'));
  Wide(_(ScopeNote), ClrOk, 60);
  Wide(_(PrivacyNote), ClrText, 44);
  Lb(_('Thư mục dữ liệu'));
  b := TTckButton.Create(Self);
  b.Parent := box;
  b.Kind := bkLight;
  b.Icon := 'folder-open';
  b.Caption := DataDir;
  b.Height := S(32);
  b.FitWidth;
  b.SetBounds(fx, y, Min(b.Width, fw), S(32));
  b.OnClick := @DataDirClick;
  Inc(y, S(44));

  Page(_('Lịch tự động'), 'calendar-clock');
  Sec(_('Dọn tự động') + ProSuffix);
  Note(_('Hệ điều hành tự chạy tCleanKit-cli --auto theo lịch (Task Scheduler / systemd / launchd) – không cần mở app. Chỉ dọn mục An toàn đang chọn, ghi lịch sử như lần dọn tay.'));
  XSchedOn := Cb(_('Bật lịch dọn tự động'));
  CSchedKind := Co(_('Lặp lại'), [_('Hằng ngày'), _('Hằng tuần'), _('Hằng tháng')]);
  SSchedDay := Sp(_('Ngày'), 0, 28, _('Hằng tuần: 0 = Chủ nhật, 1 = Thứ Hai … 6 = Thứ Bảy. Hằng tháng: ngày 1–28.'));
  SSchedHour := Sp(_('Giờ'), 0, 23);
  XSchedIdle := Cb(_('Chỉ chạy khi máy rảnh (không dùng 10 phút)'));
  XSchedAc := Cb(_('Chỉ chạy khi đang cắm sạc (máy xách tay)'));
  SSchedFree := Sp(_('Chỉ dọn khi ổ hệ thống trống dưới (%)'), 0, 90, _('0 = lần nào cũng dọn.'));
  b := MkBtnAt(box, _('Đặt lịch'), 'calendar-clock', bkPrimary, @SchedApplyClick, fx, y);
  MkBtnAt(box, _('Gỡ lịch'), 'x', bkLight, @SchedRemoveClick, b.Left + b.Width + S(10), y);
  Inc(y, S(44));
  LblSched := KitNote('', 22);
  LblSched.Left := fx;
  LblSched.Width := fw;

  { Trợ lý AI (MCP) – bố cục chung mọi app tKit: skill tkit-link mục 7a }
  Page(_('Trợ lý AI (MCP)'), 'bot');
  Sec(_('Trợ lý AI qua MCP'));
  Wide(_('Hỏi bằng lời trong Claude, Cursor, VS Code…: "máy còn bao nhiêu rác?", "model AI nào trùng?", "Zalo chiếm bao nhiêu?". Trợ lý AI tự chạy tCleanKit-cli --mcp – không cần mở app.') +
    ' ' + _('Dữ liệu chỉ đi tới trợ lý AI bạn dùng, không qua tinsoftware.'), ClrText, 60);
  XMcpWrite := TCheckBox.Create(Self);
  XMcpWrite.Parent := box;
  XMcpWrite.Caption := _('Cho trợ lý AI dọn & hoàn tác') + ProSuffix;
  XMcpWrite.SetBounds(lx, y, S(760), S(24));
  Inc(y, S(30));
  KitNote(_('Mặc định chỉ xem. Bật thì vẫn luôn 2 bước: trợ lý lập kế hoạch kèm mã xác nhận, bạn đồng ý thì mới dọn.'), 22);
  Sec(_('Thêm nhanh vào trợ lý AI trên máy này'));
  KitNote(_('tCleanKit tự ghi đúng tệp cấu hình (cả bản Claude Desktop cài từ Microsoft Store): sao lưu tệp cũ, giữ nguyên các mục khác, tự sửa tệp lỗi do dán thêm khối { } hoặc dán nhầm vào "preferences".') +
    ' ' + _('Xong thì thoát hẳn trợ lý AI rồi mở lại.'), 58);
  b := MkBtnAt(box, _('Thêm vào mọi trợ lý AI có trên máy'), 'plug', bkPrimary, @McpCliClick, lx, y);
  b.Upper := True;
  b.FitWidth;
  b.Tag := 9999;
  Inc(y, S(48));
  SetLength(FMcpCli, Length(MCP_CLIENTS));
  for i := 0 to High(MCP_CLIENTS) do
  begin
    FMcpCli[i] := TLabel.Create(Self);
    FMcpCli[i].Parent := box;
    FMcpCli[i].ShowAccelChar := False;
    FMcpCli[i].AutoSize := False;
    FMcpCli[i].Layout := tlCenter;
    FMcpCli[i].SetBounds(lx, y, S(500), S(32));
    b := MkBtnAt(box, _('Thêm / sửa'), 'plus', bkLight, @McpCliClick, lx + S(510), y);
    b.Tag := i * 10;
    b := MkBtnAt(box, _('Gỡ'), 'trash-2', bkLight, @McpCliClick, b.Left + b.Width + S(8), y);
    b.Tag := i * 10 + 1;
    Inc(y, S(38));
  end;
  McpCliRefresh;
  Inc(y, S(8));
  Sec(_('Hoặc tự sửa tay – Claude Desktop từng bước'));
  KitNote(_('1. Mở Claude Desktop › Settings › Developer › Edit Config (mở đúng tệp claude_desktop_config.json đang dùng).'), 22);
  KitNote(_('2. Tệp trống hoặc chỉ có {} → thay bằng đoạn dưới. Tệp đã có nội dung → không dán thêm khối { } thứ hai: chỉ chép phần "mcpServers": {…} vào trong cặp { } ngoài cùng.'), 40);
  KitNote(_('3. Lưu, thoát hẳn Claude (chuột phải biểu tượng ở khay hệ thống › Quit) rồi mở lại. Settings › Developer thấy tcleankit · running là xong.'), 40);
  MMcpCfg := TMemo.Create(Self);
  MMcpCfg.Parent := box;
  MMcpCfg.ReadOnly := True;
  MMcpCfg.ScrollBars := ssAutoBoth;
  MMcpCfg.WordWrap := False;
  MMcpCfg.Text := McpConfigSnippet;
  MMcpCfg.SetBounds(lx, y, S(760), S(140));
  Inc(y, S(148));
  b := MkBtnAt(box, _('Sao chép cấu hình'), 'clipboard-copy', bkLight, @CopyMcpClick, lx, y);
  b.Tag := 0;
  Inc(y, S(44));
  Sec(_('Claude Code · VS Code'));
  KitNote(_('Claude Code: chạy lệnh dưới trong cửa sổ lệnh rồi kiểm tra bằng claude mcp list. VS Code (Copilot – chế độ Agent): tạo .vscode/mcp.json như đoạn dưới.'), 40);
  MMcpCode := TMemo.Create(Self);
  MMcpCode.Parent := box;
  MMcpCode.ReadOnly := True;
  MMcpCode.ScrollBars := ssAutoBoth;
  MMcpCode.WordWrap := False;
  MMcpCode.Text := 'claude mcp add --scope user tcleankit -- "' + CliPath + '" --mcp' + LineEnding + LineEnding +   {noi18n}
    '{' + LineEnding + '  "servers": {' + LineEnding + '    "tcleankit": { "type": "stdio", "command": "' +   {noi18n}
    StringReplace(CliPath, '\', '\\', [rfReplaceAll]) + '", "args": ["--mcp"] }' + LineEnding + '  }' + LineEnding + '}';   {noi18n}
  MMcpCode.SetBounds(lx, y, S(760), S(140));
  Inc(y, S(148));
  b := MkBtnAt(box, _('Sao chép'), 'clipboard-copy', bkLight, @CopyMcpClick, lx, y);
  b.Tag := 1;
  Inc(y, S(44));
  Sec(_('Kết nối xong – hỏi thử'));
  KitNote(_('Máy tôi có bao nhiêu rác? Mục nào an toàn để dọn?') + LineEnding +
    _('Kho model Ollama / Hugging Face chiếm bao nhiêu, có model trùng không?') + LineEnding +
    _('Zalo đang chiếm bao nhiêu dung lượng, của tài khoản nào?') + LineEnding +
    _('Lập kế hoạch dọn các mục An toàn, cho tôi xem trước khi dọn.'), 84);

  { tKit Link – bố cục & chữ giống hệt tFolderAudit / tNetKit / tVideoAuto: skill tkit-link mục 6a }
  Page(KitLinkTitle, KIT_LINK_ICON);
  Sec(KitLinkTitle);
  KitNote(KitLinkIntro, 62);
  for i := 0 to High(KIT_APPS) do
  begin
    if KIT_APPS[i].Key = 'tck' then   {noi18n}
      Continue;
    Sec(KIT_APPS[i].Name);
    KitNote(KitAppDesc(KIT_APPS[i].Key), 40);
    FKitLbl[i] := KitNote('', 22);
    b := nil;
    for ka := Low(TKitAction) to High(TKitAction) do
    begin
      if b = nil then
        b := MkBtnAt(box, KitActionCaption(ka), KIT_ACTION_ICON[ka], bkPrimary, @KitActClick, lx, y)
      else
        b := MkBtnAt(box, KitActionCaption(ka), KIT_ACTION_ICON[ka], bkLight, @KitActClick, b.Left + b.Width + S(10), y);
      b.Tag := i * 10 + Ord(ka);
      if ka = kaMove then
        FKitMove[i] := b
      else if ka = kaAbout then
        FKitAbout[i] := b;
    end;
    Inc(y, S(44));
  end;
  RefreshKitApps;
  { extension trình duyệt tKit tinsoftware (Native Messaging – tkit_browser, giống hệt mọi app tKit – skill tkit-link mục 7d) }
  Sec(_('Trình duyệt – extension tKit tinsoftware'));
  KitNote(_('Kết nối để extension tKit tinsoftware (Chrome, Edge, Brave, Cốc Cốc, Firefox) gọi được tCleanKit trên máy này.') + ' ' +
    _('Nút trong popup: quét nhanh rác (chỉ đọc), mở tCleanKit ở Dọn dẹp / bộ nhớ đệm trình duyệt. Extension không xoá gì và không đọc lịch sử duyệt web.'), 40);
  FBrowserLbl := KitNote('', 22);
  b := MkBtnAt(box, _('Kết nối trình duyệt'), 'link', bkPrimary, @BrowserConnectClick, lx, y);
  b.Upper := True;
  MkBtnAt(box, _('Gỡ kết nối'), 'x', bkLight, @BrowserRemoveClick, b.Left + b.Width + S(10), y);
  Inc(y, S(48));
  RefreshBrowser;

  { Bản quyền & cập nhật – bố cục giống tFolderAudit (trang cuối của Cài đặt) }
  Page(_('Bản quyền & cập nhật'), 'badge-check');
  Sec(_('Bản quyền Pro'));
  LblPro := KitNote(ProSettingsText, 40);
  LblPro.Font.Color := ProStateColor;
  b := MkBtnAt(box, _('Kích hoạt Pro…'), 'key', bkPrimary, @SProActivate, lx, y);
  MkBtnAt(box, _('Mua bản quyền'), 'shopping-cart', bkLight, @SBuyClick, b.Left + b.Width + S(10), y);
  Inc(y, S(46));
  KitNote(_('Máy không có Internet: Kích hoạt Pro hiện "Mã máy này" – lấy mã cho máy đó ở tbox.tinsoftware.net/activate bằng điện thoại hoặc máy khác.'), 40);
  KitNote(_('Quét & dọn tay mọi nhóm rác, cách ly & hoàn tác, Zalo, phần mềm cũ, MCP chỉ đọc, dòng lệnh luôn miễn phí. Pro: lịch dọn tự động, gói máy chủ, gộp model AI trùng, cho trợ lý AI dọn, báo cáo sạch.'), 40);
  Sec(_('Cập nhật'));
  XAutoUpd := TCheckBox.Create(Self);
  XAutoUpd.Parent := box;
  XAutoUpd.Caption := _('Tự kiểm tra bản mới khi mở app');
  XAutoUpd.ShowHint := True;
  XAutoUpd.Hint := _('Hỏi GitHub có bản mới khi mở app (cách nhau ≥ 6 giờ) – không gửi dữ liệu');
  XAutoUpd.SetBounds(lx, y, S(760), S(24));
  Inc(y, S(30));
  XAutoInst := TCheckBox.Create(Self);
  XAutoInst.Parent := box;
  XAutoInst.Caption := _('Tự cập nhật: tự tải bản mới và khởi động lại');
  XAutoInst.SetBounds(lx, y, S(760), S(24));
  Inc(y, S(30));
  KitNote(_('Tải ở nền; khi không quét / dọn sẽ đếm ngược 10 giây rồi tCleanKit tự mở lại bản mới (bấm Để sau thì cài khi thoát app).'), 22);
  b := MkBtnAt(box, _('Kiểm tra bản mới'), 'refresh-cw', bkLight, @SCheckUpdate, lx, y);
  LblUpd := TLabel.Create(Self);
  LblUpd.Parent := box;
  LblUpd.ShowAccelChar := False;
  LblUpd.AutoSize := False;
  LblUpd.WordWrap := True;
  LblUpd.Font.Size := FS(8);
  LblUpd.Font.Color := ClrMuted;
  LblUpd.SetBounds(b.Left + b.Width + S(12), y, S(500), S(34));
  Inc(y, S(44));
  KitNote(AppName + ' ' + AppVersion + ' · ' +
    _('Bản mới lấy từ trang phát hành chính thức (GitHub Releases), kiểm tra mã SHA-256 trước khi cài.'), 22);
  // Chuẩn tKit 12/2026 (skill tkit-link mục 6c): thư mục cài + Di chuyển… chính tCleanKit
  Sec(_('Thư mục cài'));
  LblInstDir := KitNote('', 40);
  b := MkBtnAt(box, _('Mở thư mục'), 'folder-open', bkLight, @SInstOpenClick, lx, y);
  MkBtnAt(box, _('Di chuyển…'), 'folder-input', bkLight, @SMoveSelfClick, b.Left + b.Width + S(10), y);
  Inc(y, S(44));
  KitNote(_('Di chuyển… chép cả thư mục cài sang chỗ mới (giữ cấu hình, giấy phép, dữ liệu portable, vùng cách ly), mở lại app ở chỗ mới rồi xoá chỗ cũ; tự sửa lối tắt, lịch dọn tự động, trợ lý AI.'), 40);
  RefreshKitApps;
  Sec(_('Nâng cao'));
  UpdRow(_('Dọn dẹp bản cũ'), 'trash-2', @SCleanUpdates, LblClean);
  ShowLeftovers;
  EProxy := Ed(_('Proxy (khi kiểm tra bản mới)'), _('VD http://proxy.congty.vn:3128 – để trống nếu không dùng.'));
  Sec(_('Bộ quy tắc dọn'));
  XRulesUpd := Cb(_('Tự tải bộ quy tắc mới (đường dẫn rác của ứng dụng mới / bản mới)'),
    _('Bộ quy tắc là dữ liệu (JSON), không phải chương trình – tải từ tinsoftware.net, kiểm tra hợp lệ trước khi dùng.'));
  UpdRow(_('Tải bộ quy tắc mới'), 'cloud-download', @RulesUpdateClick, LblRules);
  Page('', '');
end;

{ ---------- bố cục ---------- }

procedure TMainForm.LayoutHeader;
var
  x, pass, room: Integer;

  procedure Put(B: TTckButton);
  begin
    if not B.Visible then
      Exit;
    B.Height := S(34);
    B.FitWidth;
    B.SetBounds(x, S(13), B.Width, S(34));
    Inc(x, B.Width + S(4));
  end;

begin
  // chừa chỗ cho logo + tên + câu giới thiệu (đo lúc vẽ; chưa vẽ thì S(440)). Thiếu chỗ: lần 1 nút Chạy quyền quản trị chỉ còn
  // biểu tượng, lần 2 nút phiên bản thu còn biểu tượng + số phiên bản – không bao giờ ẩn hẳn (tGKIT mục 5)
  if Header.LogoWidth > 0 then
    room := Header.ClientWidth - Header.LogoWidth - S(12)
  else
    room := Header.ClientWidth - S(440);
  for pass := 0 to 2 do
  begin
    BtnAdmin.IconOnly := pass >= 1;
    BtnVer.Upper := False;
    if pass = 2 then
      BtnVer.Caption := FVerShort
    else
      BtnVer.Caption := FVerFull;
    x := S(10);
    Put(BtnVer);
    if BtnAdmin.Visible then
      Put(BtnAdmin);
    Inc(x, S(6));
    Put(BtnLang);
    Put(BtnZoom);
    Put(BtnHelp);
    Put(BtnAbout);
    Put(BtnSettings);
    if x + S(2) <= room then
      Break;
  end;
  HdrBar.Width := x + S(2);
end;

procedure TMainForm.HeaderResize(Sender: TObject);
begin
  LayoutHeader;
end;

procedure TMainForm.StatusResize(Sender: TObject);
var
  r, h, th: Integer;
begin
  r := StatusBar.ClientWidth;
  h := StatusBar.ClientHeight;
  if Promo.Visible then
  begin
    Promo.Width := Promo.PreferredWidth(Max(S(200), StatusBar.ClientWidth div 3));
    Promo.SetBounds(r - Promo.Width, 0, Promo.Width, h);
    r := Promo.Left - S(10);
  end
  else
    Dec(r, S(12));
  th := LblStatus.Canvas.TextHeight('Ag');
  LblStatus.SetBounds(S(12), (h - th) div 2, Max(S(100), r - S(12)), th + S(2));
end;

procedure TMainForm.DiskResize(Sender: TObject);
var
  i, n, x, w, tw: Integer;
begin
  n := 0;
  for i := 0 to High(DiskBars) do
    if DiskBars[i].Visible then
      Inc(n);
  tw := LblMode.Canvas.TextWidth(LblMode.Caption) + S(8);
  LblMode.SetBounds(DiskBox.ClientWidth - tw - S(16), (DiskBox.ClientHeight - LblMode.Canvas.TextHeight('Ag')) div 2,
    tw, LblMode.Canvas.TextHeight('Ag') + S(2));
  if n = 0 then
    Exit;
  w := Min(S(250), (LblMode.Left - S(30)) div n - S(12));
  x := S(12);
  for i := 0 to High(DiskBars) do
    if DiskBars[i].Visible then
    begin
      DiskBars[i].SetBounds(x, S(4), w, DiskBox.ClientHeight - S(8));
      Inc(x, w + S(12));
    end;
end;

procedure TMainForm.SetStatus(const Msg: string);
begin
  if FRebuilding and (LblStatus = nil) then
    Exit;   // đang dựng lại giao diện – thanh trạng thái chưa có
  LblStatus.Caption := Msg;
end;

procedure TMainForm.RefreshDisks;
var
  d: TDiskInfos;
  i: Integer;
begin
  if FDemo then
  begin
    SetLength(d, 2);
    d[0].Path := {$IFDEF WINDOWS}'C:\'{$ELSE}'/'{$ENDIF};
    d[0].Total := Int64(256) * 1024 * 1024 * 1024;
    d[0].Free := Int64(19) * 1024 * 1024 * 1024 + 300 * 1024 * 1024;
    d[1].Path := {$IFDEF WINDOWS}'D:\'{$ELSE}'/home'{$ENDIF};
    d[1].Total := Int64(931) * 1024 * 1024 * 1024;
    d[1].Free := Int64(412) * 1024 * 1024 * 1024;
  end
  else
    d := Disks;
  for i := 0 to High(DiskBars) do
  begin
    DiskBars[i].Visible := i <= High(d);
    if i > High(d) then
      Continue;
    DiskBars[i].SetData(IfThen(d[i].Path = '/', '/', ExcludeTrailingPathDelimiter(d[i].Path)), d[i].Total, d[i].Free, 90);
    DiskBars[i].Path := d[i].Path;
  end;
  case Store.Settings.CleanMode of
    CM_QUARANTINE: LblMode.Caption := _('Cách dọn: luôn cách ly trước');
    CM_RECYCLE: LblMode.Caption := _('Cách dọn: vào Thùng rác');
    CM_DELETE: LblMode.Caption := _('Cách dọn: xoá hẳn');
  else
    LblMode.Caption := Format(_('Cách dọn: theo mức an toàn · cách ly %d ngày'), [Store.Settings.QuarantineDays]);
  end;
  DiskResize(nil);
end;

procedure TMainForm.RefreshIdle;
var
  l1, l2: string;
  k: Integer;
begin
  k := High(Store.Runs);
  if k >= 0 then
    l1 := Format(_('Lần dọn trước: %s · %s'), [FormatDateTime('dd/mm/yyyy hh:nn', Store.Runs[k].At),
      HumanBytes(Store.Runs[k].Bytes)])
  else
    l1 := _('Chưa dọn lần nào – quét chỉ xem, chưa xoá gì.');
  l2 := Format(_('Tổng đã giải phóng: %s · bấm nút hoặc F5'), [HumanBytes(TotalFreed)]);
  Stage.SetIdleInfo(l1, l2);
end;

{ ---------- quét & dọn ---------- }

function TMainForm.ResultOf(RuleIdx: Integer): TRuleResult;
var
  r: TRuleResult;
begin
  for r in FResults do
    if r.RuleIdx = RuleIdx then
      Exit(r);
  Result := nil;
end;

function TMainForm.SelBytes: Int64;
begin
  Result := TotalBytes(FResults, True);
end;

function TMainForm.SelFiles: Int64;
begin
  Result := TotalFiles(FResults, True);
end;

procedure TMainForm.StartScan;
var
  idx: TIntegerArray;
  i: Integer;
begin
  if (FScanTh <> nil) or (FCleanTh <> nil) or (FDemoMode <> 0) then
    Exit;
  FreeResults(FResults);
  FDoneNotes.Clear;
  FDoneSize.Clear;
  FScanned := False;
  Pages.ActivePage := TsClean;
  Stage.SetState(ssScanning);
  SetStatus(_('Đang quét… (Esc để dừng)'));
  if FDemo then
  begin
    FDemoMode := 1;
    FDemoT := 0;
    Exit;
  end;
  idx := nil;
  for i in ApplicableIdx do
    if not (Rules[i].Pro and not ProAllowed(pfServer)) then
    begin
      SetLength(idx, Length(idx) + 1);
      idx[High(idx)] := i;
    end;
  FScanTh := TScanThread.Create(idx, Store.Settings.Excludes);
end;

procedure TMainForm.StopScan;
begin
  if FScanTh <> nil then
  begin
    FScanTh.Job.Cancel;
    SetStatus(_('Đang dừng…'));
  end
  else if FDemoMode = 1 then
    FDemoT := 1000;
end;

procedure TMainForm.PushFound;
begin
  Stage.SetFound(SelBytes, SelFiles, FoundGroups);
end;

procedure SortStageGroups(var g: TStageGroups);
var
  t: TStageGroup;
  i, k: Integer;
begin
  for i := 0 to High(g) - 1 do
    for k := i + 1 to High(g) do
      if g[k].Bytes > g[i].Bytes then
      begin
        t := g[i];
        g[i] := g[k];
        g[k] := t;
      end;
end;

procedure AddStageGroup(var g: TStageGroups; const GroupId: string; B: Int64);
var
  i, k: Integer;
begin
  k := -1;
  for i := 0 to High(g) do
    if g[i].Icon = GroupIcon(GroupId) then
      k := i;
  if k < 0 then
  begin
    SetLength(g, Length(g) + 1);
    k := High(g);
    g[k].Id := GroupId;
    g[k].Name := GroupName(GroupId);
    g[k].Icon := GroupIcon(GroupId);
    g[k].Bytes := 0;
  end;
  Inc(g[k].Bytes, B);
end;

{ nhóm rác đã chọn (màn hình bừa bộn), lớn trước }
function TMainForm.FoundGroups: TStageGroups;
var
  r: TRuleResult;
begin
  Result := nil;
  for r in FResults do
    if r.Selected and (r.Bytes > 0) and (r.Rule.Kind <> rkReport) then
      AddStageGroup(Result, r.Rule.Group, r.Bytes);
  SortStageGroups(Result);
end;

{ đọc nhật ký lần dọn vừa xong: ghi chú kết quả từng mục (FDoneNotes – cột Ghi chú ở Dọn tuỳ chọn / AI / Dữ liệu ứng dụng)
  + đã dọn theo nhóm cho màn SẠCH BONG }
function TMainForm.ApplyCleanLog(const LogFile: string): TStageGroups;
var
  sums: TRuleSums;
  j, ri: Integer;
  note, sz: string;
begin
  Result := nil;
  sums := RuleSums(LogFile);
  for j := 0 to High(sums) do
  begin
    with sums[j] do
    begin
      note := '';
      if Ok and (Bytes > 0) then
        sz := Format(_('đã dọn %s'), [HumanBytes(Bytes)])
      else if Ok then
        sz := _('đã dọn')
      else
      begin
        sz := '–';   {noi18n}
        if Skipped > 0 then
          note := _('Bỏ qua – ứng dụng đang mở')
        else
          note := _('Không dọn được – xem Lịch sử');
      end;
      if Ok and (Failed > 0) then
        note := Format(_('bỏ qua %d tệp đang dùng'), [Failed]);
      FDoneSize.Values[Id] := sz;
      FDoneNotes.Values[Id] := note;
      if Ok and (Bytes > 0) then
      begin
        ri := RuleIndex(Id);
        if (ri >= 0) and (Id = DEVJUNK_RULE) then
          AddStageGroup(Result, 'dev', Bytes)   {noi18n}
        else if (ri >= 0) and (Rules[ri].Group <> 'internal') then   {noi18n}
          AddStageGroup(Result, Rules[ri].Group, Bytes)
        else
          AddStageGroup(Result, 'apps', Bytes);   {noi18n}
      end;
    end;
  end;
  SortStageGroups(Result);
end;

function TMainForm.DoneNote(i: Integer): string;
begin
  if (i < 0) or (i > High(Rules)) then
    Exit('');
  Result := FDoneNotes.Values[Rules[i].Id];
end;

function TMainForm.DoneSize(i: Integer): string;
begin
  if (i < 0) or (i > High(Rules)) then
    Exit('');
  Result := FDoneSize.Values[Rules[i].Id];
end;

procedure TMainForm.ScanFinished;
var
  cancelled: Boolean;
begin
  if FScanTh <> nil then
  begin
    FScanTh.WaitFor;
    cancelled := FScanTh.Job.Cancelled;
    FResults := FScanTh.Job.Results;
    FScanTh.Job.Results := nil;
    FreeAndNil(FScanTh);
  end
  else
    cancelled := False;
  ApplySelection(FResults, nil);
  FScanned := True;
  Store.Settings.LastScanBytes := SelBytes;
  Store.Settings.LastScanAt := Now;
  if not FDemo then
    Store.Save;
  RefreshRules;
  RefreshGroupList(LvDev, ['ai', 'dev']);
  RefreshGroupList(LvApps, ['chat', 'media', 'games', 'apps']);
  PushFound;
  Stage.SetState(ssMessy);
  if cancelled then
    SetStatus(Format(_('Đã dừng quét. Tìm thấy %s có thể dọn.'), [HumanBytes(SelBytes)]))
  else
    SetStatus(Format(_('Quét xong: %s có thể dọn (%d tệp). Xem từng mục ở thẻ Dọn tuỳ chọn.'), [HumanBytes(SelBytes),
      SelFiles]) + IfThen(NeedAdminCount > 0, ' ' + Format(_('%d mục cần quyền quản trị – bấm Chạy quyền quản trị trên thanh đầu nếu muốn dọn cả các mục đó.'),
      [NeedAdminCount]), ''));
end;

function TMainForm.NeedAdminCount: Integer;
var
  r: TRuleResult;
begin
  Result := 0;
  for r in FResults do
    if r.Available and r.NeedAdmin and (r.Bytes > 0) then
      Inc(Result);
end;

procedure TMainForm.StartClean;
var
  r: TRuleResult;
  txt, run: string;
  nq, nd, nr, nc: Int64;
  act: string;
begin
  if (FScanTh <> nil) or (FCleanTh <> nil) or (FDemoMode <> 0) then
    Exit;
  if not FScanned then
  begin
    StartScan;
    Exit;
  end;
  if SelBytes <= 0 then
  begin
    SetStatus(_('Chưa chọn mục nào có rác để dọn.'));
    Exit;
  end;
  nq := 0;
  nd := 0;
  nr := 0;
  nc := 0;
  run := '';
  for r in FResults do
    if r.Selected and r.Available and (r.Rule.Kind <> rkReport) and not r.NeedAdmin then
    begin
      if r.Running <> '' then
        run := run + IfThen(run <> '', ', ', '') + r.Running;
      act := ActionFor(r.Rule, Store.Settings.CleanMode);
      if act = 'quarantine' then
        Inc(nq, Max(r.Bytes, 0))
      else if act = 'recycle' then
        Inc(nr, Max(r.Bytes, 0))
      else if act = 'command' then
        Inc(nc)
      else
        Inc(nd, Max(r.Bytes, 0));
    end;
  txt := Format(_('Dọn %s (%d tệp) trong các mục đã chọn?'), [HumanBytes(SelBytes), SelFiles]) + LineEnding + LineEnding;
  if nd > 0 then
    txt := txt + '• ' + Format(_('Xoá hẳn %s (bộ nhớ đệm, tệp tạm – ứng dụng tự tạo lại khi cần)'), [HumanBytes(nd)]) + LineEnding;
  if nq > 0 then
    txt := txt + '• ' + Format(_('Cách ly %s trong %d ngày – hoàn tác được ở thẻ Lịch sử & cách ly'), [HumanBytes(nq),
      Store.Settings.QuarantineDays]) + LineEnding;
  if nr > 0 then
    txt := txt + '• ' + Format(_('Chuyển %s vào Thùng rác'), [HumanBytes(nr)]) + LineEnding;
  if nc > 0 then
    txt := txt + '• ' + Format(_('Chạy %d lệnh dọn của hệ thống / công cụ (DISM, journalctl, docker…)'), [nc]) + LineEnding;
  if run <> '' then
    txt := txt + LineEnding + Format(_('Đang mở: %s – các mục của ứng dụng này sẽ được bỏ qua. Đóng ứng dụng rồi quét lại nếu muốn dọn cả phần đó.'), [run]);
  txt := txt + LineEnding + _('Tệp đang được dùng sẽ tự bỏ qua. Không đụng tới tài liệu, ảnh, tin nhắn của bạn.');
  if not AskConfirm(Self, _('Dọn rác'), txt, _('Dọn ngay'), 'brush-cleaning') then
    Exit;
  Pages.ActivePage := TsClean;
  PushFound;
  Stage.SetState(ssCleaning);
  SetStatus(_('Đang dọn… (Esc để dừng)'));
  if FDemo then
  begin
    FDemoMode := 2;
    FDemoT := 0;
    Exit;
  end;
  FCleanTh := TCleanThread.Create(FResults, 'gui');
end;

{ Chi tiết › Dọn mục này: mục đã quét, có rác (hoặc lệnh dọn), không phải mục chỉ báo }
function TMainForm.CanCleanOne(Idx: Integer): Boolean;
var
  res: TRuleResult;
begin
  Result := False;
  if (Idx < 0) or not FScanned or (FScanTh <> nil) or (FCleanTh <> nil) then
    Exit;
  res := ResultOf(Idx);
  Result := (res <> nil) and res.Available and (Rules[Idx].Kind <> rkReport) and
    ((res.Bytes > 0) or (Rules[Idx].Kind = rkCommand));
end;

procedure TMainForm.InfoCleanClick(Sender: TObject);
var
  res: TRuleResult;
  act, txt: string;
  one: TRuleResults;
begin
  if (FScanTh <> nil) or (FCleanTh <> nil) or (FDemoMode <> 0) or not CanCleanOne(FInfoRule) then
    Exit;
  res := ResultOf(FInfoRule);
  if res.NeedAdmin then
  begin
    AskAdmin(Format(_('Mục "%s" cần quyền quản trị.'), [RuleName(Rules[FInfoRule])]));
    Exit;
  end;
  act := ActionFor(Rules[FInfoRule], Store.Settings.CleanMode);
  if res.Bytes > 0 then
    txt := Format(_('Chỉ dọn riêng mục "%s" – %s (%d tệp)?'), [RuleName(Rules[FInfoRule]), HumanBytes(res.Bytes), res.Count])
  else
    txt := Format(_('Chỉ dọn riêng mục "%s"?'), [RuleName(Rules[FInfoRule])]);
  txt := txt + LineEnding + LineEnding + '• ';
  if act = 'quarantine' then
    txt := txt + Format(_('Cách ly %d ngày – hoàn tác được ở thẻ Lịch sử & cách ly'), [Store.Settings.QuarantineDays])
  else if act = 'recycle' then
    txt := txt + _('Chuyển vào Thùng rác')
  else if act = 'command' then
    txt := txt + _('Chạy lệnh dọn của hệ thống / công cụ')
  else
    txt := txt + _('Xoá hẳn (bộ nhớ đệm, tệp tạm – ứng dụng tự tạo lại khi cần)');
  if res.Running <> '' then
    txt := txt + LineEnding + LineEnding + Format(_('Đang mở: %s – mục này sẽ được bỏ qua. Đóng ứng dụng rồi quét lại.'), [res.Running]);
  txt := txt + LineEnding + _('Các mục khác không bị đụng tới.');
  if not AskConfirm(Self, _('Dọn mục này'), txt, _('Dọn ngay'), 'brush-cleaning') then
    Exit;
  if FDemo then
  begin
    SetStatus(_('Bản mẫu: không dọn thật.'));
    Exit;
  end;
  FOneRes := res;
  FOneSel := res.Selected;
  res.Selected := True;      // TCleanJob chỉ dọn mục được chọn – mảng chỉ có mục này
  one := nil;
  SetLength(one, 1);
  one[0] := res;
  BtnInfoClean.Enabled := False;
  SetStatus(Format(_('Đang dọn %s…'), [RuleName(Rules[FInfoRule])]));
  FCleanTh := TCleanThread.Create(one, 'gui');
end;

procedure TMainForm.CleanFinished;
var
  i: Integer;
begin
  if FOneRes <> nil then
  begin
    // dọn riêng một mục: giữ kết quả quét các mục khác, mục này coi như đã sạch
    FCleanTh.WaitFor;
    FLastRun := FCleanTh.Job.Run;
    FreeAndNil(FCleanTh);
    ApplyCleanLog(FLastRun.Log);
    FOneRes.Selected := FOneSel;
    FOneRes.Files.Clear;
    FOneRes.Sizes := nil;
    FOneRes.Bytes := 0;
    FOneRes.Count := 0;
    FOneRes.Note := DoneSize(FOneRes.RuleIdx) + IfThen(DoneNote(FOneRes.RuleIdx) <> '', ' · ' + DoneNote(FOneRes.RuleIdx), '');
    if FOneRes.Note = '' then
      FOneRes.Note := _('đã dọn');
    FOneRes := nil;
    BtnInfoClean.Enabled := True;
    if not FDemo then
      Store.LoadRuns;
    RefreshRules;
    RefreshGroupList(LvDev, ['ai', 'dev']);
    RefreshGroupList(LvApps, ['chat', 'media', 'games', 'apps']);
    RefreshHistory;
    RefreshDisks;
    ShowRuleInfo(FInfoRule);
    if Stage.State = ssMessy then
      PushFound;
    SetStatus(Format(_('Đã dọn %s (%d tệp). Đang cách ly %s.'), [HumanBytes(FLastRun.Bytes), FLastRun.Files,
      HumanBytes(FLastRun.Quarantined)]) + IfThen(FLastRun.Failed > 0, ' ' + Format(_('%d mục đang dùng nên bỏ qua.'),
      [FLastRun.Failed]), ''));
    Exit;
  end;
  if FCleanTh <> nil then
  begin
    FCleanTh.WaitFor;
    FLastRun := FCleanTh.Job.Run;
    FreeAndNil(FCleanTh);
  end;
  FDoneNotes.Clear;
  FDoneSize.Clear;
  Stage.SetDoneGroups(ApplyCleanLog(FLastRun.Log));
  Stage.SetCleanDone(FLastRun.Bytes, FLastRun.Files, FLastRun.Quarantined, FLastRun.Failed);
  FreeResults(FResults);
  FScanned := False;
  if not FDemo then
    Store.LoadRuns;
  RefreshRules;
  RefreshGroupList(LvDev, ['ai', 'dev']);
  RefreshGroupList(LvApps, ['chat', 'media', 'games', 'apps']);
  RefreshHistory;
  RefreshDisks;
  RefreshIdle;
  SetStatus(Format(_('Đã dọn %s (%d tệp). Đang cách ly %s.'), [HumanBytes(FLastRun.Bytes), FLastRun.Files,
    HumanBytes(FLastRun.Quarantined)]) + IfThen(FLastRun.Failed > 0, ' ' + Format(_('%d mục đang dùng nên bỏ qua.'),
    [FLastRun.Failed]), ''));
  i := 0;
  if i > 0 then;
end;

procedure TMainForm.StageMain(Sender: TObject);
begin
  case Stage.State of
    ssIdle: StartScan;
    ssScanning: StopScan;
    ssMessy: StartClean;
  end;
end;

procedure TMainForm.StageDetails(Sender: TObject);
begin
  Pages.ActivePage := TsRules;
end;

procedure TMainForm.StageUndo(Sender: TObject);
begin
  if FDemo or (FLastRun.Id = '') then
    Exit;
  if not AskConfirm(Self, _('Hoàn tác'), Format(_('Trả %s đang cách ly của lần dọn vừa rồi về chỗ cũ?'),
    [HumanBytes(FLastRun.Quarantined)]), _('Hoàn tác'), 'undo-2') then
    Exit;
  FQRun := FLastRun.Id;
  FQStage := True;
  StartBg(@BgUndo, BG_UNDO, _('Đang trả tệp về chỗ cũ…'));
end;

procedure TMainForm.StageRescan(Sender: TObject);
begin
  Stage.SetState(ssIdle);
  StartScan;
end;

procedure TMainForm.ScanClick(Sender: TObject);
begin
  if FScanTh <> nil then
    StopScan
  else
    StartScan;
end;

procedure TMainForm.CleanClick(Sender: TObject);
begin
  StartClean;
end;

function TMainForm.DemoResults: TRuleResults;
const
  // dung lượng mẫu (MB) theo nhóm – ảnh chụp lặp lại được, không đọc ổ đĩa thật
  MB: array[0..5] of Integer = (900, 380, 260, 2100, 1400, 0);
var
  i, g: Integer;
  r: TRuleResult;
  seed: Cardinal;
begin
  Result := nil;
  seed := 7;
  for i in ApplicableIdx do
  begin
    if Rules[i].Pro then
      Continue;
    r := TRuleResult.Create(i);
    seed := seed * 1103515245 + 12345;
    g := Max(0, GroupIndex(Rules[i].Group));
    r.Available := (seed shr 16) mod 5 <> 0;
    if r.Available then
    begin
      r.Bytes := Int64(MB[Min(g, 5)]) * 1024 * 1024 * Int64((seed shr 8) mod 100 + 5) div 100;
      r.Count := (seed shr 4) mod 900 + 12;
    end;
    if Rules[i].Kind = rkCommand then
      r.Bytes := -1;
    if (Rules[i].Kind = rkZaloCache) or (Rules[i].Id = 'br.chrome') then   {noi18n}
      r.Running := '';
    SetLength(Result, Length(Result) + 1);
    Result[High(Result)] := r;
  end;
end;

{ demo: quét / dọn giả theo nhịp đồng hồ – không đụng ổ đĩa }
procedure TMainForm.DemoTick;
var
  tot, b: Int64;
  r: TRuleResult;
begin
  Inc(FDemoT);
  if FDemoMode = 1 then
  begin
    if FResults = nil then
      FResults := DemoResults;
    tot := 0;
    for r in FResults do
      if r.Bytes > 0 then
        Inc(tot, r.Bytes);
    b := Round(tot * Min(1, FDemoT / 14));
    Stage.SetScanProgress(Min(1, FDemoT / 14), b, Round(1800 * Min(1, FDemoT / 14)),
      RuleName(FResults[Min(High(FResults), FDemoT * Length(FResults) div 14)].Rule));
    if FDemoT >= 14 then
    begin
      FDemoMode := 0;
      ScanFinished;
    end;
  end
  else if FDemoMode = 2 then
  begin
    tot := SelBytes;
    Stage.SetCleanProgress(Min(1, FDemoT / 12), Round(tot * Min(1, FDemoT / 12)), '');
    if FDemoT >= 12 then
    begin
      FDemoMode := 0;
      FLastRun := Default(TRunInfo);
      FLastRun.Id := NewRunId;
      FLastRun.Bytes := tot;
      FLastRun.Files := SelFiles;
      FLastRun.Quarantined := tot div 9;
      FLastRun.Freed := tot - FLastRun.Quarantined;
      CleanFinished;
    end;
  end;
end;

{ ---------- Chi tiết ---------- }

function TMainForm.GroupKids(GI: Integer): TIntegerArray;
var
  i: Integer;
  r: TRule;
  f: string;
begin
  Result := nil;
  f := LowerCase(Trim(EFilter.Text));
  for i in ApplicableIdx do
  begin
    r := Rules[i];
    if r.Group <> Groups[GI].Id then
      Continue;
    if (f <> '') and (Pos(f, LowerCase(RuleName(r) + ' ' + r.Id + ' ' + RuleDesc(r))) = 0) then
      Continue;
    SetLength(Result, Length(Result) + 1);
    Result[High(Result)] := i;
  end;
end;

function TMainForm.RuleSizeCell(i: Integer): string;
var
  res: TRuleResult;
begin
  res := ResultOf(i);
  if (res = nil) and (DoneSize(i) <> '') then
    Result := DoneSize(i)
  else if res = nil then
    Result := IfThen(FScanned, '–', '')
  else if Rules[i].Kind = rkReport then
    Result := HumanBytes(res.Bytes) + ' · ' + _('chỉ báo')
  else if res.Bytes < 0 then
    Result := _('chưa rõ')
  else if not res.Available then
    Result := '–'
  else
    Result := HumanBytes(res.Bytes);
end;

function TMainForm.RuleNoteCell(i: Integer): string;
var
  res: TRuleResult;
begin
  res := ResultOf(i);
  if res = nil then
    Result := DoneNote(i)
  else if res.NeedAdmin then
    Result := _('cần quyền quản trị')
  else if res.Running <> '' then
    Result := Format(_('đóng %s trước'), [res.Running])
  else
    Result := res.Note;
end;

function RuleGroupBytes(F: TMainForm; GI: Integer): Int64; forward;

{ Chi tiết: xếp mục trong nhóm theo cột người dùng bấm (Mức theo mức an toàn, Dung lượng / Tệp theo số) }
procedure TMainForm.SortRuleKids(var Kids: TIntegerArray);
  function Cmp(a, b: Integer): Integer;
  var
    ra, rb: TRuleResult;
    ca, cb: Int64;
    dummy: Double;
    sa, sb: string;
  begin
    case FRuleSortCol of
      0: Result := AnsiCompareText(RuleName(Rules[a]), RuleName(Rules[b]));
      1: Result := Rules[a].Risk - Rules[b].Risk;
      3:
      begin
        ra := ResultOf(a);
        rb := ResultOf(b);
        ca := -1;
        cb := -1;
        if ra <> nil then ca := ra.Count;
        if rb <> nil then cb := rb.Count;
        Result := CompareValue(ca, cb);
      end;
    else
      begin
        if FRuleSortCol = 2 then
        begin
          sa := RuleSizeCell(a);
          sb := RuleSizeCell(b);
        end
        else
        begin
          sa := RuleNoteCell(a);
          sb := RuleNoteCell(b);
        end;
        // khác loại (trống / "chưa rõ" / dung lượng) – không đảo theo chiều, chỗ trống luôn cuối
        if CellKeyOf(sa, dummy) <> CellKeyOf(sb, dummy) then
          Exit(CompareCells(sa, sb));
        Result := CompareCells(sa, sb);
      end;
    end;
    if FRuleSortDesc then
      Result := -Result;
    if Result = 0 then
      Result := a - b;
  end;
var
  i, j, t: Integer;
begin
  if FRuleSortCol < 0 then
    Exit;
  for i := 1 to High(Kids) do
  begin
    t := Kids[i];
    j := i - 1;
    while (j >= 0) and (Cmp(t, Kids[j]) < 0) do
    begin
      Kids[j + 1] := Kids[j];
      Dec(j);
    end;
    Kids[j + 1] := t;
  end;
end;

function RuleGroupBytes(F: TMainForm; GI: Integer): Int64;
var
  i: Integer;
  res: TRuleResult;
begin
  Result := 0;
  for i in F.GroupKids(GI) do
  begin
    res := F.ResultOf(i);
    if (res <> nil) and (res.Bytes > 0) and (Rules[i].Kind <> rkReport) then
      Inc(Result, res.Bytes);
  end;
end;

{ thứ tự nhóm: mặc định như bộ quy tắc; xếp theo Dung lượng thì nhóm cũng theo tổng dung lượng }
function TMainForm.GroupOrder: TIntegerArray;
var
  i, j, t: Integer;
  b: array of Int64;
begin
  SetLength(Result, Length(Groups));
  SetLength(b, Length(Groups));
  for i := 0 to High(Groups) do
  begin
    Result[i] := i;
    if FRuleSortCol = 2 then
      b[i] := RuleGroupBytes(Self, i);
  end;
  if FRuleSortCol <> 2 then
    Exit;
  for i := 1 to High(Result) do
  begin
    t := Result[i];
    j := i - 1;
    while (j >= 0) and ((FRuleSortDesc and (b[t] > b[Result[j]])) or (not FRuleSortDesc and (b[t] < b[Result[j]]))) do
    begin
      Result[j + 1] := Result[j];
      Dec(j);
    end;
    Result[j + 1] := t;
  end;
end;

procedure TMainForm.RulesSort(Lv: TListView; Col: Integer; Desc: Boolean);
begin
  FRuleSortCol := Col;
  FRuleSortDesc := Desc;
  RefreshRules;
end;

procedure TMainForm.RulesDrawPost(Sender: TCustomListView; Item: TListItem; State: TCustomDrawState;
  AStage: TCustomDrawStage; var DefaultDraw: Boolean);
var
  rc: TRect;
  cv: TCanvas;
begin
  DefaultDraw := True;
  if (AStage <> cdPostPaint) or (Item = nil) or (Item.Index > High(FRowRule)) or (FRowRule[Item.Index] >= 0) then
    Exit;
  rc := Item.DisplayRect(drLabel);
  {$IFDEF LCLGTK2}
  // GTK2 trả vùng chữ chưa tính ô tích (≈ 22px) – dời cho khớp chỗ bảng vẽ chữ
  if Sender.Checkboxes then
    OffsetRect(rc, 22, 0);
  {$ENDIF}
  rc.Right := Min(rc.Right, Sender.Column[0].Width - Sender.ViewOrigin.X);
  if rc.Right <= rc.Left then
    Exit;
  cv := Sender.Canvas;
  if Item.Selected then
  begin
    if Sender.Focused then
      cv.Brush.Color := clHighlight
    else
      cv.Brush.Color := clBtnFace;
  end
  else
    cv.Brush.Color := Sender.Color;
  cv.FillRect(rc);
  cv.Font.Assign(Sender.Font);
  cv.Font.Style := [fsBold];
  if Item.Selected and Sender.Focused then
    cv.Font.Color := clHighlightText
  else
    cv.Font.Color := ClrInk;
  cv.Brush.Style := bsClear;
  cv.TextOut(rc.Left + {$IFDEF LCLGTK2}0{$ELSE}S(2){$ENDIF}, rc.Top + (rc.Bottom - rc.Top - cv.TextHeight('Ag')) div 2,
    Item.Caption);   {noi18n}
  cv.Brush.Style := bsSolid;
end;

procedure TMainForm.RefreshRules;
var
  gi, i, k, sel, topIx: Integer;
  it: TListItem;
  r: TRule;
  res: TRuleResult;
  gb: Int64;
  all, closed: Boolean;
  kids: TIntegerArray;
begin
  sel := -1000000;
  if (LvRules.Selected <> nil) and (LvRules.Selected.Index <= High(FRowRule)) then
    sel := FRowRule[LvRules.Selected.Index];
  topIx := -1;
  if LvRules.TopItem <> nil then
    topIx := LvRules.TopItem.Index;
  FUpdating := True;
  LvRules.Items.BeginUpdate;
  try
    LvRules.Items.Clear;
    FRowRule := nil;
    for gi in GroupOrder do
    begin
      kids := GroupKids(gi);
      if Length(kids) = 0 then
        Continue;
      SortRuleKids(kids);
      gb := 0;
      all := True;
      for i in kids do
      begin
        res := ResultOf(i);
        if (res <> nil) and (res.Bytes > 0) and (Rules[i].Kind <> rkReport) then
          Inc(gb, res.Bytes);
        if not Store.RuleSelected(Rules[i].Id, Rules[i].DefaultOn) then
          all := False;
      end;
      closed := FCollapsed.IndexOf(Groups[gi].Id) >= 0;
      it := LvRules.Items.Add;
      it.Caption := GroupName(Groups[gi].Id) + ' (' + IntToStr(Length(kids)) + ')';   {noi18n}
      it.ImageIndex := IfThen(closed, 0, 1);
      it.SubItems.Add('');
      it.SubItems.Add(IfThen(FScanned, HumanBytes(gb), ''));
      it.SubItems.Add('');
      it.SubItems.Add('');
      it.Checked := all;
      SetLength(FRowRule, Length(FRowRule) + 1);
      FRowRule[High(FRowRule)] := -1 - gi;
      if closed then
        Continue;
      for i in kids do
      begin
        r := Rules[i];
        res := ResultOf(i);
        it := LvRules.Items.Add;
        it.ImageIndex := -1;
        it.Caption := '    ' + RuleName(r) + IfThen(r.Pro, ' · PRO', '');   {noi18n}
        it.SubItems.Add(RiskName(r.Risk));
        it.SubItems.Add(RuleSizeCell(i));
        if (res <> nil) and (res.Count > 0) then
          it.SubItems.Add(IntToStr(res.Count))
        else
          it.SubItems.Add('');
        it.SubItems.Add(RuleNoteCell(i));
        it.Checked := Store.RuleSelected(r.Id, r.DefaultOn);
        SetLength(FRowRule, Length(FRowRule) + 1);
        FRowRule[High(FRowRule)] := i;
      end;
    end;
    for k := 0 to High(FRowRule) do
      if FRowRule[k] = sel then
      begin
        LvRules.Items[k].Selected := True;
        Break;
      end;
  finally
    LvRules.Items.EndUpdate;
    FUpdating := False;
  end;
  if (topIx > 0) and (topIx < LvRules.Items.Count) then
    LvRules.Items[topIx].MakeVisible(False);
  UpdateSelLabel;
end;

procedure TMainForm.ToggleGroup(GI: Integer);
var
  k: Integer;
begin
  if (GI < 0) or (GI > High(Groups)) then
    Exit;
  k := FCollapsed.IndexOf(Groups[GI].Id);
  if k >= 0 then
    FCollapsed.Delete(k)
  else
    FCollapsed.Add(Groups[GI].Id);
  RefreshRules;
  for k := 0 to High(FRowRule) do
    if FRowRule[k] = -1 - GI then
    begin
      LvRules.Items[k].Selected := True;
      LvRules.Items[k].Focused := True;
      Break;
    end;
end;

procedure TMainForm.ToggleGroupAsync(Data: PtrInt);
begin
  ToggleGroup(Integer(Data));
end;

procedure TMainForm.RulesMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  it: TListItem;
  r: TRect;
begin
  if Button <> mbLeft then
    Exit;
  it := LvRules.GetItemAt(X, Y);
  if (it = nil) or (it.Index > High(FRowRule)) or (FRowRule[it.Index] >= 0) then
    Exit;
  // bấm vào mũi tên (vùng biểu tượng) – đổi sau khi sự kiện chuột xong, không xoá dòng giữa chừng
  r := it.DisplayRect(drIcon);
  if (r.Right > r.Left) and (X >= r.Left - S(2)) and (X <= r.Right + S(2)) then
    Application.QueueAsyncCall(@ToggleGroupAsync, -1 - FRowRule[it.Index]);
end;

procedure TMainForm.RulesDblClick(Sender: TObject);
var
  it: TListItem;
begin
  it := LvRules.Selected;
  if (it <> nil) and (it.Index <= High(FRowRule)) and (FRowRule[it.Index] < 0) then
    Application.QueueAsyncCall(@ToggleGroupAsync, -1 - FRowRule[it.Index]);
end;

procedure TMainForm.RulesKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
var
  it: TListItem;
  gi, k: Integer;
  closed: Boolean;
begin
  it := LvRules.Selected;
  if (it = nil) or (it.Index > High(FRowRule)) or not (Key in [VK_LEFT, VK_RIGHT]) then
    Exit;
  k := FRowRule[it.Index];
  if k >= 0 then
  begin
    // ← trên mục con: nhảy lên dòng nhóm
    if Key = VK_LEFT then
    begin
      k := it.Index;
      while (k > 0) and (FRowRule[k] >= 0) do
        Dec(k);
      LvRules.Items[k].Selected := True;
      LvRules.Items[k].MakeVisible(False);
      Key := 0;
    end;
    Exit;
  end;
  gi := -1 - k;
  closed := FCollapsed.IndexOf(Groups[gi].Id) >= 0;
  if (Key = VK_LEFT) <> closed then
    ToggleGroup(gi);
  Key := 0;
end;

procedure TMainForm.ExpandAllClick(Sender: TObject);
begin
  FCollapsed.Clear;
  RefreshRules;
end;

procedure TMainForm.CollapseAllClick(Sender: TObject);
var
  gi: Integer;
begin
  FCollapsed.Clear;
  for gi := 0 to High(Groups) do
    FCollapsed.Add(Groups[gi].Id);
  RefreshRules;
end;

procedure TMainForm.UpdateSelLabel;
begin
  if FScanned then
    LblSel.Caption := Format(_('Đã chọn: %s · %d tệp'), [HumanBytes(SelBytes), SelFiles])
  else
    LblSel.Caption := _('Chưa quét');
end;

procedure TMainForm.RulesChecked(Sender: TObject; Item: TListItem);
var
  k, i: Integer;
  res: TRuleResult;
  on: Boolean;
begin
  if FUpdating or (Item = nil) then
    Exit;
  k := Item.Index;
  if (k < 0) or (k > High(FRowRule)) then
    Exit;
  on := Item.Checked;
  FUpdating := True;
  try
    if FRowRule[k] < 0 then
    begin
      // tích dòng nhóm = tích / bỏ cả nhóm (cả khi nhóm đang thu gọn)
      for i in GroupKids(-1 - FRowRule[k]) do
      begin
        Store.SetRuleSelected(Rules[i].Id, on, Rules[i].DefaultOn);
        res := ResultOf(i);
        if res <> nil then
          res.Selected := on;
      end;
      i := k + 1;
      while (i < LvRules.Items.Count) and (FRowRule[i] >= 0) do
      begin
        LvRules.Items[i].Checked := on;
        Inc(i);
      end;
    end
    else
    begin
      Store.SetRuleSelected(Rules[FRowRule[k]].Id, on, Rules[FRowRule[k]].DefaultOn);
      res := ResultOf(FRowRule[k]);
      if res <> nil then
        res.Selected := on;
    end;
  finally
    FUpdating := False;
  end;
  if not FDemo then
    Store.Save;
  UpdateSelLabel;
  if FScanned and (Stage.State = ssMessy) then
    PushFound;
end;

procedure TMainForm.RulesSelect(Sender: TObject; Item: TListItem; Selected: Boolean);
begin
  if Selected and (Item <> nil) and (Item.Index <= High(FRowRule)) then
    ShowRuleInfo(FRowRule[Item.Index]);
end;

procedure TMainForm.RulesDrawItem(Sender: TCustomListView; Item: TListItem; State: TCustomDrawState;
  var DefaultDraw: Boolean);
begin
  DefaultDraw := True;
  if (Sender = LvRules) and (Item.Index <= High(FRowRule)) and (FRowRule[Item.Index] < 0) then
  begin
    Sender.Canvas.Font.Style := [fsBold];
    Sender.Canvas.Font.Color := ClrInk;
  end
  else if Sender = LvZAcc then
  begin
    // tên gợi nhớ người dùng đặt = dữ liệu cá nhân (xanh lá)
    Sender.Canvas.Font.Style := [];
    if Item.Data <> nil then
      Sender.Canvas.Font.Color := HexToColor(HexMy)
    else
      Sender.Canvas.Font.Color := ClrText;
  end
  else
  begin
    Sender.Canvas.Font.Style := [];
    Sender.Canvas.Font.Color := ClrText;
  end;
end;

procedure TMainForm.RulesDraw(Sender: TCustomListView; Item: TListItem; SubItem: Integer; State: TCustomDrawState;
  var DefaultDraw: Boolean);
var
  k: Integer;
begin
  DefaultDraw := True;
  Sender.Canvas.Font.Style := [];
  Sender.Canvas.Font.Color := ClrText;
  if Sender <> LvRules then
    Exit;
  k := Item.Index;
  if (k > High(FRowRule)) then
    Exit;
  if FRowRule[k] < 0 then
  begin
    Sender.Canvas.Font.Style := [fsBold];
    Sender.Canvas.Font.Color := ClrInk;
  end
  else if SubItem = 1 then
  begin
    Sender.Canvas.Font.Style := [fsBold];
    Sender.Canvas.Font.Color := HexToColor(RiskHex(Rules[FRowRule[k]].Risk));
  end
  else if SubItem = 4 then
    Sender.Canvas.Font.Color := ClrWarn
  else if (SubItem = 2) and (ResultOf(FRowRule[k]) = nil) and (DoneSize(FRowRule[k]) <> '') then
    Sender.Canvas.Font.Color := HexToColor('#15803D');   // đã dọn (chưa quét lại)
end;

procedure TMainForm.FilterChange(Sender: TObject);
begin
  RefreshRules;
end;

procedure TMainForm.SelDefaultClick(Sender: TObject);
var
  res: TRuleResult;
begin
  Store.Settings.Selected.Clear;
  Store.Settings.Unselected.Clear;
  for res in FResults do
    res.Selected := res.Rule.DefaultOn;
  if not FDemo then
    Store.Save;
  RefreshRules;
  if FScanned and (Stage.State = ssMessy) then
    PushFound;
end;

procedure TMainForm.SelNoneClick(Sender: TObject);
var
  i: Integer;
  res: TRuleResult;
begin
  for i in ApplicableIdx do
    Store.SetRuleSelected(Rules[i].Id, False, Rules[i].DefaultOn);
  for res in FResults do
    res.Selected := False;
  if not FDemo then
    Store.Save;
  RefreshRules;
  if FScanned and (Stage.State = ssMessy) then
    PushFound;
end;

function NlCount(const T: string): Integer;
var
  c: Char;
begin
  Result := 0;
  for c in T do
    if c = #10 then
      Inc(Result);
end;

var
  InfoLayW: Integer = 0;
  InfoInLay: Boolean = False;

{ chiều cao ô đường dẫn khi tự xuống dòng: mỗi dòng chiếm ceil(rộng chữ / rộng ô) hàng }
function PathsH(M: TMemo; W: Integer): Integer;
var
  bmp: TBitmap;
  i, n, lh, cw: Integer;
begin
  bmp := TBitmap.Create;
  try
    bmp.SetSize(4, 4);
    bmp.Canvas.Font.Assign(M.Font);
    lh := bmp.Canvas.TextHeight('Ág');   {noi18n}
    cw := Max(S(40), W - S(16));
    n := 0;
    for i := 0 to M.Lines.Count - 1 do
      Inc(n, Max(1, Ceil((bmp.Canvas.TextWidth(M.Lines[i]) + S(4)) / cw)));
  finally
    bmp.Free;
  end;
  // + lề trong của khung bo tròn (TMemo lớp chèn) – thiếu thì Windows hiện thanh cuộn, dòng đầu bị đẩy khuất
  Result := n * (lh + S(3)) + S(30);
end;

procedure TMainForm.ShowRuleInfo(Idx: Integer);
var
  w, y, h: Integer;
  r: TRule;
  res: TRuleResult;
  p, st: string;
  paths: TStringArray;
begin
  FInfoRule := Idx;
  InfoLayW := InfoBox.ClientWidth;
  w := Max(S(200), InfoBox.ClientWidth - S(32));
  y := S(14);
  if Idx < 0 then
  begin
    if (-1 - Idx) <= High(Groups) then
      LblInfoTitle.Caption := GroupName(Groups[-1 - Idx].Id)
    else
      LblInfoTitle.Caption := _('Chi tiết');
    LblInfoRisk.Caption := '';
    LblInfoDesc.Caption := _('Chọn một mục để xem nó xoá gì, ở đâu, mức an toàn và cách tự dọn bằng tay.') + LineEnding +
      LineEnding + _('An toàn: bộ nhớ đệm, tệp tạm – ứng dụng tự tạo lại.') + LineEnding +
      _('Cân nhắc: có thể cần tải lại / mất lịch sử nhỏ – vào cách ly trước.') + LineEnding +
      _('Chuyên gia: chỉ dọn khi hiểu rõ – vào cách ly, có thể làm máy chậm lần đầu.');
    LblInfoState.Caption := '';
    MInfoPaths.Visible := False;
    BtnInfoOpen.Visible := False;
    BtnInfoClean.Visible := False;
    BtnInfoTfa.Visible := False;
    LblInfoHow.Caption := '';
  end
  else
  begin
    r := Rules[Idx];
    res := ResultOf(Idx);
    LblInfoTitle.Caption := RuleName(r);
    LblInfoRisk.Caption := RiskName(r.Risk) + IfThen(r.Admin, ' · ' + _('cần quyền quản trị'), '') +
      IfThen(r.Pro, ' · PRO', '') + ' · ' + r.Id;   {noi18n}
    LblInfoRisk.Font.Color := HexToColor(RiskHex(r.Risk));
    LblInfoDesc.Caption := RuleDesc(r);
    st := '';
    if Length(r.Close) > 0 then
      st := Format(_('Nên đóng trước khi dọn: %s'), [string.Join(', ', r.Close)]);
    if (res <> nil) and (res.Note <> '') then
      st := st + IfThen(st <> '', LineEnding, '') + res.Note;
    if r.MinAge > 0 then
      st := st + IfThen(st <> '', LineEnding, '') + Format(_('Chỉ tệp cũ hơn %d ngày.'), [r.MinAge]);
    LblInfoState.Caption := st;
    MInfoPaths.Lines.Clear;
    paths := RulePaths(r);
    if Length(paths) = 0 then
      for p in r.Paths do
        MInfoPaths.Lines.Add(p)
    else
      for p in paths do
        MInfoPaths.Lines.Add(p);
    if r.Kind = rkCommand then
      MInfoPaths.Lines.Add(r.Cmd.Replace('|', ' '));
    if r.Masks <> '' then
      MInfoPaths.Lines.Add(_('Mẫu tên tệp:') + ' ' + r.Masks);
    MInfoPaths.Visible := MInfoPaths.Lines.Count > 0;
    MInfoPaths.SelStart := 0;   // về dòng đầu (Windows cuộn theo con trỏ ở cuối)
    BtnInfoOpen.Visible := Length(paths) > 0;
    BtnInfoClean.Visible := CanCleanOne(Idx);
    BtnInfoTfa.Visible := r.Kind = rkRecycleBin;
    if BtnInfoClean.Visible and (res <> nil) and (res.Bytes > 0) then
      BtnInfoClean.Caption := _('Dọn mục này') + ' · ' + HumanBytes(res.Bytes)   {noi18n}
    else
      BtnInfoClean.Caption := _('Dọn mục này');
    LblInfoHow.Caption := _('Cách tự dọn bằng tay:') + LineEnding + RuleHow(r);
  end;
  // xếp dọc theo chiều cao chữ thật
  h := WrapH(LblInfoTitle.Caption, LblInfoTitle.Font, w);
  LblInfoTitle.SetBounds(S(16), y, w, h);
  Inc(y, h + S(4));
  LblInfoRisk.SetBounds(S(16), y, w, S(22));
  if LblInfoRisk.Caption <> '' then
    Inc(y, S(28));
  h := WrapH(LblInfoDesc.Caption, LblInfoDesc.Font, w) + S(16) * NlCount(LblInfoDesc.Caption);
  LblInfoDesc.SetBounds(S(16), y, w, h);
  Inc(y, h + S(8));
  if LblInfoState.Caption <> '' then
  begin
    h := WrapH(LblInfoState.Caption, LblInfoState.Font, w) + S(16) * NlCount(LblInfoState.Caption);
    LblInfoState.SetBounds(S(16), y, w, h);
    Inc(y, h + S(8));
  end
  else
    LblInfoState.SetBounds(S(16), y, w, 0);
  if MInfoPaths.Visible then
  begin
    h := Min(S(260), PathsH(MInfoPaths, w));
    MInfoPaths.SetBounds(S(16), y, w, h);
    Inc(y, h + S(10));
  end;
  if BtnInfoOpen.Visible or BtnInfoClean.Visible then
  begin
    // [Dọn mục này] [Mở thư mục] cùng một hàng
    h := S(16);
    if BtnInfoClean.Visible then
    begin
      BtnInfoClean.Height := S(32);
      BtnInfoClean.FitWidth;
      BtnInfoClean.SetBounds(h, y, BtnInfoClean.Width, S(32));
      Inc(h, BtnInfoClean.Width + S(8));
    end;
    if BtnInfoOpen.Visible then
    begin
      BtnInfoOpen.Height := S(32);
      BtnInfoOpen.FitWidth;
      if (h > S(16)) and (h + BtnInfoOpen.Width > S(16) + w) then
      begin
        h := S(16);
        Inc(y, S(40));
      end;
      BtnInfoOpen.SetBounds(h, y, BtnInfoOpen.Width, S(32));
    end;
    Inc(y, S(42));
  end;
  if BtnInfoTfa.Visible then
  begin
    BtnInfoTfa.Height := S(32);
    BtnInfoTfa.FitWidth;
    BtnInfoTfa.SetBounds(S(16), y, Min(w, BtnInfoTfa.Width), S(32));
    Inc(y, S(42));
  end;
  h := WrapH(LblInfoHow.Caption, LblInfoHow.Font, w) + S(16);
  LblInfoHow.SetBounds(S(16), y, w, h);
end;

procedure TMainForm.InfoResize(Sender: TObject);
begin
  // thanh cuộn dọc hiện / ẩn cũng đổi bề rộng – chỉ xếp lại khi lệch đáng kể, không lặp
  if InfoInLay or not Assigned(LblInfoHow) or (InfoBox.ClientWidth < S(60)) or
    (Abs(InfoBox.ClientWidth - InfoLayW) < S(24)) then
    Exit;
  InfoInLay := True;
  try
    ShowRuleInfo(FInfoRule);
  finally
    InfoInLay := False;
  end;
end;

procedure TMainForm.InfoOpenClick(Sender: TObject);
var
  paths: TStringArray;
begin
  if FInfoRule < 0 then
    Exit;
  paths := RulePaths(Rules[FInfoRule]);
  if Length(paths) > 0 then
    OpenDocument(paths[0]);
end;

{ ---------- AI ---------- }

procedure TMainForm.BgAiScan;
begin
  FAiStores := AiStores;
  FAiFiles := AiModelFiles(FAiStores);
  FAiDups := nil;
end;

procedure TMainForm.BgAiDups;
begin
  FCancelAi := False;
  FAiDups := AiFindDuplicates(FAiFiles, nil, FCancelAi);
end;

procedure TMainForm.BgAiDedup;
var
  g: TDupGroup;
  err: string;
begin
  FAiSaved := 0;
  FAiErr := '';
  FCancelAi := False;
  for g in FAiDups do
  begin
    if FCancelAi then
      Break;   // dừng giữa hai nhóm – nhóm đang gộp luôn làm trọn (tự hoàn lại khi lỗi)
    Inc(FAiSaved, AiDedupGroup(FAiFiles, g, err));
    if err <> '' then
      FAiErr := err;
  end;
end;

procedure TMainForm.ShowAi;
var
  st: TAiStore;
  f: TAiFile;
  it: TListItem;
  i, k: Integer;
  dupOf: array of string;
  saving: Int64;
begin
  LvStores.Items.BeginUpdate;
  LvStores.Items.Clear;
  for st in FAiStores do
  begin
    it := LvStores.Items.Add;
    it.Caption := AiStoreName(st.Kind);
    it.SubItems.Add(st.Dir);
    it.SubItems.Add(HumanBytes(st.Bytes));
    it.SubItems.Add(IntToStr(st.Models));
  end;
  LvStores.Items.EndUpdate;
  SetLength(dupOf, Length(FAiFiles));
  saving := 0;
  for i := 0 to High(FAiDups) do
  begin
    Inc(saving, FAiDups[i].Saving);
    for k in FAiDups[i].Items do
      dupOf[k] := Format(_('nhóm %d · %d bản'), [i + 1, Length(FAiDups[i].Items)]);
  end;
  LvModels.Items.BeginUpdate;
  LvModels.Items.Clear;
  for i := 0 to High(FAiFiles) do
  begin
    f := FAiFiles[i];
    it := LvModels.Items.Add;
    it.Caption := f.Name;
    it.SubItems.Add(HumanBytes(f.Size));
    it.SubItems.Add(AiStoreName(f.Store));
    it.SubItems.Add(dupOf[i]);
    it.SubItems.Add(f.Path);
  end;
  LvModels.Items.EndUpdate;
  if Length(FAiStores) = 0 then
    LblAi.Caption := _('Không thấy kho model AI nào (Ollama, Hugging Face, LM Studio, thư mục tự thêm).')
  else if Length(FAiDups) > 0 then
    LblAi.Caption := Format(_('%d kho · %d tệp model · %d nhóm model trùng – gộp lại lấy được %s.'), [Length(FAiStores),
      Length(FAiFiles), Length(FAiDups), HumanBytes(saving)])
  else
    LblAi.Caption := Format(_('%d kho · %d tệp model. Bấm Tìm model trùng để xem bản giống hệt nhau ở nhiều nơi.'),
      [Length(FAiStores), Length(FAiFiles)]);
end;

procedure TMainForm.AiStopClick(Sender: TObject);
begin
  if ((FBg <> nil) and (FBgKind in [BG_AI, BG_DUPS, BG_DEDUP])) or ((FBgR <> nil) and (FBgR.Tag = BG_AI)) then
  begin
    FCancelAi := True;
    SetStatus(_('Đang dừng…'));
  end;
end;

procedure TMainForm.AiScanClick(Sender: TObject);
begin
  StartBg(@BgAiScan, BG_AI, _('Đang đọc kho model AI…'));
end;

procedure TMainForm.AiDupsClick(Sender: TObject);
begin
  if Length(FAiFiles) = 0 then
  begin
    StartBg(@BgAiScan, BG_AI, _('Đang đọc kho model AI…'));
    Exit;
  end;
  StartBg(@BgAiDups, BG_DUPS, _('Đang so model (băm đầu / cuối tệp)…'));
end;

procedure TMainForm.AiDedupClick(Sender: TObject);
var
  saving: Int64;
  g: TDupGroup;
begin
  if not ProAllowed(pfAiDedup) then
  begin
    ProLockedDlg(pfAiDedup);
    Exit;
  end;
  if Length(FAiDups) = 0 then
  begin
    SetStatus(_('Chưa có nhóm model trùng – bấm Tìm model trùng trước.'));
    Exit;
  end;
  saving := 0;
  for g in FAiDups do
    Inc(saving, g.Saving);
  if not AskConfirm(Self, _('Gộp model trùng'), Format(_('Gộp %d nhóm model giống hệt nhau bằng hard link, lấy lại %s?'),
    [Length(FAiDups), HumanBytes(saving)]) + LineEnding + LineEnding +
    _('Mỗi tệp được so lại bằng SHA-256 toàn tệp trước khi gộp. Ứng dụng AI vẫn thấy tệp ở chỗ cũ. Nên tắt ứng dụng AI trong lúc gộp.'),
    _('Gộp'), 'link') then
    Exit;
  StartBg(@BgAiDedup, BG_DEDUP, _('Đang gộp model trùng…'));
end;

procedure TMainForm.AiAddDirClick(Sender: TObject);
var
  d: TSelectDirectoryDialog;
begin
  d := TSelectDirectoryDialog.Create(Self);
  try
    d.Title := _('Chọn thư mục chứa model AI');
    if d.Execute then
    begin
      Store.Settings.AiDirs.Add(d.FileName);
      Store.Save;
      LoadSettingsUI;
      AiScanClick(nil);
    end;
  finally
    d.Free;
  end;
end;

{ ---------- liên kết sang tFolderAudit (tKit Link): tCleanKit chỉ chỉ chỗ, việc xem sâu / tệp trùng / Thùng rác từng mục /
  sức khoẻ ổ là của tFolderAudit – không làm lại ở đây ---------- }

procedure TMainForm.OpenInTfa(const Args: array of string; const Purpose: string);
begin
  if FDemo then
  begin
    SetStatus(_('Bản mẫu: không mở ứng dụng khác.'));
    Exit;
  end;
  KitOpenApp('tfa', Args, Purpose);   {noi18n}
end;

procedure TMainForm.InfoTfaClick(Sender: TObject);
begin
  OpenInTfa(['--page', 'recycle'], _('tFolderAudit liệt kê từng mục trong Thùng rác (tên, ngày xoá, chỗ cũ), khôi phục hoặc xoá riêng mục chọn'));   {noi18n}
end;

procedure TMainForm.AiTfaDupClick(Sender: TObject);
var
  dir: string;
begin
  dir := '';
  if LvStores.Selected <> nil then
    dir := LvStores.Selected.SubItems[0];
  if (dir = '') or not DirectoryExists(dir) then
    dir := GetUserDir;
  OpenInTfa([KitQuote(ExcludeTrailingPathDelimiter(dir)), '--page', 'dup'], _('tFolderAudit tìm tệp trùng bất kỳ trong thư mục (so nội dung, không chỉ tên), xem từng nhóm rồi mới quyết định xử lý.'));   {noi18n}
end;

procedure TMainForm.AppSizeTfaClick(Sender: TObject);
var
  k: Integer;
begin
  k := SelAppUse;
  if (k < 0) or (Length(FAppUse[k].Dirs) = 0) then
  begin
    SetStatus(_('Chọn một ứng dụng trong danh sách trước.'));
    Exit;
  end;
  OpenInTfa([KitQuote(ExcludeTrailingPathDelimiter(FAppUse[k].Dirs[0])), '--page', 'tree'], _('tFolderAudit cho xem thư mục nào, tệp nào chiếm chỗ (cây thư mục, tệp lớn nhất, theo loại, theo tuổi).'));   {noi18n}
end;

{ bấm ô ổ đĩa: menu 0 dung lượng ổ (cây thư mục) · 1 sức khoẻ ổ cứng (S.M.A.R.T.) – đều trong tFolderAudit }
procedure TMainForm.DriveClick(Sender: TObject);
var
  mi: TMenuItem;
  i: Integer;
  p: TPoint;
  c: TControl;
begin
  c := TControl(Sender);
  FDriveMenuPath := TDriveTile(Sender).Path;
  if DriveMenu = nil then
  begin
    DriveMenu := TTckPopup.Create(Self);
    for i := 0 to 1 do
    begin
      mi := TMenuItem.Create(DriveMenu);
      mi.Tag := i;
      mi.OnClick := @DrivePick;
      DriveMenu.Items.Add(mi);
    end;
    DriveMenu.SetIcons(['hard-drive', 'gauge']);   {noi18n}
  end;
  DriveMenu.Items[0].Caption := Format(_('Xem dung lượng ổ %s (tFolderAudit)'), [IfThen(Length(FDriveMenuPath) > 1, ExcludeTrailingPathDelimiter(FDriveMenuPath), FDriveMenuPath)]);
  DriveMenu.Items[1].Caption := _('Sức khoẻ ổ cứng – S.M.A.R.T. (tFolderAudit)');
  p := c.ClientToScreen(Point(0, c.Height));
  DriveMenu.PopUp(p.X, p.Y);
end;

procedure TMainForm.DrivePick(Sender: TObject);
var
  d: string;
begin
  d := FDriveMenuPath;
  if d = '' then
    Exit;
  case TMenuItem(Sender).Tag of
    0: OpenInTfa([KitQuote(d), '--page', 'tree'], _('tFolderAudit cho xem thư mục nào, tệp nào chiếm chỗ (cây thư mục, tệp lớn nhất, theo loại, theo tuổi).'));   {noi18n}
    1: OpenInTfa(['--page', 'disk'], _('tFolderAudit đọc S.M.A.R.T. của ổ cứng (HDD, SSD, NVMe): Tốt / Cần chú ý / Nguy hiểm, tuổi thọ, dữ liệu đã ghi.'));   {noi18n}
  end;
end;

procedure TMainForm.AiOpenClick(Sender: TObject);
begin
  if (LvModels.Selected <> nil) and LvModels.Focused then
    OpenDocument(ExtractFileDir(LvModels.Selected.SubItems[3]))
  else if LvStores.Selected <> nil then
    OpenDocument(LvStores.Selected.SubItems[0])
  else if LvModels.Selected <> nil then
    OpenDocument(ExtractFileDir(LvModels.Selected.SubItems[3]));
end;

procedure TMainForm.RefreshGroupList(Lv: TListView; const GroupIds: array of string);
var
  i: Integer;
  g: string;
  it: TListItem;
  res: TRuleResult;
  ok: Boolean;
begin
  Lv.Items.BeginUpdate;
  try
    Lv.Items.Clear;
    for i in ApplicableIdx do
    begin
      ok := False;
      for g in GroupIds do
        if Rules[i].Group = g then
          ok := True;
      if not ok then
        Continue;
      res := ResultOf(i);
      it := Lv.Items.Add;
      it.Caption := RuleName(Rules[i]);
      it.SubItems.Add(RiskName(Rules[i].Risk));
      if (res = nil) and (DoneSize(i) <> '') then
        it.SubItems.Add(DoneSize(i))
      else if res = nil then
        it.SubItems.Add(IfThen(FScanned, '–', _('chưa quét')))
      else if res.Bytes < 0 then
        it.SubItems.Add(_('chưa rõ'))
      else
        it.SubItems.Add(HumanBytes(res.Bytes));
      if (res <> nil) and (res.Count > 0) then
        it.SubItems.Add(IntToStr(res.Count))
      else
        it.SubItems.Add('');
      if res <> nil then
        it.SubItems.Add(IfThen(res.Running <> '', Format(_('đóng %s trước'), [res.Running]), res.Note))
      else
        it.SubItems.Add(DoneNote(i));
    end;
  finally
    Lv.Items.EndUpdate;
  end;
end;

procedure TMainForm.GoDetailsGroup(Sender: TObject);
begin
  Pages.ActivePage := TsRules;
  case TComponent(Sender).Tag of
    1: EFilter.Text := '';
    2: EFilter.Text := '';
  end;
  RefreshRules;
end;

{ ---------- Phần mềm › Đã cài đặt ---------- }

procedure TMainForm.BgInstList;
var
  i: Integer;
begin
  FInstNew := ListInstalled(True, @FInstCancel);
  // phần mềm vừa gỡ bằng lệnh ngoài (Linux / macOS) không còn trong danh sách → tìm tệp còn sót
  FLeft := nil;
  if FPendingApp.Key <> '' then
  begin
    for i := 0 to High(FInstNew) do
      if FInstNew[i].Key = FPendingApp.Key then
        Exit;
    FUninstApp := FPendingApp;
    FLeft := FindLeftovers(FPendingApp, FInstNew);
  end;
end;

procedure TMainForm.InstScanClick(Sender: TObject);
begin
  if FDemo then
  begin
    DemoInst;
    Exit;
  end;
  FInstCancel := False;
  if StartBg(@BgInstList, BG_INSTLIST, _('Đang đọc danh sách phần mềm đã cài…')) then
    BtnInstStop.Enabled := True;
end;

procedure TMainForm.InstStopClick(Sender: TObject);
begin
  FInstCancel := True;
end;

function TMainForm.SelInst: Integer;
begin
  Result := -1;
  if (LvInst.Selected <> nil) and (ListRow(LvInst.Selected) <= High(FInstView)) then
    Result := FInstView[ListRow(LvInst.Selected)];
end;

procedure TMainForm.InstFilterChange(Sender: TObject);
begin
  ShowInst;
end;

procedure TMainForm.InstColumnClick(Sender: TObject; Column: TListColumn);
begin
  case Column.Index of
    0: FInstSort := 1;
    4: FInstSort := 2;
  else
    FInstSort := 0;
  end;
  ShowInst;
end;

function InstDate(const D: string): string;
begin
  // registry: yyyymmdd
  if (Length(D) = 8) and (StrToIntDef(D, -1) > 0) then
    Result := Copy(D, 7, 2) + '/' + Copy(D, 5, 2) + '/' + Copy(D, 1, 4)
  else
    Result := D;
end;

procedure TMainForm.ShowInst;
var
  i, j, k, nKnown, nShown: Integer;
  f: string;
  tot: Int64;
  it: TListItem;
  a: TInstalledApp;
  better: Boolean;
begin
  f := LowerCase(Trim(EInstFilter.Text));
  FInstView := nil;
  for i := 0 to High(FInst) do
  begin
    if (XAllPkgs <> nil) and not XAllPkgs.Checked and not FInst[i].IsApp then
      Continue;
    if (f <> '') and (Pos(f, LowerCase(FInst[i].Name + ' ' + FInst[i].Publisher)) = 0) then
      Continue;
    SetLength(FInstView, Length(FInstView) + 1);
    FInstView[High(FInstView)] := i;
  end;
  // xếp: dung lượng giảm dần (mặc định) · tên · ngày cài mới nhất
  for i := 1 to High(FInstView) do
  begin
    k := FInstView[i];
    j := i - 1;
    while j >= 0 do
    begin
      case FInstSort of
        1: better := CompareText(FInst[k].Name, FInst[FInstView[j]].Name) < 0;
        2: better := FInst[k].InstallDate > FInst[FInstView[j]].InstallDate;
      else
        better := FInst[k].Bytes > FInst[FInstView[j]].Bytes;
      end;
      if not better then
        Break;
      FInstView[j + 1] := FInstView[j];
      Dec(j);
    end;
    FInstView[j + 1] := k;
  end;
  tot := 0;
  nKnown := 0;
  nShown := Length(FInstView);
  LvInst.Items.BeginUpdate;
  try
    LvInst.Items.Clear;
    for k in FInstView do
    begin
      a := FInst[k];
      it := LvInst.Items.Add;
      it.Caption := a.Name;
      it.SubItems.Add(a.Publisher);
      it.SubItems.Add(a.Version);
      it.SubItems.Add(IfThen(a.Bytes > 0, HumanBytes(a.Bytes), '–'));
      it.SubItems.Add(InstDate(a.InstallDate));
      it.SubItems.Add(a.Source);
      if a.Bytes > 0 then
      begin
        Inc(tot, a.Bytes);
        Inc(nKnown);
      end;
    end;
  finally
    LvInst.Items.EndUpdate;
  end;
  if not FInstScanned then
    Exit;
  LblInst.Caption := Format(_('%d phần mềm · Tổng dung lượng cài đặt: %s'), [nShown, HumanBytes(tot)]) +
    IfThen(nKnown < nShown, ' ' + Format(_('(%d phần mềm không khai báo dung lượng, không tính)'), [nShown - nKnown]), '') +
    ' · ' + _('bấm tiêu đề cột để xếp');
  LblInst.Hint := _('Dung lượng cài đặt = phần mềm chiếm trên ổ đĩa (theo trình cài đặt khai báo hoặc đo thư mục cài đặt), chưa tính dữ liệu người dùng – xem Dữ liệu ứng dụng › Dung lượng ứng dụng.');
  LblInst.ShowHint := True;
end;

procedure TMainForm.InstOpenClick(Sender: TObject);
var
  k: Integer;
begin
  k := SelInst;
  if (k >= 0) and (FInst[k].Location <> '') and DirectoryExists(FInst[k].Location) then
    OpenDocument(FInst[k].Location)
  else if k >= 0 then
    SetStatus(_('Phần mềm này không khai báo thư mục cài đặt.'));
end;

procedure TMainForm.BgUninst;
begin
  FUninstErr := '';
  FUninstOk := RunUninstaller(FUninstApp, @FInstCancel, FUninstErr);
  if not FUninstOk then
    Exit;
  if StillInstalled(FUninstApp) then
  begin
    FUninstErr := Format(_('%s vẫn còn trên máy – trình gỡ bị huỷ hoặc chưa xong. Gỡ xong thì bấm Quét.'), [FUninstApp.Name]);
    FPendingApp := FUninstApp;
    Exit;
  end;
  FInstNew := ListInstalled(False, nil);
  FLeft := FindLeftovers(FUninstApp, FInstNew);
end;

procedure TMainForm.InstUninstClick(Sender: TObject);
var
  k: Integer;
  a: TInstalledApp;
  cmdHint: string;
begin
  k := SelInst;
  if k < 0 then
  begin
    SetStatus(_('Chọn một phần mềm trong danh sách trước.'));
    Exit;
  end;
  a := FInst[k];
  if not CanUninstall(a) then
  begin
    cmdHint := UninstallHint(a);
    if cmdHint = '' then
    begin
      SetStatus(_('Phần mềm này không khai báo trình gỡ.'));
      Exit;
    end;
    // Linux / macOS: người dùng tự chạy lệnh của hệ điều hành; lần Quét sau tự tìm tệp còn sót
    if AskConfirm(Self, _('Gỡ cài đặt'), Format(_('Gỡ %s bằng lệnh của hệ điều hành:'), [a.Name]) + LineEnding + LineEnding +
      cmdHint + LineEnding + LineEnding + _('Gỡ xong, quay lại bấm Quét – tCleanKit tự tìm tệp còn sót để bạn chọn dọn.'),
      IfThen(Pos(' ', cmdHint) > 0, _('Chép lệnh'), ''), 'copy') then
      Clipboard.AsText := cmdHint;
    FPendingApp := a;
    Exit;
  end;
  if FDemo then
  begin
    FUninstApp := a;
    ShowLeft(a.Name);
    Exit;
  end;
  if not AskConfirm(Self, _('Gỡ cài đặt'), Format(_('Gỡ %s?'), [a.Name]) + LineEnding + LineEnding +
    Format(_('tCleanKit chạy trình gỡ chính thức của %s – làm theo hướng dẫn trên màn hình (Windows có thể hỏi quyền quản trị).'),
    [IfThen(a.Publisher <> '', a.Publisher, a.Name)]) + LineEnding +
    _('Gỡ xong, tCleanKit tìm tệp còn sót để bạn chọn dọn (vào cách ly, hoàn tác được). Registry còn sót chỉ báo, không xoá.'),
    VnUpper(_('Gỡ cài đặt')), 'trash-2', True) then
    Exit;
  FUninstApp := a;
  FInstCancel := False;
  if StartBg(@BgUninst, BG_UNINST, Format(_('Đang chờ trình gỡ của %s – làm theo hướng dẫn trên màn hình…'), [a.Name])) then
    BtnInstStop.Enabled := True;
end;

procedure TMainForm.ShowLeft(const AppName: string);
var
  l: TLeftover;
  it: TListItem;
  tot: Int64;
begin
  tot := 0;
  FUpdating := True;
  LvLeft.Items.BeginUpdate;
  try
    LvLeft.Items.Clear;
    for l in FLeft do
    begin
      it := LvLeft.Items.Add;
      it.Caption := l.Path;
      it.SubItems.Add(IfThen(l.Kind = lkRegistry, '–', HumanBytes(l.Bytes)));
      it.SubItems.Add(IfThen(l.Kind = lkRegistry, '', IntToStr(l.Files)));
      it.SubItems.Add(l.Why);
      it.Checked := l.Kind <> lkRegistry;
      if l.Kind <> lkRegistry then
        Inc(tot, l.Bytes);
    end;
  finally
    LvLeft.Items.EndUpdate;
    FUpdating := False;
  end;
  LeftBox.Height := Max(S(150), Min(S(230), LeftBox.Parent.ClientHeight * 2 div 5));
  LeftBox.Visible := Length(FLeft) > 0;
  BtnLeftClean.Enabled := tot > 0;
  LblLeft.Caption := Format(_('Tệp còn sót sau khi gỡ %s: %d mục, %s'), [AppName, Length(FLeft), HumanBytes(tot)]) +
    ' · ' + _('kiểm tra trước khi dọn – mục nào còn cần thì bỏ tích');
end;

procedure TMainForm.LeftChecked(Sender: TObject; Item: TListItem);
begin
  if FUpdating or (Item = nil) or (ListRow(Item) > High(FLeft)) then
    Exit;
  // registry: chỉ báo – không cho tích
  if (FLeft[ListRow(Item)].Kind = lkRegistry) and Item.Checked then
  begin
    FUpdating := True;
    Item.Checked := False;
    FUpdating := False;
    SetStatus(_('tCleanKit không xoá registry – khoá còn sót vô hại, chỉ báo để bạn biết.'));
  end;
end;

procedure TMainForm.BgLeftClean;
var
  sel: array of Boolean;
  i: Integer;
  res: TRuleResult;
  job: TCleanJob;
begin
  SetLength(sel, Length(FLeft));
  for i := 0 to High(FLeft) do
    sel[i] := FLeftSel[i];
  res := LeftoversToResult(FLeft, sel);
  job := TCleanJob.Create('gui');   {noi18n}
  try
    job.Execute([res], CM_QUARANTINE);
    FLeftMsg := Format(_('Đã dọn %d tệp còn sót (%s) vào cách ly – hoàn tác ở Lịch sử & cách ly.'),
      [job.Run.Files, HumanBytes(job.Run.Quarantined)]) +
      IfThen(job.Run.Failed > 0, ' ' + Format(_('%d tệp đang dùng nên bỏ qua.'), [job.Run.Failed]), '');
  finally
    job.Free;
    res.Free;
  end;
  // đo lại phần còn lại
  FLeft := FindLeftovers(FUninstApp, ListInstalled(False, nil));
end;

procedure TMainForm.LeftCleanClick(Sender: TObject);
var
  i, n: Integer;
  tot: Int64;
begin
  n := 0;
  tot := 0;
  SetLength(FLeftSel, Length(FLeft));
  for i := 0 to High(FLeft) do
    FLeftSel[i] := False;
  for i := 0 to LvLeft.Items.Count - 1 do
    if (ListRow(LvLeft.Items[i]) <= High(FLeft)) and LvLeft.Items[i].Checked then
      FLeftSel[ListRow(LvLeft.Items[i])] := FLeft[ListRow(LvLeft.Items[i])].Kind <> lkRegistry;
  for i := 0 to High(FLeft) do
  begin
    if FLeftSel[i] then
    begin
      Inc(n);
      Inc(tot, FLeft[i].Bytes);
    end;
  end;
  if n = 0 then
  begin
    SetStatus(_('Tích mục còn sót cần dọn trước.'));
    Exit;
  end;
  if FDemo then
    Exit;
  if not AskConfirm(Self, _('Dọn tệp còn sót'), Format(_('Dọn %d mục còn sót của %s (%s)?'), [n, FUninstApp.Name, HumanBytes(tot)]) +
    LineEnding + _('Tệp vào cách ly – hoàn tác được ở Lịch sử & cách ly. Tệp đang dùng tự bỏ qua; không đi theo liên kết thư mục.'),
    VnUpper(_('Dọn')), 'brush-cleaning') then
    Exit;
  StartBg(@BgLeftClean, BG_LEFTCLEAN, _('Đang dọn tệp còn sót…'));
end;

procedure TMainForm.DemoInst;
const
  MB = Int64(1024) * 1024;
  procedure A(const N, P, V: string; B: Int64; const D: string);
  var
    k: Integer;
  begin
    k := Length(FInst);
    SetLength(FInst, k + 1);
    FInst[k] := Default(TInstalledApp);
    FInst[k].Key := 'HKLM64|' + N;   {noi18n}
    FInst[k].Name := N;
    FInst[k].Publisher := P;
    FInst[k].Version := V;
    FInst[k].Bytes := B;
    FInst[k].InstallDate := D;
    FInst[k].IsApp := True;
    FInst[k].Uninstall := 'uninst.exe';   {noi18n}
    FInst[k].Source := 'registry';   {noi18n}
  end;
  procedure L(K: TLeftKind; const P, W: string; B: Int64; F: Integer);
  var
    n: Integer;
  begin
    n := Length(FLeft);
    SetLength(FLeft, n + 1);
    FLeft[n].Kind := K;
    FLeft[n].Path := P;
    FLeft[n].Why := W;
    FLeft[n].Bytes := B;
    FLeft[n].Files := F;
  end;
begin
  FInst := nil;
  A('Microsoft Visual Studio Community 2022', 'Microsoft Corporation', '17.12.3', 9800 * MB, '20260310');   {noi18n}
  A('Adobe Premiere Pro 2025', 'Adobe Inc.', '25.1', 6200 * MB, '20260502');   {noi18n}
  A('Google Chrome', 'Google LLC', '131.0.6778.205', 610 * MB, '20261201');   {noi18n}
  A('Zalo', 'VNG Corp.', '24.12.1', 540 * MB, '20261110');   {noi18n}
  A('Microsoft Office Home and Student 2021', 'Microsoft Corporation', '16.0.18227', 3100 * MB, '20250915');   {noi18n}
  A('7-Zip 24.09 (x64)', 'Igor Pavlov', '24.09', 5 * MB, '20260120');   {noi18n}
  A('Unikey 4.6', 'Pham Kim Long', '4.6', -1, '');   {noi18n}
  A('VLC media player', 'VideoLAN', '3.0.21', 180 * MB, '20260705');   {noi18n}
  FInst[6].Bytes := -1;
  FInstScanned := True;
  ShowInst;
  FLeft := nil;
  L(lkDir, 'C:\Program Files\Adobe\Adobe Premiere Pro 2025', _('Thư mục cài đặt còn lại'), 820 * MB, 1240);   {noi18n}
  L(lkDir, 'C:\Users\an\AppData\Roaming\Adobe\Premiere Pro', _('Nhà phát hành › tên phần mềm'), 1400 * MB, 3900);   {noi18n}
  L(lkDir, 'C:\Users\an\AppData\Local\Adobe\Premiere Pro', _('Nhà phát hành › tên phần mềm'), 230 * MB, 410);   {noi18n}
  L(lkRegistry, 'HKCU\Software\Adobe\Premiere Pro', _('Khoá registry – chỉ báo, tCleanKit không xoá registry'), 0, 0);   {noi18n}
  FUninstApp := FInst[1];
  if EnvUtf8('TCK_LEFT') <> '' then
    ShowLeft('Adobe Premiere Pro 2025');   {noi18n}
end;

{ ---------- Ứng dụng › Dung lượng ứng dụng ---------- }

procedure TMainForm.AppScanCur(const Cur: string);
begin
  if (FBgR <> nil) and (TThread.CurrentThread = FBgR) then
    Exit;   // việc ở khe thứ hai không ghi đè tiến độ của việc chính
  FProgLock.Enter;
  try
    FProgCur := Cur;
  finally
    FProgLock.Leave;
  end;
end;

procedure TMainForm.BgAppSize;
begin
  FAppUse := AppSizeScan(APP_MIN_AUTO, @FAppCancel, @AppScanCur);
  if not FAppCancel then
    MarkOrphans(FAppUse, ORPHAN_DAYS);
end;

procedure TMainForm.BgOrphClean;
var
  res: TRuleResult;
  job: TCleanJob;
begin
  res := OrphanToResult(FOrph);
  job := TCleanJob.Create('gui');   {noi18n}
  try
    job.Execute([res], CM_QUARANTINE);
    FOrphMsg := Format(_('Đã chuyển %s (%d tệp) của %s vào cách ly – hoàn tác ở Lịch sử & cách ly.'),
      [HumanBytes(job.Run.Quarantined), job.Run.Files, FOrph.Name]) +
      IfThen(job.Run.Failed > 0, ' ' + Format(_('%d tệp đang dùng nên bỏ qua.'), [job.Run.Failed]), '');
  finally
    job.Free;
    res.Free;
  end;
  FAppCancel := False;
  FAppUse := AppSizeScan(APP_MIN_AUTO, @FAppCancel, @AppScanCur);
  MarkOrphans(FAppUse, ORPHAN_DAYS);
end;

{ ---------- thời gian hoạt động · RAM (khay màn hình lớn) ---------- }

const
  DEMO_UPTIME = Int64(20) * 86400 + 18 * 3600 + 27 * 60;
  DEMO_MEMT = Int64(7987) * 1024 * 1024;
  DEMO_MEMA = Int64(410) * 1024 * 1024;

procedure TMainForm.RefreshTray;
var
  up, mt, ma: Int64;
  pend: Boolean;
  why, upTxt, upHint, ramTxt, ramHint, clipHint: string;
  pct: Integer;
  ci: TClipInfo;
begin
  if FDemo then
  begin
    up := DEMO_UPTIME;
    pend := False;
    why := '';
    mt := DEMO_MEMT;
    ma := DEMO_MEMA;
  end
  else
  begin
    up := SysUptime;
    pend := RebootPending(why);
    if not MemInfo(mt, ma) then
      mt := 0;
  end;
  FRunMemT := mt;
  FRunMemA := ma;
  upTxt := '';
  upHint := '';
  if up > 0 then
  begin
    if pend then
      upTxt := _('Cần khởi động lại') + ' · ' + UptimeText(up)
    else
      upTxt := Format(_('Đã chạy %s'), [UptimeText(up)]);
    upHint := Format(_('Thời gian hoạt động: %s kể từ lần khởi động.'), [UptimeText(up)]);
    if pend then
      upHint := upHint + LineEnding + Format(_('Có bản cập nhật đang chờ khởi động lại (%s).'), [why])
    else if up >= UPTIME_WARN_DAYS * 86400 then
      upHint := upHint + LineEnding + _('Máy đã chạy lâu – khởi động lại giúp giải phóng bộ nhớ và cài nốt bản cập nhật.');
    upHint := upHint + LineEnding + _('Bấm để khởi động lại (có hỏi lại).');
  end;
  ramTxt := '';
  ramHint := '';
  pct := 0;
  if mt > 0 then
  begin
    pct := Round((mt - ma) * 100 / mt);
    ramTxt := Format(_('RAM %d%%'), [pct]);
    ramHint := Format(_('Bộ nhớ (RAM): đang dùng %s / %s (%d%%).'), [HumanBytes(mt - ma), HumanBytes(mt), pct]);
    if pct >= RAM_WARN_PCT then
      ramHint := ramHint + LineEnding + _('Gần đầy – máy sẽ chậm. Đóng ứng dụng không dùng; thường xuyên như vậy thì máy cần thêm RAM.');
    ramHint := ramHint + LineEnding + _('Bấm để xem ứng dụng đang chạy.');
  end;
  Stage.SetTray(upTxt, IfThen(up > 0, UptimeText(up), ''), upHint, pend or (up >= UPTIME_WARN_DAYS * 86400), ramTxt, ramHint, pct >= RAM_WARN_PCT);
  // bảng tạm: chỉ loại / ứng dụng đang giữ – KHÔNG mở bảng tạm, không đọc nội dung
  if FDemo then
    ci := ClipDemo
  else
    ci := ClipPeek;
  if ci.Busy then
    Inc(FClipBusyN)
  else
    FClipBusyN := 0;
  clipHint := _('Bảng tạm:') + ' ' + ClipSummary(ci);
  if ci.Busy then
    clipHint := clipHint + LineEnding + IfThen(ci.Holder <> '', Format(_('Bảng tạm đang bị giữ bởi: %s'), [ci.Holder]),
      _('Bảng tạm đang bị giữ (không rõ ứng dụng)'));
  clipHint := clipHint + LineEnding + _('Bấm để xem, chẩn đoán lỗi chép / dán, xoá bảng tạm.');
  Stage.SetClip(clipHint, ci.Busy and (FDemo or (FClipBusyN >= 2)));
end;

{ biểu tượng màn hình nền / thanh tác vụ của màn hình mẫu → mở đúng thẻ / mục }
procedure TMainForm.StageShortcut(Sender: TObject; Index: Integer);

  procedure GoRules(const Flt: string);
  begin
    Pages.ActivePage := TsRules;
    FCollapsed.Clear;
    EFilter.Text := Flt;   // FilterChange → RefreshRules
    RefreshRules;
  end;

begin
  case Index of
    SC_STORAGE: Pages.ActivePage := TsStorage;
    SC_RECYCLE: GoRules({$IFDEF WINDOWS}'win.recycle'{$ELSE}{$IFDEF DARWIN}''{$ELSE}'lin.trash'{$ENDIF}{$ENDIF});   {noi18n}
    SC_APPDATA:
      begin
        Pages.ActivePage := TsApps;
        AppNav.ActivePage := AppNav.PageAt(0);
      end;
    SC_SOFTWARE: Pages.ActivePage := TsSoft;
    SC_CUSTOM: GoRules('');
    SC_BROWSER: GoRules('br.');   {noi18n}
    SC_ZALO:
      begin
        Pages.ActivePage := TsApps;
        AppNav.ActivePage := AppNav.PageAt(1);
      end;
    SC_AI: Pages.ActivePage := TsAi;
    SC_HISTORY: Pages.ActivePage := TsHist;
  else
    Exit;
  end;
  PagesChange(nil);
end;

procedure TMainForm.StageClip(Sender: TObject);
begin
  ShowClipboardDlg(Self, FDemo);
  FClipBusyN := 0;
  RefreshTray;
end;

procedure TMainForm.StageUptime(Sender: TObject);
var
  up: Int64;
  why, t, err: string;
begin
  if FDemo then
    up := DEMO_UPTIME
  else
    up := SysUptime;
  t := Format(_('Máy đã chạy %s kể từ lần khởi động.'), [UptimeText(up)]);
  if not FDemo and RebootPending(why) then
    t := t + ' ' + Format(_('Có bản cập nhật đang chờ khởi động lại (%s).'), [why]);
  t := t + LineEnding + LineEnding + _('Khởi động lại giúp giải phóng bộ nhớ bị chiếm dần, cài nốt bản cập nhật và hết lỗi vặt do chạy lâu.') +
    LineEnding + LineEnding + _('Lưu công việc và đóng ứng dụng trước – ứng dụng còn tài liệu chưa lưu sẽ hỏi bạn.');
  {$IFDEF WINDOWS}
  t := t + LineEnding + LineEnding + _('Mẹo: trên Windows 10 / 11, Tắt máy rồi bật lại không làm mới hẳn (do Khởi động nhanh) – muốn làm mới hãy dùng Khởi động lại.');
  {$ENDIF}
  if not AskConfirm(Self, _('Khởi động lại máy'), t, VnUpper(_('Khởi động lại')), 'rotate-ccw') then
    Exit;
  if FDemo then
  begin
    SetStatus(_('Bản mẫu: không chạy thật.'));
    Exit;
  end;
  if not RestartComputer(err) then
    SetStatus(_('Lỗi:') + ' ' + err);
end;

procedure TMainForm.StageRam(Sender: TObject);
begin
  Pages.ActivePage := TsSoft;
  SoftNav.ActivePage := PgRun;
  PagesChange(nil);
  SoftNavChange(nil);
end;

{ ---------- Phần mềm › Đang chạy ---------- }

procedure TMainForm.BgRunList;
var
  st: TStartupItems;
  i, j: Integer;
  k: string;
begin
  FRun := ListRunning(1000);
  st := ListStartup;
  for i := 0 to High(FRun) do
  begin
    k := LowerCase(ExtractFileName(FRun[i].Exe));
    if Length(k) < 4 then
      Continue;
    for j := 0 to High(st) do
      if st[j].Enabled and (Pos(k, LowerCase(st[j].Command)) > 0) then
      begin
        FRun[i].Startup := True;
        Break;
      end;
  end;
  AdviseRunning(FRun);
  if not MemInfo(FRunMemT, FRunMemA) then
    FRunMemT := 0;
end;

procedure TMainForm.BgEndTask;
begin
  FRunEndOk := EndApp(FRunEnd, FRunForce, IfThen(FRunForce, 3000, 6000), FRunLeft, FRunErr);
end;

function TMainForm.SelProc: Integer;
begin
  Result := -1;
  if (LvRun.Selected <> nil) and (ListRow(LvRun.Selected) <= High(FRun)) then
    Result := ListRow(LvRun.Selected);
end;

procedure TMainForm.ShowRun;
var
  i, n, pct: Integer;
  it: TListItem;
  cpu: Double;
  t: string;
begin
  FRunShown := True;
  n := 0;
  cpu := 0;
  LvRun.Items.BeginUpdate;
  try
    LvRun.Items.Clear;
    for i := 0 to High(FRun) do
    begin
      cpu := cpu + FRun[i].Cpu;
      if not XRunAll.Checked and (FRun[i].Critical or not FRun[i].Own) then
        Continue;
      it := LvRun.Items.Add;
      if it is TTckListItem then
        TTckListItem(it).Row := i;
      it.Caption := FRun[i].Name;
      it.SubItems.Add(HumanBytes(FRun[i].Mem));
      it.SubItems.Add(FormatFloat('0.0', FRun[i].Cpu) + ' %');   {noi18n}
      it.SubItems.Add(IntToStr(Length(FRun[i].Pids)));
      if FRun[i].Critical then
        it.SubItems.Add(IfThen(FRun[i].Tip <> '', FRun[i].Tip, _('Thành phần hệ thống – không kết thúc.')))
      else if not FRun[i].Own then
        it.SubItems.Add(_('Tiến trình của hệ thống / tài khoản khác – chỉ xem.') + IfThen(FRun[i].Tip <> '', ' ' + FRun[i].Tip, ''))
      else
        it.SubItems.Add(FRun[i].Tip);
      Inc(n);
    end;
  finally
    LvRun.Items.EndUpdate;
  end;
  if FRunMemT > 0 then
  begin
    pct := Round((FRunMemT - FRunMemA) * 100 / FRunMemT);
    t := Format(_('RAM đang dùng %s / %s (%d%%) · CPU %d%% · %d ứng dụng.'), [HumanBytes(FRunMemT - FRunMemA),
      HumanBytes(FRunMemT), pct, Round(Min(100, cpu)), n]);
    if pct >= RAM_WARN_PCT then
      t := t + ' ' + _('RAM gần đầy: đóng ứng dụng không dùng, bớt ứng dụng khởi động cùng máy; thường xuyên trên 85% thì máy cần thêm RAM.');
    LblRun.Caption := t;
  end;
  if (Pages.ActivePage = TsSoft) and (SoftNav.ActivePage = PgRun) then
    SetStatus(Format(_('Đang chạy: %d ứng dụng.'), [n]));
end;

procedure TMainForm.RunRefreshClick(Sender: TObject);
begin
  if (Sender = XRunAll) and FRunShown then
  begin
    ShowRun;
    Exit;
  end;
  if FDemo then
  begin
    DemoRun;
    Exit;
  end;
  StartBg(@BgRunList, BG_RUNLIST, _('Đang đọc ứng dụng đang chạy…'));
end;

procedure TMainForm.ProcSelect(Sender: TObject; Item: TListItem; Selected: Boolean);
var
  k: Integer;
  t: string;
begin
  k := SelProc;
  if not Selected or (k < 0) then
    Exit;
  t := FRun[k].Name + ' · ' + HumanBytes(FRun[k].Mem) + ' · ' + Format(_('%d tiến trình'), [Length(FRun[k].Pids)]);   {noi18n}
  if FRun[k].Exe <> '' then
    t := t + LineEnding + FRun[k].Exe;
  if FRun[k].Tip <> '' then
    t := t + LineEnding + FRun[k].Tip;
  LblRun.Caption := t;
end;

procedure TMainForm.RunEndClick(Sender: TObject);
var
  k: Integer;
begin
  k := SelProc;
  if k < 0 then
  begin
    SetStatus(_('Chọn một ứng dụng trong danh sách trước.'));
    Exit;
  end;
  if FRun[k].Critical or not FRun[k].Own then
  begin
    SetStatus(Format(_('%s là tiến trình hệ thống / của tài khoản khác – tCleanKit không kết thúc.'), [FRun[k].Name]));
    Exit;
  end;
  if not AskConfirm(Self, _('Kết thúc tác vụ'), Format(_('Kết thúc %s (%d tiến trình, %s)?'), [FRun[k].Name,
    Length(FRun[k].Pids), HumanBytes(FRun[k].Mem)]) + LineEnding + LineEnding +
    _('tCleanKit gửi lệnh đóng như khi bạn bấm X: ứng dụng còn tài liệu chưa lưu sẽ hỏi bạn. Nếu không thoát, bạn sẽ được hỏi có buộc kết thúc không.'),
    VnUpper(_('Kết thúc')), 'circle-x') then
    Exit;
  if FDemo then
  begin
    SetStatus(_('Bản mẫu: không chạy thật.'));
    Exit;
  end;
  FRunEnd := FRun[k];
  FRunForce := False;
  StartBg(@BgEndTask, BG_ENDTASK, Format(_('Đang kết thúc %s…'), [FRunEnd.Name]));
end;

procedure TMainForm.RunTaskMgrClick(Sender: TObject);
begin
  if not OpenTaskManager then
    SetStatus(_('Không mở được trình quản lý tác vụ của hệ điều hành.'));
end;

procedure TMainForm.RunStartupClick(Sender: TObject);
begin
  SoftNav.ActivePage := PgStart;
  SoftNavChange(nil);
end;

procedure TMainForm.DemoRun;
const
  MB = Int64(1024) * 1024;
  procedure A(const Key, Nm: string; Mem: Int64; Cpu: Double; N: Integer; Own, Startup: Boolean);
  var
    k, i: Integer;
  begin
    k := Length(FRun);
    SetLength(FRun, k + 1);
    FRun[k] := Default(TRunApp);
    FRun[k].Key := Key;
    FRun[k].Name := Nm;
    FRun[k].Mem := Mem;
    FRun[k].Cpu := Cpu;
    SetLength(FRun[k].Pids, N);
    for i := 0 to N - 1 do
      FRun[k].Pids[i] := 1000 + k * 40 + i;
    FRun[k].Own := Own;
    FRun[k].Startup := Startup;
    FRun[k].Critical := not Own;
  end;
begin
  FRun := nil;
  A('chrome', 'Google Chrome', 1210 * MB, 1.2, 19, True, False);   {noi18n}
  A('claude', 'Claude', 764 * MB, 2.5, 13, True, True);   {noi18n}
  A('zalo', 'Zalo', 235 * MB, 1.0, 12, True, True);   {noi18n}
  A('msmpeng', 'Antimalware Service Executable', 197 * MB, 4.1, 1, False, False);   {noi18n}
  A('code', 'Visual Studio Code', 182 * MB, 0.4, 9, True, False);   {noi18n}
  A('onedrive', 'Microsoft OneDrive', 55 * MB, 0, 1, True, True);   {noi18n}
  A('explorer', 'Windows Explorer', 45 * MB, 0.3, 2, False, False);   {noi18n}
  A('steam', 'Steam', 38 * MB, 0, 3, True, True);   {noi18n}
  AdviseRunning(FRun);
  FRunMemT := DEMO_MEMT;
  FRunMemA := DEMO_MEMA;
  ShowRun;
end;


{ ---------- Lịch sử › Tìm & khôi phục (tck_restore) ---------- }

procedure TMainForm.BuildRestorePage(pg: TPanel);
var
  bar, bot: TPanel;
  b: TTckButton;
begin
  bar := MkBar(pg);
  ERestFind := TEdit.Create(Self);
  ERestFind.Parent := bar;
  ERestFind.TextHint := _('Tên tệp hoặc thư mục (để trống = tất cả)');
  ERestFind.SetBounds(S(10), S(10), S(260), S(30));
  ERestFind.OnKeyDown := @RestFindKey;
  bar.Tag := ERestFind.Left + ERestFind.Width + S(6);
  b := MkBtn(bar, _('Tìm'), 'search', bkLight, @RestFindClick);
  b := MkBtn(bar, _('Khôi phục'), 'undo-2', bkPrimary, @RestRunClick);
  b.Upper := True;
  b.FitWidth;
  b.Tag := 0;
  b.Hint := _('Trả các tệp đã tích về đúng chỗ cũ');
  b := MkBtn(bar, _('Khôi phục vào thư mục…'), 'folder-input', bkLight, @RestRunClick);
  b.Tag := 1;
  MkBtn(bar, _('Mở Thùng rác'), 'trash-2', bkLight, @RestRecycleClick);
  LblRest := MkNote(pg, _('Tệp đang cách ly trả lại được từng tệp, về chỗ cũ hoặc thư mục khác – không ghi đè: trùng tên thì đặt tên mới.') + ' ' +
    _('Mục An toàn (bộ nhớ đệm, tệp tạm) xoá hẳn vì ứng dụng tự tạo lại – muốn giữ 1 ngày: Cài đặt › Dọn dẹp & an toàn.'));
  LblRest.Font.Color := ClrText;
  LblRest.BorderSpacing.Top := S(4);
  bot := TPanel.Create(Self);
  bot.Parent := pg;
  bot.Align := alClient;
  bot.BevelOuter := bvNone;
  bot.Color := clWhite;
  bot.BorderSpacing.Around := S(10);
  LvRest := MkList(bot, [_('Tệp'), _('Thư mục'), _('Dung lượng'), _('Lần dọn'), _('Tình trạng')], [220, 380, 90, 130, 220]);
  LvRest.Checkboxes := True;
end;

procedure TMainForm.HistNavChange(Sender: TObject);
begin
  if HistNav.ActivePage = HistNav.PageAt(1) then
  begin
    if not FRestSearched then   // tìm tự động một lần; tìm không thấy gì thì không tìm lại mỗi lần đổi trang
      RestFindClick(nil);
  end
  else if HistNav.ActivePage = HistNav.PageAt(2) then
    UdRefresh(nil);
end;

procedure TMainForm.RestFindKey(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if Key = VK_RETURN then
  begin
    Key := 0;
    RestFindClick(nil);
  end;
end;

procedure TMainForm.RestFindClick(Sender: TObject);
var
  i: Integer;
begin
  if FDemo then
  begin
    SetLength(FRest, 4);
    FillChar(FRest[0], 0, 0);
    for i := 0 to 3 do
    begin
      FRest[i] := Default(TCleanedItem);
      FRest[i].RunId := '20261226-093012';   {noi18n}
      FRest[i].At := Now - 0.2;
    end;
    FRest[0].Path := 'C:\Users\An\Projects\web-shop\node_modules';   {noi18n}
    FRest[0].Size := 412 * 1024 * 1024;
    FRest[0].State := csQuarantine;
    FRest[1].Path := 'C:\Users\An\AppData\Local\Zalo\cache\img-2026.jpg';   {noi18n}
    FRest[1].Size := 2 * 1024 * 1024;
    FRest[1].State := csQuarantine;
    FRest[2].Path := 'C:\Users\An\AppData\Local\Temp\setup-log.txt';   {noi18n}
    FRest[2].Size := 48 * 1024;
    FRest[2].State := csDeleted;
    FRest[3].Path := 'C:\Users\An\Downloads\installer-old.exe';   {noi18n}
    FRest[3].Size := 96 * 1024 * 1024;
    FRest[3].State := csRecycle;
    ShowRest;
    Exit;
  end;
  FRestQ := ERestFind.Text;
  FRestSearched := True;
  StartBg(@BgRestFind, BG_RESTFIND, _('Đang tìm trong các lần dọn…'));
end;

procedure TMainForm.ShowRest;
var
  i: Integer;
  it: TListItem;
begin
  LvRest.Items.BeginUpdate;
  try
    LvRest.Items.Clear;
    for i := 0 to High(FRest) do
    begin
      it := LvRest.Items.Add;
      it.Caption := ExtractFileName(FRest[i].Path);
      it.SubItems.Add(ExtractFileDir(FRest[i].Path));
      it.SubItems.Add(HumanBytes(FRest[i].Size));
      it.SubItems.Add(FormatDateTime('dd/mm/yyyy hh:nn', FRest[i].At));   {noi18n}
      it.SubItems.Add(CleanedStateName(FRest[i].State));
    end;
  finally
    LvRest.Items.EndUpdate;
  end;
end;

procedure TMainForm.RestRunClick(Sender: TObject);
var
  idx: array of Integer;
  k, r, other: Integer;
  tot: Int64;
  dir: string;
  d: TSelectDirectoryDialog;
begin
  idx := nil;
  tot := 0;
  other := 0;
  for k := 0 to LvRest.Items.Count - 1 do
    if LvRest.Items[k].Checked then
    begin
      r := ListRow(LvRest.Items[k]);
      if (r < 0) or (r > High(FRest)) then
        Continue;
      if FRest[r].State <> csQuarantine then
      begin
        Inc(other);
        Continue;
      end;
      SetLength(idx, Length(idx) + 1);
      idx[High(idx)] := r;
      Inc(tot, FRest[r].Size);
    end;
  if Length(idx) = 0 then
  begin
    if other > 0 then
      SetStatus(_('Các tệp đã tích không còn trong cách ly – tệp trong Thùng rác: bấm Mở Thùng rác; tệp đã xoá hẳn: xem trang Tìm tệp đã xoá.'))
    else
      SetStatus(_('Tích các tệp "Đang cách ly" cần lấy lại.'));
    Exit;
  end;
  dir := '';
  if (Sender is TComponent) and (TComponent(Sender).Tag = 1) then
  begin
    d := TSelectDirectoryDialog.Create(Self);
    try
      d.Title := _('Chọn thư mục nhận tệp khôi phục');
      if not d.Execute then
        Exit;
      dir := d.FileName;
    finally
      d.Free;
    end;
  end;
  if not AskConfirm(Self, _('Khôi phục'), Format(_('Trả %d tệp (%s) %s?'), [Length(idx), HumanBytes(tot),
    IfThen(dir = '', _('về chỗ cũ'), Format(_('vào %s'), [dir]))]) +
    IfThen(other > 0, LineEnding + LineEnding + Format(_('%d tệp đã tích không còn trong cách ly nên bỏ qua.'), [other]), ''),
    _('Khôi phục'), 'undo-2') then
    Exit;
  if FDemo then
  begin
    SetStatus(_('Bản mẫu: không khôi phục thật.'));
    Exit;
  end;
  FRestIdx := idx;
  FRestDir := dir;
  StartBg(@BgRestore, BG_RESTORE, Format(_('Đang khôi phục %d tệp…'), [Length(idx)]));
end;

procedure TMainForm.RestRecycleClick(Sender: TObject);
begin
  if not OpenRecycleBinUi then
    SetStatus(_('Không mở được Thùng rác.'));
end;

{ ---------- Lịch sử › Tìm tệp đã xoá (tck_undelete) ---------- }

procedure TMainForm.BuildUndeletePage(pg: TPanel);
var
  y, w: Integer;
  b: TTckButton;
  c: Char;

  function Lbl(const T: string; Bold: Boolean; Clr: TColor; Gap: Integer = 6): TLabel;
  var
    bm: TBitmap;
  begin
    Result := TLabel.Create(Self);
    Result.Parent := FUdBox;
    Result.ShowAccelChar := False;
    Result.WordWrap := True;
    Result.AutoSize := False;
    Result.Caption := T;
    Result.Font.Color := Clr;
    if Bold then
    begin
      Result.Font.Name := UIFontHead;
      Result.Font.Style := [fsBold];
      Result.Font.Size := FS(10);
    end;
    // đo trước (tGKIT mục 7): nhãn chưa hiện thì AutoSize chưa tính được
    bm := TBitmap.Create;
    try
      bm.Canvas.Font.Assign(Result.Font);
      Result.SetBounds(S(20), y, w, Max(1, (bm.Canvas.TextWidth(T) div Max(1, w - S(20))) + 1) * (bm.Canvas.TextHeight('Ây') + S(2)));   {noi18n}
    finally
      bm.Free;
    end;
    Inc(y, Result.Height + S(Gap));
  end;

  function Btn(const Cap, Ico: string; K: TBtnKind; Ev: TNotifyEvent; X: Integer; ATag: Integer = 0): TTckButton;
  begin
    Result := MkBtnAt(FUdBox, Cap, Ico, K, Ev, X, y);
    Result.Tag := ATag;
  end;

  function Ed(X, AW: Integer; const Hint: string): TEdit;
  begin
    Result := TEdit.Create(Self);
    Result.Parent := FUdBox;
    Result.TextHint := Hint;
    Result.SetBounds(X, y, AW, S(30));
    Result.OnChange := @UdRefresh;
  end;

begin
  FUdBox := TScrollBox.Create(Self);
  FUdBox.Parent := pg;
  FUdBox.Align := alClient;
  FUdBox.BorderStyle := bsNone;
  FUdBox.Color := clWhite;
  FUdBox.HorzScrollBar.Visible := False;
  FUdBox.VertScrollBar.Tracking := True;
  w := Min(S(860), Screen.Width - S(360));   // vừa màn hình 1280 (thanh trang con bên trái + thanh cuộn)
  y := S(14);
  Lbl(_('Tệp bị xoá ngoài tCleanKit (Shift+Delete, đã làm trống Thùng rác…)'), True, ClrInk);
  Lbl(_('tCleanKit không tự quét ổ để cứu tệp – làm lần lượt các bước dưới, thấy thì dừng. Quan trọng: ngừng chép / cài thêm vào ổ có tệp bị xoá, mỗi lần ghi có thể đè mất dữ liệu.'), False, ClrText, 10);
  LblUdDrive := Lbl(' ', False, ClrInk, 14);
  LblUdDrive.Height := LblUdDrive.Height * 2;
  Inc(y, LblUdDrive.Height div 2);

  Lbl('1. ' + _('Thùng rác'), True, ClrInk);
  Lbl(_('Tệp xoá bằng phím Delete nằm ở đây cho tới khi làm trống. Thùng rác của mọi người dùng / máy chủ: tFolderAudit.'), False, ClrText);
  Btn(_('Mở Thùng rác'), 'trash-2', bkLight, @UdRecycleClick, S(20));
  Inc(y, S(46));

  Lbl('2. ' + _('Thùng rác trên đám mây'), True, ClrInk);
  Lbl(_('Tệp trong thư mục OneDrive / Google Drive bị xoá vẫn nằm trong thùng rác trên web khoảng 30 ngày (tài khoản công ty có thể lâu hơn).'), False, ClrText);
  b := Btn('OneDrive', 'cloud', bkLight, @UdCloudClick, S(20), 0);   {noi18n}
  Btn('Google Drive', 'cloud', bkLight, @UdCloudClick, b.Left + b.Width + S(8), 1);   {noi18n}
  Inc(y, S(46));

  Lbl('3. ' + _('Phiên bản trước / bản sao lưu'), True, ClrInk);
  {$IFDEF WINDOWS}
  Lbl(_('Nếu có bật Lịch sử tệp (File History) hoặc điểm khôi phục / bản sao bóng (Shadow Copy): chuột phải thư mục từng chứa tệp › Thuộc tính › thẻ "Phiên bản trước" – mở phiên bản cũ rồi chép tệp ra.'), False, ClrText);
  b := Btn(_('Phiên bản trước của thư mục…'), 'history', bkLight, @UdPrevClick, S(20));
  Btn(_('Lịch sử tệp'), 'archive', bkLight, @UdHistClick, b.Left + b.Width + S(8));
  {$ELSE}
  {$IFDEF DARWIN}
  Lbl(_('Có Time Machine: mở thư mục từng chứa tệp trong Finder rồi mở Time Machine để quay về thời điểm trước khi xoá.'), False, ClrText);
  Btn('Time Machine', 'history', bkLight, @UdPrevClick, S(20));   {noi18n}
  {$ELSE}
  Lbl(_('Có Timeshift / ảnh chụp Btrfs, Snapper hoặc bản sao lưu (Déjà Dup…): mở công cụ đó và chép tệp từ bản trước khi xoá.'), False, ClrText);
  Dec(y, S(46));
  {$ENDIF}
  {$ENDIF}
  Inc(y, S(46));

  Lbl('4. ' + _('Cứu tệp đã xoá khỏi ổ'), True, ClrInk);
  {$IFDEF WINDOWS}
  Lbl(_('Windows File Recovery (winfr) – công cụ miễn phí của Microsoft, chỉ có dòng lệnh. tCleanKit dựng sẵn câu lệnh, chạy trong cửa sổ dòng lệnh quyền quản trị để bạn thấy tiến độ.'), False, ClrText);
  CUdSrc := TTckCombo.Create(Self);
  CUdSrc.Parent := FUdBox;
  CUdSrc.Style := csDropDownList;
  for c := 'C' to 'Z' do
    if DirectoryExists(c + ':\') then
      CUdSrc.Items.Add(c + ':');
  CUdSrc.ItemIndex := Max(0, CUdSrc.Items.IndexOf(UpperCase(Copy(GetEnvironmentVariable('SystemDrive'), 1, 2))));   {noi18n}
  CUdSrc.SetBounds(S(20), y, S(90), S(30));
  CUdSrc.OnChange := @UdRefresh;
  EUdDst := Ed(S(120), S(300), _('Thư mục nhận ở ổ KHÁC, VD E:\Khoi-phuc'));
  b := MkBtnAt(FUdBox, '', 'folder-open', bkLight, @UdDstPickClick, S(426), y);
  b.IconOnly := True;
  b.Hint := _('Chọn thư mục nhận');
  b.ShowHint := True;
  EUdFlt := Ed(S(470), S(250), _('Lọc: *.docx hoặc \Users\Ten\Documents\'));
  Inc(y, S(40));
  XUdExt := TCheckBox.Create(Self);
  XUdExt.Parent := FUdBox;
  XUdExt.Caption := _('Quét kỹ (/extensive) – ổ đã format, USB / thẻ nhớ FAT / exFAT, xoá đã lâu; chậm hơn');
  XUdExt.SetBounds(S(20), y, w, S(22));
  XUdExt.OnChange := @UdRefresh;
  Inc(y, S(30));
  LblUdCmd := Lbl(' ', False, ClrMuted);
  LblUdCmd.Font.Name := {$IFDEF WINDOWS}'Consolas'{$ELSE}'DejaVu Sans Mono'{$ENDIF};   {noi18n}
  b := Btn(_('Chạy Windows File Recovery'), 'life-buoy', bkPrimary, @UdRunClick, S(20));
  Btn(_('Tải từ Microsoft Store'), 'download', bkLight, @UdStoreClick, b.Left + b.Width + S(8));
  Inc(y, S(46));
  Lbl(_('Khôi phục cần quyền quản trị (Windows hỏi). Tệp tìm được ghi vào thư mục nhận, tên tệp có thể khác bản gốc.'), False, ClrMuted);
  {$ELSE}
  Lbl(_('Ổ HDD / USB / thẻ nhớ: dùng công cụ cứu dữ liệu chuyên dụng của hệ điều hành (VD PhotoRec / TestDisk trên Linux – cài từ kho gói), ghi tệp tìm được sang ổ khác. tCleanKit không tự quét ổ.'), False, ClrText);
  {$ENDIF}
  Inc(y, S(10));
  Lbl(_('Tệp do tCleanKit dọn: xem trang Tìm & khôi phục – tệp đang cách ly trả lại được ngay.'), False, ClrMuted);
end;

procedure TMainForm.UdRefresh(Sender: TObject);
var
  k: TDriveKind;
  tr: Integer;
  drv, t, cmd, err: string;
begin
  if LblUdDrive = nil then
    Exit;
  {$IFDEF WINDOWS}
  if (CUdSrc <> nil) and (CUdSrc.ItemIndex >= 0) then
    drv := CUdSrc.Items[CUdSrc.ItemIndex] + '\'
  else
    drv := GetEnvironmentVariable('SystemDrive') + '\';   {noi18n}
  {$ELSE}
  drv := GetUserDir;
  {$ENDIF}
  if FDemo then
  begin
    k := dkSsd;
    tr := 1;
  end
  else
    k := DriveKindOf(drv, tr);
  case k of
    dkSsd:
      if tr = 0 then
        t := Format(_('Ổ %s là SSD, TRIM đang tắt – còn cơ hội nếu tệp chưa bị ghi đè.'), [DriveRootOf(drv)])
      else
        t := Format(_('Ổ %s là SSD (có TRIM): tệp xoá hẳn thường bị xoá thật sau ít giây / phút – các bước 1–3 có hy vọng hơn, cứu từ ổ gần như không được. Đây là cách SSD hoạt động, phần mềm nào cũng vậy.'), [DriveRootOf(drv)]);
    dkHdd:
      t := Format(_('Ổ %s là ổ đĩa quay (HDD) – còn cơ hội cứu nếu chưa ghi thêm nhiều dữ liệu. USB / thẻ nhớ / ổ ngoài cũng vậy.'), [DriveRootOf(drv)]);
  else
    t := Format(_('Không rõ loại ổ %s. SSD (có TRIM): gần như không cứu được từ ổ; HDD / USB / thẻ nhớ: còn cơ hội nếu chưa ghi đè.'), [DriveRootOf(drv)]);
  end;
  LblUdDrive.Caption := t;
  if k = dkSsd then
    LblUdDrive.Font.Color := ClrWarn
  else
    LblUdDrive.Font.Color := ClrInk;
  {$IFDEF WINDOWS}
  if LblUdCmd <> nil then
  begin
    cmd := WinfrCommand(drv, EUdDst.Text, EUdFlt.Text, XUdExt.Checked, err);
    if cmd <> '' then
      LblUdCmd.Caption := cmd
    else
      LblUdCmd.Caption := err;
  end;
  {$ENDIF}
  if (cmd = '') and (err = '') then;
end;

procedure TMainForm.UdRecycleClick(Sender: TObject);
begin
  RestRecycleClick(nil);
end;

procedure TMainForm.UdCloudClick(Sender: TObject);
begin
  if TComponent(Sender).Tag = 0 then
    OpenURL('https://onedrive.live.com/?v=recyclebin')   {noi18n}
  else
    OpenURL('https://drive.google.com/drive/trash');   {noi18n}
end;

procedure TMainForm.UdPrevClick(Sender: TObject);
var
  d: TSelectDirectoryDialog;
begin
  {$IFDEF WINDOWS}
  d := TSelectDirectoryDialog.Create(Self);
  try
    d.Title := _('Chọn thư mục từng chứa tệp bị xoá');
    if not d.Execute then
      Exit;
    if not OpenPreviousVersions(d.FileName) then
      SetStatus(_('Không mở được hộp Thuộc tính – chuột phải thư mục trong Explorer › Thuộc tính › Phiên bản trước.'));
  finally
    d.Free;
  end;
  {$ELSE}
  if d = nil then;
  OpenPreviousVersions('');
  {$ENDIF}
end;

procedure TMainForm.UdHistClick(Sender: TObject);
begin
  if not OpenFileHistory then
    SetStatus(_('Không mở được Lịch sử tệp.'));
end;

procedure TMainForm.UdDstPickClick(Sender: TObject);
var
  d: TSelectDirectoryDialog;
begin
  d := TSelectDirectoryDialog.Create(Self);
  try
    d.Title := _('Chọn thư mục nhận tệp khôi phục (ở ổ khác)');
    if d.Execute then
      EUdDst.Text := d.FileName;   // OnChange → UdRefresh
  finally
    d.Free;
  end;
end;

procedure TMainForm.UdRunClick(Sender: TObject);
var
  cmd, err, drv: string;
begin
  {$IFDEF WINDOWS}
  if WinfrPath = '' then
  begin
    if AskConfirm(Self, 'Windows File Recovery', _('Máy chưa có Windows File Recovery. Mở Microsoft Store để tải (miễn phí, của Microsoft)?'),   {noi18n}
      _('Mở Microsoft Store'), 'download') then
      UdStoreClick(nil);
    Exit;
  end;
  drv := CUdSrc.Items[Max(0, CUdSrc.ItemIndex)];
  cmd := WinfrCommand(drv, EUdDst.Text, EUdFlt.Text, XUdExt.Checked, err);
  if cmd = '' then
  begin
    SetStatus(err);
    Exit;
  end;
  if not AskConfirm(Self, 'Windows File Recovery', _('Chạy câu lệnh sau trong cửa sổ dòng lệnh có quyền quản trị?') + LineEnding + LineEnding + cmd +   {noi18n}
    LineEnding + LineEnding + _('winfr chỉ đọc ổ nguồn và ghi tệp tìm được vào thư mục nhận. Windows sẽ hỏi quyền quản trị; winfr hỏi "Continue? (y/n)" – gõ y.'),
    _('Chạy'), 'life-buoy') then
    Exit;
  if FDemo then
    Exit;
  ForceDirectories(Trim(EUdDst.Text));   // tạo thư mục nhận chỉ sau khi người dùng đồng ý
  AuditLog('winfr', cmd);   {noi18n}
  if not RunWinfr(cmd) then
    SetStatus(_('Không chạy được (đã huỷ hộp hỏi quyền quản trị?).'));
  {$ELSE}
  if (cmd = '') and (err = '') and (drv = '') then;
  {$ENDIF}
end;

procedure TMainForm.UdStoreClick(Sender: TObject);
begin
  OpenURL(WinfrStoreUrl);
end;

{ ---------- AI & Lập trình › Dự án ít dùng ---------- }

procedure TMainForm.BgUndo;
begin
  UndoRun(FQRun, FQOk, FQFail);
end;

procedure TMainForm.BgPurge;
begin
  if FQRun = '' then
    FQBytes := PurgeExpired
  else
    FQBytes := PurgeRun(FQRun);
end;

procedure TMainForm.BgRestFind;
begin
  FRestNew := ListCleaned(FRestQ, 5000, FRestTr);
end;

procedure TMainForm.BgRestore;
begin
  FRestNew := Copy(FRest);
  RestoreItems(FRestNew, FRestIdx, FRestDir, rcKeepBoth, FQOk, FQSkip, FQFail);
end;

procedure TMainForm.BgProjScan;
begin
  FProj := ProjScan(FProjRoot, 0, @FProjCancel, @AppScanCur);
end;

procedure TMainForm.ProjScanClick(Sender: TObject);
var
  d: TSelectDirectoryDialog;
begin
  if FDemo then
  begin
    DemoProj;
    Exit;
  end;
  d := TSelectDirectoryDialog.Create(Self);
  try
    d.Title := _('Chọn thư mục chứa dự án');
    d.InitialDir := IfThen(FProjRoot <> '', FProjRoot, GetUserDir);
    if not d.Execute then
      Exit;
    FProjRoot := d.FileName;
  finally
    d.Free;
  end;
  FProjCancel := False;
  if StartBg(@BgProjScan, BG_PROJSCAN, Format(_('Đang tìm dự án trong %s…'), [FProjRoot])) then
    BtnProjStop.Enabled := True;
end;

procedure TMainForm.ProjStopClick(Sender: TObject);
begin
  FProjCancel := True;
end;

function TMainForm.ProjAt(Row: Integer; out I, J: Integer): Boolean;
var
  k, a, b: Integer;
begin
  k := 0;
  for a := 0 to High(FProj) do
    for b := 0 to High(FProj[a].Arts) do
    begin
      if k = Row then
      begin
        I := a;
        J := b;
        Exit(True);
      end;
      Inc(k);
    end;
  I := -1;
  J := -1;
  Result := False;
end;

procedure TMainForm.ShowProj;
var
  i, j: Integer;
  it: TListItem;
  tot, stale: Int64;
  rules: TDevRules;
begin
  rules := DevRules;
  tot := 0;
  stale := 0;
  LvProj.Items.BeginUpdate;
  try
    LvProj.Items.Clear;
    for i := 0 to High(FProj) do
    begin
      for j := 0 to High(FProj[i].Arts) do
      begin
        it := LvProj.Items.Add;
        it.Caption := FProj[i].Root;
        it.SubItems.Add(ExtractFileName(FProj[i].Arts[j].Path));
        it.SubItems.Add(rules[FProj[i].Arts[j].Rule].TypeName);
        it.SubItems.Add(HumanBytes(FProj[i].Arts[j].Bytes));
        if FProj[i].Last > 0 then
          it.SubItems.Add(FormatDateTime('yyyy-mm-dd', FProj[i].Last) + IfThen(FProj[i].Stale, ' · ' + _('ít dùng'), ''))   {noi18n}
        else
          it.SubItems.Add('–');
        it.SubItems.Add(RiskName(rules[FProj[i].Arts[j].Rule].Risk));
        it.Checked := FProj[i].Stale;
      end;
      Inc(tot, FProj[i].Bytes);
      if FProj[i].Stale then
        Inc(stale, FProj[i].Bytes);
    end;
  finally
    LvProj.Items.EndUpdate;
  end;
  if FProjRoot = '' then
    LblProjInfo.Caption := ' '
  else if Length(FProj) = 0 then
    LblProjInfo.Caption := Format(_('Không thấy thư mục dựng lại được nào trong %s.'), [FProjRoot])
  else
    LblProjInfo.Caption := Format(_('%d dự án · thư mục dựng lại được %s · trong dự án ít dùng %s.'), [Length(FProj),
      HumanBytes(tot), HumanBytes(stale)]);
  if Pages.ActivePage = TsAi then
    SetStatus(LblProjInfo.Caption);
end;

procedure TMainForm.ProjSelect(Sender: TObject; Item: TListItem; Selected: Boolean);
var
  i, j: Integer;
  r: TDevRule;
begin
  if not Selected or (Item = nil) or not ProjAt(ListRow(Item), i, j) then
    Exit;
  r := DevRules[FProj[i].Arts[j].Rule];
  LblProjInfo.Caption := DevRuleName(r) + ' – ' + FProj[i].Arts[j].Path + LineEnding + DevRuleHow(r) +
    IfThen(FProj[i].Arts[j].Files > 0, ' ' + Format(_('(%d tệp)'), [FProj[i].Arts[j].Files]), '');
end;

procedure TMainForm.ProjOpenClick(Sender: TObject);
var
  i, j: Integer;
begin
  if (LvProj.Selected <> nil) and ProjAt(ListRow(LvProj.Selected), i, j) then
    OpenDocument(FProj[i].Arts[j].Path)
  else if FProjRoot <> '' then
    OpenDocument(FProjRoot);
end;

procedure TMainForm.BgProjClean;
var
  res: TRuleResult;
  job: TCleanJob;
begin
  res := ProjToResult(FProj, FProjSel);
  job := TCleanJob.Create('gui');   {noi18n}
  try
    job.Execute([res], CM_QUARANTINE);
    FProjMsg := Format(_('Đã chuyển %s (%d tệp) vào cách ly – hoàn tác ở Lịch sử & cách ly.'),
      [HumanBytes(job.Run.Quarantined), job.Run.Files]) +
      IfThen(job.Run.Failed > 0, ' ' + Format(_('%d tệp đang dùng nên bỏ qua.'), [job.Run.Failed]), '');
  finally
    job.Free;
    res.Free;
  end;
  // quét lại phần còn lại
  FProjCancel := False;
  FProj := ProjScan(FProjRoot, 0, @FProjCancel, nil);
end;

procedure TMainForm.ProjCleanClick(Sender: TObject);
var
  k, n, i, j: Integer;
  tot: Int64;
begin
  SetLength(FProjSel, ProjArtCount(FProj));
  n := 0;
  tot := 0;
  for k := 0 to High(FProjSel) do
    FProjSel[k] := False;
  for k := 0 to LvProj.Items.Count - 1 do
    if LvProj.Items[k].Checked and ProjAt(ListRow(LvProj.Items[k]), i, j) then
    begin
      FProjSel[ListRow(LvProj.Items[k])] := True;
      Inc(n);
      Inc(tot, FProj[i].Arts[j].Bytes);
    end;
  if n = 0 then
  begin
    SetStatus(_('Tích ít nhất một thư mục để dọn.'));
    Exit;
  end;
  if not AskConfirm(Self, _('Dọn thư mục dự án'), Format(_('Chuyển %d thư mục (%s) vào cách ly?'), [n, HumanBytes(tot)]) +
    LineEnding + LineEnding + _('Mã nguồn không bị đụng tới – chỉ các thư mục dựng lại được (thư viện, môi trường ảo, kết quả dựng).') + ' ' +
    _('Hoàn tác được ở Lịch sử & cách ly; làm lại dự án thì chạy lệnh cài / dựng (npm install, pip install…).'),
    _('Dọn ngay'), 'brush-cleaning') then
    Exit;
  if FDemo then
  begin
    SetStatus(_('Bản mẫu: không dọn thật.'));
    Exit;
  end;
  StartBg(@BgProjClean, BG_PROJCLEAN, _('Đang dọn thư mục dự án…'));
end;


{ ---------- Dung lượng › Sẵn sàng cập nhật (tck_upgready) ---------- }

procedure TMainForm.BuildReadyPage(pg: TPanel);
var
  bar, bot: TPanel;
  b: TTckButton;
begin
  bar := MkBar(pg);
  b := MkBtn(bar, _('Kiểm tra'), 'scan-search', bkLight, @ReadyCheckClick);
  b := MkBtn(bar, _('Quét các mục giúp đủ chỗ'), 'brush-cleaning', bkPrimary, @ReadyScanClick);
  b.Upper := True;
  b.FitWidth;
  MkNote(pg, _('Trước bản cập nhật lớn của hệ điều hành (Windows 11 24H2, 25H2…): kiểm tra chỗ trống ổ hệ thống, máy có đang chờ khởi động lại, Windows.old và bộ nhớ đệm cập nhật cũ.') + ' ' +
    _('Quét các mục giúp đủ chỗ chỉ quét các mục dọn liên quan – bạn vẫn xem trước rồi mới dọn.')).Font.Color := ClrText;
  bot := TPanel.Create(Self);
  bot.Parent := pg;
  bot.Align := alClient;
  bot.BevelOuter := bvNone;
  bot.Color := clWhite;
  bot.BorderSpacing.Around := S(10);
  LvReady := MkList(bot, [_('Mục'), _('Tình trạng'), _('Dung lượng'), _('Chi tiết')], [220, 110, 110, 620]);
end;

procedure TMainForm.BgReady;
begin
  FReadyNew := UpgradeReadyChecks(20);
end;

procedure TMainForm.ReadyCheckClick(Sender: TObject);
begin
  StartBg(@BgReady, BG_READY, _('Đang kiểm tra sẵn sàng cập nhật…'));
end;

procedure TMainForm.ShowReady;
var
  c: TReadyCheck;
  it: TListItem;
  bad: Integer;
begin
  bad := 0;
  LvReady.Items.BeginUpdate;
  try
    LvReady.Items.Clear;
    for c in FReady do
    begin
      it := LvReady.Items.Add;
      it.Caption := c.Title;
      case c.State of
        rsOk: it.SubItems.Add(_('Ổn'));
        rsWarn: it.SubItems.Add(_('Nên xử lý'));
        rsFail: it.SubItems.Add(_('Chưa đạt'));
      else
        it.SubItems.Add(_('Thông tin'));
      end;
      if c.State in [rsWarn, rsFail] then
        Inc(bad);
      it.SubItems.Add(IfThen(c.Bytes >= 0, HumanBytes(c.Bytes), '–'));
      it.SubItems.Add(c.Detail);
    end;
  finally
    LvReady.Items.EndUpdate;
  end;
  if bad = 0 then
    SetStatus(_('Máy sẵn sàng cho bản cập nhật lớn.'))
  else
    SetStatus(Format(_('%d mục nên xử lý trước khi cập nhật – xem bảng Sẵn sàng cập nhật.'), [bad]));
end;

procedure TMainForm.ReadyScanClick(Sender: TObject);
begin
  StartScanIds(UpgradeReadyRules, _('Đang quét các mục giúp đủ chỗ cập nhật…'));
end;

{ quét chỉ các quy tắc trong danh sách mã (cách nhau dấu phẩy) – dùng cho Sẵn sàng cập nhật }
procedure TMainForm.StartScanIds(const Ids, Msg: string);
var
  idx: TIntegerArray;
  i: Integer;
  ls: string;
begin
  if (FScanTh <> nil) or (FCleanTh <> nil) or (FDemoMode <> 0) then
    Exit;
  if FDemo then
  begin
    StartScan;
    Exit;
  end;
  ls := ',' + Ids + ',';
  idx := nil;
  for i in ApplicableIdx do
    if Pos(',' + Rules[i].Id + ',', ls) > 0 then
    begin
      SetLength(idx, Length(idx) + 1);
      idx[High(idx)] := i;
    end;
  Pages.ActivePage := TsClean;
  if Length(idx) = 0 then
  begin
    SetStatus(_('Không có mục dọn nào áp dụng cho máy này.'));
    Exit;
  end;
  FreeResults(FResults);
  FDoneNotes.Clear;
  FDoneSize.Clear;
  FScanned := False;
  Stage.SetState(ssScanning);
  SetStatus(Msg + ' ' + _('(Esc để dừng)'));
  FScanTh := TScanThread.Create(idx, Store.Settings.Excludes);
end;

{ ---------- Dung lượng › Dự báo dung lượng (tck_forecast) ---------- }

procedure TMainForm.BuildForecastPage(pg: TPanel);
var
  bar, bot: TPanel;
begin
  bar := MkBar(pg);
  MkBtn(bar, _('Làm mới'), 'refresh-cw', bkLight, @ForecastClick);
  LblFc := MkNote(pg, _('tCleanKit ghi chỗ trống từng ổ mỗi ngày (khi mở app hoặc dọn tự động) và ước tính ổ sẽ đầy sau bao lâu theo xu hướng 30 ngày gần nhất. Cần ít nhất 5 ngày số liệu.'));
  LblFc.Font.Color := ClrText;
  bot := TPanel.Create(Self);
  bot.Parent := pg;
  bot.Align := alClient;
  bot.BevelOuter := bvNone;
  bot.Color := clWhite;
  bot.BorderSpacing.Around := S(10);
  LvFc := MkList(bot, [_('Ổ đĩa'), _('Còn trống'), _('Dung lượng'), _('Thay đổi mỗi ngày'), _('Ước tính đầy sau'), _('Số ngày có số liệu')],
    [200, 110, 110, 150, 160, 140]);
end;

procedure TMainForm.ForecastClick(Sender: TObject);
var
  f: TDriveForecast;
  it: TListItem;
  msg: string;
begin
  if not FDemo then
    FFc := ForecastAll;
  LvFc.Items.BeginUpdate;
  try
    LvFc.Items.Clear;
    for f in FFc do
    begin
      it := LvFc.Items.Add;
      it.Caption := f.Drive;
      it.SubItems.Add(HumanBytes(f.Free));
      it.SubItems.Add(HumanBytes(f.Total));
      if f.Samples >= 5 then
        it.SubItems.Add(IfThen(f.SlopePerDay < 0, '−', '+') + HumanBytes(Round(Abs(f.SlopePerDay))) + _('/ngày'))
      else
        it.SubItems.Add('–');
      if f.DaysLeft >= 0 then
        it.SubItems.Add(Format(_('khoảng %d ngày'), [f.DaysLeft]))
      else if f.Samples < 5 then
        it.SubItems.Add(_('chưa đủ số liệu'))
      else
        it.SubItems.Add(_('không đầy thêm'));
      it.SubItems.Add(IntToStr(f.Samples));
    end;
  finally
    LvFc.Items.EndUpdate;
  end;
  if (not FDemo) and ForecastWarning(msg) then
    SetStatus(msg);
end;

{ ---------- Dung lượng › USB & thẻ nhớ (tck_usbjunk) ---------- }

procedure TMainForm.BuildUsbPage(pg: TPanel);
var
  bar, bot: TPanel;
  b: TTckButton;
begin
  bar := MkBar(pg);
  CUsb := TTckCombo.Create(Self);
  CUsb.Parent := bar;
  CUsb.Style := csDropDownList;
  CUsb.SetBounds(S(10), S(10), S(240), S(30));
  bar.Tag := CUsb.Left + CUsb.Width + S(6);
  b := MkBtn(bar, '', 'refresh-cw', bkLight, @UsbRefreshClick);
  b.IconOnly := True;
  b.Hint := _('Tìm lại USB / thẻ nhớ đang cắm');
  b.ShowHint := True;
  MkBtn(bar, _('Chọn thư mục…'), 'folder-open', bkLight, @UsbPickClick);
  MkBtn(bar, _('Quét'), 'scan-search', bkLight, @UsbScanClick);
  b := MkBtn(bar, _('Dọn'), 'brush-cleaning', bkPrimary, @UsbCleanClick);
  b.Upper := True;
  b.FitWidth;
  MkNote(pg, _('Trước khi đưa USB, thẻ nhớ cho người khác: dọn tệp ẩn do hệ điều hành tự tạo – .DS_Store, ._*, .Trashes, .Spotlight-V100, .fseventsd (macOS), Thumbs.db (Windows).') + ' ' +
    _('Không đụng tệp của bạn, desktop.ini hay System Volume Information. Xong nhớ "Đẩy ổ an toàn".')).Font.Color := ClrText;
  bot := TPanel.Create(Self);
  bot.Parent := pg;
  bot.Align := alClient;
  bot.BevelOuter := bvNone;
  bot.Color := clWhite;
  bot.BorderSpacing.Around := S(10);
  LvUsb := MkList(bot, [_('Tệp'), _('Thư mục'), _('Dung lượng')], [260, 560, 110]);
  UsbRefreshClick(nil);
end;

procedure TMainForm.UsbRefreshClick(Sender: TObject);
var
  r: string;
begin
  CUsb.Items.Clear;
  if not FDemo then
    for r in RemovableRoots do
      CUsb.Items.Add(r);
  if (FUsbRoot <> '') and (CUsb.Items.IndexOf(FUsbRoot) < 0) then
    CUsb.Items.Add(FUsbRoot);
  if CUsb.Items.Count > 0 then
    CUsb.ItemIndex := 0
  else
    SetStatus(_('Không thấy USB / thẻ nhớ nào – cắm vào rồi bấm làm mới, hoặc Chọn thư mục….'));
end;

procedure TMainForm.UsbPickClick(Sender: TObject);
var
  d: TSelectDirectoryDialog;
begin
  d := TSelectDirectoryDialog.Create(Self);
  try
    d.Title := _('Chọn ổ hoặc thư mục cần dọn tệp ẩn');
    if not d.Execute then
      Exit;
    FUsbRoot := d.FileName;
    if CUsb.Items.IndexOf(FUsbRoot) < 0 then
      CUsb.Items.Add(FUsbRoot);
    CUsb.ItemIndex := CUsb.Items.IndexOf(FUsbRoot);
  finally
    d.Free;
  end;
end;

procedure TMainForm.BgUsbScan;
begin
  FUsbCancel := False;
  FreeAndNil(FUsbRes);
  FUsbRes := UsbJunkScan(FUsbRoot, @FUsbCancel);
end;

procedure TMainForm.UsbScanClick(Sender: TObject);
begin
  if CUsb.ItemIndex < 0 then
  begin
    SetStatus(_('Chọn USB / thẻ nhớ hoặc một thư mục trước.'));
    Exit;
  end;
  FUsbRoot := CUsb.Items[CUsb.ItemIndex];
  StartBg(@BgUsbScan, BG_USBSCAN, Format(_('Đang quét %s…'), [FUsbRoot]));
end;

procedure TMainForm.ShowUsb;
var
  i: Integer;
  it: TListItem;
begin
  LvUsb.Items.BeginUpdate;
  try
    LvUsb.Items.Clear;
    if FUsbRes <> nil then
      for i := 0 to Min(FUsbRes.Files.Count, 5000) - 1 do
      begin
        it := LvUsb.Items.Add;
        it.Caption := ExtractFileName(FUsbRes.Files[i]);
        it.SubItems.Add(ExtractFileDir(FUsbRes.Files[i]));
        it.SubItems.Add(HumanBytes(FUsbRes.Sizes[i]));
      end;
  finally
    LvUsb.Items.EndUpdate;
  end;
  if (FUsbRes = nil) or (FUsbRes.Files.Count = 0) then
    SetStatus(_('Không có tệp ẩn hệ thống nào để dọn.'))
  else
    SetStatus(Format(_('%d tệp ẩn hệ thống (%s) – bấm Dọn để xoá.'), [FUsbRes.Files.Count, HumanBytes(FUsbRes.Bytes)]));
end;

procedure TMainForm.BgUsbClean;
var
  job: TCleanJob;
begin
  job := TCleanJob.Create('gui');   {noi18n}
  try
    FUsbRes.Selected := True;
    job.Execute([FUsbRes], -1);
    FUsbMsg := Format(_('Đã dọn %d tệp ẩn (%s).'), [job.Run.Files, HumanBytes(job.Run.Bytes)]) +
      IfThen(job.Run.Failed > 0, ' ' + Format(_('%d tệp đang dùng nên bỏ qua.'), [job.Run.Failed]), '');
  finally
    job.Free;
  end;
  FUsbCancel := False;
  FreeAndNil(FUsbRes);
  FUsbRes := UsbJunkScan(FUsbRoot, @FUsbCancel);
end;

procedure TMainForm.UsbCleanClick(Sender: TObject);
begin
  if (FUsbRes = nil) or (FUsbRes.Files.Count = 0) then
  begin
    SetStatus(_('Bấm Quét trước.'));
    Exit;
  end;
  if not AskConfirm(Self, _('Dọn USB / thẻ nhớ'), Format(_('Xoá %d tệp ẩn do hệ điều hành tạo (%s) trên %s?'),
    [FUsbRes.Files.Count, HumanBytes(FUsbRes.Bytes), FUsbRoot]), _('Dọn ngay'), 'brush-cleaning') then
    Exit;
  if FDemo then
    Exit;
  StartBg(@BgUsbClean, BG_USBCLEAN, _('Đang dọn tệp ẩn…'));
end;

{ ---------- AI & Lập trình › Runtime & SDK (tck_sdks) ---------- }

procedure TMainForm.BuildSdkPage(pg: TPanel);
var
  bar, bot: TPanel;
  b: TTckButton;
begin
  bar := MkBar(pg);
  b := MkBtn(bar, _('Quét'), 'scan-search', bkPrimary, @SdkScanClick);
  b.Upper := True;
  b.FitWidth;
  MkBtn(bar, _('Gỡ bằng công cụ chính thức'), 'package-minus', bkLight, @SdkRemoveClick);
  MkBtn(bar, _('Sao chép lệnh'), 'clipboard-copy', bkLight, @SdkCopyClick);
  b := MkBtn(bar, '', 'folder-open', bkLight, @SdkOpenClick);
  b.IconOnly := True;
  b.Hint := _('Mở thư mục đang chọn');
  b.ShowHint := True;
  MkNote(pg, _('.NET SDK, Node (nvm), Python (pyenv), JDK, Android NDK, Rust cài chồng nhiều bản. Bản cũ đã có bản mới hơn cùng dòng được gợi ý gỡ – luôn bằng công cụ chính thức, tCleanKit không tự xoá thư mục.')).Font.Color := ClrText;
  bot := TPanel.Create(Self);
  bot.Parent := pg;
  bot.Align := alClient;
  bot.BevelOuter := bvNone;
  bot.Color := clWhite;
  bot.BorderSpacing.Around := S(10);
  LvSdk := MkList(bot, [_('Loại'), _('Phiên bản'), _('Dung lượng'), _('Tình trạng'), _('Cách gỡ'), _('Thư mục')],
    [170, 150, 100, 170, 330, 300]);
end;

procedure TMainForm.BgSdkScan;
begin
  FSdkCancel := False;
  FSdkNew := ListSdks(@FSdkCancel);
end;

procedure TMainForm.SdkScanClick(Sender: TObject);
begin
  StartBg(@BgSdkScan, BG_SDKSCAN, _('Đang tìm runtime & SDK…'));
end;

procedure TMainForm.ShowSdks;
var
  x: TSdkItem;
  it: TListItem;
  sug: Int64;
  n: Integer;
begin
  sug := 0;
  n := 0;
  LvSdk.Items.BeginUpdate;
  try
    LvSdk.Items.Clear;
    for x in FSdks do
    begin
      it := LvSdk.Items.Add;
      it.Caption := x.Name;
      it.SubItems.Add(x.Version);
      it.SubItems.Add(IfThen(x.Bytes >= 0, HumanBytes(x.Bytes), '–'));
      if x.Current then
        it.SubItems.Add(_('đang dùng'))
      else if x.Suggest then
        it.SubItems.Add(_('nên gỡ'))
      else if x.Newest then
        it.SubItems.Add(_('mới nhất của dòng này'))
      else
        it.SubItems.Add('–');
      it.SubItems.Add(IfThen(x.RemoveCmd <> '', x.RemoveCmd, x.Note));
      it.SubItems.Add(x.Path);
      if x.Suggest then
      begin
        Inc(n);
        if x.Bytes > 0 then
          Inc(sug, x.Bytes);
      end;
    end;
  finally
    LvSdk.Items.EndUpdate;
  end;
  SetStatus(Format(_('%d runtime / SDK – %d bản nên gỡ (%s).'), [Length(FSdks), n, HumanBytes(sug)]));
end;

function TMainForm.SelSdk: Integer;
begin
  Result := -1;
  if (LvSdk.Selected <> nil) and (ListRow(LvSdk.Selected) <= High(FSdks)) then
    Result := ListRow(LvSdk.Selected);
end;

procedure TMainForm.SdkCopyClick(Sender: TObject);
var
  k: Integer;
begin
  k := SelSdk;
  if (k < 0) or (FSdks[k].RemoveCmd = '') then
    Exit;
  Clipboard.AsText := FSdks[k].RemoveCmd;
  SetStatus(_('Đã sao chép lệnh.'));
end;

procedure TMainForm.SdkOpenClick(Sender: TObject);
var
  k: Integer;
begin
  k := SelSdk;
  if (k >= 0) and DirectoryExists(FSdks[k].Path) then
    OpenDocument(FSdks[k].Path);
end;

procedure TMainForm.BgSdkRemove;
begin
  FSdkOk := RemoveSdk(FSdkSel, FSdkErr);
  FSdkCancel := False;
  FSdkNew := ListSdks(@FSdkCancel);
end;

procedure TMainForm.SdkRemoveClick(Sender: TObject);
var
  k: Integer;
begin
  k := SelSdk;
  if k < 0 then
  begin
    SetStatus(_('Chọn một dòng trong bảng.'));
    Exit;
  end;
  if FSdks[k].Current then
  begin
    SetStatus(_('Đây là bản đang dùng – không gỡ.'));
    Exit;
  end;
  if FSdks[k].RemoveExe = '' then
  begin
    SetStatus(IfThen(FSdks[k].RemoveCmd <> '', Format(_('Chưa có công cụ trên máy – chạy tay: %s'), [FSdks[k].RemoveCmd]), FSdks[k].Note));
    Exit;
  end;
  if not AskConfirm(Self, _('Gỡ runtime / SDK'), Format(_('Gỡ %s %s (%s) bằng lệnh chính thức?'),
    [FSdks[k].Name, FSdks[k].Version, IfThen(FSdks[k].Bytes >= 0, HumanBytes(FSdks[k].Bytes), '?')]) + LineEnding + LineEnding + FSdks[k].RemoveCmd +
    LineEnding + LineEnding + _('Dự án cần đúng phiên bản này sẽ phải cài lại. Không hoàn tác bằng tCleanKit được.'), _('Gỡ'), 'package-minus', True) then
    Exit;
  if FDemo then
    Exit;
  FSdkSel := FSdks[k];
  AuditLog('sdk-remove', FSdkSel.RemoveCmd);   {noi18n}
  StartBg(@BgSdkRemove, BG_SDKREMOVE, Format(_('Đang gỡ %s %s…'), [FSdkSel.Name, FSdkSel.Version]));
end;

{ bảng mẫu cho ảnh chụp (TCK_DEMO) – không đụng ổ đĩa }
procedure TMainForm.DemoNewTools;
const
  GB = Int64(1024) * 1024 * 1024;
  MB = Int64(1024) * 1024;
  procedure R(const Id, T, D: string; St: TReadyState; B: Int64; const Ru: string);
  begin
    SetLength(FReady, Length(FReady) + 1);
    FReady[High(FReady)].Id := Id;
    FReady[High(FReady)].Title := T;
    FReady[High(FReady)].Detail := D;
    FReady[High(FReady)].State := St;
    FReady[High(FReady)].Bytes := B;
    FReady[High(FReady)].Rules := Ru;
  end;
  procedure F(const Dv: string; Fr, Tt: Int64; Sl: Double; Dl, Sm: Integer);
  begin
    SetLength(FFc, Length(FFc) + 1);
    FFc[High(FFc)].Drive := Dv; FFc[High(FFc)].Free := Fr; FFc[High(FFc)].Total := Tt;
    FFc[High(FFc)].SlopePerDay := Sl; FFc[High(FFc)].DaysLeft := Dl; FFc[High(FFc)].Samples := Sm;
  end;
  procedure K(Kd: TSdkKind; const Nm, V, Pth: string; B: Int64; Cur, Nw, Sg: Boolean; const Cmd: string);
  begin
    SetLength(FSdks, Length(FSdks) + 1);
    with FSdks[High(FSdks)] do
    begin
      Kind := Kd; Name := Nm; Version := V; Path := Pth; Bytes := B; Current := Cur; Newest := Nw; Suggest := Sg;
      RemoveCmd := Cmd; RemoveExe := ''; Note := ''; Manager := '';
    end;
  end;
begin
  FReady := nil;
  R('free', _('Chỗ trống ổ hệ thống (C:\)'), Format(_('Còn trống %s / %s; nên có từ %s trước khi cập nhật lớn. %s'),
    [HumanBytes(14 * GB), HumanBytes(237 * GB), HumanBytes(20 * GB), '']), rsFail, 14 * GB, 'win.update,win.temp');   {noi18n}
  R('reboot', _('Đang chờ khởi động lại'), _('Không có bản cập nhật nào đang chờ khởi động lại.'), rsOk, -1, '');   {noi18n}
  R('winold', _('Windows.old (bản Windows trước)'), _('Dùng để quay lại bản Windows trước; bản cập nhật lớn sẽ tạo thư mục mới. Chỉ xoá khi không cần quay lại.'), rsInfo, 23 * GB, 'win.old');   {noi18n}
  R('updcache', _('Bộ đệm Windows Update'), _('Tệp tải về của Windows Update – Windows tự tải lại khi cần.'), rsInfo, 3 * GB, 'win.update');   {noi18n}
  R('docache', _('Bộ đệm Delivery Optimization'), _('Bản cập nhật chia sẻ giữa các máy – xoá an toàn, Windows tự tạo lại.'), rsInfo, 1200 * MB, 'win.do');   {noi18n}
  R('temp', _('Thư mục tạm'), _('Tệp tạm của ứng dụng – đóng ứng dụng trước khi dọn.'), rsInfo, 2600 * MB, 'win.temp');   {noi18n}
  ShowReady;
  FFc := nil;
  F('C:\', 14 * GB, 237 * GB, -520 * MB, 27, 30);   {noi18n}
  F('D:\', 380 * GB, 931 * GB, 40 * MB, -1, 30);   {noi18n}
  F('E:\', 52 * GB, 119 * GB, 0, -1, 3);   {noi18n}
  ForecastClick(nil);
  FSdks := nil;
  K(skDotnet, '.NET SDK', '6.0.428', 'C:\Program Files\dotnet\sdk\6.0.428', 520 * MB, False, True, False, 'dotnet-core-uninstall remove 6.0.428 --sdk');   {noi18n}
  K(skDotnet, '.NET SDK', '8.0.303', 'C:\Program Files\dotnet\sdk\8.0.303', 610 * MB, False, False, True, 'dotnet-core-uninstall remove 8.0.303 --sdk');   {noi18n}
  K(skDotnet, '.NET SDK', '8.0.404', 'C:\Program Files\dotnet\sdk\8.0.404', 640 * MB, True, True, False, '');   {noi18n}
  K(skNode, 'Node.js (nvm)', 'v18.19.0', 'C:\Users\demo\AppData\Roaming\nvm\v18.19.0', 96 * MB, False, False, True, 'nvm uninstall 18.19.0');   {noi18n}
  K(skNode, 'Node.js (nvm)', 'v20.11.1', 'C:\Users\demo\AppData\Roaming\nvm\v20.11.1', 102 * MB, True, True, False, '');   {noi18n}
  K(skPython, 'Python (pyenv)', '3.11.4', 'C:\Users\demo\.pyenv\pyenv-win\versions\3.11.4', 180 * MB, False, False, True, 'pyenv uninstall -f 3.11.4');   {noi18n}
  K(skAndroidNdk, 'Android NDK', '25.1.8937393', 'C:\Users\demo\AppData\Local\Android\Sdk\ndk\25.1.8937393', 2400 * MB, False, False, True, 'sdkmanager --uninstall "ndk;25.1.8937393"');   {noi18n}
  K(skAndroidNdk, 'Android NDK', '26.3.11579264', 'C:\Users\demo\AppData\Local\Android\Sdk\ndk\26.3.11579264', 2600 * MB, False, True, False, '');   {noi18n}
  ShowSdks;
  FUsbRoot := 'E:\';   {noi18n}
  CUsb.Items.Add(FUsbRoot);
  CUsb.ItemIndex := 0;
end;


{ ---------- Phần mềm › Tiện ích trình duyệt (tck_browserext) ---------- }

procedure TMainForm.BuildExtPage(pg: TPanel);
var
  bar, bot, jb: TPanel;
  b: TTckButton;
begin
  bar := MkBar(pg);
  b := MkBtn(bar, _('Quét'), 'scan-search', bkPrimary, @ExtScanClick);
  b.Upper := True;
  b.FitWidth;
  MkBtn(bar, _('Mở trang tiện ích của trình duyệt'), 'external-link', bkLight, @ExtOpenClick);
  MkBtn(bar, _('Xem trên cửa hàng'), 'store', bkLight, @ExtStoreClick);
  b := MkBtn(bar, '', 'folder-open', bkLight, @ExtFolderClick);
  b.IconOnly := True;
  b.Hint := _('Mở thư mục đang chọn');
  b.ShowHint := True;
  MkNote(pg, _('Tiện ích ngoài cửa hàng, do chính sách cài hoặc đọc được mọi trang nên xem lại – gỡ trong chính trình duyệt. Bảng dưới: dữ liệu thừa của tiện ích (đóng trình duyệt trước khi dọn).')).Font.Color := ClrText;
  bot := TPanel.Create(Self);
  bot.Parent := pg;
  bot.Align := alClient;
  bot.BevelOuter := bvNone;
  bot.Color := clWhite;
  bot.BorderSpacing.Around := S(10);
  jb := TPanel.Create(Self);
  jb.Parent := bot;
  jb.Align := alBottom;
  jb.Height := S(230);
  jb.BevelOuter := bvNone;
  jb.Color := clWhite;
  jb.BorderSpacing.Top := S(8);
  bar := MkBar(jb);
  BtnExtJunk := MkBtn(bar, _('Dọn dữ liệu thừa đã chọn'), 'brush-cleaning', bkLight, @ExtJunkCleanClick);
  LvExtJunk := MkList(jb, [_('Dữ liệu thừa'), _('Trình duyệt'), _('Hồ sơ'), _('Dung lượng'), _('Thư mục')], [230, 130, 130, 100, 560]);
  LvExtJunk.Checkboxes := True;
  LvExt := MkList(bot, [_('Tiện ích'), _('Trình duyệt'), _('Hồ sơ'), _('Trạng thái'), _('Nên xem lại'), _('Quyền'), _('Phiên bản'), _('Dung lượng')],
    [230, 120, 110, 90, 250, 260, 90, 90]);
end;

procedure TMainForm.BgExtScan;
begin
  FExtCancel := False;
  FExtNew := ListBrowserExts(@FExtCancel);
  FExtJunkNew := FindExtJunk(@FExtCancel);
end;

procedure TMainForm.ExtScanClick(Sender: TObject);
begin
  StartBg(@BgExtScan, BG_EXTSCAN, _('Đang đọc tiện ích trình duyệt…'));
end;

function ExtKindText(const K: string): string;
begin
  if K = 'old-version' then   {noi18n}
    Result := _('Bản cũ của tiện ích')
  else if K = 'orphan-ext' then   {noi18n}
    Result := _('Tiện ích đã gỡ còn sót tệp')
  else
    Result := _('Dữ liệu của tiện ích đã gỡ');
end;

procedure TMainForm.ShowExts;
var
  e: TBrowserExt;
  j: TExtJunk;
  it: TListItem;
  rev: Integer;
  jb: Int64;
begin
  rev := 0;
  LvExt.Items.BeginUpdate;
  try
    LvExt.Items.Clear;
    for e in FExts do
    begin
      it := LvExt.Items.Add;
      it.Caption := e.Name;
      it.SubItems.Add(ExtBrowserName(e.Browser));
      it.SubItems.Add(e.Profile);
      it.SubItems.Add(IfThen(e.Enabled, _('đang bật'), _('đã tắt')));
      it.SubItems.Add(ExtFlagText(e.Flags - [efDisabled, efDefault]));
      it.SubItems.Add(e.Perms);
      it.SubItems.Add(e.Version);
      it.SubItems.Add(IfThen(e.Bytes >= 0, HumanBytes(e.Bytes), '–'));
      if e.Flags * [efNotStore, efPolicy, efBroadHosts, efRiskyPerms] <> [] then
        Inc(rev);
    end;
  finally
    LvExt.Items.EndUpdate;
  end;
  jb := 0;
  LvExtJunk.Items.BeginUpdate;
  try
    LvExtJunk.Items.Clear;
    for j in FExtJunk do
    begin
      it := LvExtJunk.Items.Add;
      it.Caption := ExtKindText(j.Kind);
      it.SubItems.Add(ExtBrowserName(j.Browser));
      it.SubItems.Add(j.Profile);
      it.SubItems.Add(HumanBytes(j.Bytes));
      it.SubItems.Add(j.Path);
      it.Checked := True;
      Inc(jb, j.Bytes);
    end;
  finally
    LvExtJunk.Items.EndUpdate;
  end;
  SetStatus(Format(_('%d tiện ích – %d nên xem lại · dữ liệu thừa %s.'), [Length(FExts), rev, HumanBytes(jb)]));
end;

function TMainForm.SelExt: Integer;
begin
  Result := -1;
  if (LvExt.Selected <> nil) and (ListRow(LvExt.Selected) <= High(FExts)) then
    Result := ListRow(LvExt.Selected);
end;

procedure TMainForm.ExtOpenClick(Sender: TObject);
var
  k: Integer;
begin
  k := SelExt;
  if k < 0 then
  begin
    SetStatus(_('Chọn một tiện ích trong bảng.'));
    Exit;
  end;
  if FDemo then
    Exit;
  if not OpenExtManager(FExts[k]) then
    SetStatus(Format(_('Không tìm thấy %s – mở trình duyệt, vào trang Tiện ích (Extensions) để gỡ.'), [ExtBrowserName(FExts[k].Browser)]));
end;

procedure TMainForm.ExtStoreClick(Sender: TObject);
var
  k: Integer;
  u: string;
begin
  k := SelExt;
  if k < 0 then
    Exit;
  u := ExtStoreUrl(FExts[k]);
  if u = '' then
    SetStatus(_('Tiện ích này không có trên cửa hàng của trình duyệt.'))
  else if not FDemo then
    OpenURL(u);
end;

procedure TMainForm.ExtFolderClick(Sender: TObject);
var
  k: Integer;
begin
  k := SelExt;
  if (k >= 0) and DirectoryExists(FExts[k].Path) then
    OpenDocument(FExts[k].Path);
end;

procedure TMainForm.BgExtJunkClean;
var
  res: TRuleResult;
  job: TCleanJob;
begin
  res := ExtJunkToResult(FExtJunk, FExtJunkSel);
  job := TCleanJob.Create('gui');   {noi18n}
  try
    res.Selected := True;
    job.Execute([res], CM_QUARANTINE);
    FExtMsg := Format(_('Đã chuyển %s (%d tệp) vào cách ly – hoàn tác ở Lịch sử & cách ly.'), [HumanBytes(job.Run.Quarantined), job.Run.Files]) +
      IfThen(job.Run.Failed > 0, ' ' + Format(_('%d tệp đang dùng nên bỏ qua.'), [job.Run.Failed]), '');
  finally
    job.Free;
    res.Free;
  end;
  FExtCancel := False;
  FExtNew := ListBrowserExts(@FExtCancel);
  FExtJunkNew := FindExtJunk(@FExtCancel);
end;

procedure TMainForm.ExtJunkCleanClick(Sender: TObject);
var
  k, n: Integer;
  it: TListItem;
  b: Int64;
  busy: string;
  br: TExtBrowser;
begin
  SetLength(FExtJunkSel, Length(FExtJunk));
  n := 0;
  b := 0;
  for k := 0 to High(FExtJunk) do
  begin
    it := ListItemOfRow(LvExtJunk, k);
    FExtJunkSel[k] := (it <> nil) and it.Checked;
    if FExtJunkSel[k] then
    begin
      Inc(n);
      Inc(b, FExtJunk[k].Bytes);
    end;
  end;
  if n = 0 then
  begin
    SetStatus(_('Tích các dòng dữ liệu thừa cần dọn.'));
    Exit;
  end;
  busy := '';
  for br := Low(TExtBrowser) to High(TExtBrowser) do
    for k := 0 to High(FExtJunk) do
      if FExtJunkSel[k] and (FExtJunk[k].Browser = br) and not FDemo and BrowserRunning(br) then
      begin
        busy := busy + IfThen(busy <> '', ', ', '') + ExtBrowserName(br);
        Break;
      end;
  if busy <> '' then
  begin
    SetStatus(Format(_('Đóng %s trước rồi dọn lại (dữ liệu của trình duyệt đang mở được bỏ qua).'), [busy]));
    Exit;
  end;
  if not AskConfirm(Self, _('Dọn dữ liệu tiện ích'), Format(_('Chuyển %d mục (%s) vào cách ly? Tiện ích đang cài không bị đụng tới.'), [n, HumanBytes(b)]),
    _('Dọn'), 'brush-cleaning') then
    Exit;
  if FDemo then
    Exit;
  StartBg(@BgExtJunkClean, BG_EXTCLEAN, _('Đang dọn dữ liệu tiện ích…'));
end;

{ ---------- Phần mềm › Trình duyệt bị đổi cài đặt (tck_hijack) ---------- }

procedure TMainForm.BuildHijackPage(pg: TPanel);
var
  bar, bot: TPanel;
  b: TTckButton;
begin
  bar := MkBar(pg);
  b := MkBtn(bar, _('Kiểm tra'), 'scan-search', bkPrimary, @HijackScanClick);
  b.Upper := True;
  b.FitWidth;
  MkBtn(bar, _('Sao chép giá trị'), 'clipboard-copy', bkLight, @HijackCopyClick);
  b := MkBtn(bar, '', 'folder-open', bkLight, @HijackOpenClick);
  b.IconOnly := True;
  b.Hint := _('Mở thư mục chứa');
  b.ShowHint := True;
  MkNote(pg, _('Chỉ xem: công cụ tìm kiếm, trang chủ, trang khởi động, chính sách trình duyệt, lối tắt trình duyệt, proxy, tệp hosts.') + ' ' + _('Mục khác thường ghi "Nên xem lại" kèm cách sửa chính thức – tCleanKit không sửa thay.')).Font.Color := ClrText;
  bot := TPanel.Create(Self);
  bot.Parent := pg;
  bot.Align := alClient;
  bot.BevelOuter := bvNone;
  bot.Color := clWhite;
  bot.BorderSpacing.Around := S(10);
  LvHij := MkList(bot, [_('Mục'), _('Mức'), _('Trình duyệt'), _('Giá trị'), _('Cách sửa')], [220, 110, 150, 330, 560]);
end;

procedure TMainForm.BgHijack;
begin
  FHijCancel := False;
  FHijNew := HijackScan(@FHijCancel);
end;

procedure TMainForm.HijackScanClick(Sender: TObject);
begin
  StartBg(@BgHijack, BG_HIJACK, _('Đang kiểm tra cài đặt trình duyệt…'));
end;

procedure TMainForm.ShowHijack;
var
  h: THijackItem;
  it: TListItem;
  rev: Integer;
begin
  rev := 0;
  LvHij.Items.BeginUpdate;
  try
    LvHij.Items.Clear;
    for h in FHij do
    begin
      it := LvHij.Items.Add;
      it.Caption := h.Title;
      it.SubItems.Add(IfThen(h.Sev = hsReview, _('Nên xem lại'), _('Thông tin')));
      it.SubItems.Add(Trim(h.Browser + IfThen(h.Profile <> '', ' · ' + h.Profile, '')));
      it.SubItems.Add(h.Value);
      it.SubItems.Add(h.Advice);
      if h.Sev = hsReview then
        Inc(rev);
    end;
  finally
    LvHij.Items.EndUpdate;
  end;
  if rev = 0 then
    SetStatus(Format(_('%d mục – không thấy gì khác thường.'), [Length(FHij)]))
  else
    SetStatus(Format(_('%d mục – %d nên xem lại (xem cột Cách sửa).'), [Length(FHij), rev]));
end;

function TMainForm.SelHij: Integer;
begin
  Result := -1;
  if (LvHij.Selected <> nil) and (ListRow(LvHij.Selected) <= High(FHij)) then
    Result := ListRow(LvHij.Selected);
end;

procedure TMainForm.HijackCopyClick(Sender: TObject);
var
  k: Integer;
begin
  k := SelHij;
  if k < 0 then
    Exit;
  Clipboard.AsText := FHij[k].Value + IfThen(FHij[k].Where <> '', LineEnding + FHij[k].Where, '');
  SetStatus(_('Đã sao chép.'));
end;

procedure TMainForm.HijackOpenClick(Sender: TObject);
var
  k: Integer;
  w: string;
begin
  k := SelHij;
  if k < 0 then
    Exit;
  w := FHij[k].Where;
  if FileExists(w) then
    w := ExtractFileDir(w);
  if DirectoryExists(w) then
    OpenDocument(w)
  else if w <> '' then
  begin
    Clipboard.AsText := w;
    SetStatus(Format(_('Đã sao chép vị trí: %s'), [w]));
  end;
end;

{ ---------- Phần mềm › Phần mềm độc hại (tck_av – Microsoft Defender / ClamAV / XProtect) ---------- }

procedure TMainForm.BuildAvPage(pg: TPanel);
var
  bar, bar2, bot, sb: TPanel;
  b: TTckButton;
begin
  // MkBar xếp alTop – thanh tạo sau nằm trên: tạo thanh phụ trước, thanh chính sau
  bar2 := MkBar(pg);
  bar := MkBar(pg);
  b := MkBtn(bar, _('Quét nhanh'), 'scan-search', bkPrimary, @AvQuickClick);
  b.Upper := True;
  b.FitWidth;
  MkBtn(bar, _('Quét toàn bộ'), 'shield-check', bkLight, @AvFullClick);
  MkBtn(bar, _('Quét thư mục…'), 'folder-open', bkLight, @AvCustomClick);
  BtnAvStop := MkBtn(bar, '', 'x', bkLight, @AvStopClick);
  BtnAvStop.IconOnly := True;
  BtnAvStop.Hint := _('Dừng');
  BtnAvStop.ShowHint := True;
  BtnAvStop.Enabled := False;
  b := MkBtn(bar, '', 'refresh-cw', bkLight, @AvRefreshClick);
  b.IconOnly := True;
  b.Hint := _('Làm mới trạng thái');
  b.ShowHint := True;
  MkBtn(bar2, _('Cập nhật định nghĩa'), 'download', bkLight, @AvUpdateClick);
  BtnAvPua := MkBtn(bar2, _('Bật chặn ứng dụng không mong muốn (PUA)'), 'shield', bkLight, @AvPuaClick);
  BtnAvOffline := MkBtn(bar2, _('Quét ngoại tuyến…'), 'power', bkLight, @AvOfflineClick);
  BtnAvApp := MkBtn(bar2, _('Mở Bảo mật Windows'), 'external-link', bkLight, @AvAppClick);
  {$IFNDEF WINDOWS}
  BtnAvPua.Enabled := False;
  BtnAvOffline.Enabled := False;
  BtnAvApp.Enabled := False;
  {$ENDIF}
  MkNote(pg, _('tCleanKit không phải phần mềm diệt virus: trang này dùng công cụ bảo vệ có sẵn – Microsoft Defender (Windows), ClamAV nếu đã cài (Linux), XProtect (macOS).') + ' ' + _('Tệp bị phát hiện do chính công cụ đó xử lý.')).Font.Color := ClrText;
  LblAv := MkNote(pg, ' ');
  LblAv.Font.Color := ClrPrimary;
  LblAv.Font.Style := [fsBold];
  bot := TPanel.Create(Self);
  bot.Parent := pg;
  bot.Align := alClient;
  bot.BevelOuter := bvNone;
  bot.Color := clWhite;
  bot.BorderSpacing.Around := S(10);
  sb := TPanel.Create(Self);
  sb.Parent := bot;
  sb.Align := alBottom;
  sb.Height := S(210);
  sb.BevelOuter := bvNone;
  sb.Color := clWhite;
  sb.BorderSpacing.Top := S(8);
  LblAvSus := TLabel.Create(Self);
  LblAvSus.Parent := sb;
  LblAvSus.Align := alTop;
  LblAvSus.Font.Color := ClrText;
  LblAvSus.Caption := _('Mục khởi động cùng máy nên xem lại (chỉ xem – tắt trong Cài đặt › Ứng dụng › Khởi động hoặc quét bằng Quét thư mục…):');
  LvAvSus := MkList(sb, [_('Ứng dụng'), _('Lý do'), _('Nơi ghi'), _('Lệnh')], [200, 300, 180, 560]);
  LvAvThr := MkList(bot, [_('Phát hiện'), _('Mức'), _('Xử lý'), _('Thời gian'), _('Tệp')], [280, 100, 120, 150, 600]);
end;

procedure TMainForm.BgAvStatus;
begin
  FAvNew := AvStatus;
  FAvThrNew := AvThreats(90);
  FAvSusNew := StartupSuspects;
end;

procedure TMainForm.AvRefreshClick(Sender: TObject);
begin
  StartBg(@BgAvStatus, BG_AVSTATUS, _('Đang đọc trạng thái bảo vệ…'));
end;

procedure TMainForm.ShowAv;
var
  t: TAvThreat;
  x: TSuspect;
  it: TListItem;
  st: string;
begin
  case FAv.Engine of
    aeNone: st := IfThen(FAv.Err <> '', FAv.Err, _('Chưa có công cụ bảo vệ nào quét được.'));
  else
    begin
      st := FAv.Name;
      if FAv.Engine = aeDefender then
        st := st + ' · ' + IfThen(FAv.RealTime, _('bảo vệ thời gian thực: bật'), _('bảo vệ thời gian thực: TẮT')) +
          ' · ' + IfThen(FAv.PuaOn, _('chặn PUA: bật'), _('chặn PUA: tắt'));
      if FAv.SigVersion <> '' then
        st := st + ' · ' + Format(_('định nghĩa %s'), [FAv.SigVersion]) +
          IfThen(FAv.SigAge >= 0, ' (' + Format(_('%d ngày trước'), [FAv.SigAge]) + ')', '');
      if FAv.LastQuick > 0 then
        st := st + ' · ' + Format(_('quét nhanh gần nhất %s'), [FormatDateTime('yyyy-mm-dd', FAv.LastQuick)]);
      if FAv.Others <> '' then
        st := st + ' · ' + Format(_('đang dùng: %s'), [FAv.Others]);
    end;
  end;
  LblAv.Caption := st;
  BtnAvPua.Enabled := (FAv.Engine = aeDefender) and not FAv.PuaOn;
  LvAvThr.Items.BeginUpdate;
  try
    LvAvThr.Items.Clear;
    for t in FAvThr do
    begin
      it := LvAvThr.Items.Add;
      it.Caption := t.Name;
      it.SubItems.Add(t.Severity);
      it.SubItems.Add(t.Status);
      it.SubItems.Add(IfThen(t.When > 0, FormatDateTime('yyyy-mm-dd hh:nn', t.When), '–'));
      it.SubItems.Add(t.Path);
    end;
  finally
    LvAvThr.Items.EndUpdate;
  end;
  LvAvSus.Items.BeginUpdate;
  try
    LvAvSus.Items.Clear;
    for x in FAvSus do
    begin
      it := LvAvSus.Items.Add;
      it.Caption := x.Name;
      it.SubItems.Add(x.Why);
      it.SubItems.Add(x.Where);
      it.SubItems.Add(x.Command);
    end;
  finally
    LvAvSus.Items.EndUpdate;
  end;
end;

procedure TMainForm.BgAvScan;
begin
  FAvCancel := False;
  FAvOk := AvScan(FAvKind, FAvPath, @FAvCancel, FAvFound, FAvLog, FAvErr);
  FAvNew := AvStatus;
  FAvThrNew := AvThreats(90);
  FAvSusNew := FAvSus;
end;

procedure TMainForm.StartAvScan(K: TAvScanKind; const P, Msg: string);
begin
  if FDemo then
    Exit;
  FAvKind := K;
  FAvPath := P;
  if StartBg(@BgAvScan, BG_AVSCAN, Msg) then
    BtnAvStop.Enabled := True;
end;

procedure TMainForm.AvQuickClick(Sender: TObject);
begin
  StartAvScan(askQuick, '', _('Đang quét nhanh – có thể mất vài phút…'));
end;

procedure TMainForm.AvFullClick(Sender: TObject);
begin
  if not AskConfirm(Self, _('Quét toàn bộ'), _('Quét toàn bộ ổ đĩa có thể mất một đến vài giờ và làm máy chậm hơn trong lúc quét. Tiếp tục?'), _('Quét'), 'shield-check') then
    Exit;
  StartAvScan(askFull, '', _('Đang quét toàn bộ – có thể mất vài giờ…'));
end;

procedure TMainForm.AvCustomClick(Sender: TObject);
var
  d: TSelectDirectoryDialog;
begin
  d := TSelectDirectoryDialog.Create(Self);
  try
    d.Title := _('Chọn thư mục cần quét');
    if d.Execute then
      StartAvScan(askCustom, d.FileName, Format(_('Đang quét %s…'), [d.FileName]));
  finally
    d.Free;
  end;
end;

procedure TMainForm.AvStopClick(Sender: TObject);
begin
  FAvCancel := True;
  BtnAvStop.Enabled := False;
end;

procedure TMainForm.BgAvUpdate;
begin
  FAvOk := AvUpdateSignatures(FAvErr);
  FAvNew := AvStatus;
  FAvThrNew := FAvThr;
  FAvSusNew := FAvSus;
end;

procedure TMainForm.AvUpdateClick(Sender: TObject);
begin
  if not FDemo then
    StartBg(@BgAvUpdate, BG_AVUPDATE, _('Đang cập nhật định nghĩa…'));
end;

procedure TMainForm.AvPuaClick(Sender: TObject);
var
  err: string;
begin
  if FDemo then
    Exit;
  if not AskConfirm(Self, _('Chặn ứng dụng không mong muốn'), _('Bật tính năng PUA của Microsoft Defender: chặn phần mềm quảng cáo, thanh công cụ, trình cài đặt kèm phần mềm khác.') + ' ' + _('Đây là cài đặt chính thức của Windows (Bảo mật Windows › Kiểm soát ứng dụng & trình duyệt), tắt lại được.'),
    _('Bật'), 'shield') then
    Exit;
  if AvEnablePua(err) then
  begin
    SetStatus(_('Đã bật chặn ứng dụng không mong muốn (PUA).'));
    AvRefreshClick(nil);
  end
  else
    SetStatus(err);
end;

procedure TMainForm.AvOfflineClick(Sender: TObject);
var
  f: Integer;
  lg, err: string;
begin
  if FDemo then
    Exit;
  if not AskConfirm(Self, _('Quét ngoại tuyến'), _('Microsoft Defender sẽ KHỞI ĐỘNG LẠI máy và quét trước khi Windows chạy (khoảng 15 phút) – tìm được phần mềm độc hại ẩn khi Windows đang chạy. Lưu và đóng mọi việc đang làm trước.'),
    _('Khởi động lại & quét'), 'power', True) then
    Exit;
  if not AvScan(askOffline, '', nil, f, lg, err) then
    SetStatus(err);
end;

procedure TMainForm.AvAppClick(Sender: TObject);
begin
  if not FDemo then
    AvOpenSecurityApp;
end;

{ bảng mẫu cho ảnh chụp (TCK_DEMO) }
procedure TMainForm.DemoSecurity;
const
  MB = Int64(1024) * 1024;
  procedure E(Br: TExtBrowser; const Nm, V, Pr: string; Fl: TExtFlags; En: Boolean; const Pm: string; B: Int64);
  begin
    SetLength(FExts, Length(FExts) + 1);
    FillChar(FExts[High(FExts)], SizeOf(TBrowserExt), 0);
    FExts[High(FExts)].Browser := Br;
    FExts[High(FExts)].Name := Nm;
    FExts[High(FExts)].Version := V;
    FExts[High(FExts)].Profile := Pr;
    FExts[High(FExts)].Flags := Fl;
    FExts[High(FExts)].Enabled := En;
    FExts[High(FExts)].Perms := Pm;
    FExts[High(FExts)].Bytes := B;
  end;
  procedure J(Br: TExtBrowser; const K, Pth: string; B: Int64);
  begin
    SetLength(FExtJunk, Length(FExtJunk) + 1);
    FExtJunk[High(FExtJunk)].Browser := Br;
    FExtJunk[High(FExtJunk)].Kind := K;
    FExtJunk[High(FExtJunk)].Profile := 'Default';   {noi18n}
    FExtJunk[High(FExtJunk)].Path := Pth;
    FExtJunk[High(FExtJunk)].Bytes := B;
  end;
  procedure H(const T, V, A, Br: string; Sv: THijackSev);
  begin
    SetLength(FHij, Length(FHij) + 1);
    FHij[High(FHij)].Title := T;
    FHij[High(FHij)].Value := V;
    FHij[High(FHij)].Advice := A;
    FHij[High(FHij)].Browser := Br;
    FHij[High(FHij)].Profile := '';
    FHij[High(FHij)].Sev := Sv;
  end;
begin
  FExts := nil;
  E(ebChrome, 'uBlock Origin Lite', '2025.1', 'Default', [], True, 'declarativeNetRequest', 4 * MB);   {noi18n}
  E(ebChrome, 'Google Docs Offline', '1.92', 'Default', [efDefault], True, '', 6 * MB);   {noi18n}
  E(ebChrome, 'PDF Converter Pro', '3.4.1', 'Default', [efNotStore, efBroadHosts, efRiskyPerms], True, '<all_urls>, proxy, cookies', 2 * MB);   {noi18n}
  E(ebEdge, 'Coupon Finder', '1.0.7', 'Profile 1', [efPolicy, efBroadHosts], True, '<all_urls>, tabs', 1 * MB);   {noi18n}
  E(ebFirefox, 'Bitwarden', '2025.2.0', 'default-release', [], True, 'nativeMessaging', 18 * MB);   {noi18n}
  E(ebBrave, 'Old Dark Theme', '0.9', 'Default', [efDisabled], False, '', 300 * 1024);   {noi18n}
  FExtJunk := nil;
  J(ebChrome, 'old-version', 'C:\Users\demo\AppData\Local\Google\Chrome\User Data\Default\Extensions\cjpalhdlnbpafiamejdnhcphjbkeiagm\1.61.0_0', 9 * MB);   {noi18n}
  J(ebChrome, 'orphan-data', 'C:\Users\demo\AppData\Local\Google\Chrome\User Data\Default\IndexedDB\chrome-extension_nkbihfbeogaeaoehlefnkodbefgpgknn_0.indexeddb.leveldb', 140 * MB);   {noi18n}
  J(ebEdge, 'orphan-ext', 'C:\Users\demo\AppData\Local\Microsoft\Edge\User Data\Default\Extensions\kbfnbcaeplbcioakkpcpgfkobkghlhen', 38 * MB);   {noi18n}
  ShowExts;
  FHij := nil;
  H(_('Công cụ tìm kiếm mặc định'), 'Google (google.com)', _('Là công cụ tìm kiếm quen thuộc. Đổi ở Cài đặt của trình duyệt › Công cụ tìm kiếm.'), 'Google Chrome', hsInfo);   {noi18n}
  H(_('Công cụ tìm kiếm mặc định khác thường'), 'search.example-find.net', _('Nếu không phải bạn chọn: mở Cài đặt của trình duyệt › Công cụ tìm kiếm để chọn lại, hoặc Cài đặt › Đặt lại chế độ cài đặt (Reset settings).'), 'Microsoft Edge', hsReview);   {noi18n}
  H(_('Lối tắt trình duyệt mở kèm một trang web'), 'chrome.exe http://start.example-find.net', _('Mở Thuộc tính lối tắt, xoá đoạn địa chỉ sau tên chương trình, hoặc xoá lối tắt rồi tạo lại.'), 'Google Chrome', hsReview);   {noi18n}
  H(_('Danh sách chặn quảng cáo, %d dòng'), '0.0.0.0 …', _('Các tên trỏ về 0.0.0.0 / 127.0.0.1 để chặn quảng cáo – thường do bạn hoặc phần mềm chặn quảng cáo thêm.'), '', hsInfo);   {noi18n}
  FHij[High(FHij)].Title := Format(FHij[High(FHij)].Title, [1240]);
  ShowHijack;
  FillChar(FAv, SizeOf(FAv), 0);
  FAv.Engine := aeDefender;
  FAv.Name := 'Microsoft Defender';   {noi18n}
  FAv.RealTime := True;
  FAv.SigVersion := '1.421.512.0';   {noi18n}
  FAv.SigAge := 0;
  FAv.LastQuick := Now - 2;
  SetLength(FAvThr, 1);
  FAvThr[0].Name := 'PUA:Win32/Presenoker';   {noi18n}
  FAvThr[0].Severity := _('thấp');
  FAvThr[0].Status := _('đã cách ly');
  FAvThr[0].When := Now - 12;
  FAvThr[0].Path := 'C:\Users\demo\Downloads\free-pdf-setup.exe';   {noi18n}
  SetLength(FAvSus, 1);
  FAvSus[0].Name := 'updater';   {noi18n}
  FAvSus[0].Why := _('nằm thẳng trong AppData, không trong thư mục của nhà phát hành');
  FAvSus[0].Where := 'HKCU\…\Run';   {noi18n}
  FAvSus[0].Command := 'C:\Users\demo\AppData\Roaming\xk3qz9vd.exe /silent';   {noi18n}
  ShowAv;
end;

procedure TMainForm.DemoProj;
const
  MB = Int64(1024) * 1024;
  procedure P(const Root: string; DaysAgo: Integer; const Arts: array of string; const Rid: array of string; const Sz: array of Integer);
  var
    n, k, ri, x: Integer;
    rules: TDevRules;
  begin
    rules := DevRules;
    n := Length(FProj);
    SetLength(FProj, n + 1);
    FProj[n] := Default(TProject);
    FProj[n].Root := Root;
    FProj[n].Last := Now - DaysAgo;
    FProj[n].Stale := DaysAgo > DevStaleDays;
    for k := 0 to High(Arts) do
    begin
      ri := 0;
      for x := 0 to High(rules) do
        if rules[x].Id = Rid[k] then
          ri := x;
      SetLength(FProj[n].Arts, k + 1);
      FProj[n].Arts[k].Path := IncludeTrailingPathDelimiter(Root) + Arts[k];
      FProj[n].Arts[k].Rule := ri;
      FProj[n].Arts[k].Bytes := Sz[k] * MB;
      FProj[n].Arts[k].Files := Sz[k] * 37;
      Inc(FProj[n].Bytes, Sz[k] * MB);
    end;
  end;
begin
  FProj := nil;
  FProjRoot := 'D:\Projects';   {noi18n}
  P('D:\Projects\shop-web-2024', 412, ['node_modules', '.next'], ['node_modules', 'js-build-cache'], [1240, 310]);   {noi18n}
  P('D:\Projects\thesis-ml', 260, ['.venv'], ['py-venv'], [2890]);   {noi18n}
  P('D:\Projects\android-demo', 190, ['build', '.gradle'], ['gradle-build', 'gradle-build'], [860, 140]);   {noi18n}
  P('D:\Projects\api-server', 3, ['node_modules'], ['node_modules'], [530]);   {noi18n}
  P('D:\Projects\tools-rs', 12, ['target'], ['rust-target'], [1720]);   {noi18n}
  ShowProj;
end;

procedure TMainForm.AppSizeScanClick(Sender: TObject);
begin
  if FDemo then
  begin
    DemoAppSize;
    Exit;
  end;
  FAppCancel := False;
  if StartBg(@BgAppSize, BG_APPSIZE, _('Đang đo dung lượng ứng dụng…')) then
    BtnAppStop.Enabled := True;
end;

procedure TMainForm.AppSizeStopClick(Sender: TObject);
begin
  FAppCancel := True;
end;

function TMainForm.SelAppUse: Integer;
begin
  Result := -1;
  if (LvAppSize.Selected <> nil) and (ListRow(LvAppSize.Selected) <= High(FAppUse)) then
    Result := ListRow(LvAppSize.Selected);
end;

function KindImg(const Kind: string): Integer;
begin
  case Kind of
    'chat': Result := 0;
    'media': Result := 1;
    'games': Result := 2;
    'browser': Result := 3;
    'security': Result := 4;
    'cloud': Result := 5;
    'dev': Result := 6;
  else
    Result := 7;
  end;
end;

procedure TMainForm.ShowAppSize;
var
  u: TAppUse;
  it: TListItem;
  tot: Int64;
  dirs: string;
begin
  tot := 0;
  LvAppSize.Items.BeginUpdate;
  try
    LvAppSize.Items.Clear;
    for u in FAppUse do
    begin
      it := LvAppSize.Items.Add;
      it.Caption := u.Name;
      it.ImageIndex := KindImg(u.Kind);
      if u.Orphan then
        it.SubItems.Add(_('Có thể mồ côi'))
      else if u.Def < 0 then
        it.SubItems.Add(_('Tự phát hiện'))
      else
        it.SubItems.Add(AppKindName(u.Kind));
      it.SubItems.Add(HumanBytes(u.Bytes) + IfThen(u.Denied > 0, '+', ''));
      it.SubItems.Add(IntToStr(u.Files));
      dirs := string.Join('  ·  ', u.Dirs);
      if u.Tip <> '' then
        it.SubItems.Add(u.Tip)
      else if u.Orphan then
        it.SubItems.Add(Format(_('Không khớp phần mềm nào đang cài, không đổi từ %s – có thể còn sót sau khi gỡ. Mở xem trước; chắc chắn thì Dọn (vào cách ly).'),
          [FormatDateTime('dd/mm/yyyy', u.Newest)]))
      else if u.Def < 0 then
        it.SubItems.Add(_('Thư mục dữ liệu lớn – mở xem là của ứng dụng nào; còn dùng thì giữ, đã gỡ ứng dụng thì có thể là tệp còn sót.'))
      else if u.Filter <> '' then
        it.SubItems.Add(_('Bộ nhớ đệm dọn ở thẻ Dọn tuỳ chọn.'))
      else
        it.SubItems.Add('');
      it.SubItems.Add(dirs);
      Inc(tot, u.Bytes);
    end;
  finally
    LvAppSize.Items.EndUpdate;
  end;
  if Length(FAppUse) = 0 then
    LblAppSize.Caption := _('Không thấy ứng dụng nào đáng kể.')
  else
    LblAppSize.Caption := Format(_('%d ứng dụng / thư mục dữ liệu, tổng %s. Dấu + = có thư mục cần quyền quản trị mới đo hết. Chọn một dòng để xem cách giảm dung lượng đúng cách.'),
      [Length(FAppUse), HumanBytes(tot)]);
  if Pages.ActivePage = TsApps then
    SetStatus(IfThen(FAppCancel, _('Đã dừng.') + ' ', '') + Format(_('%d mục, tổng %s.'), [Length(FAppUse), HumanBytes(tot)]));
end;

procedure TMainForm.AppSizeSelect(Sender: TObject; Item: TListItem; Selected: Boolean);
var
  k: Integer;
  u: TAppUse;
  t: string;
begin
  k := SelAppUse;
  if not Selected or (k < 0) then
    Exit;
  u := FAppUse[k];
  t := u.Name + ' · ' + HumanBytes(u.Bytes) + ' · ' + AppKindName(u.Kind);   {noi18n}
  if u.Tip <> '' then
    t := t + LineEnding + u.Tip;
  if u.Orphan then
    t := t + LineEnding + Format(_('Có thể mồ côi: không khớp phần mềm nào đang cài, tệp mới nhất sửa ngày %s. Mở thư mục xem trước – còn dùng (ứng dụng portable, công cụ dòng lệnh) thì giữ.'),
      [FormatDateTime('dd/mm/yyyy', u.Newest)]);
  if u.Denied > 0 then
    t := t + LineEnding + Format(_('%d thư mục không đọc được (cần quyền quản trị) – dung lượng thật lớn hơn.'), [u.Denied]);
  if (u.Filter = '') and (u.Reloc = '') and (u.Def >= 0) then
    t := t + LineEnding + _('Chưa có quy tắc dọn riêng cho ứng dụng này – giảm dung lượng ngay trong ứng dụng.');
  LblAppSize.Caption := t;
end;

procedure TMainForm.AppSizeCleanClick(Sender: TObject);
var
  k: Integer;
begin
  k := SelAppUse;
  if k < 0 then
  begin
    SetStatus(_('Chọn một ứng dụng trong danh sách trước.'));
    Exit;
  end;
  if FAppUse[k].Orphan then
  begin
    if FDemo then
    begin
      SetStatus(_('Bản mẫu: không chạy thật.'));
      Exit;
    end;
    if not AskConfirm(Self, _('Dọn dữ liệu có thể mồ côi'), Format(_('Dọn %s (%s)?'), [FAppUse[k].Name, HumanBytes(FAppUse[k].Bytes)]) +
      LineEnding + string.Join(LineEnding, FAppUse[k].Dirs) + LineEnding + LineEnding +
      _('Không khớp phần mềm nào đang cài – nhưng ứng dụng portable / công cụ dòng lệnh cũng có thể dùng thư mục này. Mở xem trước nếu chưa chắc.') +
      ' ' + _('Tệp vào cách ly – hoàn tác được ở Lịch sử & cách ly. Tệp đang dùng tự bỏ qua; không đi theo liên kết thư mục.'),
      VnUpper(_('Dọn')), 'brush-cleaning') then
      Exit;
    FOrph := FAppUse[k];
    StartBg(@BgOrphClean, BG_ORPHCLEAN, _('Đang dọn…'));
    Exit;
  end;
  if FAppUse[k].Filter = '' then
  begin
    SetStatus(Format(_('Chưa có quy tắc dọn cho %s – xem cột Cách giảm dung lượng.'), [FAppUse[k].Name]));
    Exit;
  end;
  if FAppUse[k].Filter = 'zalo' then   {noi18n}
  begin
    AppNav.ActivePage := AppNav.PageAt(1);
    Exit;
  end;
  Pages.ActivePage := TsRules;
  FCollapsed.Clear;
  EFilter.Text := FAppUse[k].Filter;   // FilterChange → RefreshRules
  RefreshRules;
  PagesChange(nil);
end;

procedure TMainForm.AppSizeMoveClick(Sender: TObject);
var
  k: Integer;
begin
  k := SelAppUse;
  if k < 0 then
  begin
    SetStatus(_('Chọn một ứng dụng trong danh sách trước.'));
    Exit;
  end;
  if FAppUse[k].Filter = 'zalo' then   {noi18n}
  begin
    AppNav.ActivePage := AppNav.PageAt(1);
    Exit;
  end;
  if FAppUse[k].Reloc = '' then
  begin
    SetStatus(Format(_('%s chưa có trong danh mục Chuyển sang ổ khác – xem cột Cách giảm dung lượng (nhiều ứng dụng có cách chuyển riêng).'),
      [FAppUse[k].Name]));
    Exit;
  end;
  FRelWant := FAppUse[k].Reloc;
  Pages.ActivePage := TsStorage;
  StoNav.ActivePage := StoNav.PageAt(0);
  if FRelScanned then
    ShowReloc
  else
    PagesChange(nil);
end;

procedure TMainForm.AppSizeOpenClick(Sender: TObject);
var
  k: Integer;
begin
  k := SelAppUse;
  if (k >= 0) and (Length(FAppUse[k].Dirs) > 0) then
    OpenDocument(FAppUse[k].Dirs[0]);
end;

procedure TMainForm.DemoAppSize;
const
  GB = Int64(1024) * 1024 * 1024;
  MB = Int64(1024) * 1024;
  procedure A(const Id, Dir: string; B: Int64; F: Integer);
  var
    cat: TAppDefs;
    i, n: Integer;
  begin
    cat := AppCatalog;
    n := Length(FAppUse);
    SetLength(FAppUse, n + 1);
    FAppUse[n] := Default(TAppUse);
    FAppUse[n].Def := -1;
    FAppUse[n].Kind := 'other';   {noi18n}
    FAppUse[n].Name := Id;
    for i := 0 to High(cat) do
      if cat[i].Id = Id then
      begin
        FAppUse[n].Def := i;
        FAppUse[n].Name := cat[i].Name;
        FAppUse[n].Kind := cat[i].Kind;
        FAppUse[n].Tip := cat[i].Tip;
        FAppUse[n].Filter := cat[i].Filter;
        FAppUse[n].Reloc := cat[i].Reloc;
      end;
    FAppUse[n].Dirs := [Dir];
    FAppUse[n].Bytes := B;
    FAppUse[n].Files := F;
  end;
begin
  FAppUse := nil;
  {$IFDEF WINDOWS}
  A('steam', 'C:\Program Files (x86)\Steam', 186 * GB, 41200);   {noi18n}
  A('telegram', 'C:\Users\an\AppData\Roaming\Telegram Desktop', 23 * GB, 18800);   {noi18n}
  A('chrome', 'C:\Users\an\AppData\Local\Google\Chrome\User Data', 6 * GB, 52000);   {noi18n}
  A('discord', 'C:\Users\an\AppData\Roaming\discord', 2 * GB, 7400);   {noi18n}
  A('kaspersky', 'C:\ProgramData\Kaspersky Lab', 1800 * MB, 3100);   {noi18n}
  A('Unity', 'C:\Users\an\AppData\LocalLow\Unity', 1400 * MB, 2200);   {noi18n}
  A('defender', 'C:\ProgramData\Microsoft\Windows Defender', 1200 * MB, 900);   {noi18n}
  A('OldVPN Client', 'C:\ProgramData\OldVPN Client', 1100 * MB, 640);   {noi18n}
  FAppUse[High(FAppUse)].Orphan := True;
  FAppUse[High(FAppUse)].Newest := EncodeDate(2025, 3, 8);
  A('spotify', 'C:\Users\an\AppData\Local\Spotify', 900 * MB, 1300);   {noi18n}
  {$ELSE}
  A('steam', '~/.local/share/Steam', 186 * GB, 41200);   {noi18n}
  A('telegram', '~/.local/share/TelegramDesktop', 23 * GB, 18800);   {noi18n}
  A('chrome', '~/.config/google-chrome', 6 * GB, 52000);   {noi18n}
  A('flatpak', '~/.local/share/flatpak', 3 * GB, 60000);   {noi18n}
  A('discord', '~/.config/discord', 2 * GB, 7400);   {noi18n}
  A('Unity', '~/.config/unity3d', 1400 * MB, 2200);   {noi18n}
  A('OldVPN Client', '~/.config/OldVPN Client', 1100 * MB, 640);   {noi18n}
  FAppUse[High(FAppUse)].Orphan := True;
  FAppUse[High(FAppUse)].Newest := EncodeDate(2025, 3, 8);
  A('spotify', '~/.cache/spotify', 900 * MB, 1300);   {noi18n}
  {$ENDIF}
  FAppScanned := True;
  ShowAppSize;
end;

{ ---------- Dung lượng ---------- }

procedure TMainForm.BuildStorageTab;
var
  pg, bar, bot, osBox: TPanel;
  b: TTckButton;
  a: TCompactAlgo;
  lb: TLabel;
begin
  TsStorage := Pages.AddTabSheet;
  TsStorage.Caption := _('@tab|Dung lượng');
  StoNav := TTckSubNav.CreateNav(Self, TsStorage, True);

  // Chuyển sang ổ khác
  pg := StoNav.AddPage(_('Chuyển sang ổ khác'), 'folder-input');
  bar := MkBar(pg);
  b := MkBtn(bar, _('Quét'), 'scan-search', bkPrimary, @RelScanClick);
  b.Upper := True;
  b.FitWidth;
  bar.Tag := b.Left + b.Width + S(6);
  MkBtn(bar, _('Chuyển sang ổ khác…'), 'arrow-right-left', bkLight, @RelMoveClick);
  MkBtn(bar, _('Đưa về chỗ cũ'), 'undo-2', bkLight, @RelBackClick);
  b := MkBtn(bar, '', 'folder-open', bkLight, @RelOpenClick);
  b.IconOnly := True;
  b.Hint := _('Mở thư mục đang chọn');
  b.ShowHint := True;
  LblReloc := MkNote(pg, _('Chuyển dữ liệu lớn của ứng dụng (kho model AI, bản sao lưu iPhone, SDK, bộ đệm gói…) sang ổ khác.') + ' ' +
    _('Ở chỗ cũ tCleanKit đặt một liên kết thư mục nên ứng dụng vẫn chạy như thường. Không xoá gì – đưa về chỗ cũ được. Zalo: thẻ Dữ liệu ứng dụng › Zalo.'));
  LblReloc.Font.Color := ClrText;
  LblReloc.BorderSpacing.Top := S(4);
  bot := TPanel.Create(Self);
  bot.Parent := pg;
  bot.Align := alClient;
  bot.BevelOuter := bvNone;
  bot.Color := clWhite;
  bot.BorderSpacing.Around := S(10);
  LvReloc := MkList(bot, [_('Ứng dụng'), _('Nội dung'), _('Dung lượng'), _('Đang ở'), _('Cách chính thức của ứng dụng')],
    [140, 250, 90, 300, 330]);

  // Nén
  pg := StoNav.AddPage(_('Nén'), 'shrink');
  osBox := TPanel.Create(Self);
  osBox.Parent := pg;
  osBox.Align := alTop;
  osBox.Top := 0;
  osBox.BevelOuter := bvNone;
  osBox.Color := clWhite;
  osBox.BorderSpacing.Left := S(10);
  osBox.BorderSpacing.Right := S(10);
  osBox.BorderSpacing.Top := S(10);
  osBox.Height := S(96);
  lb := TLabel.Create(Self);
  lb.Parent := osBox;
  lb.Left := S(14);
  lb.Top := S(10);
  lb.Font.Name := UIFontHead;
  lb.Font.Size := FS(11);
  lb.Font.Style := [fsBold];
  lb.Font.Color := ClrText;
  lb.Caption := _('Nén hệ điều hành (Compact OS)');
  LblOs := TLabel.Create(Self);
  LblOs.Parent := osBox;
  LblOs.Left := S(14);
  LblOs.Top := S(36);
  LblOs.AutoSize := False;
  LblOs.WordWrap := True;
  LblOs.Width := S(760);
  LblOs.Height := S(50);
  LblOs.Anchors := [akLeft, akTop, akRight];
  LblOs.Font.Color := ClrMuted;
  LblOs.Caption := _('Nén các tệp của Windows bằng tính năng có sẵn (compact /CompactOS) – thường lấy lại khoảng 2 GB. Bấm Quét để xem trạng thái.');
  BtnOsOn := MkBtn(osBox, _('Bật'), 'shrink', bkLight, @OsOnClick);
  BtnOsOff := MkBtn(osBox, _('Tắt'), 'expand', bkLight, @OsOffClick);
  BtnOsOn.Top := S(30);
  BtnOsOff.Top := S(30);
  BtnOsOn.Anchors := [akTop, akRight];
  BtnOsOff.Anchors := [akTop, akRight];
  BtnOsOff.Left := osBox.Width - BtnOsOff.Width - S(14);
  BtnOsOn.Left := BtnOsOff.Left - BtnOsOn.Width - S(6);
  osBox.OnResize := @OsBoxResize;

  bar := MkBar(pg);
  bar.Top := 10000;
  b := MkBtn(bar, _('Quét'), 'scan-search', bkLight, @CompScanClick);
  CAlgo := TTckCombo.Create(Self);
  CAlgo.Parent := bar;
  for a := Low(TCompactAlgo) to High(TCompactAlgo) do
    CAlgo.Items.Add(CompactAlgoName(a));
  CAlgo.ItemIndex := Ord(caXpress8K);
  CAlgo.Hint := _('Thuật toán nén');
  CAlgo.ShowHint := True;
  CAlgo.Hint := CAlgo.Hint + LineEnding + _('XPRESS 8K hợp đa số thư mục; LZX nén nhiều nhất nhưng chậm, hợp thư mục ít dùng.');
  CAlgo.SetBounds(bar.Tag, S(8), CAlgo.IdealWidth(S(260)), S(34));
  bar.Tag := CAlgo.Left + CAlgo.Width + S(6);
  BtnCompRun := MkBtn(bar, _('Nén thư mục'), 'shrink', bkPrimary, @CompRunClick);
  BtnCompRun.Upper := True;
  BtnCompRun.FitWidth;
  MkBtn(bar, _('Giải nén'), 'expand', bkLight, @CompUndoClick);
  BtnCompStop := MkBtn(bar, '', 'x', bkLight, @CompStopClick);
  BtnCompStop.IconOnly := True;
  BtnCompStop.Hint := _('Dừng');
  BtnCompStop.ShowHint := True;
  BtnCompStop.Enabled := False;
  MkBtn(bar, _('Thêm thư mục…'), 'folder-plus', bkLight, @CompAddClick);
  b := MkBtn(bar, '', 'folder-open', bkLight, @CompOpenClick);
  b.IconOnly := True;
  b.Hint := _('Mở thư mục đang chọn');
  b.ShowHint := True;
  LblComp := MkNote(pg, IfThen(WinLike, _('Nén thư mục bằng nén trong suốt của Windows (như lệnh compact /exe): tệp vẫn mở như thường, không mất gì.') + ' ' +
    _('Hợp với game, chương trình, SDK – thư mục ít ghi. Tệp ảnh, video, zip đã nén sẵn và tệp của chương trình đang chạy thì bỏ qua.'), _('Nén thư mục và Compact OS chỉ có trên Windows (ổ NTFS). Linux: hệ tệp Btrfs / ZFS có nén trong suốt (VD btrfs filesystem defragment -czstd). macOS: APFS tự quản lý.')));
  LblComp.Font.Color := ClrText;
  LblComp.BorderSpacing.Top := S(4);
  LblComp.Top := 20000;   // dưới thanh nút
  bot := TPanel.Create(Self);
  bot.Parent := pg;
  bot.Align := alClient;
  bot.BevelOuter := bvNone;
  bot.Color := clWhite;
  bot.BorderSpacing.Around := S(10);
  LvComp := MkList(bot, [_('Thư mục'), _('Đường dẫn'), _('Kích thước'), _('Trên ổ đĩa'), _('Đã nén'), _('Ghi chú')],
    [170, 330, 90, 90, 70, 300]);
  if not WinLike then
  begin
    BtnOsOn.Enabled := False;
    BtnOsOff.Enabled := False;
    BtnCompRun.Enabled := False;
    LblOs.Caption := _('Chỉ có trên Windows 10 trở lên.');
  end;

  // Thu gọn ổ ảo: .vhdx của WSL 2 / Docker Desktop chỉ phình ra – wsl --shutdown + diskpart compact vdisk (cách của Microsoft)
  pg := StoNav.AddPage(_('Thu gọn ổ ảo'), 'hard-drive');
  bar := MkBar(pg);
  MkBtn(bar, _('Quét'), 'scan-search', bkLight, @VdScanClick);
  BtnVdRun := MkBtn(bar, _('Thu gọn'), 'shrink', bkPrimary, @VdRunClick);
  BtnVdRun.Upper := True;
  BtnVdRun.FitWidth;
  b := MkBtn(bar, '', 'folder-open', bkLight, @VdOpenClick);
  b.IconOnly := True;
  b.Hint := _('Mở thư mục đang chọn');
  b.ShowHint := True;
  MkNote(pg, IfThen(WinLike, _('Ổ ảo .vhdx của WSL 2 / Docker Desktop không tự nhỏ lại khi xoá dữ liệu bên trong. Thu gọn: wsl --shutdown rồi diskpart compact vdisk – không xoá dữ liệu.') + ' ' +
    _('Cần quyền quản trị, thoát Docker Desktop; chạy "sudo fstrim -a" trong bản phân phối trước.'),
    _('Ổ ảo WSL / Docker Desktop chỉ có trên Windows. Linux / macOS: Docker Desktop › Settings › Resources › Disk image size, hoặc docker system prune.'))).Font.Color := ClrText;
  bot := TPanel.Create(Self);
  bot.Parent := pg;
  bot.Align := alClient;
  bot.BevelOuter := bvNone;
  bot.Color := clWhite;
  bot.BorderSpacing.Around := S(10);
  LvVd := MkList(bot, [_('Ổ ảo'), _('Đường dẫn'), _('Kích thước'), _('Ghi chú')], [220, 520, 110, 260]);
  if not WinLike then
    BtnVdRun.Enabled := False;

  BuildReadyPage(StoNav.AddPage(_('Sẵn sàng cập nhật'), 'rocket'));
  BuildForecastPage(StoNav.AddPage(_('Dự báo dung lượng'), 'trending-down'));
  BuildUsbPage(StoNav.AddPage(_('USB & thẻ nhớ'), 'usb'));
end;

procedure TMainForm.ShowVd;
var
  d: TVDisk;
  it: TListItem;
begin
  LvVd.Items.BeginUpdate;
  try
    LvVd.Items.Clear;
    for d in FVd do
    begin
      it := LvVd.Items.Add;
      it.Caption := d.Name;
      it.SubItems.Add(d.Path);
      it.SubItems.Add(HumanBytes(d.Bytes));
      if SameText(d.Path, FVdPath) and FVdOk then
        it.SubItems.Add(Format(_('đã thu gọn, lấy lại %s'), [HumanBytes(Max(Int64(0), FVdBefore - FVdAfter))]))
      else
        it.SubItems.Add('');
    end;
  finally
    LvVd.Items.EndUpdate;
  end;
  if Length(FVd) = 0 then
    SetStatus(_('Không thấy ổ ảo WSL 2 / Docker Desktop nào trên máy này.'));
end;

procedure TMainForm.VdScanClick(Sender: TObject);
const
  GB = Int64(1024) * 1024 * 1024;
begin
  if FDemo then
  begin
    SetLength(FVd, 3);
    FVd[0].Name := 'WSL · Ubuntu-24.04';   {noi18n}
    FVd[0].Path := 'C:\Users\an\AppData\Local\wsl\{8c1e5a0d}\ext4.vhdx';   {noi18n}
    FVd[0].Bytes := 38 * GB;
    FVd[1].Name := 'Docker Desktop';   {noi18n}
    FVd[1].Path := 'C:\Users\an\AppData\Local\Docker\wsl\disk\docker_data.vhdx';   {noi18n}
    FVd[1].Bytes := 61 * GB;
    FVd[2].Name := 'WSL · Debian';   {noi18n}
    FVd[2].Path := 'C:\Users\an\AppData\Local\Packages\TheDebianProject.DebianGNULinux_76v4gfsz19hv4\LocalState\ext4.vhdx';   {noi18n}
    FVd[2].Bytes := 9 * GB;
  end
  else
    FVd := VDiskList;
  ShowVd;
end;

procedure TMainForm.VdOpenClick(Sender: TObject);
begin
  if (LvVd.Selected <> nil) and (ListRow(LvVd.Selected) <= High(FVd)) then
    OpenDocument(ExtractFileDir(FVd[ListRow(LvVd.Selected)].Path));
end;

procedure TMainForm.BgVd;
begin
  FVdOk := VDiskCompact(FVdPath, FVdBefore, FVdAfter, FVdLog);
end;

procedure TMainForm.VdRunClick(Sender: TObject);
var
  k: Integer;
  bl: string;
begin
  if (LvVd.Selected = nil) or (ListRow(LvVd.Selected) > High(FVd)) then
  begin
    SetStatus(_('Chọn một ổ ảo trong danh sách trước (bấm Quét nếu danh sách trống).'));
    Exit;
  end;
  k := ListRow(LvVd.Selected);
  if not FDemo and not IsElevated then
  begin
    AskAdmin(_('Thu gọn ổ ảo (diskpart) cần quyền quản trị.'));
    Exit;
  end;
  bl := VDiskBlockers;
  if bl <> '' then
  begin
    SetStatus(Format(_('Thoát %s trước (chuột phải biểu tượng ở khay hệ thống › Quit) rồi thử lại.'), [bl]));
    Exit;
  end;
  if not AskConfirm(Self, _('Thu gọn ổ ảo'), Format(_('Thu gọn %s (%s)?'), [FVd[k].Name, HumanBytes(FVd[k].Bytes)]) +
    LineEnding + LineEnding + _('tCleanKit sẽ tắt WSL (wsl --shutdown – mọi bản phân phối, cửa sổ WSL đang mở đều đóng) rồi chạy diskpart compact vdisk.') + ' ' +
    _('Không xoá dữ liệu; mất vài phút đến vài chục phút – đừng mở lại WSL / Docker cho tới khi xong.'), _('Thu gọn'), 'shrink') then
    Exit;
  if FDemo then
  begin
    SetStatus(_('Bản mẫu: không chạy thật.'));
    Exit;
  end;
  FVdPath := FVd[k].Path;
  StartBg(@BgVd, BG_VDISK, Format(_('Đang thu gọn %s… (đừng mở WSL / Docker cho tới khi xong)'), [FVd[k].Name]));
end;


{ Windows, hoặc bản mẫu (ảnh chụp giao diện dựng trên Linux trông như bản Windows) }
function TMainForm.WinLike: Boolean;
begin
  {$IFDEF WINDOWS}
  Result := True;
  {$ELSE}
  Result := FDemo;
  {$ENDIF}
end;

procedure TMainForm.OsBoxResize(Sender: TObject);
begin
  BtnOsOff.Left := TPanel(Sender).Width - BtnOsOff.Width - S(14);
  BtnOsOn.Left := BtnOsOff.Left - BtnOsOn.Width - S(6);
  LblOs.Width := Max(S(200), BtnOsOn.Left - S(30));
end;

procedure TMainForm.OnBgProg(const Cur: string; Done, Total: Int64);
begin
  if (FBgR <> nil) and (TThread.CurrentThread = FBgR) then
    Exit;
  FProgLock.Enter;
  try
    FProgCur := Cur;
    FProgDone := Done;
    FProgTotal := Total;
  finally
    FProgLock.Leave;
  end;
end;

procedure TMainForm.BgRelScan;
begin
  FReloc := RelocScan;
end;

procedure TMainForm.RelScanClick(Sender: TObject);
begin
  StartBg(@BgRelScan, BG_RELSCAN, _('Đang đo dữ liệu ứng dụng…'));
end;

procedure TMainForm.ShowReloc;
var
  k: Integer;
  r: TRelocState;
  it: TListItem;
  tot: Int64;
begin
  tot := 0;
  LvReloc.Items.BeginUpdate;
  try
    LvReloc.Items.Clear;
    for r in FReloc do
    begin
      it := LvReloc.Items.Add;
      it.Caption := r.Item.App;
      it.SubItems.Add(r.Item.Desc);
      it.SubItems.Add(HumanBytes(r.Bytes));
      if r.Linked then
        it.SubItems.Add(_('đã chuyển →') + ' ' + r.Target)
      else
        it.SubItems.Add(r.Dir + IfThen(r.Running <> '', '  ·  ' + Format(_('đóng %s trước'), [r.Running]), ''));
      it.SubItems.Add(IfThen(r.Item.Official <> '', r.Item.Official, '–'));
      if not r.Linked then
        Inc(tot, r.Bytes);
    end;
  finally
    LvReloc.Items.EndUpdate;
  end;
  if FRelWant <> '' then
  begin
    for k := 0 to High(FReloc) do
      if FReloc[k].Item.Id = FRelWant then
      begin
        if ListItemOfRow(LvReloc, k) <> nil then
        begin
          ListItemOfRow(LvReloc, k).Selected := True;
          ListItemOfRow(LvReloc, k).MakeVisible(False);
        end;
      end;
    FRelWant := '';
  end;
  if Pages.ActivePage <> TsStorage then
    // bản mẫu / quét ngầm: không ghi đè dòng trạng thái của thẻ khác
  else if Length(FReloc) = 0 then
    SetStatus(_('Không thấy dữ liệu ứng dụng nào trong danh mục trên máy này.'))
  else
    SetStatus(Format(_('%d mục, %s còn ở ổ gốc. Chọn một dòng rồi bấm Chuyển sang ổ khác.'), [Length(FReloc), HumanBytes(tot)]));
end;

function TMainForm.SelReloc: Integer;
begin
  Result := -1;
  if (LvReloc.Selected <> nil) and (ListRow(LvReloc.Selected) <= High(FReloc)) then
    Result := ListRow(LvReloc.Selected);
end;

procedure TMainForm.RelOpenClick(Sender: TObject);
var
  k: Integer;
begin
  k := SelReloc;
  if k >= 0 then
    OpenDocument(IfThen(FReloc[k].Linked and (FReloc[k].Target <> ''), FReloc[k].Target, FReloc[k].Dir));
end;

procedure TMainForm.RelMoveClick(Sender: TObject);
var
  d: TSelectDirectoryDialog;
  k: Integer;
  r: TRelocState;
  msg: string;
begin
  k := SelReloc;
  if k < 0 then
  begin
    SetStatus(_('Bấm Quét, chọn một dòng ở bảng rồi bấm lại.'));
    Exit;
  end;
  r := FReloc[k];
  if r.Linked then
  begin
    SetStatus(Format(_('Thư mục này đã được chuyển sang %s'), [r.Target]));
    Exit;
  end;
  d := TSelectDirectoryDialog.Create(Self);
  try
    d.Title := _('Chọn thư mục ở ổ khác (VD D:\AppData)');
    if not d.Execute then
      Exit;
    FMoveSrc := r.Dir;
    FMoveDst := RelocDest(r.Item, r.Dir, d.FileName);
  finally
    d.Free;
  end;
  msg := Format(_('Chuyển %s (%s) sang %s?'), [FMoveSrc, HumanBytes(r.Bytes), FMoveDst]) + LineEnding + LineEnding +
    _('Cách làm: chép sang ổ mới → so số tệp & dung lượng → tạo liên kết thư mục ở chỗ cũ → xoá bản cũ. Lỗi ở bước nào thì trả lại như cũ.');
  if r.Item.Official <> '' then
    msg := msg + LineEnding + LineEnding + Format(_('Ứng dụng này có cách chính thức: %s. Nếu bạn quen dùng thì nên chọn cách đó.'),
      [r.Item.Official]);
  if not AskConfirm(Self, _('Chuyển sang ổ khác'), msg, _('Chuyển'), 'arrow-right-left') then
    Exit;
  FRelProcs := r.Item.Procs;
  FRelApp := r.Item.App;
  StartBg(@BgRelMove, BG_RELMOVE, Format(_('Đang chuyển %s… (đừng mở ứng dụng này)'), [r.Item.App]));
end;

procedure TMainForm.RelBackClick(Sender: TObject);
var
  k: Integer;
begin
  k := SelReloc;
  if (k < 0) or not FReloc[k].Linked then
  begin
    SetStatus(_('Chọn dòng đã chuyển sang ổ khác rồi bấm lại.'));
    Exit;
  end;
  FMoveSrc := FReloc[k].Dir;
  if not AskConfirm(Self, _('Đưa về chỗ cũ'), Format(_('Chép dữ liệu từ %s về %s rồi bỏ liên kết?'),
    [FReloc[k].Target, FMoveSrc]), _('Đưa về'), 'undo-2') then
    Exit;
  FRelProcs := FReloc[k].Item.Procs;
  FRelApp := FReloc[k].Item.App;
  StartBg(@BgRelBack, BG_RELBACK, Format(_('Đang đưa %s về chỗ cũ…'), [FRelApp]));
end;

procedure TMainForm.BgRelMove;
begin
  FMoveOk := RelocMove(FMoveSrc, FMoveDst, FRelProcs, FRelApp, 'moves.tsv', @OnBgProg, FMoveErr);   {noi18n}
  FReloc := RelocScan;
end;

procedure TMainForm.BgRelBack;
begin
  FMoveOk := RelocBack(FMoveSrc, FRelProcs, FRelApp, 'moves.tsv', @OnBgProg, FMoveErr);   {noi18n}
  FReloc := RelocScan;
end;

{ Nén }

procedure TMainForm.BgCompScan;
var
  pl: TCompactPlaces;
  i, n: Integer;
begin
  FOsState := CompactOsState;
  pl := CompactPlaces;
  SetLength(FComp, Length(pl) + Length(FCompExtra));
  n := 0;
  for i := 0 to High(pl) do
  begin
    FComp[n].Name := pl[i].Name;
    FComp[n].Dir := pl[i].Dir;
    FComp[n].Admin := pl[i].Admin;
    Inc(n);
  end;
  for i := 0 to High(FCompExtra) do
  begin
    FComp[n].Name := ExtractFileName(FCompExtra[i]);
    FComp[n].Dir := FCompExtra[i];
    FComp[n].Admin := False;
    Inc(n);
  end;
  for i := 0 to High(FComp) do
  begin
    if FCancelComp then
      Break;
    FComp[i].St := CompactMeasure(FComp[i].Dir, @FCancelComp);
    FComp[i].Measured := not FComp[i].St.Cancelled;
  end;
end;

procedure TMainForm.CompScanClick(Sender: TObject);
begin
  FCancelComp := False;
  if StartBg(@BgCompScan, BG_COMPSCAN, _('Đang đo các thư mục (có thể mất vài phút với thư mục game lớn)…')) then
    BtnCompStop.Enabled := True;
end;

procedure TMainForm.ShowComp;
var
  i: Integer;
  it: TListItem;
  note: string;
begin
  if WinLike then
  begin
  case FOsState of
    1: LblOs.Caption := _('Đang bật – các tệp của Windows đã được nén. Tắt nếu máy yếu và ổ còn rộng (Windows giải nén lại, cần thêm khoảng 2 GB).');
    0: LblOs.Caption := _('Đang tắt. Bật để nén các tệp của Windows bằng tính năng có sẵn – thường lấy lại khoảng 2 GB, máy hơi tốn CPU khi đọc tệp. Cần quyền quản trị, mất 10–30 phút.');
  else
    LblOs.Caption := _('Không rõ trạng thái (cần Windows 10 trở lên).');
  end;
  BtnOsOn.Enabled := FOsState = 0;
  BtnOsOff.Enabled := FOsState = 1;
  end;
  LvComp.Items.BeginUpdate;
  try
    LvComp.Items.Clear;
    for i := 0 to High(FComp) do
    begin
      it := LvComp.Items.Add;
      it.Caption := FComp[i].Name;
      it.SubItems.Add(FComp[i].Dir);
      if FComp[i].Measured then
      begin
        it.SubItems.Add(HumanBytes(FComp[i].St.Size));
        it.SubItems.Add(HumanBytes(FComp[i].St.OnDisk));
        if FComp[i].St.Files > 0 then
          it.SubItems.Add(IntToStr(Round(FComp[i].St.Already * 100 / FComp[i].St.Files)) + '%')
        else
          it.SubItems.Add('–');
      end
      else
      begin
        it.SubItems.Add('–');
        it.SubItems.Add('–');
        it.SubItems.Add('–');
      end;
      note := IfThen(FDemo, '', CompactRefuse(FComp[i].Dir));
      if (note = '') and FComp[i].Admin and (FDemo or not IsElevated) then
        note := _('cần chạy tCleanKit với quyền quản trị');
      it.SubItems.Add(note);
    end;
  finally
    LvComp.Items.EndUpdate;
  end;
end;

function TMainForm.SelComp: Integer;
begin
  Result := -1;
  if (LvComp.Selected <> nil) and (ListRow(LvComp.Selected) <= High(FComp)) then
    Result := ListRow(LvComp.Selected);
end;

procedure TMainForm.CompAddClick(Sender: TObject);
var
  d: TSelectDirectoryDialog;
  why: string;
begin
  d := TSelectDirectoryDialog.Create(Self);
  try
    d.Title := _('Chọn thư mục cần nén');
    if not d.Execute then
      Exit;
    why := CompactRefuse(d.FileName);
    if why <> '' then
    begin
      SetStatus(why);
      Exit;
    end;
    SetLength(FCompExtra, Length(FCompExtra) + 1);
    FCompExtra[High(FCompExtra)] := ExcludeTrailingPathDelimiter(d.FileName);
  finally
    d.Free;
  end;
  CompScanClick(nil);
end;

procedure TMainForm.CompOpenClick(Sender: TObject);
var
  k: Integer;
begin
  k := SelComp;
  if k >= 0 then
    OpenDocument(FComp[k].Dir);
end;

procedure TMainForm.CompRunClick(Sender: TObject);
var
  k: Integer;
  why: string;
begin
  k := SelComp;
  if k < 0 then
  begin
    SetStatus(_('Bấm Quét, chọn một thư mục ở bảng (hoặc Thêm thư mục…) rồi bấm lại.'));
    Exit;
  end;
  why := CompactRefuse(FComp[k].Dir);
  if why <> '' then
  begin
    SetStatus(why);
    Exit;
  end;
  FCompAlgo := TCompactAlgo(EnsureRange(CAlgo.ItemIndex, 0, Ord(High(TCompactAlgo))));
  if not AskConfirm(Self, _('Nén thư mục'), Format(_('Nén %s bằng %s?'), [FComp[k].Dir, CompactAlgoName(FCompAlgo)]) +
    LineEnding + LineEnding +
    _('Tệp vẫn mở như thường, không mất gì; đọc tệp tốn thêm chút CPU. Tệp được ghi lại sau này sẽ tự bỏ nén. Muốn trả lại như cũ: chọn thư mục và bấm Giải nén.') +
    IfThen(FComp[k].Admin and not IsElevated, LineEnding + LineEnding +
    _('Thư mục này cần quyền quản trị – bấm Chạy quyền quản trị trên thanh đầu trước, nếu không nhiều tệp sẽ bị bỏ qua.'), ''),
    _('Nén'), 'shrink') then
    Exit;
  FCompDir := FComp[k].Dir;
  FCompUndo := False;
  FCancelComp := False;
  if StartBg(@BgComp, BG_COMP, Format(_('Đang nén %s…'), [FCompDir])) then
    BtnCompStop.Enabled := True;
end;

procedure TMainForm.CompUndoClick(Sender: TObject);
var
  k: Integer;
begin
  k := SelComp;
  if k < 0 then
  begin
    SetStatus(_('Chọn một thư mục ở bảng rồi bấm lại.'));
    Exit;
  end;
  if not AskConfirm(Self, _('Giải nén thư mục'), Format(_('Giải nén các tệp đã nén trong %s? Ổ đĩa cần thêm chỗ bằng phần đã tiết kiệm.'),
    [FComp[k].Dir]), _('Giải nén'), 'expand') then
    Exit;
  FCompDir := FComp[k].Dir;
  FCompUndo := True;
  FCancelComp := False;
  if StartBg(@BgComp, BG_COMP, Format(_('Đang giải nén %s…'), [FCompDir])) then
    BtnCompStop.Enabled := True;
end;

procedure TMainForm.CompStopClick(Sender: TObject);
begin
  FCancelComp := True;
  SetStatus(_('Đang dừng…'));
end;

procedure TMainForm.BgComp;
var
  i: Integer;
begin
  if FCompUndo then
    FCompRes := UncompactDir(FCompDir, @OnBgProg, @FCancelComp)
  else
    FCompRes := CompactDir(FCompDir, FCompAlgo, @OnBgProg, @FCancelComp);
  for i := 0 to High(FComp) do
    if FComp[i].Dir = FCompDir then
    begin
      FComp[i].St := CompactMeasure(FCompDir, nil);
      FComp[i].Measured := True;
    end;
end;

procedure TMainForm.OsOnClick(Sender: TObject);
begin
  if not IsElevated then
  begin
    AskAdmin(_('Bật / tắt nén hệ điều hành cần quyền quản trị.'));
    Exit;
  end;
  if not AskConfirm(Self, _('Bật nén hệ điều hành'), _('Windows sẽ nén các tệp hệ thống (compact /CompactOS:always). Mất 10–30 phút, đừng tắt máy. Tắt lại được bất cứ lúc nào.'),
    _('Bật'), 'shrink') then
    Exit;
  FOsEnable := True;
  StartBg(@BgOs, BG_COMPOS, _('Windows đang nén tệp hệ thống… (10–30 phút, đừng tắt máy)'));
end;

procedure TMainForm.OsOffClick(Sender: TObject);
begin
  if not IsElevated then
  begin
    AskAdmin(_('Bật / tắt nén hệ điều hành cần quyền quản trị.'));
    Exit;
  end;
  if not AskConfirm(Self, _('Tắt nén hệ điều hành'), _('Windows sẽ giải nén các tệp hệ thống (compact /CompactOS:never), ổ C cần thêm khoảng 2 GB trống. Mất 10–30 phút.'),
    _('Tắt'), 'expand') then
    Exit;
  FOsEnable := False;
  StartBg(@BgOs, BG_COMPOS, _('Windows đang giải nén tệp hệ thống… (10–30 phút, đừng tắt máy)'));
end;

procedure TMainForm.BgOs;
begin
  FOsOk := CompactOsSet(FOsEnable, FOsOut);
  FOsState := CompactOsState;
end;

{ ---------- Zalo ---------- }

procedure TMainForm.BgZalo;
begin
  FZalo := ZaloScan;
end;

{ "E:" của đường dẫn Windows (cả khi chạy bản mẫu trên Linux) }
function DriveOfPath(const P: string): string;
begin
  if (Length(P) >= 2) and (P[2] = ':') then
    Result := UpperCase(Copy(P, 1, 2))
  else
    Result := ExtractFileDrive(P);
end;

{ " (C: 584 MB · E: 11.7 GB)" – chỉ khi dữ liệu ở từ 2 ổ }
function TMainForm.ZaloByDrive: string;
var
  p: TZaloPlace;
  d: TStringList;
  k, i: Integer;
  dr: string;
begin
  Result := '';
  d := TStringList.Create;
  try
    for p in FZalo.Places do
    begin
      dr := DriveOfPath(IfThen(p.IsJunction and (p.Target <> ''), p.Target, p.Dir));
      if dr = '' then
        dr := '/';
      k := d.IndexOf(dr);
      if k < 0 then
        k := d.AddObject(dr, TObject(PtrInt(0)));
      d.Objects[k] := TObject(PtrInt(d.Objects[k]) + PtrInt(p.Bytes div 1024));
    end;
    if d.Count < 2 then
      Exit;
    for i := 0 to d.Count - 1 do
      Result := Result + IfThen(i > 0, ' · ', '') + d[i] + ' ' + HumanBytes(Int64(PtrInt(d.Objects[i])) * 1024);
    Result := ' (' + Result + ')';
  finally
    d.Free;
  end;
end;

procedure TMainForm.ZaloAddDirClick(Sender: TObject);
var
  dlg: TSelectDirectoryDialog;
begin
  dlg := TSelectDirectoryDialog.Create(Self);
  try
    dlg.Title := _('Chọn thư mục Zalo (VD E:\ZaloData hoặc thư mục lưu tệp tải về)');
    if not dlg.Execute then
      Exit;
    if Store.Settings.ZaloDirs.IndexOf(dlg.FileName) < 0 then
      Store.Settings.ZaloDirs.Add(dlg.FileName);
  finally
    dlg.Free;
  end;
  if not FDemo then
    Store.Save;
  ZaloResetCache;
  ZaloScanClick(nil);
end;

procedure TMainForm.ZaloDelDirClick(Sender: TObject);
var
  k, j: Integer;
begin
  k := -1;
  if LvZPlaces.Selected <> nil then
    k := ListRow(LvZPlaces.Selected);
  if (k < 0) or (k > High(FZalo.Places)) or (FZalo.Places[k].Kind <> 'extra') then   {noi18n}
  begin
    SetStatus(_('Chọn một thư mục bạn đã thêm (ở bảng trên) rồi bấm lại.'));
    Exit;
  end;
  for j := Store.Settings.ZaloDirs.Count - 1 downto 0 do
    if SameText(ExcludeTrailingPathDelimiter(Store.Settings.ZaloDirs[j]), FZalo.Places[k].Dir) then
      Store.Settings.ZaloDirs.Delete(j);
  if not FDemo then
    Store.Save;
  ZaloResetCache;
  ZaloScanClick(nil);
end;

{ tài khoản lâu không dùng: dữ liệu vẫn chiếm chỗ – gợi ý cách gỡ đúng (trong Zalo), tCleanKit không xoá tin nhắn }
function TMainForm.ZaloIdleNote: string;
var
  a: TZaloAccount;
  n: Integer;
  b: Int64;
begin
  Result := '';
  n := 0;
  b := 0;
  for a in FZalo.Accounts do
    if (a.Changed > 0) and (Date - a.Changed >= 90) then
    begin
      Inc(n);
      Inc(b, a.Bytes);
    end;
  if n > 0 then
    Result := Format(_('%d tài khoản lâu không dùng (%s) – xoá trong Zalo (Quản lý dữ liệu, hoặc đăng xuất & xoá dữ liệu); tCleanKit không xoá tin nhắn.'),
      [n, HumanBytes(b)]) + ' ';
end;

procedure TMainForm.ShowZalo;
var
  p: TZaloPlace;
  a: TZaloAccount;
  it: TListItem;
begin
  LvZPlaces.Items.BeginUpdate;
  LvZPlaces.Items.Clear;
  for p in FZalo.Places do
  begin
    it := LvZPlaces.Items.Add;
    it.Caption := ZaloPlaceName(p.Kind);
    it.SubItems.Add(HumanBytes(p.Bytes));
    it.SubItems.Add(IntToStr(p.Files));
    it.SubItems.Add(p.Dir);
    if p.IsJunction then
      it.SubItems.Add(_('đã chuyển →') + ' ' + p.Target)
    else if p.Kind = 'storage' then   {noi18n}
      it.SubItems.Add(Format(_('ổ %s – Zalo › Quản lý dữ liệu › Vị trí lưu trữ'), [DriveOfPath(p.Dir)]))
    else if p.Kind = 'download' then   {noi18n}
      it.SubItems.Add(Format(_('ổ %s – Zalo › Cài đặt › Lưu tệp tải về'), [DriveOfPath(p.Dir)]))
    else if p.Kind = 'extra' then   {noi18n}
      it.SubItems.Add(Format(_('ổ %s – bạn thêm'), [DriveOfPath(p.Dir)]))
    else
      it.SubItems.Add(Format(_('ổ %s (mặc định)'), [DriveOfPath(p.Dir)]));
    if p.Kind = 'extra' then   {noi18n}
      it.Data := Pointer(1);   // dữ liệu cá nhân – xanh lá
  end;
  LvZPlaces.Items.EndUpdate;
  LvZAcc.Items.BeginUpdate;
  LvZAcc.Items.Clear;
  for a in FZalo.Accounts do
  begin
    it := LvZAcc.Items.Add;
    it.Caption := ZaloAccountLabel(a.Id);
    if Store.ZaloName(a.Id) <> '' then
      it.Data := Pointer(1);
    it.SubItems.Add(a.Id);
    it.SubItems.Add(HumanBytes(a.Bytes));
    it.SubItems.Add(IntToStr(a.Files));
    it.SubItems.Add(FormatDateTime('dd/mm/yyyy hh:nn', a.Changed));
    it.SubItems.Add(ZaloLastUse(a.Changed));
    it.SubItems.Add(string.Join('  ·  ', a.Dirs));
  end;
  LvZAcc.Items.EndUpdate;
  if not FZalo.Installed then
    LblZalo.Caption := _('Không thấy Zalo PC trên máy này.')
  else
    LblZalo.Caption := Format(_('Zalo PC dùng %s%s · %d tài khoản đã đăng nhập trên máy%s.'),
      [HumanBytes(FZalo.Total), ZaloByDrive, Length(FZalo.Accounts), IfThen(FZalo.Running, ' · ' + _('Zalo đang mở'), '')]) + ' ' +
      ZaloIdleNote;
end;

procedure TMainForm.ZaloScanClick(Sender: TObject);
begin
  StartBg(@BgZalo, BG_ZALO, _('Đang đọc dữ liệu Zalo…'));
end;

procedure TMainForm.ZaloOpenClick(Sender: TObject);
begin
  if LvZAcc.Selected <> nil then
  begin
    if ListRow(LvZAcc.Selected) <= High(FZalo.Accounts) then
      OpenDocument(FZalo.Accounts[ListRow(LvZAcc.Selected)].Dir);
  end
  else if LvZPlaces.Selected <> nil then
    OpenDocument(LvZPlaces.Selected.SubItems[2]);
end;

procedure TMainForm.BgZaloMove;
begin
  FMoveOk := ZaloMove(FMoveSrc, FMoveDst, nil, FMoveErr);
  FZalo := ZaloScan;   // quét lại ngay trong luồng nền (dữ liệu Zalo hàng chục GB – không treo cửa sổ)
end;

procedure TMainForm.BgZaloBack;
begin
  FMoveOk := ZaloUnmove(FMoveSrc, nil, FMoveErr);
  FZalo := ZaloScan;
end;

procedure TMainForm.ZaloMoveClick(Sender: TObject);
var
  d: TSelectDirectoryDialog;
  k: Integer;
begin
  {$IFNDEF WINDOWS}
  SetStatus(_('Chuyển dữ liệu Zalo hiện chỉ hỗ trợ Windows.'));
  Exit;
  {$ENDIF}
  k := -1;
  if LvZPlaces.Selected <> nil then
    k := ListRow(LvZPlaces.Selected);
  if (k < 0) or (k > High(FZalo.Places)) then
  begin
    SetStatus(_('Chọn một dòng ở bảng trên (VD Dữ liệu Zalo) rồi bấm lại.'));
    Exit;
  end;
  d := TSelectDirectoryDialog.Create(Self);
  try
    d.Title := _('Chọn thư mục ở ổ khác (VD D:\ZaloData)');
    if not d.Execute then
      Exit;
    FMoveSrc := FZalo.Places[k].Dir;
    FMoveDst := d.FileName;
  finally
    d.Free;
  end;
  if not AskConfirm(Self, _('Chuyển dữ liệu Zalo'), Format(_('Chuyển %s (%s) sang %s?'), [FMoveSrc,
    HumanBytes(FZalo.Places[k].Bytes), FMoveDst]) + LineEnding + LineEnding +
    _('Cách làm: chép sang ổ mới → so số tệp & dung lượng → tạo liên kết thư mục (junction) ở chỗ cũ → xoá bản cũ.') + ' ' +
    _('Zalo vẫn chạy như thường, tin nhắn & ảnh không mất. Hãy thoát hẳn Zalo trước khi chuyển.'),
    _('Chuyển'), 'arrow-right-left') then
    Exit;
  StartBg(@BgZaloMove, BG_MOVE, _('Đang chuyển dữ liệu Zalo… (đừng mở Zalo)'));
end;

procedure TMainForm.ZaloBackClick(Sender: TObject);
var
  k: Integer;
begin
  k := -1;
  if LvZPlaces.Selected <> nil then
    k := ListRow(LvZPlaces.Selected);
  if (k < 0) or (k > High(FZalo.Places)) or not FZalo.Places[k].IsJunction then
  begin
    SetStatus(_('Chọn dòng đã chuyển sang ổ khác rồi bấm lại.'));
    Exit;
  end;
  FMoveSrc := FZalo.Places[k].Dir;
  if not AskConfirm(Self, _('Đưa dữ liệu Zalo về chỗ cũ'), Format(_('Chép dữ liệu từ %s về %s rồi bỏ liên kết?'),
    [FZalo.Places[k].Target, FMoveSrc]), _('Đưa về'), 'undo-2') then
    Exit;
  StartBg(@BgZaloBack, BG_BACK, _('Đang đưa dữ liệu Zalo về chỗ cũ…'));
end;

procedure TMainForm.ZaloNameClick(Sender: TObject);
var
  k: Integer;
  v: string;
begin
  if (LvZAcc.Selected = nil) or (ListRow(LvZAcc.Selected) > High(FZalo.Accounts)) then
  begin
    SetStatus(_('Chọn một tài khoản ở bảng dưới rồi bấm lại.'));
    Exit;
  end;
  k := ListRow(LvZAcc.Selected);
  v := Store.ZaloName(FZalo.Accounts[k].Id);
  if not AskText(Self, _('Đặt tên gợi nhớ'), _('Tên dễ nhớ cho tài khoản Zalo này (VD Zalo công ty, Zalo cá nhân). Chỉ lưu trên máy này.'),
    v, True) then
    Exit;
  Store.Settings.ZaloNames.Values[FZalo.Accounts[k].Id] := v;
  if not FDemo then
    Store.Save;
  ShowZalo;
end;

procedure TMainForm.ZaloCleanClick(Sender: TObject);
begin
  Pages.ActivePage := TsRules;
  EFilter.Text := 'Zalo';   {noi18n}
  RefreshRules;
  if not FScanned then
    SetStatus(_('Bấm Quét để xem bộ đệm Zalo, rồi tích mục cần dọn.'));
end;

{ ---------- Phần mềm ---------- }

procedure TMainForm.BgSoft;
begin
  FSoftErr := '';
  if not ListOutdated(FSoft, FSoftErr) then
    FSoft := nil;
end;

procedure TMainForm.BgSoftUp;
var
  id, o: string;
begin
  FSoftOut := '';
  for id in FSoftIds.Split([#10]) do
    if id <> '' then
    begin
      if UpgradeOne(id, o) then
        FSoftOut := FSoftOut + id + ': OK' + LineEnding   {noi18n}
      else
        FSoftOut := FSoftOut + id + ': ' + Copy(Trim(o), 1, 200) + LineEnding;
    end;
end;

procedure TMainForm.ShowSoft;
var
  it: TListItem;
  o: TOutdated;
begin
  LvSoft.Items.BeginUpdate;
  LvSoft.Items.Clear;
  for o in FSoft do
  begin
    it := LvSoft.Items.Add;
    it.Caption := o.Name;
    it.SubItems.Add(o.Id);
    it.SubItems.Add(o.Current);
    it.SubItems.Add(o.Available);
    it.SubItems.Add(o.Source);
    it.Checked := True;
  end;
  LvSoft.Items.EndUpdate;
  if FSoftErr <> '' then
    LblSoft.Caption := FSoftErr
  else if Length(FSoft) = 0 then
    LblSoft.Caption := _('Mọi phần mềm đã là bản mới nhất.')
  else
    LblSoft.Caption := Format(_('%d phần mềm có bản mới. Tích mục cần cập nhật rồi bấm Cập nhật mục đã tích.'),
      [Length(FSoft)]);
end;

procedure TMainForm.SoftCheckClick(Sender: TObject);
begin
  if FDemo then
  begin
    SetLength(FSoft, 3);
    FSoft[0].Name := 'Mozilla Firefox';  FSoft[0].Id := 'Mozilla.Firefox';  {noi18n}
    FSoft[0].Current := '133.0'; FSoft[0].Available := '134.0.1'; FSoft[0].Source := 'winget';  {noi18n}
    FSoft[1].Name := '7-Zip'; FSoft[1].Id := '7zip.7zip'; FSoft[1].Current := '23.01';  {noi18n}
    FSoft[1].Available := '24.09'; FSoft[1].Source := 'winget';  {noi18n}
    FSoft[2].Name := 'Notepad++'; FSoft[2].Id := 'Notepad++.Notepad++'; FSoft[2].Current := '8.6.9';  {noi18n}
    FSoft[2].Available := '8.7.4'; FSoft[2].Source := 'winget';  {noi18n}
    FSoftErr := '';
    ShowSoft;
    Exit;
  end;
  StartBg(@BgSoft, BG_SOFT, _('Đang hỏi trình quản lý gói…'));
end;

procedure TMainForm.SoftUpClick(Sender: TObject);
var
  i: Integer;
begin
  FSoftIds := '';
  for i := 0 to LvSoft.Items.Count - 1 do
    if LvSoft.Items[i].Checked then
      FSoftIds := FSoftIds + LvSoft.Items[i].SubItems[0] + #10;
  if FSoftIds = '' then
  begin
    SetStatus(_('Chưa tích phần mềm nào.'));
    Exit;
  end;
  if FDemo then
    Exit;
  StartBg(@BgSoftUp, BG_SOFTUP, _('Đang cập nhật phần mềm… (có thể mất vài phút)'));
end;

{ ---------- Lịch sử ---------- }

procedure TMainForm.RefreshHistory;
var
  i: Integer;
  r: TRunInfo;
  it: TListItem;
begin
  LvRuns.Items.BeginUpdate;
  try
    LvRuns.Items.Clear;
    for i := High(Store.Runs) downto 0 do
    begin
      r := Store.Runs[i];
      it := LvRuns.Items.Add;
      it.Caption := FormatDateTime('dd/mm/yyyy hh:nn', r.At);
      it.SubItems.Add(RunSourceName(r));
      it.SubItems.Add(HumanBytes(r.Bytes));
      it.SubItems.Add(HumanBytes(r.Freed));
      it.SubItems.Add(IfThen(r.Undone or r.Purged, '–', HumanBytes(r.Quarantined)));
      it.SubItems.Add(IntToStr(r.Files));
      it.SubItems.Add(IntToStr(r.Failed));
      it.SubItems.Add(RunStatusName(r));
      it.SubItems.Add(r.Id);
    end;
  finally
    LvRuns.Items.EndUpdate;
  end;
  LblHist.Caption := Format(_('Tổng đã giải phóng: %s · đang cách ly %s (tự xả sau %d ngày). Hoàn tác trả tệp đang cách ly về đúng chỗ cũ.'),
    [HumanBytes(TotalFreed), HumanBytes(QuarantineBytes), Store.Settings.QuarantineDays]);
end;

function TMainForm.SelRun: Integer;
begin
  Result := -1;
  if LvRuns.Selected <> nil then
    Result := Store.RunIndex(LvRuns.Selected.SubItems[7]);
end;

procedure TMainForm.RunSelect(Sender: TObject; Item: TListItem; Selected: Boolean);
var
  k: Integer;
  sl: TStringList;
  f: TextFile;
  ln: string;
begin
  if not Selected then
    Exit;
  k := SelRun;
  MLog.Lines.Clear;
  if (k < 0) or not FileExists(Store.Runs[k].Log) then
    Exit;
  // chỉ đọc 500 dòng đầu – nhật ký lần dọn node_modules có thể hàng chục MB
  sl := TStringList.Create;
  try
    AssignFile(f, Store.Runs[k].Log);
    {$I-}
    Reset(f);
    {$I+}
    if IOResult = 0 then
    begin
      while not EOF(f) and (sl.Count < 500) do
      begin
        ReadLn(f, ln);
        sl.Add(ln);
      end;
      if not EOF(f) then
        sl.Add('…');
      CloseFile(f);
    end;
    MLog.Lines.Assign(sl);
  finally
    sl.Free;
  end;
end;

procedure TMainForm.UndoClick(Sender: TObject);
var
  k: Integer;
begin
  k := SelRun;
  if k < 0 then
  begin
    SetStatus(_('Chọn một lần dọn trong danh sách.'));
    Exit;
  end;
  if Store.Runs[k].Undone or Store.Runs[k].Purged or (Store.Runs[k].Quarantined <= 0) then
  begin
    SetStatus(_('Lần dọn này không có tệp nào đang cách ly (tệp xoá hẳn / lệnh dọn không hoàn tác được).'));
    Exit;
  end;
  if not AskConfirm(Self, _('Hoàn tác'), Format(_('Trả %s đang cách ly của lần dọn %s về chỗ cũ?'),
    [HumanBytes(Store.Runs[k].Quarantined), FormatDateTime('dd/mm/yyyy hh:nn', Store.Runs[k].At)]), _('Hoàn tác'),
    'undo-2') then
    Exit;
  FQRun := Store.Runs[k].Id;
  FQStage := False;
  StartBg(@BgUndo, BG_UNDO, _('Đang trả tệp về chỗ cũ…'));
end;

procedure TMainForm.PurgeClick(Sender: TObject);
var
  k: Integer;
begin
  k := SelRun;
  if k < 0 then
    Exit;
  if not AskConfirm(Self, _('Xả cách ly'), Format(_('Xoá hẳn các tệp đang cách ly của lần dọn %s? Sau đó không hoàn tác được nữa.'),
    [FormatDateTime('dd/mm/yyyy hh:nn', Store.Runs[k].At)]), _('Xả cách ly'), 'trash-2', True) then
    Exit;
  FQRun := Store.Runs[k].Id;
  FQSilent := False;
  StartBg(@BgPurge, BG_PURGE, _('Đang xả cách ly…'));
end;

procedure TMainForm.PurgeOldClick(Sender: TObject);
begin
  FQRun := '';
  FQSilent := False;
  StartBg(@BgPurge, BG_PURGE, _('Đang xả cách ly quá hạn…'));
end;

procedure TMainForm.OpenLogClick(Sender: TObject);
var
  k: Integer;
begin
  k := SelRun;
  if (k >= 0) and FileExists(Store.Runs[k].Log) then
    OpenDocument(Store.Runs[k].Log)
  else
    OpenDocument(DataDir + 'clean-log');
end;

procedure TMainForm.OpenQuarClick(Sender: TObject);
begin
  ForceDirectories(QuarantineRoot);
  OpenDocument(QuarantineRoot);
end;

{ Lịch sử › Xuất báo cáo: 0 lần dọn đang chọn (HTML) · 1 mọi lần dọn (HTML) · 2 mọi lần dọn (CSV) · 3 báo cáo sạch (PRO) · 4 tên đơn vị }
procedure TMainForm.ReportClick(Sender: TObject);
var
  mi: TMenuItem;
  i: Integer;
  p: TPoint;
begin
  if RepMenu = nil then
  begin
    RepMenu := TTckPopup.Create(Self);
    for i := 0 to 5 do
    begin
      mi := TMenuItem.Create(RepMenu);
      mi.Tag := i;
      if i = 3 then
        mi.Caption := '-'
      else
        mi.OnClick := @ReportPick;
      RepMenu.Items.Add(mi);
    end;
    RepMenu.SetIcons(['file-text', 'file-text', 'file-down', '', 'badge-check', 'pencil']);   {noi18n}
  end;
  RepMenu.Items[0].Caption := _('Lần dọn đang chọn – HTML');
  RepMenu.Items[1].Caption := _('Mọi lần dọn – HTML');
  RepMenu.Items[2].Caption := _('Mọi lần dọn – CSV (Excel)');
  RepMenu.Items[4].Caption := _('Báo cáo sạch (không ghi tên tCleanKit)') + ProSuffix;
  RepMenu.Items[4].Checked := Store.Settings.ReportClean and ProAllowed(pfCleanReport);
  if Store.Settings.ReportOrg <> '' then
    RepMenu.Items[5].Caption := Format(_('Tên đơn vị trên báo cáo: %s…'), [Store.Settings.ReportOrg])
  else
    RepMenu.Items[5].Caption := _('Tên đơn vị trên báo cáo…');
  for i := 0 to 2 do
    RepMenu.Items[i].Enabled := (Length(Store.Runs) > 0) and ((i > 0) or (SelRun >= 0));
  p := BtnReport.ClientToScreen(Point(0, BtnReport.Height));
  RepMenu.PopUp(p.X, p.Y);
end;

procedure TMainForm.ReportPick(Sender: TObject);
var
  k: Integer;
  runs: TRunArray;
  fmt: TReportFmt;
  d: TSaveDialog;
  v, err: string;
begin
  case TMenuItem(Sender).Tag of
    4:
      begin
        if not Store.Settings.ReportClean and not ProAllowed(pfCleanReport) then
        begin
          ProLockedDlg(pfCleanReport);
          Exit;
        end;
        Store.Settings.ReportClean := not Store.Settings.ReportClean;
        Store.Save;
        SetStatus(IfThen(Store.Settings.ReportClean, _('Báo cáo sạch: bật – báo cáo không ghi tên, logo tCleanKit.'),
          _('Báo cáo sạch: tắt.')));
        Exit;
      end;
    5:
      begin
        v := Store.Settings.ReportOrg;
        if AskText(Self, _('Tên đơn vị trên báo cáo'), _('Tên công ty / phòng ban in ở đầu báo cáo (để trống: không in).'), v, True) then
        begin
          Store.Settings.ReportOrg := Trim(v);
          Store.Save;
        end;
        Exit;
      end;
  end;
  if TMenuItem(Sender).Tag = 0 then
  begin
    k := SelRun;
    if k < 0 then
      Exit;
    SetLength(runs, 1);
    runs[0] := Store.Runs[k];
  end
  else
    runs := Copy(Store.Runs);
  if TMenuItem(Sender).Tag = 2 then
    fmt := rfCsv
  else
    fmt := rfHtml;
  d := TSaveDialog.Create(Self);
  try
    d.Title := _('Lưu báo cáo');
    d.FileName := ReportDefaultName(fmt, Store.Settings.ReportClean);
    if fmt = rfCsv then
    begin
      d.Filter := 'CSV (*.csv)|*.csv';   {noi18n}
      d.DefaultExt := 'csv';   {noi18n}
    end
    else
    begin
      d.Filter := 'HTML (*.html)|*.html';   {noi18n}
      d.DefaultExt := 'html';   {noi18n}
    end;
    d.Options := d.Options + [ofOverwritePrompt];
    if not d.Execute then
      Exit;
    if not WriteCleanReport(runs, d.FileName, fmt, Store.Settings.ReportClean, Store.Settings.ReportOrg, err) then
    begin
      SetStatus(Format(_('Không lưu được báo cáo: %s'), [err]));
      Exit;
    end;
    SetStatus(Format(_('Đã lưu báo cáo: %s'), [d.FileName]));
    if fmt = rfHtml then
      OpenDocument(d.FileName);
  finally
    d.Free;
  end;
end;

{ ---------- Hệ thống ---------- }

procedure TMainForm.BgSysList;
begin
  FSysNew := ListSysApps(True, @FSysCancel, FSysErr);
end;

procedure TMainForm.BgSysRemove;
begin
  FSysRemOk := RemoveSysApp(FSysRem, FSysErr);
end;

procedure TMainForm.SysScanClick(Sender: TObject);
begin
  if FDemo then
  begin
    DemoSys;
    Exit;
  end;
  if not SysAppsSupported then
    Exit;
  FSysCancel := False;
  if StartBg(@BgSysList, BG_SYSLIST, _('Đang đọc danh sách ứng dụng cài sẵn…')) then
    BtnSysStop.Enabled := True;
end;

procedure TMainForm.SysStopClick(Sender: TObject);
begin
  FSysCancel := True;
end;

procedure TMainForm.SysFilterChange(Sender: TObject);
begin
  ShowSys;
end;

function TMainForm.SelSys: Integer;
begin
  Result := -1;
  if (LvSys.Selected <> nil) and (ListRow(LvSys.Selected) <= High(FSysView)) then
    Result := FSysView[ListRow(LvSys.Selected)];
end;

procedure TMainForm.ShowSys;
var
  i, nR, nC, nK: Integer;
  bR: Int64;
  f: string;
  it: TListItem;
  a: TSysApp;
begin
  f := LowerCase(Trim(ESysFilter.Text));
  FSysView := nil;
  nR := 0;
  nC := 0;
  nK := 0;
  bR := 0;
  for i := 0 to High(FSys) do
  begin
    a := FSys[i];
    case a.Level of
      slRemove:
        if not a.Removed then
        begin
          Inc(nR);
          if a.Bytes > 0 then
            Inc(bR, a.Bytes);
        end;
      slConsider: Inc(nC);
    else
      Inc(nK);
    end;
    if (a.Level in [slKeep, slOther]) and not XSysAll.Checked then
      Continue;
    if (f <> '') and (Pos(f, LowerCase(a.Name + ' ' + a.PkgName)) = 0) then
      Continue;
    SetLength(FSysView, Length(FSysView) + 1);
    FSysView[High(FSysView)] := i;
  end;
  LvSys.Items.BeginUpdate;
  try
    LvSys.Items.Clear;
    for i in FSysView do
    begin
      a := FSys[i];
      it := LvSys.Items.Add;
      it.Caption := a.Name + IfThen(a.Removed, ' ' + _('(đã gỡ)'), '');
      it.ImageIndex := Ord(a.Level);
      it.SubItems.Add(SysLevelName(a.Level));
      it.SubItems.Add(IfThen(a.Bytes > 0, HumanBytes(a.Bytes), '–'));
      it.SubItems.Add(a.Why);
      it.SubItems.Add(a.PkgName);
    end;
  finally
    LvSys.Items.EndUpdate;
  end;
  if not FSysScanned then
    Exit;
  LblSys.Caption := Format(_('%d ứng dụng cài sẵn · Gỡ được: %d (%s) · Cân nhắc: %d · Nên giữ / ngoài danh mục: %d.'),
    [Length(FSys), nR, HumanBytes(bR), nC, nK]) + ' ' +
    _('Gỡ ứng dụng cài sẵn thường chỉ lấy lại vài trăm MB – lợi ích chính là menu Start gọn, bớt thông báo và tiến trình chạy nền.');
end;

procedure TMainForm.SysSelect(Sender: TObject; Item: TListItem; Selected: Boolean);
var
  k: Integer;
begin
  k := SelSys;
  if Selected and (k >= 0) then
    SetStatus(FSys[k].Name + ' – ' + SysLevelName(FSys[k].Level) + ': ' + FSys[k].Why);
end;

procedure TMainForm.SysRemoveClick(Sender: TObject);
var
  k: Integer;
  a: TSysApp;
  txt: string;
begin
  k := SelSys;
  if k < 0 then
  begin
    SetStatus(_('Chọn một ứng dụng trong danh sách trước.'));
    Exit;
  end;
  a := FSys[k];
  if a.Removed then
  begin
    SetStatus(Format(_('Đã gỡ %s – muốn dùng lại thì bấm Mở trong Store.'), [a.Name]));
    Exit;
  end;
  if (a.Level = slKeep) or a.NonRemovable then
  begin
    SetStatus(Format(_('%s – nên giữ: %s'), [a.Name, a.Why]));
    Exit;
  end;
  txt := '';
  if a.Level = slOther then
    txt := _('Ứng dụng này ngoài danh mục của tCleanKit – chỉ gỡ khi bạn biết chắc nó là gì.') + LineEnding + LineEnding;
  txt := txt + SysLevelName(a.Level) + ': ' + a.Why + LineEnding + LineEnding +
    _('tCleanKit chạy Remove-AppxPackage của Windows, chỉ cho tài khoản đang đăng nhập – tài khoản khác và bộ cài Windows không đổi. Dữ liệu riêng của ứng dụng trên máy bị xoá cùng.') +
    LineEnding + _('Muốn dùng lại: cài từ Microsoft Store (nút Mở trong Store).');
  if not AskConfirm(Self, Format(_('Gỡ %s?'), [a.Name]), txt, VnUpper(_('Gỡ')), 'trash-2', True) then
    Exit;
  if FDemo then
  begin
    FSys[k].Removed := True;
    ShowSys;
    Exit;
  end;
  FSysRem := a;
  StartBg(@BgSysRemove, BG_SYSREMOVE, Format(_('Đang gỡ %s…'), [a.Name]));
end;

procedure TMainForm.SysStoreClick(Sender: TObject);
var
  k: Integer;
begin
  k := SelSys;
  if (k >= 0) and (FSys[k].Family <> '') then
    OpenURL(StoreLink(FSys[k]))
  else
    SetStatus(_('Chọn một ứng dụng trong danh sách trước.'));
end;

procedure TMainForm.ShowStartup;
var
  i, nOn: Integer;
  it: TListItem;
begin
  FStartShown := True;
  nOn := 0;
  LvStart.Items.BeginUpdate;
  try
    LvStart.Items.Clear;
    for i := 0 to High(FStart) do
    begin
      it := LvStart.Items.Add;
      it.Caption := FStart[i].Name;
      it.SubItems.Add(IfThen(FStart[i].Enabled, _('Đang bật'), _('Đã tắt')));
      it.SubItems.Add(FStart[i].Where);
      it.SubItems.Add(FStart[i].Command);
      if FStart[i].Enabled then
        Inc(nOn);
    end;
  finally
    LvStart.Items.EndUpdate;
  end;
  if (Pages.ActivePage = TsSoft) and (SoftNav.ActivePage = PgStart) then
    SetStatus(Format(_('Khởi động cùng máy: %d ứng dụng, %d đang bật.'), [Length(FStart), nOn]));
end;

procedure TMainForm.StartRefreshClick(Sender: TObject);
begin
  if FDemo then
    DemoSys
  else
    FStart := ListStartup;
  ShowStartup;
end;

procedure TMainForm.StartSettingsClick(Sender: TObject);
begin
  OpenURL(StartupSettingsUrl);
end;

{ "C:\Program Files\X\x.exe" --tray → thư mục chứa x.exe }
function CmdDir(const Cmd: string): string;
var
  c: string;
  p: Integer;
begin
  c := Trim(Cmd);
  if (c <> '') and (c[1] = '"') then
  begin
    p := PosEx('"', c, 2);
    if p > 0 then
      c := Copy(c, 2, p - 2);
  end
  else
  begin
    p := Pos('.exe', LowerCase(c));   {noi18n}
    if p > 0 then
      c := Copy(c, 1, p + 3);
  end;
  Result := ExtractFileDir(c);
end;

procedure TMainForm.StartOpenClick(Sender: TObject);
var
  k: Integer;
  d: string;
begin
  if LvStart.Selected = nil then
  begin
    SetStatus(_('Chọn một ứng dụng trong danh sách trước.'));
    Exit;
  end;
  k := ListRow(LvStart.Selected);
  d := FStart[k].Path;
  if FileExists(d) then
    d := ExtractFileDir(d);
  if not DirectoryExists(d) then
    d := CmdDir(FStart[k].Command);
  if DirectoryExists(d) then
    OpenDocument(d)
  else
    SetStatus(Format(_('Mục này ghi ở %s.'), [FStart[k].Path]));
end;

procedure TMainForm.DemoSys;
const
  MB = Int64(1024) * 1024;
  procedure A(const P: string; B: Int64);
  var
    k: Integer;
  begin
    k := Length(FSys);
    SetLength(FSys, k + 1);
    FSys[k] := Default(TSysApp);
    FSys[k].PkgName := P;
    FSys[k].FullName := P + '_1.0.0.0_x64__8wekyb3d8bbwe';   {noi18n}
    FSys[k].Family := P + '_8wekyb3d8bbwe';   {noi18n}
    FSys[k].Signature := 'Store';   {noi18n}
    FSys[k].Bytes := B;
    ClassifySysApp(FSys[k], SysAppCatalog);
  end;
  procedure St(const N, C, W: string; E: Boolean);
  var
    k: Integer;
  begin
    k := Length(FStart);
    SetLength(FStart, k + 1);
    FStart[k].Name := N;
    FStart[k].Command := C;
    FStart[k].Where := W;
    FStart[k].Enabled := E;
  end;
var
  i, j: Integer;
  t: TSysApp;
begin
  FSys := nil;
  A('Clipchamp.Clipchamp', 412 * MB);   {noi18n}
  A('Microsoft.BingNews', 38 * MB);   {noi18n}
  A('Microsoft.BingWeather', 31 * MB);   {noi18n}
  A('Microsoft.MicrosoftSolitaireCollection', 186 * MB);   {noi18n}
  A('Microsoft.GetHelp', 12 * MB);   {noi18n}
  A('Microsoft.WindowsFeedbackHub', 64 * MB);   {noi18n}
  A('Microsoft.MicrosoftOfficeHub', 22 * MB);   {noi18n}
  A('MicrosoftTeams', 96 * MB);   {noi18n}
  A('5A894077.McAfeeSecurity', 240 * MB);   {noi18n}
  A('Microsoft.GamingApp', 145 * MB);   {noi18n}
  A('Microsoft.XboxGamingOverlay', 118 * MB);   {noi18n}
  A('Microsoft.Copilot', 54 * MB);   {noi18n}
  A('Microsoft.OutlookForWindows', 280 * MB);   {noi18n}
  A('Microsoft.YourPhone', 210 * MB);   {noi18n}
  A('MicrosoftWindows.Client.WebExperience', 260 * MB);   {noi18n}
  A('SpotifyAB.SpotifyMusic', 175 * MB);   {noi18n}
  A('DellInc.DellSupportAssistforPCs', 90 * MB);   {noi18n}
  A('Microsoft.WindowsStore', 70 * MB);   {noi18n}
  A('Microsoft.DesktopAppInstaller', 120 * MB);   {noi18n}
  A('Microsoft.SecHealthUI', 40 * MB);   {noi18n}
  A('Microsoft.HEVCVideoExtension', 6 * MB);   {noi18n}
  A('RealtekSemiconductorCorp.RealtekAudioControl', 25 * MB);   {noi18n}
  A('Microsoft.XboxIdentityProvider', 3 * MB);   {noi18n}
  // xếp như ListSysApps: mức rồi dung lượng
  for i := 1 to High(FSys) do
  begin
    t := FSys[i];
    j := i - 1;
    while (j >= 0) and ((Ord(t.Level) < Ord(FSys[j].Level)) or
      ((t.Level = FSys[j].Level) and (t.Bytes > FSys[j].Bytes))) do
    begin
      FSys[j + 1] := FSys[j];
      Dec(j);
    end;
    FSys[j + 1] := t;
  end;
  FSysScanned := True;
  ShowSys;
  FStart := nil;
  St('OneDrive', '"C:\Program Files\Microsoft OneDrive\OneDrive.exe" /background', _('Tài khoản này (Run)'), True);   {noi18n}
  St('Zalo', '"C:\Users\an\AppData\Local\Programs\Zalo\Zalo.exe" --startup', _('Tài khoản này (Run)'), True);   {noi18n}
  St('Discord', '"C:\Users\an\AppData\Local\Discord\Update.exe" --processStart Discord.exe', _('Tài khoản này (Run)'), False);   {noi18n}
  St('Steam', '"C:\Program Files (x86)\Steam\steam.exe" -silent', _('Mọi tài khoản (Run, 32 bit)'), False);   {noi18n}
  St('SecurityHealth', '%windir%\system32\SecurityHealthSystray.exe', _('Mọi tài khoản (Run)'), True);   {noi18n}
  St('RtkAudUService', '"C:\Windows\System32\RtkAudUService64.exe" -background', _('Mọi tài khoản (Run)'), True);   {noi18n}
  St('Send to OneNote', 'C:\Users\an\AppData\Roaming\Microsoft\Windows\Start Menu\Programs\Startup\Send to OneNote.lnk', _('Thư mục Startup (tài khoản này)'), True);   {noi18n}
  ShowStartup;
end;

{ ---------- việc nền ---------- }

{ nhóm dữ liệu của việc nền – hai việc cùng nhóm không chạy cùng lúc (VD liệt kê Zalo khi đang chuyển Zalo) }
function BgFamily(K: Integer): Integer;
begin
  case K of
    BG_RELSCAN, BG_RELMOVE, BG_RELBACK: Result := 1;
    BG_ZALO, BG_MOVE, BG_BACK: Result := 2;
    BG_INSTLIST, BG_UNINST, BG_LEFTCLEAN, BG_ORPHCLEAN, BG_APPSIZE: Result := 3;
    BG_SYSLIST, BG_SYSREMOVE: Result := 4;
    BG_RUNLIST, BG_ENDTASK: Result := 5;
    BG_AI, BG_DUPS, BG_DEDUP: Result := 6;
    BG_COMPSCAN, BG_COMP, BG_COMPOS: Result := 7;
    BG_PROJSCAN, BG_PROJCLEAN: Result := 8;
    BG_RESTFIND, BG_RESTORE, BG_UNDO, BG_PURGE: Result := 9;
    BG_SOFT, BG_SOFTUP: Result := 10;
    BG_USBSCAN, BG_USBCLEAN: Result := 11;
    BG_SDKSCAN, BG_SDKREMOVE: Result := 12;
    BG_EXTSCAN, BG_EXTCLEAN: Result := 13;
    BG_AVSTATUS, BG_AVSCAN, BG_AVUPDATE: Result := 14;
  else
    Result := 100 + K;
  end;
end;

const
  // liệt kê chỉ đọc – được chạy ở khe thứ hai khi khe chính đang bận việc khác nhóm
  BG_READ_KINDS = [BG_RELSCAN, BG_ZALO, BG_INSTLIST, BG_SYSLIST, BG_RUNLIST, BG_AI, BG_COMPSCAN, BG_PROJSCAN, BG_APPSIZE,
    BG_RESTFIND, BG_SOFT, BG_READY, BG_USBSCAN, BG_SDKSCAN, BG_EXTSCAN, BG_HIJACK, BG_AVSTATUS];

function TMainForm.BgCanRun(Kind: Integer): Boolean;
begin
  Result := (FBg = nil) or ((Kind in BG_READ_KINDS) and (FBgR = nil) and (BgFamily(Kind) <> BgFamily(FBgKind)));
end;

function TMainForm.StartBg(AProc: TBgProc; Kind: Integer; const Msg: string): Boolean;
begin
  // khe chính bận → liệt kê chỉ đọc khác nhóm chạy song song ở khe thứ hai
  if (FBg <> nil) and BgCanRun(Kind) then
  begin
    FBgRMsg := Msg;
    SetStatus(Msg);
    Screen.Cursor := crAppStart;
    FBgR := TBgTask.Create(AProc, Kind);
    Exit(True);
  end;
  Result := (FBg = nil) and ((FBgR = nil) or (BgFamily(Kind) <> BgFamily(FBgR.Tag)));
  if not Result then
  begin
    SetStatus(Format(_('Đang bận: %s – chờ xong (hoặc bấm Dừng ở trang đó) rồi thử lại.'),
      [IfThen(FBg <> nil, FBgMsg, FBgRMsg)]));
    Exit;
  end;
  FBgKind := Kind;
  FBgMsg := Msg;
  FProgLock.Enter;
  FProgCur := '';
  FProgDone := 0;
  FProgTotal := 0;
  FProgLock.Leave;
  SetStatus(Msg);
  Screen.Cursor := crAppStart;
  FBg := TBgTask.Create(AProc, Kind);
end;

procedure TMainForm.BgFinished;
var
  t: TBgTask;
begin
  t := FBg;
  FBg := nil;
  BgDone(t);
end;

procedure TMainForm.BgDone(t: TBgTask);
var
  i: Integer;
begin
  t.WaitFor;
  if (FBg = nil) and (FBgR = nil) then
    Screen.Cursor := crDefault;
  if t.Err <> '' then
    SetStatus(_('Lỗi:') + ' ' + t.Err)
  else
    SetStatus(_('Xong.'));
  case t.Tag of
    BG_AI, BG_DUPS: ShowAi;
    BG_DEDUP:
      begin
        SetStatus(Format(_('Đã gộp, lấy lại %s.'), [HumanBytes(FAiSaved)]) + IfThen(FAiErr <> '', ' ' + FAiErr, ''));
        FAiDups := nil;
        ShowAi;
        RefreshDisks;
      end;
    BG_ZALO: ShowZalo;
    BG_MOVE, BG_BACK:
      begin
        if FMoveOk then
          SetStatus(_('Xong. Mở lại Zalo và kiểm tra tin nhắn, ảnh cũ.'))
        else
          SetStatus(_('Lỗi:') + ' ' + FMoveErr);
        ShowZalo;
        RefreshDisks;
      end;
    BG_RELSCAN:
      begin
        FRelScanned := True;
        ShowReloc;
      end;
    BG_INSTLIST:
      begin
        FInst := FInstNew;
        FInstScanned := True;
        BtnInstStop.Enabled := False;
        ShowInst;
        // đã gỡ bằng lệnh ngoài (Linux / macOS) → tìm tệp còn sót
        if (FPendingApp.Key <> '') and (Length(FLeft) > 0) then
          ShowLeft(FPendingApp.Name);
        if FPendingApp.Key <> '' then
          FPendingApp := Default(TInstalledApp);
      end;
    BG_UNINST:
      begin
        BtnInstStop.Enabled := False;
        if not FUninstOk then
          SetStatus(_('Lỗi:') + ' ' + FUninstErr)
        else if FUninstErr <> '' then
          SetStatus(FUninstErr)
        else
        begin
          FInst := FInstNew;
          ShowInst;
          ShowLeft(FUninstApp.Name);
          if Length(FLeft) = 0 then
            SetStatus(Format(_('Đã gỡ %s. Không thấy tệp còn sót.'), [FUninstApp.Name]))
          else
            SetStatus(Format(_('Đã gỡ %s. Tìm thấy %d mục còn sót – xem bảng dưới, chọn rồi bấm Dọn tệp còn sót.'),
              [FUninstApp.Name, Length(FLeft)]));
          RefreshDisks;
        end;
      end;
    BG_SYSLIST:
      begin
        FSysScanned := True;
        BtnSysStop.Enabled := False;
        FSys := FSysNew;
        ShowSys;
        if FSysErr <> '' then
          SetStatus(_('Lỗi:') + ' ' + FSysErr);
      end;
    BG_SYSREMOVE:
      begin
        if FSysRemOk then
        begin
          for i := 0 to High(FSys) do
            if FSys[i].PkgName = FSysRem.PkgName then
              FSys[i].Removed := True;
          ShowSys;
          SetStatus(Format(_('Đã gỡ %s cho tài khoản này. Muốn dùng lại: chọn dòng rồi bấm Mở trong Store.'), [FSysRem.Name]));
          RefreshDisks;
        end
        else
          SetStatus(_('Lỗi:') + ' ' + FSysErr);
      end;
    BG_LEFTCLEAN:
      begin
        SetStatus(FLeftMsg);
        ShowLeft(FUninstApp.Name);
        RefreshDisks;
        RefreshIdle;
      end;
    BG_RUNLIST:
      begin
        ShowRun;
        RefreshTray;
      end;
    BG_ENDTASK:
      begin
        if FRunEndOk then
          SetStatus(Format(_('Đã kết thúc %s.'), [FRunEnd.Name]))
        else if FRunErr <> '' then
          SetStatus(_('Lỗi:') + ' ' + FRunErr)
        else if not FRunForce and AskConfirm(Self, _('Kết thúc tác vụ'),
          Format(_('%s chưa thoát (%d tiến trình còn chạy) – có thể đang hỏi lưu tài liệu, hoặc chỉ thu xuống khay hệ thống.'),
          [FRunEnd.Name, FRunLeft]) + LineEnding + LineEnding +
          _('Xem cửa sổ của ứng dụng trước. Buộc kết thúc thì dữ liệu chưa lưu sẽ mất.'),
          VnUpper(_('Buộc kết thúc')), 'circle-x', True) then
        begin
          FRunForce := True;
          StartBg(@BgEndTask, BG_ENDTASK, Format(_('Đang kết thúc %s…'), [FRunEnd.Name]));
          Exit;
        end
        else
          SetStatus(Format(_('%s vẫn đang chạy.'), [FRunEnd.Name]));
        if FBg = nil then
          StartBg(@BgRunList, BG_RUNLIST, _('Đang đọc ứng dụng đang chạy…'));
      end;
    BG_ORPHCLEAN:
      begin
        ShowAppSize;
        SetStatus(FOrphMsg);
        RefreshDisks;
        RefreshIdle;
      end;
    BG_VDISK:
      begin
        if FVdOk then
          SetStatus(Format(_('Đã thu gọn ổ ảo: %s → %s (lấy lại %s).'), [HumanBytes(FVdBefore), HumanBytes(FVdAfter),
            HumanBytes(Max(Int64(0), FVdBefore - FVdAfter))]))
        else
          SetStatus(_('Lỗi:') + ' ' + StringReplace(FVdLog, LineEnding, ' ', [rfReplaceAll]));
        FVd := VDiskList;
        ShowVd;
        RefreshDisks;
      end;
    BG_PROJSCAN:
      begin
        BtnProjStop.Enabled := False;
        ShowProj;
      end;
    BG_PROJCLEAN:
      begin
        SetStatus(FProjMsg);
        ShowProj;
        Store.LoadRuns;
        RefreshHistory;
        RefreshDisks;
        RefreshIdle;
      end;
    BG_UNDO:
      begin
        Store.LoadRuns;
        RefreshHistory;
        RefreshDisks;
        RefreshIdle;
        if FQStage then
          Stage.SetState(ssIdle);
        if QuarBusy then
          SetStatus(_('Kho cách ly đang được tiến trình khác dùng (dọn tự động / dòng lệnh) – thử lại sau ít phút.'))
        else
        SetStatus(Format(_('Đã trả lại %d tệp, %d tệp không trả được (đã có tệp cùng tên ở chỗ cũ, thiếu quyền hoặc ổ không còn).'),
          [FQOk, FQFail]));
      end;
    BG_PURGE:
      begin
        Store.LoadRuns;
        RefreshHistory;
        RefreshDisks;
        if QuarBusy and not FQSilent then
          SetStatus(_('Kho cách ly đang được tiến trình khác dùng (dọn tự động / dòng lệnh) – thử lại sau ít phút.'))
        else if not FQSilent or (FQBytes > 0) then
          SetStatus(Format(_('Đã xả cách ly, giải phóng %s.'), [HumanBytes(FQBytes)]) + IfThen(QuarOffline > 0, ' ' +
            Format(_('%d lần dọn có tệp cách ly trên ổ đang không cắm / không truy cập được – giữ nguyên, lần xả sau làm tiếp.'), [QuarOffline]), ''))
        else
          SetStatus(FPrevStatus);   // không có gì quá hạn: giữ nguyên dòng trạng thái trước đó
      end;
    BG_RESTFIND:
      begin
        FRest := FRestNew;
        FRestNew := nil;
        ShowRest;
        FQOk := 0;
        FQBytes := 0;
        for i := 0 to High(FRest) do
          if FRest[i].State = csQuarantine then
          begin
            Inc(FQOk);
            Inc(FQBytes, FRest[i].Size);
          end;
        SetStatus(Format(_('%d tệp đã dọn khớp – %d tệp (%s) còn lấy lại được.'), [Length(FRest), FQOk, HumanBytes(FQBytes)]) +
          IfThen(FRestTr, ' ' + _('Chỉ hiện 5000 tệp đầu – gõ tên để thu hẹp.'), ''));
      end;
    BG_RESTORE:
      begin
        FRest := FRestNew;
        FRestNew := nil;
        AuditLog('restore-files', Format('%d ok, %d skipped, %d failed', [FQOk, FQSkip, FQFail]));   {noi18n}
        ShowRest;
        Store.LoadRuns;
        RefreshHistory;
        RefreshDisks;
        if QuarBusy then
          SetStatus(_('Kho cách ly đang được tiến trình khác dùng (dọn tự động / dòng lệnh) – thử lại sau ít phút.'))
        else
        SetStatus(Format(_('Đã khôi phục %d tệp.'), [FQOk]) +
          IfThen(FQSkip > 0, ' ' + Format(_('%d tệp bỏ qua vì chỗ cũ đã có tệp cùng tên (vẫn trong cách ly).'), [FQSkip]), '') +
          IfThen(FQFail > 0, ' ' + Format(_('%d tệp không trả được (thiếu quyền / đường dẫn không còn).'), [FQFail]), ''));
      end;
    BG_RULESDL: RulesDlFinished;
    BG_READY:
      begin
        FReady := FReadyNew;
        ShowReady;
      end;
    BG_USBSCAN: ShowUsb;
    BG_EXTSCAN, BG_EXTCLEAN:
      begin
        FExts := FExtNew;
        FExtJunk := FExtJunkNew;
        FExtShown := True;
        ShowExts;
        if FBgKind = BG_EXTCLEAN then
        begin
          SetStatus(FExtMsg);
          Store.LoadRuns;
          RefreshHistory;
          RefreshDisks;
        end;
      end;
    BG_HIJACK:
      begin
        FHij := FHijNew;
        FHijShown := True;
        ShowHijack;
      end;
    BG_AVSTATUS, BG_AVSCAN, BG_AVUPDATE:
      begin
        FAv := FAvNew;
        FAvThr := FAvThrNew;
        FAvSus := FAvSusNew;
        FAvShown := True;
        BtnAvStop.Enabled := False;
        ShowAv;
        if FBgKind = BG_AVSCAN then
        begin
          if not FAvOk then
            SetStatus(IfThen(FAvErr <> '', FAvErr, _('Quét không xong.')))
          else if FAvFound > 0 then
            SetStatus(Format(_('Công cụ bảo vệ phát hiện %d mục – xem bảng Phát hiện; xử lý trong Bảo mật Windows / theo công cụ đó.'), [FAvFound]))
          else
            SetStatus(_('Quét xong – không phát hiện gì.'));
        end
        else if FBgKind = BG_AVUPDATE then
          SetStatus(IfThen(FAvOk, _('Đã cập nhật định nghĩa.'), FAvErr));
      end;
    BG_USBCLEAN:
      begin
        ShowUsb;
        SetStatus(FUsbMsg);
        Store.LoadRuns;
        RefreshHistory;
        RefreshDisks;
      end;
    BG_SDKSCAN:
      begin
        FSdks := FSdkNew;
        ShowSdks;
      end;
    BG_SDKREMOVE:
      begin
        FSdks := FSdkNew;
        ShowSdks;
        if FSdkOk then
          SetStatus(Format(_('Đã gỡ %s %s.'), [FSdkSel.Name, FSdkSel.Version]))
        else
          SetStatus(Format(_('Không gỡ được %s %s: %s'), [FSdkSel.Name, FSdkSel.Version, FSdkErr]));
        RefreshDisks;
      end;
    BG_APPSIZE:
      begin
        FAppScanned := True;
        BtnAppStop.Enabled := False;
        ShowAppSize;
      end;
    BG_RELMOVE, BG_RELBACK:
      begin
        ShowReloc;
        if FMoveOk then
          SetStatus(Format(_('Xong. Mở lại %s và kiểm tra dữ liệu.'), [FRelApp]))
        else
          SetStatus(_('Lỗi:') + ' ' + FMoveErr);
        RefreshDisks;
      end;
    BG_COMPSCAN:
      begin
        BtnCompStop.Enabled := False;
        ShowComp;
        SetStatus(IfThen(FCancelComp, _('Đã dừng.'), _('Xong. Chọn một thư mục rồi bấm NÉN THƯ MỤC.')));
      end;
    BG_COMP:
      begin
        BtnCompStop.Enabled := False;
        ShowComp;
        SetStatus(Format(IfThen(FCompUndo, _('Đã giải nén %d tệp, bỏ qua %d.'), _('Đã nén %d tệp, bỏ qua %d (đang mở, không có quyền hoặc nén không lợi).')),
          [FCompRes.Done, FCompRes.Skipped]) + IfThen(FCompRes.Cancelled, ' ' + _('Đã dừng giữa chừng.'), '') + ' ' +
          Format(_('Trên ổ đĩa: %s / %s.'), [HumanBytes(FCompRes.OnDisk), HumanBytes(FCompRes.Size)]));
        RefreshDisks;
      end;
    BG_COMPOS:
      begin
        ShowComp;
        if FOsOk then
          SetStatus(_('Xong.') + ' ' + StringReplace(FOsOut, LineEnding, ' ', [rfReplaceAll]))
        else
          SetStatus(_('Lỗi:') + ' ' + StringReplace(FOsOut, LineEnding, ' ', [rfReplaceAll]));
        RefreshDisks;
      end;
    BG_SOFT: ShowSoft;
    BG_SOFTUP:
      begin
        SetStatus(Trim(StringReplace(FSoftOut, LineEnding, ' · ', [rfReplaceAll])));
        StartBg(@BgSoft, BG_SOFT, _('Đang hỏi trình quản lý gói…'));
      end;
  end;
  t.Free;
end;

{ ---------- cài đặt ---------- }

procedure TMainForm.LoadLangZoomUI;
var
  i: Integer;
begin
  case Store.Settings.Lang of
    'vi': CLang.ItemIndex := 1;
    'en': CLang.ItemIndex := 2;
  else
    CLang.ItemIndex := 0;
  end;
  CZoom.ItemIndex := 2;
  for i := 0 to High(UI_ZOOMS) do
    if UI_ZOOMS[i] = Store.Settings.Zoom then
      CZoom.ItemIndex := i;
end;

procedure TMainForm.LoadSettingsUI;
var
  st: TSettings;
  i: Integer;
  its: TXMenuItemArray;
begin
  st := Store.Settings;
  LoadLangZoomUI;
  XAnim.Checked := st.Anim;
  XPromo.Checked := st.ShowPromo;
  XSafeKeep.Checked := st.SafeKeepDay;
  if XMenu <> nil then
  begin
    XMenu.Checked := XMenuInstalled;
    its := XMenuItems;
    for i := 0 to High(XMenuCb) do
      XMenuCb[i].Checked := Pos(',' + its[XMenuCb[i].Tag].Key + ',', ',' + st.XMenuOff + ',') = 0;
  end;
  XAutoUpd.Checked := st.AutoUpdate;
  XAutoInst.Checked := st.AutoInstall;
  EProxy.Text := st.Proxy;
  XRulesUpd.Checked := st.RulesAutoUpdate;
  LblRules.Caption := Format(_('Bộ quy tắc v%d (%s) – %d quy tắc'), [RulesVersion, RulesDate, Length(Rules) - 1]);
  CMode.ItemIndex := EnsureRange(st.CleanMode, 0, 3);
  SQuarDays.Value := st.QuarantineDays;
  if Policy.Loaded and Policy.LockSettings then
  begin
    // bộ phận IT khoá: không cho đổi cách dọn / số ngày cách ly (loại trừ của IT vẫn cộng vào danh sách)
    CMode.Enabled := Policy.CleanMode < 0;
    SQuarDays.Enabled := Policy.QuarantineDays < 0;
  end;
  MExcl.Lines.Assign(st.Excludes);
  MAiDirs.Lines.Assign(st.AiDirs);
  XSchedOn.Checked := st.SchedOn;
  CSchedKind.ItemIndex := EnsureRange(st.SchedKind, 0, 2);
  SSchedDay.Value := st.SchedDay;
  SSchedHour.Value := st.SchedHour;
  XSchedIdle.Checked := st.SchedIdle;
  XSchedAc.Checked := st.SchedAc;
  SSchedFree.Value := st.SchedFreePct;
  XMcpWrite.Checked := st.McpWrite;
  if st.SchedOn then
    LblSched.Caption := _('Đang bật:') + ' ' + SchedDescribe
  else
    LblSched.Caption := _('Chưa đặt lịch dọn tự động.');
  Stage.Anim := st.Anim and (EnvUtf8('TCK_STATIC') = '');
end;

procedure TMainForm.SaveSettingsClick(Sender: TObject);
var
  st: TSettings;
  lang, offs: string;
  zoom: Integer;
  i: Integer;
  its: TXMenuItemArray;
begin
  st := Store.Settings;
  case CLang.ItemIndex of
    1: lang := 'vi';
    2: lang := 'en';
  else
    lang := 'auto';
  end;
  zoom := UI_ZOOMS[EnsureRange(CZoom.ItemIndex, 0, High(UI_ZOOMS))];
  // hộp thoại Pro mở TRƯỚC khi khoá kho dữ liệu – khoá giữ cả tiến trình khác (dọn tự động) trong lúc chờ người bấm
  if XMcpWrite.Checked and not st.McpWrite and not ProAllowed(pfMcpWrite) then
  begin
    ProLockedDlg(pfMcpWrite);
    XMcpWrite.Checked := False;
  end;
  Store.Lock;
  try
    st.Anim := XAnim.Checked;
    st.ShowPromo := XPromo.Checked;
    st.SafeKeepDay := XSafeKeep.Checked;
    st.AutoUpdate := XAutoUpd.Checked;
    st.AutoInstall := XAutoInst.Checked;
    st.Proxy := Trim(EProxy.Text);
    st.RulesAutoUpdate := XRulesUpd.Checked;
    st.CleanMode := CMode.ItemIndex;
    st.QuarantineDays := SQuarDays.Value;
    st.Excludes.Clear;
    for i := 0 to MExcl.Lines.Count - 1 do
      if Trim(MExcl.Lines[i]) <> '' then
        st.Excludes.Add(Trim(MExcl.Lines[i]));
    st.AiDirs.Clear;
    for i := 0 to MAiDirs.Lines.Count - 1 do
      if Trim(MAiDirs.Lines[i]) <> '' then
        st.AiDirs.Add(Trim(MAiDirs.Lines[i]));
    st.SchedKind := CSchedKind.ItemIndex;
    st.SchedDay := SSchedDay.Value;
    st.SchedHour := SSchedHour.Value;
    st.SchedIdle := XSchedIdle.Checked;
    st.SchedAc := XSchedAc.Checked;
    st.SchedFreePct := SSchedFree.Value;
    st.McpWrite := XMcpWrite.Checked;
    if XMenu <> nil then
    begin
      its := XMenuItems;
      offs := '';
      for i := 0 to High(XMenuCb) do
        if not XMenuCb[i].Checked then
          offs := offs + IfThen(offs <> '', ',', '') + its[XMenuCb[i].Tag].Key;
      st.XMenuOff := offs;
    end;
  finally
    Store.Unlock;
  end;
  if not FDemo then
    Store.Save;
  // menu chuột phải: ghi / gỡ theo ô đánh dấu (ghi lại cả khi đổi danh sách lệnh)
  if (XMenu <> nil) and not FDemo then
    if XMenu.Checked then
    begin
      if not XMenuInstall(st.XMenuOff) then
        SetStatus(_('Không ghi được menu chuột phải.'));
    end
    else if XMenuInstalled then
      XMenuRemove;
  Promo.Visible := st.ShowPromo and Promo.HasApps;
  StatusResize(nil);
  Stage.Anim := st.Anim;
  RefreshDisks;
  if XSchedOn.Checked <> st.SchedOn then
  begin
    if XSchedOn.Checked then
      SchedApplyClick(nil)
    else
      SchedRemoveClick(nil);
  end;
  SetStatus(_('Đã lưu cài đặt.'));
  if (lang <> st.Lang) or (zoom <> st.Zoom) then
  begin
    st.Lang := lang;
    st.Zoom := zoom;
    Store.Save;
    QueueRelive;   // áp dụng ngay, không mở lại app
  end;
end;

procedure TMainForm.SchedApplyClick(Sender: TObject);
var
  err: string;
begin
  if not ProAllowed(pfSchedule) then
  begin
    ProLockedDlg(pfSchedule);
    XSchedOn.Checked := False;
    Exit;
  end;
  if Sender <> nil then
    SaveSettingsClick(nil);
  if FDemo then
    Exit;
  if SchedInstall(err) then
  begin
    Store.Settings.SchedOn := True;
    XSchedOn.Checked := True;
    LblSched.Caption := _('Đang bật:') + ' ' + SchedDescribe;
  end
  else
  begin
    Store.Settings.SchedOn := False;
    XSchedOn.Checked := False;
    LblSched.Caption := _('Lỗi:') + ' ' + err;
  end;
  Store.Save;
end;

procedure TMainForm.SchedRemoveClick(Sender: TObject);
var
  err: string;
begin
  if not FDemo then
    SchedRemove(err);
  Store.Settings.SchedOn := False;
  XSchedOn.Checked := False;
  LblSched.Caption := _('Chưa đặt lịch dọn tự động.');
  if not FDemo then
    Store.Save;
end;

procedure TMainForm.RulesUpdateClick(Sender: TObject);
begin
  // đang quét / dọn / chạy việc nền: luồng nền đang đọc Rules và FResults – không thay giữa chừng
  if (FScanTh <> nil) or (FCleanTh <> nil) or (FBg <> nil) or (FBgR <> nil) then
  begin
    LblRules.Caption := _('Đang quét / dọn – đợi xong rồi tải bộ quy tắc mới.');
    Exit;
  end;
  LblRules.Caption := _('Đang tải bộ quy tắc mới…');
  StartBg(@BgRulesDl, BG_RULESDL, _('Đang tải bộ quy tắc mới…'));
end;

procedure TMainForm.BgRulesDl;
var
  o: string;
begin
  FRulesDlOk := RunCapture(CurlExe, ['-fsSL', '--max-time', '30', '-o', DataDir + 'rules.json.new', RulesUrl], o, 60000) = 0;   {noi18n}
end;

{ tải xong (BgFinished): kiểm tra, cài, nạp lại – trên luồng giao diện như trước }
procedure TMainForm.RulesDlFinished;
var
  fn, err: string;
begin
  fn := DataDir + 'rules.json.new';
  if not FRulesDlOk then
  begin
    LblRules.Caption := _('Không tải được bộ quy tắc mới.');
    SetStatus(LblRules.Caption);
    Exit;
  end;
  if (FScanTh <> nil) or (FCleanTh <> nil) then
  begin
    LblRules.Caption := _('Đang quét / dọn – đợi xong rồi tải bộ quy tắc mới.');
    Exit;
  end;
  if not InstallRulesFile(fn, err) then
  begin
    LblRules.Caption := _('Bộ quy tắc tải về không hợp lệ:') + ' ' + err;
    Exit;
  end;
  LoadRules;
  LblRules.Caption := Format(_('Bộ quy tắc v%d (%s) – %d quy tắc'), [RulesVersion, RulesDate, Length(Rules) - 1]);
  FreeResults(FResults);
  FScanned := False;
  RefreshRules;
end;

{ kiểm tra bộ quy tắc tải về (không thay bộ đang dùng), hợp lệ thì đặt vào DataDir/rules.json – LoadRules dùng khi mới hơn bản nhúng }
function TMainForm.InstallRulesFile(const FN: string; out Err: string): Boolean;
var
  sl: TStringList;
begin
  Result := False;
  sl := TStringList.Create;
  try
    try
      sl.LoadFromFile(FN);
    except
      on E: Exception do
      begin
        Err := E.Message;
        DeleteFile(FN);
        Exit;
      end;
    end;
    if not LoadRulesJson(sl.Text, Err, False) then
    begin
      DeleteFile(FN);
      Exit;
    end;
  finally
    sl.Free;
  end;
  DeleteFile(DataDir + 'rules.json');
  Result := RenameFile(FN, DataDir + 'rules.json');
end;

function RulesDateOfFile(const FN: string): string;
var
  sl: TStringList;
  j: TJSONData;
begin
  Result := '';
  sl := TStringList.Create;
  try
    try
      sl.LoadFromFile(FN);
      j := GetJSON(sl.Text);
      try
        if j is TJSONObject then
          Result := TJSONObject(j).Get('date', '');
      finally
        j.Free;
      end;
    except
      Result := '';
    end;
  finally
    sl.Free;
  end;
end;

{ Tự tải bộ quy tắc mới (mỗi 7 ngày, ở nền): áp dụng ngay khi chưa quét & không có việc nền; đang có kết quả quét thì để lần mở sau }
procedure TMainForm.RulesAutoTick;
var
  err: string;
begin
  if FRulesTh = nil then
  begin
    if (FTick = 40) and Store.Settings.RulesAutoUpdate and not FDemo and (EnvUtf8('TCK_DATA') = '') and
      (Now - Store.Settings.LastRulesCheck >= 7) then
    begin
      FRulesTh := TRulesTask.Create(True);
      FRulesTh.FileName := DataDir + 'rules.json.auto';
      FRulesTh.Start;
    end;
    Exit;
  end;
  if not FRulesTh.Finished then
    Exit;
  if FRulesTh.Ok then
  begin
    Store.Lock;
    Store.Settings.LastRulesCheck := Now;
    Store.Unlock;
    Store.Save;
    // chỉ đặt tệp cho lần mở sau (LoadRules dùng khi mới hơn bản nhúng) – không thay bộ quy tắc giữa phiên: các thẻ khác đang giữ
    // kết quả quét theo chỉ số quy tắc; bộ tải về không mới hơn bộ đang dùng thì bỏ
    if RulesDateOfFile(FRulesTh.FileName) > RulesDate then
      InstallRulesFile(FRulesTh.FileName, err)
    else
      DeleteFile(FRulesTh.FileName);
  end;
  FreeAndNil(FRulesTh);
end;

procedure TMainForm.CopyMcpClick(Sender: TObject);
begin
  if (TComponent(Sender).Tag = 1) and (MMcpCode <> nil) then
    Clipboard.AsText := MMcpCode.Text
  else
    Clipboard.AsText := MMcpCfg.Text;
  SetStatus(_('Đã chép cấu hình MCP.'));
end;

procedure TMainForm.McpCliRefresh;
var
  i: Integer;
  st: TMcpClientState;
begin
  for i := 0 to High(FMcpCli) do
    if FMcpCli[i] <> nil then
    begin
      st := McpClientState(i);
      if st.Broken then
      begin
        FMcpCli[i].Caption := MCP_CLIENTS[i].Name + ' – ' + _('cấu hình lỗi / đặt sai chỗ – bấm Thêm / sửa');
        FMcpCli[i].Font.Color := ClrDanger;
      end
      else if st.Configured then
      begin
        FMcpCli[i].Caption := MCP_CLIENTS[i].Name + ' – ' + _('đã thêm');
        FMcpCli[i].Font.Color := ClrOk;
      end
      else if st.Installed then
      begin
        FMcpCli[i].Caption := MCP_CLIENTS[i].Name + ' – ' + _('có trên máy, chưa thêm');
        FMcpCli[i].Font.Color := ClrInk;
      end
      else
      begin
        FMcpCli[i].Caption := MCP_CLIENTS[i].Name + ' – ' + _('không thấy trên máy');
        FMcpCli[i].Font.Color := ClrMuted;
      end;
    end;
end;

{ Tag = chỉ số trợ lý AI × 10 + thao tác (0 thêm / sửa · 1 gỡ); 9999 = thêm vào mọi trợ lý AI có trên máy }
procedure TMainForm.McpCliClick(Sender: TObject);
var
  k, a, i: Integer;
  msg, all: string;
  ok, done: Boolean;
begin
  k := TComponent(Sender).Tag;
  all := '';
  done := False;
  Screen.Cursor := crHourGlass;
  try
    if k = 9999 then
    begin
      for i := 0 to High(MCP_CLIENTS) do
        if McpClientState(i).Installed then
        begin
          ok := McpClientInstall(i, CliPath, [], msg);
          all := all + IfThen(ok, '✓ ', '✗ ') + MCP_CLIENTS[i].Name + LineEnding + IfThen(msg <> '', msg + LineEnding);
          done := True;
        end;
      if not done then
        all := _('Không thấy trợ lý AI nào trên máy này – cài Claude Desktop (claude.ai/download) hoặc chọn từng dòng ở dưới để tạo cấu hình.');
    end
    else
    begin
      a := k mod 10;
      k := k div 10;
      if (k < 0) or (k > High(MCP_CLIENTS)) then
        Exit;
      if a = 1 then
        ok := McpClientUninstall(k, msg)
      else
        ok := McpClientInstall(k, CliPath, [], msg);
      all := IfThen(ok, IfThen(a = 1, _('Đã gỡ khỏi '), _('Đã thêm vào ')), _('Lỗi – ')) + MCP_CLIENTS[k].Name + LineEnding + msg;
      done := ok and (a = 0);
    end;
  finally
    Screen.Cursor := crDefault;
  end;
  McpCliRefresh;
  if done then
    all := all + LineEnding + _('Bước cuối: thoát hẳn trợ lý AI (Claude Desktop: chuột phải biểu tượng ở khay hệ thống › Quit) rồi mở lại.') + ' ' +
      _('Trong chat mới hỏi: "Dùng tcleankit xem máy tôi có bao nhiêu rác?"');
  AskConfirm(Self, _('Trợ lý AI (MCP)'), all, '', '');
end;

procedure TMainForm.DataDirClick(Sender: TObject);
begin
  OpenDocument(DataDir);
end;

procedure TMainForm.RefreshKitApps;
var
  i: Integer;
begin
  for i := 0 to High(FKitLbl) do
    if FKitLbl[i] <> nil then
    begin
      FKitLbl[i].Caption := KitStatusText(KIT_APPS[i].Key);
      // Di chuyển… chỉ hiện khi app đã có; ẩn thì Giới thiệu dời vào chỗ đó
      if (FKitMove[i] <> nil) and (FKitAbout[i] <> nil) then
      begin
        FKitMove[i].Visible := KitInstalledDir(KIT_APPS[i].Key) <> '';
        if FKitMove[i].Visible then
          FKitAbout[i].Left := FKitMove[i].Left + FKitMove[i].Width + S(10)
        else
          FKitAbout[i].Left := FKitMove[i].Left;
      end;
    end;
  if LblInstDir <> nil then
    LblInstDir.Caption := ExcludeTrailingPathDelimiter(ExtractFilePath(ExpandFileName(ParamStr(0)))) + '  ·  ' +
      IfThen(IsPortable, _('bản portable – cấu hình nằm trong thư mục này, đi theo khi di chuyển'),
        Format(_('cấu hình ở %s (không di chuyển)'), [ExcludeTrailingPathDelimiter(DataDir)]));
end;

procedure TMainForm.RefreshBrowser;
begin
  if FBrowserLbl <> nil then
    FBrowserLbl.Caption := KitBrowserSummary('tck');   {noi18n}
end;

procedure TMainForm.BrowserConnectClick(Sender: TObject);
var
  msg: string;
  n: Integer;
begin
  n := KitBrowserInstallAll('tck', CliPath, msg);   {noi18n}
  RefreshBrowser;
  if n > 0 then
    AskConfirm(Self, _('Trình duyệt – extension tKit tinsoftware'), Format(_('Đã kết nối %d trình duyệt. Cài extension tKit tinsoftware rồi bấm Làm mới trong extension.'), [n]) +
      LineEnding + LineEnding + Trim(msg), '', '')
  else
    AskConfirm(Self, _('Trình duyệt – extension tKit tinsoftware'), Trim(msg), '', '');
end;

procedure TMainForm.BrowserRemoveClick(Sender: TObject);
var
  b: TKitBrowser;
  m, all: string;
begin
  all := '';
  for b := Low(TKitBrowser) to High(TKitBrowser) do
    if KitBrowserState('tck', b).Registered then   {noi18n}
    begin
      KitBrowserUninstall('tck', b, m);   {noi18n}
      all := all + m + LineEnding;
    end;
  RefreshBrowser;
  AskConfirm(Self, _('Trình duyệt – extension tKit tinsoftware'), IfThen(all <> '', Trim(all), _('Chưa kết nối trình duyệt nào.')), '', '');
end;

procedure TMainForm.KitActClick(Sender: TObject);
var
  k, a: Integer;
  f: TKitFound;
begin
  // Tag = chỉ số app × 10 + thao tác (skill tkit-link mục 6a: Mở · Cài / cài lại… · Chọn đường dẫn… · Giới thiệu)
  k := TComponent(Sender).Tag div 10;
  a := TComponent(Sender).Tag mod 10;
  if (k < 0) or (k > High(KIT_APPS)) then
    Exit;
  case TKitAction(a) of
    kaOpen: KitOpenApp(KIT_APPS[k].Key, [], '');
    kaInstall: KitInstallDialog(KIT_APPS[k].Key, '', f);
    kaChoose: KitChooseExe(KIT_APPS[k].Key, f);
    kaMove: KitMoveDialog(KIT_APPS[k].Key);
    kaAbout: OpenURL(KIT_APPS[k].Page);
  end;
  RefreshKitApps;
end;

procedure TMainForm.SInstOpenClick(Sender: TObject);
begin
  OpenDocument(ExtractFilePath(ExpandFileName(ParamStr(0))));
end;

{ Di chuyển… chính tCleanKit (skill tkit-link mục 6c): chép sang chỗ mới → mở bản ở chỗ mới (--relaunch --moved-from) → thoát;
  bản mới xoá thư mục cũ & sửa đường dẫn (MovedCheck → KitHandleMoved → TckAfterMove) }
procedure TMainForm.SMoveSelfClick(Sender: TObject);
var
  dst, exe, err, old: string;
  p: TProcess;
begin
  if (FScanTh <> nil) or (FCleanTh <> nil) or (FBg <> nil) or (FBgR <> nil) or (FUpd <> nil) then
  begin
    MessageDlg(AppName, _('Đang quét / dọn / chép – đợi xong rồi di chuyển.'), mtInformation, [mbOK], 0);
    Exit;
  end;
  old := ExcludeTrailingPathDelimiter(ExtractFilePath(ExpandFileName(ParamStr(0))));
  dst := KitPickDir('tck', ExtractFilePath(old) + AppName, Format(_('Di chuyển %s'), [AppName]), False);   {noi18n}
  if dst = '' then
    Exit;
  if KitDirKind('tck', dst) <> kdEmpty then   {noi18n}
    dst := IncludeTrailingPathDelimiter(dst) + AppName;
  if MessageDlg(Format(_('Di chuyển %s'), [AppName]),
    Format(_('Từ: %s'), [old]) + LineEnding + Format(_('Tới: %s'), [dst]) + LineEnding + LineEnding +
    _('App sẽ chép cả thư mục cài sang chỗ mới, mở lại ở đó rồi xoá chỗ cũ. Lối tắt, lịch dọn tự động, trợ lý AI được sửa theo.'),
    mtConfirmation, [mbOK, mbCancel], 0) <> mrOK then
    Exit;
  Store.Save;          // cấu hình portable mới nhất đi theo bản chép
  if IsPortable then
    ReleaseInstanceLock; // tệp khoá 1 phiên của bản portable (trong data\) phải chép được; bản thường: bản mới chờ qua --relaunch
  Screen.Cursor := crHourGlass;
  try
    if not KitMoveSelfPrepare('tck', dst, nil, exe, err) then   {noi18n}
    begin
      Screen.Cursor := crDefault;
      if IsPortable then
        AcquireInstanceLock;
      MessageDlg(Format(_('Không chuyển được %s: %s'), [AppName, err]), mtError, [mbOK], 0);
      Exit;
    end;
  finally
    Screen.Cursor := crDefault;
  end;
  AuditLog('self-move', old + ' -> ' + dst);   {noi18n}
  p := TProcess.Create(nil);
  try
    p.Executable := exe;
    p.Parameters.Add('--relaunch');   {noi18n}
    p.Parameters.Add('--moved-from');   {noi18n}
    p.Parameters.Add(old);
    p.Options := [];
    try
      p.Execute;
    except
      on E: Exception do
      begin
        if IsPortable then
          AcquireInstanceLock;
        MessageDlg(Format(_('Đã chép sang %s nhưng không mở được app ở đó: %s'), [dst, E.Message]), mtWarning, [mbOK], 0);
        Exit;
      end;
    end;
  finally
    p.Free;
  end;
  FQuit := True;
  Close;
end;

{ vừa được Di chuyển… tới đây (chính tCleanKit hoặc app tKit khác chuyển hộ): xoá thư mục cũ & sửa đường dẫn sau khi cửa sổ
  đã hiện (bản cũ còn đang thoát) }
procedure TMainForm.MovedCheck;
var
  old: string;
begin
  if FDemo then
    Exit;
  Screen.Cursor := crHourGlass;
  try
    old := KitHandleMoved('tck');   {noi18n}
  finally
    Screen.Cursor := crDefault;
  end;
  if old = '' then
    Exit;
  RefreshKitApps;
  AuditLog('moved', old + ' -> ' + ExtractFilePath(ExpandFileName(ParamStr(0))));   {noi18n}
  MessageDlg(AppName, Format(_('Đã chuyển %s từ %s tới %s.'), [AppName, old,
    ExcludeTrailingPathDelimiter(ExtractFilePath(ExpandFileName(ParamStr(0))))]) + LineEnding + LineEnding + GAfterMoveMsg,
    mtInformation, [mbOK], 0);
end;

procedure TMainForm.SProActivate(Sender: TObject);
begin
  ShowProActivate(Self);
  LblPro.Caption := ProSettingsText;
  LblPro.Font.Color := ProStateColor;
end;

procedure TMainForm.SBuyClick(Sender: TObject);
begin
  OpenURL(LICENSE_BUY_URL);
end;

procedure TMainForm.SCheckUpdate(Sender: TObject);
begin
  StartUpdCheck(True);
end;

procedure TMainForm.ShowLeftovers;
var
  L: TStringList;
  n: Int64;
begin
  if LblClean = nil then
    Exit;
  L := TStringList.Create;
  try
    n := UpdateLeftovers(L);
    if L.Count = 0 then
      LblClean.Caption := _('Không có bản cũ / file tạm của lần cập nhật trước.')
    else
      LblClean.Caption := Format(_('Bản cũ & file tạm của lần cập nhật trước: %d mục · %s (tự dọn khi mở app).'),
        [L.Count, HumanBytes(n)]);
  finally
    L.Free;
  end;
end;

procedure TMainForm.SCleanUpdates(Sender: TObject);
var
  n: Int64;
begin
  n := CleanUpdateLeftovers;
  ShowLeftovers;
  if n > 0 then
    LblClean.Caption := Format(_('Đã dọn %s.'), [HumanBytes(n)]) + ' ' + LblClean.Caption;
end;

{ ---------- thanh đầu ---------- }

procedure TMainForm.LangClick(Sender: TObject);
var
  p: TPoint;
begin
  case Store.Settings.Lang of
    'vi': LangMenu.Items[0].Checked := True;
    'en': LangMenu.Items[1].Checked := True;
  else
    LangMenu.Items[2].Checked := True;
  end;
  p := BtnLang.ClientToScreen(Point(0, BtnLang.Height));
  LangMenu.PopUp(p.X, p.Y);
end;

procedure TMainForm.LangPick(Sender: TObject);
var
  v: string;
begin
  case (Sender as TMenuItem).Tag of
    0: v := 'vi';
    1: v := 'en';
  else
    v := 'auto';
  end;
  if v = Store.Settings.Lang then
    Exit;
  Store.Lock;
  Store.Settings.Lang := v;
  Store.Unlock;
  Store.Save;
  QueueRelive;   // áp dụng ngay – dựng lại giao diện sau khi menu đóng
end;

procedure TMainForm.ZoomClick(Sender: TObject);
var
  p: TPoint;
begin
  p := BtnZoom.ClientToScreen(Point(0, BtnZoom.Height));
  ZoomMenu.PopUp(p.X, p.Y);
end;

procedure TMainForm.ZoomPick(Sender: TObject);
var
  z: Integer;
begin
  z := (Sender as TMenuItem).Tag;
  (Sender as TMenuItem).Checked := True;
  if z = Store.Settings.Zoom then
    Exit;
  Store.Lock;
  Store.Settings.Zoom := z;
  Store.Unlock;
  Store.Save;
  QueueRelive;
end;

{ ---------- đổi ngôn ngữ / cỡ chữ áp dụng ngay (dựng lại giao diện, không mở lại app) ----------
  Giao diện dựng bằng mã một lần theo ngôn ngữ (_()) và cỡ chữ (S() / FS()) → đổi thì dựng lại TOÀN BỘ giao diện
  trong CÙNG cửa sổ (giữ vị trí, kích thước, phóng to, Application.MainForm):
    1. chụp trạng thái người dùng chọn / gõ (TUiSnap – thẻ, trang con, ô nhập, ô chọn, ô tích, cách xếp / dòng chọn /
       ô tích của bảng) + số liệu màn hình lớn (TStage.Snapshot), danh sách loại trừ / thư mục AI chưa lưu;
    2. huỷ mọi component của form trừ Timer;
    3. xoá con trỏ cũ trỏ tới component đã huỷ (chỉ quét khối trường giao diện FUiFirst … FUiLast), I18nInit / UiZoom đã
       đổi, BuildUI lại;
    4. nạp lại dữ liệu từ các trường của form rồi khôi phục trạng thái. Mọi việc dài đều nằm trong trường của form nên
       KHÔNG dừng: lần quét rác FScanTh, lần dọn FCleanTh (cả dọn riêng một mục FOneRes), hai khe việc nền FBg / FBgR
       (hoàn tác, xả cách ly, Tìm & khôi phục, phân tích dung lượng, chuyển / nén / thu gọn ổ ảo, gỡ phần mềm…), tải bản
       mới FUpd, tải bộ quy tắc FRulesTh; hộp thư một cửa sổ (tck_single) đọc trong TimerTick – Timer giữ nguyên;
       máy chủ MCP chỉ chạy ở bản dòng lệnh. Luồng nền không đụng giao diện (đồng hồ 300 ms đọc tiến độ).
  Các việc thoát app (dừng việc nền, lưu, cài bản mới, nhả khoá một phiên) ở FormCloseQuery / FormDestroy – không chạy. }

{$IFDEF WINDOWS}
const
  WM_SETREDRAW_ = $000B;   // WM_SETREDRAW (không dùng unit Windows – trùng tên DeleteFile / CopyFile…)
{$ENDIF}

procedure TMainForm.QueueRelive;
begin
  if FReliveQueued then
    Exit;
  FReliveQueued := True;
  // chạy sau khi menu / nút gọi đã xong – huỷ chính menu đang bấm trong lúc xử lý sự kiện của nó là lỗi
  Application.QueueAsyncCall(@ReliveAsync, 0);
end;

{ hộp thoại modal đang mở (hỏi xác nhận, chọn thư mục…) – không thể huỷ chủ của nó → hoãn tới khi đóng }
function TMainForm.CanRebuild: Boolean;
var
  i: Integer;
begin
  Result := not FRebuilding;
  if not Result then
    Exit;
  for i := 0 to Screen.FormCount - 1 do
    if (Screen.Forms[i] <> Self) and (fsModal in Screen.Forms[i].FormState) then
      Exit(False);
  if Screen.ActiveForm <> nil then
    if (Screen.ActiveForm <> Self) and (fsModal in Screen.ActiveForm.FormState) then
      Exit(False);
end;

procedure TMainForm.ReliveAsync(Data: PtrInt);
var
  t0: QWord;
  phase: Integer;
  oldLang: string;
begin
  FReliveQueued := False;
  if not CanRebuild then
  begin
    // đang mở hộp thoại modal: hoãn tới khi đóng (TimerTick áp dụng) – không hỏi mở lại, không ngắt việc đang chạy
    FRelivePending := True;
    if not FRebuilding then
      SetStatus(_('Đã lưu. Ngôn ngữ / cỡ chữ mới sẽ áp dụng khi đóng hộp thoại đang mở.'));
    Exit;
  end;
  t0 := GetTickCount64;
  phase := 0;
  try
    oldLang := CurLang;
    I18nInit(Store.Settings.Lang);
    TranslateLclStrings;
    UiZoom := Store.Settings.Zoom;
    if (CurLang <> oldLang) and not FDemo then
      XMenuRefresh(Store.Settings.XMenuOff);   // chữ menu chuột phải theo ngôn ngữ mới
    phase := RebuildUI;   // 2 = đã huỷ giao diện cũ
    AuditLog('relive', Format('lang=%s zoom=%d %dms', [CurLang, UiZoom, GetTickCount64 - t0]));  {noi18n}
  except
    on E: Exception do
    begin
      AuditLog('relive-error', E.ClassName + ': ' + E.Message);  {noi18n}
      if phase < 2 then
        phase := 2;   // RebuildUI ném lỗi thì không biết đã huỷ tới đâu – coi như giao diện hỏng
      MessageDlg(AppName, _('Không áp dụng ngay được ngôn ngữ / cỡ chữ mới: ') + E.Message + LineEnding + LineEnding +
        _('tCleanKit sẽ mở lại để áp dụng.'), mtWarning, [mbOK], 0);
      FRelaunch := True;
      FQuit := True;
      Close;
    end;
  end;
end;

{ mục menu tạo bằng NewItem (Owner = nil) không nằm trong cây sở hữu – chỉ nằm trong cây Items của menu }
procedure AddMenuItems(L: TFPList; M: TMenuItem);
var
  j: Integer;
begin
  for j := 0 to M.Count - 1 do
  begin
    if L.IndexOf(M.Items[j]) < 0 then
      L.Add(M.Items[j]);
    AddMenuItems(L, M.Items[j]);
  end;
end;

{ huỷ mọi component của form trừ Timer; xong thì gán nil mọi trường giao diện còn trỏ vào cái đã huỷ }
procedure TMainForm.DestroyUi;
var
  freed: TFPList;

  procedure Collect(C: TComponent);
  var
    j: Integer;
  begin
    freed.Add(C);
    for j := 0 to C.ComponentCount - 1 do
      Collect(C.Components[j]);
    if C is TMenu then
      AddMenuItems(freed, TMenu(C).Items);
    if C is TWinControl then
      for j := 0 to TWinControl(C).ControlCount - 1 do
        if freed.IndexOf(TWinControl(C).Controls[j]) < 0 then
          Collect(TWinControl(C).Controls[j]);
  end;

var
  i: Integer;
  p: PPointer;
  c: TComponent;
begin
  freed := TFPList.Create;
  try
    for i := 0 to ComponentCount - 1 do
      if Components[i] <> Timer then
        Collect(Components[i]);
    // huỷ từ cuối – component huỷ thì tự rời danh sách của chủ (và có thể kéo theo con), nên tìm lại mỗi lượt
    repeat
      c := nil;
      for i := ComponentCount - 1 downto 0 do
        if Components[i] <> Timer then
        begin
          c := Components[i];
          Break;
        end;
      if c <> nil then
        c.Free;
    until c = nil;
    // control còn gắn vào form mà không thuộc form (hiếm) cũng huỷ
    for i := ControlCount - 1 downto 0 do
      Controls[i].Free;
    { xoá con trỏ cũ: trường giao diện (khối FUiFirst…FUiLast – chỉ trường kiểu component) còn trỏ vào component vừa
      huỷ thì gán nil – BuildUI gán lại cái nó tạo; cái tạo có điều kiện / tạo muộn (menu Báo cáo, menu ổ đĩa) thành
      nil thay vì trỏ vào vùng nhớ đã giải phóng. Không quét ngoài khối: trường số / chuỗi / mảng động không bị ghi đè }
    p := PPointer(@FUiFirst);
    Inc(p);
    while PtrUInt(p) < PtrUInt(@FUiLast) do
    begin
      if (p^ <> nil) and (freed.IndexOf(p^) >= 0) then
        p^ := nil;
      Inc(p);
    end;
    // mảng động trỏ tới component (ngoài khối) – BuildSettingsTab tạo lại
    XMenuCb := nil;
    FMcpCli := nil;
  finally
    freed.Free;
  end;
end;

{ kiểm tra khối trường giao diện (chạy thử – TCK_RELIVE_LOG): mọi ô giữa FUiFirst và FUiLast là nil hoặc trỏ tới một
  component còn sống thuộc form – phát hiện trường không phải component lọt vào khối, hoặc con trỏ treo (mục menu tính
  theo cây Items). Trả về '' nếu ổn, không thì mô tả ô sai đầu tiên }
function TMainForm.CheckUiFields: string;
var
  live: TFPList;
  p: PPointer;
  n: Integer;

  procedure Collect(C: TComponent);
  var
    j: Integer;
  begin
    live.Add(C);
    for j := 0 to C.ComponentCount - 1 do
      Collect(C.Components[j]);
    if C is TMenu then
      AddMenuItems(live, TMenu(C).Items);
  end;

begin
  Result := '';
  if PtrUInt(@FUiLast) <= PtrUInt(@FUiFirst) then
    Exit('FUiLast <= FUiFirst');  {noi18n}
  live := TFPList.Create;
  try
    Collect(Self);
    p := PPointer(@FUiFirst);
    Inc(p);
    n := 0;
    while PtrUInt(p) < PtrUInt(@FUiLast) do
    begin
      if (p^ <> nil) and (live.IndexOf(p^) < 0) then
        Exit(Format('slot %d (offset %d): %p không phải component sống của form', [n,  {noi18n}
          PtrUInt(p) - PtrUInt(Self), p^]));
      Inc(p);
      Inc(n);
    end;
    for n := 0 to High(XMenuCb) do
      if live.IndexOf(XMenuCb[n]) < 0 then
        Exit(Format('XMenuCb[%d] treo', [n]));  {noi18n}
    for n := 0 to High(FMcpCli) do
      if (FMcpCli[n] <> nil) and (live.IndexOf(FMcpCli[n]) < 0) then
        Exit(Format('FMcpCli[%d] treo', [n]));  {noi18n}
  finally
    live.Free;
  end;
end;

{ nút Dừng / Dọn của việc đang chạy ở nền (giao diện mới dựng có nút ở trạng thái rảnh) }
procedure TMainForm.RestoreBusyUi;

  procedure Busy(T: TBgTask);
  begin
    if (T = nil) or T.Done then
      Exit;
    case T.Tag of
      BG_INSTLIST, BG_UNINST:
        if BtnInstStop <> nil then
          BtnInstStop.Enabled := True;
      BG_PROJSCAN:
        if BtnProjStop <> nil then
          BtnProjStop.Enabled := True;
      BG_APPSIZE:
        if BtnAppStop <> nil then
          BtnAppStop.Enabled := True;
      BG_COMPSCAN, BG_COMP:
        if BtnCompStop <> nil then
          BtnCompStop.Enabled := True;
      BG_SYSLIST:
        if BtnSysStop <> nil then
          BtnSysStop.Enabled := True;
      BG_AVSCAN:
        if BtnAvStop <> nil then
          BtnAvStop.Enabled := True;
      BG_RULESDL:
        if LblRules <> nil then
          LblRules.Caption := _('Đang tải bộ quy tắc mới…');
    end;
  end;

begin
  Busy(FBg);
  Busy(FBgR);
  if (FCleanTh <> nil) and (FOneRes <> nil) and (BtnInfoClean <> nil) then
    BtnInfoClean.Enabled := False;
end;

{ chữ đã dịch nằm trong dữ liệu đã đọc (lời khuyên, cách làm chính thức) – lấy lại theo ngôn ngữ mới từ danh mục, không
  quét lại. Chữ sinh lúc quét / đo (ghi chú của từng mục) giữ tới lần quét / làm mới sau }
procedure TMainForm.RelocalizeData;
var
  i, k: Integer;
  rc: TRelocItems;
  ac: TAppDefs;
  sc: TSysAppDefs;
begin
  if Length(FReloc) > 0 then
  begin
    rc := RelocCatalog;
    for i := 0 to High(FReloc) do
    begin
      k := RelocFind(FReloc[i].Item.Id);
      if (k >= 0) and (k <= High(rc)) then
        FReloc[i].Item := rc[k];
    end;
  end;
  if Length(FAppUse) > 0 then
  begin
    ac := AppCatalog;
    for i := 0 to High(FAppUse) do
      if (FAppUse[i].Def >= 0) and (FAppUse[i].Def <= High(ac)) then
      begin
        FAppUse[i].Name := ac[FAppUse[i].Def].Name;
        FAppUse[i].Tip := ac[FAppUse[i].Def].Tip;
      end;
  end;
  if Length(FSys) > 0 then
  begin
    sc := SysAppCatalog;
    for i := 0 to High(FSys) do
    begin
      FSys[i].InCatalog := False;
      ClassifySysApp(FSys[i], sc);
    end;
  end;
  if Length(FRun) > 0 then
    AdviseRunning(FRun);
end;

{ dựng lại giao diện theo ngôn ngữ / cỡ chữ hiện tại; trả về 2 khi xong }
function TMainForm.RebuildUI: Integer;
var
  snap: TUiSnap;
  stg: TStageSnap;
  ws: TWindowState;
  excl, aiDirs: string;
  k: Integer;
begin
  Result := 0;
  FRebuilding := True;
  Timer.Enabled := False;
  snap := TUiSnap.Create;
  try
    // 1. chụp trạng thái
    snap.Capture(Self);
    ws := WindowState;
    stg := Stage.Snapshot;
    for k := 0 to High(stg.Groups) do   // tên nhóm trên màn hình lớn theo ngôn ngữ mới (I18nInit đã đổi)
      if stg.Groups[k].Id <> '' then
        stg.Groups[k].Name := GroupName(stg.Groups[k].Id);
    for k := 0 to High(stg.DoneGroups) do
      if stg.DoneGroups[k].Id <> '' then
        stg.DoneGroups[k].Name := GroupName(stg.DoneGroups[k].Id);
    excl := MExcl.Lines.Text;      // Cài đặt: danh sách loại trừ / thư mục model AI đang sửa, chưa lưu
    aiDirs := MAiDirs.Lines.Text;
    Result := 1;

    // 2. huỷ giao diện cũ
    DisableAutoSizing;
    {$IFDEF WINDOWS}
    SendMessage(Handle, WM_SETREDRAW_, 0, 0);   // Windows: không vẽ dở dang trong lúc huỷ / dựng (đỡ nháy)
    {$ENDIF}
    try
      Result := 2;
      DestroyUi;
      FRowRule := nil;

      // 3. dựng lại
      BuildUI;
      LoadSettingsUI;
      RefreshRules;
      RefreshHistory;
      RefreshDisks;
      RefreshIdle;
      RefreshTray;
    finally
      EnableAutoSizing;
      {$IFDEF WINDOWS}
      SendMessage(Handle, WM_SETREDRAW_, 1, 0);
      RedrawWindow(Handle, nil, 0, RDW_ERASE or RDW_FRAME or RDW_INVALIDATE or RDW_ALLCHILDREN);
      {$ENDIF}
    end;

    // 4. nạp lại dữ liệu (đều nằm trong trường của form) & khôi phục trạng thái
    Stage.RestoreSnap(stg);
    RelocalizeData;
    if FScanned or (FLastRun.Id <> '') then
    begin
      RefreshGroupList(LvDev, ['ai', 'dev']);   {noi18n}
      RefreshGroupList(LvApps, ['chat', 'media', 'games', 'apps']);   {noi18n}
    end;
    if (Length(FAiStores) > 0) or (Length(FAiFiles) > 0) or (Length(FAiDups) > 0) then
      ShowAi;
    if Length(FZalo.Places) + Length(FZalo.Accounts) > 0 then
      ShowZalo;
    if Length(FSoft) > 0 then
      ShowSoft;
    if FRelScanned or (Length(FReloc) > 0) then
      ShowReloc;
    if Length(FComp) > 0 then
      ShowComp;
    if Length(FVd) > 0 then
      ShowVd;
    if Length(FReady) > 0 then
      ShowReady;
    if Length(FFc) > 0 then
      ForecastClick(nil);
    if FUsbRes <> nil then
      ShowUsb;
    if Length(FSdks) > 0 then
      ShowSdks;
    if Length(FProj) > 0 then
      ShowProj;
    if FInstScanned or (Length(FInst) > 0) then
      ShowInst;
    if Length(FLeft) > 0 then
      ShowLeft(FUninstApp.Name);
    if FSysScanned or (Length(FSys) > 0) then
      ShowSys;
    if FStartShown then
      ShowStartup;
    if FRunShown then
      ShowRun;
    if FExtShown or (Length(FExts) > 0) then
      ShowExts;
    if FHijShown or (Length(FHij) > 0) then
      ShowHijack;
    if FAvShown or (FAv.Engine <> aeNone) then
      ShowAv;
    if FAppScanned or (Length(FAppUse) > 0) then
      ShowAppSize;
    if FRestSearched or (Length(FRest) > 0) then
      ShowRest;
    snap.Restore(Self);
    LoadLangZoomUI;   // ô Ngôn ngữ / Cỡ chữ ở Cài đặt theo giá trị mới, không theo ô cũ
    MExcl.Lines.Text := excl;
    MAiDirs.Lines.Text := aiDirs;
    // Dọn tuỳ chọn: mục đang xem (bảng xếp riêng theo nhóm – dòng chọn theo quy tắc, không theo chỉ số dòng)
    if FInfoRule >= 0 then
    begin
      for k := 0 to High(FRowRule) do
        if (FRowRule[k] = FInfoRule) and (k < LvRules.Items.Count) then
        begin
          LvRules.Items[k].Selected := True;
          LvRules.Items[k].MakeVisible(False);
          Break;
        end;
      ShowRuleInfo(FInfoRule);
    end;
    RestoreBusyUi;
    PagesChange(nil);   // việc của thẻ đang mở (đọc lại Lịch sử, tự đo lần đầu…) – có thể nạp lại bảng
    snap.Restore(Self);   // lần 2: dòng chọn / cách xếp của bảng vừa nạp lại (giá trị khác thì không đụng)
    LoadLangZoomUI;
    if FScanTh <> nil then
      SetStatus(_('Đang quét… (Esc để dừng)'))
    else if FCleanTh <> nil then
      SetStatus(_('Đang dọn… (Esc để dừng)'))
    else if FBg <> nil then
      SetStatus(FBgMsg)
    else if FBgR <> nil then
      SetStatus(FBgRMsg)
    else
      SetStatus(_('Đã áp dụng ngôn ngữ và cỡ chữ mới.'));
    if WindowState <> ws then
      WindowState := ws;
    if WindowState = wsNormal then   // cỡ chữ lớn hơn → cỡ tối thiểu tăng: kéo cửa sổ về trong vùng làm việc (khi vừa)
    begin
      if (Left + Width > Screen.WorkAreaLeft + Screen.WorkAreaWidth) and (Width <= Screen.WorkAreaWidth) then
        Left := Screen.WorkAreaLeft + Screen.WorkAreaWidth - Width;
      if (Top + Height > Screen.WorkAreaTop + Screen.WorkAreaHeight) and (Height <= Screen.WorkAreaHeight) then
        Top := Screen.WorkAreaTop + Screen.WorkAreaHeight - Height;
    end;
    Application.QueueAsyncCall(@ReliveRepaint, 0);
    Result := 2;
  finally
    snap.Free;
    FRebuilding := False;
    Timer.Enabled := True;
  end;
end;

{ GTK2: ô nhập / ô chữ nhiều dòng tạo trong lúc cửa sổ đang hiện thì khung bo tròn (TFieldFrame) có thể giữ cỡ mặc
  định và nằm trên ô – đặt lại sau khi bố cục đã xong }
procedure TMainForm.ReliveRepaint(Data: PtrInt);
begin
  if FRebuilding then
    Exit;
  SyncFieldFrames(Self);
end;

{ chạy thử (chỉ khi đặt biến môi trường): TCK_RELANG=en,vi,en · TCK_REZOOM=125,100 · TCK_RELIVE_EVERY=<ms> (mặc định
  2000) · TCK_RELIVE_START=<ms> lượt đầu sau khi mở (mặc định EVERY + 3000) · TCK_RELIVE_LOG=<tệp> ghi mỗi lượt: thời gian dựng, RSS, việc đang chạy, khối trường giao diện ·
  TCK_RELIVE_QUIT=<ms> đóng app sau lượt cuối (đo rò bộ nhớ bằng bản -gh) }
procedure TMainForm.ReliveTestTick;
var
  ln, lg, zm, rss: string;
  p, k, bk, bkr: Integer;
  t0: QWord;
  sl: TStringList;
  f: TextFile;
begin
  if FReliveSteps = nil then
  begin
    lg := EnvUtf8('TCK_RELANG');
    zm := EnvUtf8('TCK_REZOOM');
    FReliveSteps := TStringList.Create;
    if (lg = '') and (zm = '') then
      Exit;
    sl := TStringList.Create;
    try
      sl.CommaText := lg;
      for k := 0 to sl.Count - 1 do
        FReliveSteps.Add(sl[k] + '|');
      sl.CommaText := zm;
      for k := 0 to sl.Count - 1 do
        if k < FReliveSteps.Count then
          FReliveSteps[k] := FReliveSteps[k] + sl[k]
        else
          FReliveSteps.Add('|' + sl[k]);
    finally
      sl.Free;
    end;
    FReliveLog := EnvUtf8('TCK_RELIVE_LOG');
    if FReliveLog <> '' then   // khối trường giao diện sau BuildUI lần đầu
      with TStringList.Create do
        try
          Add('start uifields=' + IfThen(CheckUiFields = '', 'ok', CheckUiFields));  {noi18n}
          SaveToFile(FReliveLog);
        finally
          Free;
        end;
    FReliveAt := GetTickCount64 + QWord(StrToIntDef(EnvUtf8('TCK_RELIVE_START'),
      StrToIntDef(EnvUtf8('TCK_RELIVE_EVERY'), 2000) + 3000));
    Exit;
  end;
  if (FReliveSteps.Count = 0) or (GetTickCount64 < FReliveAt) then
  begin
    if (FReliveSteps.Count = 0) and (FReliveAt > 0) and (EnvUtf8('TCK_RELIVE_QUIT') <> '') and
      (GetTickCount64 > FReliveAt + QWord(StrToIntDef(EnvUtf8('TCK_RELIVE_QUIT'), 3000))) then
    begin
      FReliveAt := 0;
      FQuit := True;
      Close;
    end;
    Exit;
  end;
  ln := FReliveSteps[0];
  FReliveSteps.Delete(0);
  p := Pos('|', ln);
  lg := Copy(ln, 1, p - 1);
  zm := Copy(ln, p + 1, MaxInt);
  if lg <> '' then
    Store.Settings.Lang := lg;
  if zm <> '' then
    Store.Settings.Zoom := StrToIntDef(zm, Store.Settings.Zoom);
  t0 := GetTickCount64;
  ReliveAsync(0);
  rss := '';
  {$IFDEF LINUX}
  sl := TStringList.Create;
  try
    try
      sl.LoadFromFile('/proc/self/status');  {noi18n}
      for k := 0 to sl.Count - 1 do
        if Copy(sl[k], 1, 6) = 'VmRSS:' then  {noi18n}
          rss := Trim(Copy(sl[k], 7, MaxInt));
    except
    end;
  finally
    sl.Free;
  end;
  {$ENDIF}
  bk := 0;
  bkr := 0;
  if FBg <> nil then
    bk := FBgKind;
  if FBgR <> nil then
    bkr := FBgR.Tag;
  if FReliveLog <> '' then
  begin
    AssignFile(f, FReliveLog);
    try
      if FileExists(FReliveLog) then
        Append(f)
      else
        Rewrite(f);
      WriteLn(f, Format('step lang=%s zoom=%d ms=%d rss=%s scan=%s clean=%s bg=%d bgr=%d stage=%d comps=%d uifields=%s',  {noi18n}
        [CurLang, UiZoom, GetTickCount64 - t0, rss, BoolToStr(FScanTh <> nil, True), BoolToStr(FCleanTh <> nil, True),
        bk, bkr, Ord(Stage.State), ComponentCount,
        IfThen(CheckUiFields = '', 'ok', CheckUiFields)]));
      CloseFile(f);
    except
    end;
  end;
  FReliveAt := GetTickCount64 + QWord(StrToIntDef(EnvUtf8('TCK_RELIVE_EVERY'), 2000));
end;

procedure TMainForm.HelpClick(Sender: TObject);
begin
  ShowGuide(gkUser);
end;

procedure TMainForm.AboutClick(Sender: TObject);
begin
  ShowAbout(Self, @ManualUpdCheck, @HelpClick);
  RefreshVerBtn;
end;

procedure TMainForm.SettingsClick(Sender: TObject);
begin
  Pages.ActivePage := TsSettings;
end;

procedure TMainForm.ManualUpdCheck(Sender: TObject);
begin
  StartUpdCheck(True);
end;

procedure TMainForm.StartUpdCheck(Manual: Boolean);
begin
  if FUpd <> nil then
    Exit;
  if Manual and (LblUpd <> nil) then
    LblUpd.Caption := _('Đang kiểm tra bản mới…');
  FUpd := TUpdTask.Create(False, Manual, Default(TUpdateInfo));
end;

{ tự kiểm tra: khi mở app (sau ~5 giây), cách lần kiểm tra được trước ≥ 6 giờ – như tFolderAudit }
function TMainForm.AutoUpdDue: Boolean;
begin
  Result := Store.Settings.AutoUpdate and (EnvUtf8('TCK_DATA') = '') and not FDemo and
    ((Now - Store.Settings.LastUpdCheck >= 6 / 24) or (Store.Settings.LastUpdCheck > Now));
end;

{ nút phiên bản (Chuẩn tKit 12/2026 – tGKIT mục 5): chữ, màu, gợi ý theo tình trạng cập nhật }
procedure TMainForm.RefreshVerBtn;
var
  lv, chk: string;
  st: TUpdState;
begin
  if BtnVer = nil then
    Exit;
  lv := Store.Settings.UpdLatest;
  st := UpdStateOf(lv, Store.Settings.UpdPub);
  if Store.Settings.LastUpdCheck > 0 then
    chk := FormatDateTime('dd/mm/yyyy hh:nn', Store.Settings.LastUpdCheck)
  else
    chk := '–';
  FVerShort := AppVersion;
  if FUpdZip <> '' then
  begin
    BtnVer.Kind := bkWarn;
    BtnVer.Icon := 'rotate-cw';
    FVerFull := _('Khởi động lại để cập nhật');
    FVerShort := FUpdInfo.Version;
    BtnVer.Hint := Format(_('Đã tải bản %s – bấm để khởi động lại và dùng bản mới (đang dùng %s).'), [FUpdInfo.Version, AppVersion]);
  end
  else if FVerDl <> '' then
  begin
    BtnVer.Kind := bkWarn;
    BtnVer.Icon := 'cloud-download';
    FVerFull := FVerDl;
    FVerShort := FUpdInfo.Version;
    BtnVer.Hint := Format(_('Đang tải bản %s ở nền (đang dùng %s).'), [FUpdInfo.Version, AppVersion]);
  end
  else
    case st of
      usLatest:
        begin
          BtnVer.Kind := bkOk;
          BtnVer.Icon := 'check';
          FVerFull := AppVersion;
          BtnVer.Hint := Format(_('Đang dùng bản mới nhất (%s) · kiểm tra lúc %s – bấm để xem Giới thiệu.'), [AppVersion, chk]);
        end;
      usNew:
        begin
          BtnVer.Kind := bkWarn;
          BtnVer.Icon := 'cloud-download';
          FVerFull := Format(_('Có bản %s'), [lv]);
          FVerShort := lv;
          BtnVer.Hint := Format(_('Có bản mới %s (đang dùng %s) – bấm để xem có gì mới và cập nhật.'), [lv, AppVersion]);
        end;
      usOld:
        begin
          BtnVer.Kind := bkErr;
          BtnVer.Icon := 'triangle-alert';
          FVerFull := Format(_('%s · đã cũ'), [AppVersion]);
          BtnVer.Hint := UpdOldReason(lv, Store.Settings.UpdPub) + ' ' + _('Bấm để cập nhật.');
        end;
    else
      begin
        BtnVer.Kind := bkGhost;
        BtnVer.Icon := 'refresh-cw';
        FVerFull := AppVersion;
        BtnVer.Hint := Format(_('Phiên bản %s · chưa kiểm tra bản mới – bấm để kiểm tra ngay.'), [AppVersion]);
      end;
    end;
  LayoutHeader;
  BtnVer.Invalidate;
end;

procedure TMainForm.BtnVerClick(Sender: TObject);
begin
  if FUpdZip <> '' then
  begin
    UpdClick(nil);
    Exit;
  end;
  if FUpd <> nil then
  begin
    SetStatus(IfThen(FVerDl <> '', FVerDl, _('Đang kiểm tra bản mới…')));
    Exit;
  end;
  case UpdStateOf(Store.Settings.UpdLatest, Store.Settings.UpdPub) of
    usLatest:
      AboutClick(nil);
    usNew, usOld:
      if FUpdInfo.Ok and FUpdInfo.Newer then
        UpdClick(nil)
      else
        StartUpdCheck(True);   // chưa có thông tin bản mới trong phiên này → hỏi lại rồi mở bảng cập nhật
  else
    StartUpdCheck(True);
  end;
  RefreshVerBtn;
end;

procedure TMainForm.StartUpdDownload(Manual: Boolean);
begin
  if (FUpd <> nil) or (FUpdZip <> '') then
    Exit;
  FVerDl := Format(_('Đang tải %s… %d%%'), [FUpdInfo.Version, 0]);
  FUpd := TUpdTask.Create(True, Manual, FUpdInfo);
  RefreshVerBtn;
end;

procedure TMainForm.UpdFinished;
var
  u: TUpdTask;
begin
  u := FUpd;
  FUpd := nil;
  try
    if u.Download then
    begin
      if not u.Ok then
      begin
        FVerDl := '';
        SetStatus(_('Không tải được bản mới: ') + u.Err);
        if u.Manual and (MessageDlg(AppName, _('Không tải được bản mới: ') + u.Err + LineEnding + LineEnding +
          _('Mở trang tải về để tải tay?'), mtWarning, [mbYes, mbNo], 0) = mrYes) then
          OpenURL(IfThen(FUpdInfo.PageUrl <> '', FUpdInfo.PageUrl, ReleasesUrl));
        Exit;
      end;
      FUpdZip := u.Zip;
      FUpdReady := True;
      FVerDl := '';
      SetStatus(Format(_('Đã tải bản mới %s – sẽ khởi động lại để cài khi không quét / dọn.'), [FUpdInfo.Version]));
      Exit;
    end;
    if u.Ok then
    begin
      Store.Lock;
      Store.Settings.LastUpdCheck := Now;
      // nhớ bản mới nhất + ngày phát hành → màu nút phiên bản ngay lần mở sau, chưa cần mạng
      Store.Settings.UpdLatest := IfThen(u.Info.Version <> '', u.Info.Version, AppVersion);
      Store.Settings.UpdPub := u.Info.Published;
      Store.Unlock;
      Store.Save;
    end;
    if LblUpd <> nil then
      if not u.Ok then
        LblUpd.Caption := _('Không kiểm tra được bản mới: ') + u.Err
      else if u.Info.Newer then
        LblUpd.Caption := Format(_('Có bản mới %s.'), [u.Info.Version])
      else
        LblUpd.Caption := Format(_('Bạn đang dùng bản mới nhất (%s).'), [AppVersion]);
    if not u.Ok then
    begin
      if u.Manual then
        MessageDlg(AppName, _('Không kiểm tra được bản mới: ') + u.Err, mtWarning, [mbOK], 0);
      Exit;
    end;
    if not u.Info.Newer then
    begin
      if u.Manual then
        MessageDlg(AppName, Format(_('Bạn đang dùng bản mới nhất (%s).'), [AppVersion]), mtInformation, [mbOK], 0);
      Exit;
    end;
    if (not u.Manual) and (u.Info.Version = Store.Settings.SkipVersion) then
      Exit;
    FUpdInfo := u.Info;
    if u.Manual then
      UpdClick(nil)
    else if Store.Settings.AutoInstall and CanSelfUpdate and (FUpdInfo.AssetUrl <> '') then
      StartUpdDownload(False);
  finally
    u.Free;
    RefreshVerBtn;
  end;
end;

procedure TMainForm.UpdTick;
var
  pct: Int64;
begin
  if (FUpd <> nil) and FUpd.Download and not FUpd.Finished and (FUpdInfo.AssetSize > 0) and (FTick mod 3 = 0) then
  begin
    pct := 100 * FileSizeOf(UpdateStageDir + SafeFileName(FUpdInfo.AssetName)) div FUpdInfo.AssetSize;
    FVerDl := Format(_('Đang tải %s… %d%%'), [FUpdInfo.Version, EnsureRange(pct, 0, 100)]);
    RefreshVerBtn;
  end;
  if FUpdReady and (FScanTh = nil) and (FCleanTh = nil) and (FBg = nil) and (FBgR = nil) and Visible and
    (WindowState <> wsMinimized) and (Screen.ActiveForm = Self) then
  begin
    FUpdReady := False;
    if ShowRestartCountdown(Self, FUpdInfo.Version, 10) then
      RestartToUpdate
    else
    begin
      FApplyZip := FUpdZip;
      SetStatus(Format(_('Bản %s sẽ được cài khi bạn thoát tCleanKit.'), [FUpdInfo.Version]));
    end;
  end;
end;

procedure TMainForm.RestartToUpdate;
begin
  FApplyZip := FUpdZip;
  FRelaunch := True;
  FQuit := True;
  Close;
end;

procedure TMainForm.UpdClick(Sender: TObject);
var
  notes, why: string;
begin
  if FUpd <> nil then
    Exit;
  if FUpdZip <> '' then
  begin
    if ShowRestartCountdown(Self, FUpdInfo.Version, 10) then
      RestartToUpdate;
    Exit;
  end;
  notes := FUpdInfo.Notes;
  why := UpdOldReason(Store.Settings.UpdLatest, Store.Settings.UpdPub);   // bản đang dùng đã cũ → dòng đầu nêu lý do
  if why <> '' then
    notes := why + LineEnding + LineEnding + notes;
  case ShowUpdateDialog(Self, FUpdInfo.Version, notes, CanSelfUpdate and (FUpdInfo.AssetUrl <> '')) of
    ucNow:
      if CanSelfUpdate and (FUpdInfo.AssetUrl <> '') then
        StartUpdDownload(True)
      else
        OpenURL(IfThen(FUpdInfo.PageUrl <> '', FUpdInfo.PageUrl, ReleasesUrl));
    ucSkip:
      begin
        Store.Lock;
        Store.Settings.SkipVersion := FUpdInfo.Version;
        Store.Unlock;
        Store.Save;
      end;
  end;
end;

procedure TMainForm.PromoHide(Sender: TObject);
begin
  Promo.Visible := False;
  Store.Settings.ShowPromo := False;
  Store.Save;
  XPromo.Checked := False;
  StatusResize(nil);
end;

procedure TMainForm.PromoShowClick(Sender: TObject);
begin
  Promo.Visible := Promo.HasApps;
  Store.Settings.ShowPromo := True;
  Store.Save;
  XPromo.Checked := True;
  StatusResize(nil);
end;

procedure TMainForm.PagesChange(Sender: TObject);
begin
  TabBar.Sync;
  if Pages.ActivePage = TsHist then
    RefreshHistory;
  if Pages.ActivePage = TsSettings then
  begin
    RefreshKitApps;
    McpCliRefresh;
  end;
  if (Pages.ActivePage = TsRules) and (FInfoRule < 0) then
    ShowRuleInfo(-1);
  // lần đầu mở thẻ Dung lượng: tự đo (chỉ đọc)
  if (Pages.ActivePage = TsStorage) and not FRelScanned and not FDemo and BgCanRun(BG_RELSCAN) then
    RelScanClick(nil);
  if (Pages.ActivePage = TsApps) and not FAppScanned and not FDemo and BgCanRun(BG_APPSIZE) then
    AppSizeScanClick(nil);
  if Pages.ActivePage = TsSoft then
    SoftNavChange(nil);
end;

{ Phần mềm: lần đầu mở từng trang thì tự đọc (chỉ đọc) }
procedure TMainForm.SoftNavChange(Sender: TObject);
begin
  if (Pages.ActivePage <> TsSoft) or FDemo then
    Exit;
  if (SoftNav.ActivePage = PgInst) and not FInstScanned and BgCanRun(BG_INSTLIST) then
    InstScanClick(nil)
  else if SoftNav.ActivePage = PgStart then
  begin
    if not FStartShown then
    begin
      FStart := ListStartup;
      ShowStartup;
    end;
  end
  else if (SoftNav.ActivePage = PgSysApps) and not FSysScanned and SysAppsSupported and BgCanRun(BG_SYSLIST) then
    SysScanClick(nil)
  else if (SoftNav.ActivePage = PgRun) and not FRunShown and BgCanRun(BG_RUNLIST) then
    RunRefreshClick(nil)
  else if (SoftNav.ActivePage = PgExt) and not FExtShown and BgCanRun(BG_EXTSCAN) then
    ExtScanClick(nil)
  else if (SoftNav.ActivePage = PgHij) and not FHijShown and BgCanRun(BG_HIJACK) then
    HijackScanClick(nil)
  else if (SoftNav.ActivePage = PgAv) and not FAvShown and BgCanRun(BG_AVSTATUS) then
    AvRefreshClick(nil);
end;

procedure TMainForm.TimerTick(Sender: TObject);
var
  bt: TBgTask;
  cur: string;
  files, bytes, total: Int64;
  done, tot, k: Integer;
  ipcArgs: TStringArray;
begin
  Inc(FTick);
  TabBar.Sync;
  if FTick mod 100 = 1 then
    RefreshTray;   // ~30 giây
  if FDemoMode <> 0 then
    DemoTick;
  if FScanTh <> nil then
  begin
    FScanTh.Job.Progress(cur, files, bytes, done, tot);
    k := RuleIndex(cur);
    if k >= 0 then
      cur := RuleName(Rules[k]);
    Stage.SetScanProgress(done / Max(1, tot), bytes, files, cur);
    if FScanTh.Done then
      ScanFinished;
  end;
  if FCleanTh <> nil then
  begin
    FCleanTh.Job.Progress(cur, bytes, total, files);
    Stage.SetCleanProgress(bytes / Max(1, total), bytes, cur);
    if FCleanTh.Done then
      CleanFinished;
  end;
  if (FBg <> nil) and not FBg.Done and (FTick mod 3 = 0) then
  begin
    FProgLock.Enter;
    try
      cur := FProgCur;
      files := FProgDone;
      total := FProgTotal;
    finally
      FProgLock.Leave;
    end;
    if total > 0 then
      SetStatus(Format('%s %d%% · %s / %s · %s', [FBgMsg, Round(files * 100 / total), HumanBytes(files),   {noi18n}
        HumanBytes(total), ExtractFileName(cur)]))
    else if cur <> '' then
      SetStatus(FBgMsg + ' ' + ExtractFileName(ExtractFileDir(cur)) + PathDelim + ExtractFileName(cur));
  end;
  if (FBg <> nil) and FBg.Done then
    BgFinished;
  if (FBgR <> nil) and FBgR.Done then
  begin
    bt := FBgR;
    FBgR := nil;
    BgDone(bt);
  end;
  if (FUpd <> nil) and FUpd.Finished then
    UpdFinished;
  if FTick = 5 then
    MovedCheck;   // ~1,5 giây sau khi mở: vừa Di chuyển… tới đây thì dọn chỗ cũ, sửa lối tắt / lịch / trợ lý AI
  if (FTick = 16) and AutoUpdDue then
    StartUpdCheck(False);
  UpdTick;
  RulesAutoTick;
  if FStartPurge and (FTick >= 10) and (FBg = nil) and (FScanTh = nil) and (FCleanTh = nil) and
    ((FBgR = nil) or (BgFamily(FBgR.Tag) <> BgFamily(BG_PURGE))) then
  begin
    FQRun := '';
    FQSilent := True;
    FPrevStatus := LblStatus.Caption;
    if StartBg(@BgPurge, BG_PURGE, _('Đang xả cách ly quá hạn…')) then
      FStartPurge := False;
  end;
  // lệnh chuyển từ lần mở sau (menu chuột phải, tKit Link, bấm lối tắt khi app đang mở)
  if FRelivePending and CanRebuild then
  begin
    FRelivePending := False;
    QueueRelive;
  end;
  if (FReliveSteps = nil) or (FReliveSteps.Count > 0) or (FReliveAt > 0) then
    ReliveTestTick;
  if (FTick mod 2 = 0) and SinglePoll(ipcArgs) then
  begin
    if WindowState = wsMinimized then
      WindowState := wsNormal;
    Show;
    Application.BringToFront;
    BringToFront;
    HandleArgs(ipcArgs);
  end;
end;

{ F1: mở Hướng dẫn đúng mục của thẻ đang xem (số mục giống nhau ở bản Việt / Anh) }
procedure TMainForm.FormKey(Sender: TObject; var Key: Word; Shift: TShiftState);
const
  TabSec: array[0..7] of string = ('3', '4', '5', '6', '7', '8', '9', '10');
begin
  if (Key = VK_OEM_COMMA) and (Shift = [ssCtrl]) then
  begin
    Key := 0;
    SettingsClick(nil);
  end
  else if (Key = VK_F1) and (Shift = []) then
  begin
    Key := 0;
    if Pages.ActivePageIndex in [0..7] then
      ShowGuide(gkUser, TabSec[Pages.ActivePageIndex])
    else
      ShowGuide(gkUser);
  end
  else if (Key = VK_F5) and (Shift = []) then
  begin
    Key := 0;
    StartScan;
  end
  else if (Key = VK_RETURN) and (Shift = [ssCtrl]) then
  begin
    Key := 0;
    StartClean;
  end
  else if (Key = VK_ESCAPE) and ((FScanTh <> nil) or (FDemoMode = 1)) then
  begin
    Key := 0;
    StopScan;
  end
  else if (Key = VK_ESCAPE) and (FCleanTh <> nil) and not FCleanTh.Done then
  begin
    Key := 0;
    // dừng sau tệp đang làm – tệp đã dọn vẫn ghi lịch sử, hoàn tác được
    if MessageDlg(AppName, _('Dừng dọn? Tệp đã dọn vẫn ghi lịch sử, hoàn tác được.'), mtConfirmation, [mbYes, mbNo], 0) = mrYes then
    begin
      FCleanTh.Job.Cancel;
      SetStatus(_('Đang dừng…'));
    end;
  end
  else if (Key = VK_F) and (Shift = [ssCtrl]) then
  begin
    Key := 0;
    Pages.ActivePage := TsRules;
    EFilter.SetFocus;
  end;
end;

procedure TMainForm.FormCloseQuery(Sender: TObject; var CanClose: Boolean);
begin
  // việc phải chờ xong kiểm tra TRƯỚC – không dừng lần dọn rồi mới báo "không thoát được"
  if (FBg <> nil) and not FBg.Done and (FBgKind in [BG_RELMOVE, BG_RELBACK, BG_MOVE, BG_BACK, BG_COMPOS]) then
  begin
    MessageDlg(AppName, _('Đang chuyển dữ liệu / nén hệ điều hành – dừng giữa chừng có thể làm hỏng dữ liệu. Hãy chờ xong rồi thoát.'),
      mtWarning, [mbOK], 0);
    CanClose := False;
    Exit;
  end;
  // việc đang sửa đổi dữ liệu và không dừng giữa chừng được: trả tệp, cập nhật / gỡ phần mềm, thu gọn ổ ảo, gộp model
  if (FBg <> nil) and not FBg.Done and (FBgKind in [BG_UNDO, BG_RESTORE, BG_SOFTUP, BG_UNINST, BG_VDISK]) then
  begin
    MessageDlg(AppName, Format(_('Đang làm dở: %s – việc này không dừng giữa chừng được. Hãy chờ xong rồi thoát.'), [FBgMsg]),
      mtWarning, [mbOK], 0);
    CanClose := False;
    Exit;
  end;
  if (FCleanTh <> nil) and not FCleanTh.Done then
  begin
    if MessageDlg(AppName, _('Đang dọn dở. Dừng và thoát? (Tệp đã dọn vẫn ghi lịch sử, hoàn tác được.)'), mtConfirmation,
      [mbYes, mbNo], 0) <> mrYes then
    begin
      CanClose := False;
      Exit;
    end;
    FCleanTh.Job.Cancel;
    FCleanTh.WaitFor;
    FreeAndNil(FCleanTh);
  end;
  CanClose := True;
  if FScanTh <> nil then
  begin
    FScanTh.Job.Cancel;
    FScanTh.WaitFor;
    FreeAndNil(FScanTh);
  end;
  if (FBg <> nil) or (FBgR <> nil) then
  begin
    // việc chỉ đọc (quét, liệt kê) – đặt mọi cờ dừng để thoát nhanh
    FCancelAi := True;
    FCancelComp := True;
    FAppCancel := True;
    FProjCancel := True;
    FExtCancel := True;
    FHijCancel := True;
    FAvCancel := True;   // quét Defender / ClamAV đang chạy: dừng tiến trình quét
    FInstCancel := True;
    FSysCancel := True;
    if FBg <> nil then
    begin
      FBg.WaitFor;
      FreeAndNil(FBg);
    end;
    if FBgR <> nil then
    begin
      FBgR.WaitFor;
      FreeAndNil(FBgR);
    end;
  end;
  if not FDemo then
    Store.Save;
end;

procedure TMainForm.FormDestroy(Sender: TObject);
var
  err: string;
begin
  if FUpd <> nil then
  begin
    FUpd.WaitFor;
    FreeAndNil(FUpd);
  end;
  if FRulesTh <> nil then
  begin
    FRulesTh.WaitFor;
    FreeAndNil(FRulesTh);
  end;
  FreeResults(FResults);
  FreeAndNil(FProgLock);
  if (FApplyZip = '') and (FUpdZip <> '') and FileExists(FUpdZip) then
    FApplyZip := FUpdZip;
  if FApplyZip <> '' then
    if not ApplyUpdate(FApplyZip, err) then
    begin
      MessageDlg(AppName, _('Không cài được bản mới: ') + err + LineEnding + LineEnding +
        _('tCleanKit sẽ mở lại bản đang dùng. Bạn có thể tải bản mới từ trang phát hành.'), mtWarning, [mbOK], 0);
      OpenURL(ReleasesUrl);
    end;
  Application.RemoveAsyncCalls(Self);   // lượt dựng lại / vẽ lại đang chờ (đổi ngôn ngữ ngay trước khi đóng)
  FreeAndNil(FReliveSteps);
  FreeAndNil(FCollapsed);
  FreeAndNil(FDoneNotes);
  FreeAndNil(FDoneSize);
  if FRelaunch then
  begin
    ReleaseInstanceLock;
    RelaunchSelf;
  end;
end;

{ ---------- thử / chụp ảnh, liên kết app ---------- }

procedure TMainForm.TestSetup;
var
  v, cur0: string;
  i: Integer;
begin
  v := EnvUtf8('TCK_TAB');
  if v <> '' then
    Pages.ActivePageIndex := EnsureRange(StrToIntDef(v, 0), 0, Pages.PageCount - 1);
  v := EnvUtf8('TCK_SETPAGE');
  if v <> '' then
    SetNav.ActivePage := SetNav.PageAt(EnsureRange(StrToIntDef(v, 0), 0, SetNav.Count - 1));
  v := EnvUtf8('TCK_AIPAGE');
  if v <> '' then
    AiNav.ActivePage := AiNav.PageAt(EnsureRange(StrToIntDef(v, 0), 0, AiNav.Count - 1));
  RefreshTray;
  if FDemo then
  begin
    DemoRun;    // Phần mềm › Đang chạy: bảng mẫu
    DemoProj;   // AI & Lập trình › Dự án ít dùng: bảng mẫu
    VdScanClick(nil);   // Dung lượng › Thu gọn ổ ảo: bảng mẫu
    DemoNewTools;       // Sẵn sàng cập nhật · Dự báo dung lượng · Runtime & SDK: bảng mẫu
    DemoSecurity;       // Tiện ích trình duyệt · Trình duyệt bị đổi cài đặt · Phần mềm độc hại: bảng mẫu
  end;
  v := EnvUtf8('TCK_APPPAGE');
  if v <> '' then
    AppNav.ActivePage := AppNav.PageAt(EnsureRange(StrToIntDef(v, 0), 0, AppNav.Count - 1));
  v := EnvUtf8('TCK_SOFTPAGE');
  if v <> '' then
    SoftNav.ActivePage := SoftNav.PageAt(EnsureRange(StrToIntDef(v, 0), 0, SoftNav.Count - 1));
  v := EnvUtf8('TCK_STOPAGE');
  if v <> '' then
    StoNav.ActivePage := StoNav.PageAt(EnsureRange(StrToIntDef(v, 0), 0, StoNav.Count - 1));
  // TCK_HISTPAGE=0..2 – Các lần dọn · Tìm & khôi phục (bảng mẫu) · Tìm tệp đã xoá
  v := EnvUtf8('TCK_HISTPAGE');
  if v <> '' then
  begin
    HistNav.ActivePage := HistNav.PageAt(EnsureRange(StrToIntDef(v, 0), 0, HistNav.Count - 1));
    HistNavChange(nil);
  end;
  // TCK_STAGE=idle|scan|messy|clean|done – dựng sẵn trạng thái thẻ Dọn dẹp (bản mẫu TCK_DEMO=1, không đụng ổ đĩa)
  v := LowerCase(EnvUtf8('TCK_STAGE'));
  if FDemo and (v <> '') and (v <> 'idle') then
  begin
    FResults := DemoResults;
    ApplySelection(FResults, nil);
    FScanned := True;
    RefreshRules;
    RefreshGroupList(LvDev, ['ai', 'dev']);
    RefreshGroupList(LvApps, ['chat', 'media', 'games', 'apps']);
    if v = 'scan' then
    begin
      Stage.SetState(ssScanning);
      Stage.SetScanProgress(0.55, SelBytes div 2, 812, RuleName(Rules[RuleIndex('br.chrome.unix') + 0]));
    end
    else
    begin
      PushFound;
      Stage.SetState(ssMessy);
      if v = 'clean' then
      begin
        Stage.SetState(ssCleaning);
        Stage.SetCleanProgress(0.45, SelBytes * 45 div 100, '');
      end
      else if v = 'done' then
      begin
        Stage.SetState(ssCleaning);
        Stage.SetDoneGroups(FoundGroups);
        Stage.SetCleanDone(SelBytes, SelFiles, SelBytes div 9, 2);
        // như sau một lần dọn thật: kết quả từng mục ở cột Ghi chú, chưa quét lại
        for i := 0 to High(FResults) do
          if FResults[i].Selected and (FResults[i].Bytes > 0) then
            FDoneSize.Values[FResults[i].Rule.Id] := Format(_('đã dọn %s'), [HumanBytes(FResults[i].Bytes)]);
        FreeResults(FResults);
        FScanned := False;
        RefreshRules;
        RefreshGroupList(LvDev, ['ai', 'dev']);
        RefreshGroupList(LvApps, ['chat', 'media', 'games', 'apps']);
        Stage.SetState(ssSpotless);
      end;
    end;
  end;
  if FDemo and (Pages.ActivePage = TsRules) and (LvRules.Items.Count > 3) then
  begin
    LvRules.Items[3].Selected := True;
    ShowRuleInfo(FRowRule[3]);
  end;
  if FDemo and (EnvUtf8('TCK_SOFT') <> '') then
    SoftCheckClick(nil);
  if FDemo then
  begin
    // bản mẫu thẻ Zalo / AI: số liệu giả, không đọc ổ đĩa
    SetLength(FZalo.Places, 4);
    FZalo.Installed := True;
    FZalo.Places[3].Kind := 'storage'; FZalo.Places[3].Dir := 'E:\ZaloData';   {noi18n}
    FZalo.Places[3].Bytes := Int64(11700) * 1024 * 1024; FZalo.Places[3].Files := 30540;
    FZalo.Places[0].Kind := 'data';   FZalo.Places[0].Dir := 'C:\Users\an\AppData\Roaming\ZaloPC';   {noi18n}
    FZalo.Places[0].Bytes := Int64(18) * 1024 * 1024 * 1024; FZalo.Places[0].Files := 48211;
    FZalo.Places[1].Kind := 'local';  FZalo.Places[1].Dir := 'C:\Users\an\AppData\Local\ZaloPC';   {noi18n}
    FZalo.Places[1].Bytes := Int64(2300) * 1024 * 1024; FZalo.Places[1].Files := 9120;
    FZalo.Places[2].Kind := 'received'; FZalo.Places[2].Dir := 'C:\Users\an\Documents\Zalo Received Files';   {noi18n}
    FZalo.Places[2].Bytes := Int64(6100) * 1024 * 1024; FZalo.Places[2].Files := 2210;
    FZalo.Places[2].IsJunction := True; FZalo.Places[2].Target := 'D:\ZaloData\Zalo Received Files';   {noi18n}
    SetLength(FZalo.Accounts, 2);
    FZalo.Accounts[0].Id := '4412873301928374'; FZalo.Accounts[0].Bytes := Int64(14) * 1024 * 1024 * 1024;   {noi18n}
    FZalo.Accounts[0].Files := 39012; FZalo.Accounts[0].Changed := Now - 0.1;
    FZalo.Accounts[0].Dirs := ['C:\Users\an\AppData\Roaming\ZaloData\4412873301928374', 'E:\ZaloData\4412873301928374'];   {noi18n}
    FZalo.Accounts[1].Id := '7720019938475521'; FZalo.Accounts[1].Bytes := Int64(3900) * 1024 * 1024;   {noi18n}
    FZalo.Accounts[1].Files := 8100; FZalo.Accounts[1].Changed := Now - 132;
    FZalo.Accounts[1].Dirs := ['C:\Users\an\AppData\Roaming\ZaloData\7720019938475521'];   {noi18n}
    Store.Settings.ZaloNames.Values['4412873301928374'] := _('Zalo công ty');   {noi18n}
    FZalo.Total := FZalo.Places[0].Bytes + FZalo.Places[1].Bytes + FZalo.Places[2].Bytes + FZalo.Places[3].Bytes;
    ShowZalo;
    SetLength(FAiStores, 2);
    FAiStores[0].Kind := 'ollama'; FAiStores[0].Dir := 'C:\Users\an\.ollama\models';   {noi18n}
    FAiStores[0].Bytes := Int64(21) * 1024 * 1024 * 1024; FAiStores[0].Models := 4;
    FAiStores[1].Kind := 'huggingface'; FAiStores[1].Dir := 'C:\Users\an\.cache\huggingface\hub';   {noi18n}
    FAiStores[1].Bytes := Int64(9) * 1024 * 1024 * 1024; FAiStores[1].Models := 3;
    SetLength(FAiFiles, 4);
    for i := 0 to 3 do
    begin
      FAiFiles[i] := Default(TAiFile);
      FAiFiles[i].Store := IfThen(i < 2, 'ollama', 'huggingface');   {noi18n}
    end;
    FAiFiles[0].Name := 'llama3.1:8b'; FAiFiles[0].Size := Int64(4700) * 1024 * 1024;   {noi18n}
    FAiFiles[0].Path := 'C:\Users\an\.ollama\models\blobs\sha256-8eeb52df';   {noi18n}
    FAiFiles[1].Name := 'qwen2.5:14b'; FAiFiles[1].Size := Int64(9000) * 1024 * 1024;   {noi18n}
    FAiFiles[1].Path := 'C:\Users\an\.ollama\models\blobs\sha256-2049f512';   {noi18n}
    FAiFiles[2].Name := 'Qwen/Qwen2.5-7B-Instruct-GGUF'; FAiFiles[2].Size := Int64(4700) * 1024 * 1024;   {noi18n}
    FAiFiles[2].Path := 'C:\Users\an\.cache\huggingface\hub\models--Qwen--Qwen2.5-7B-Instruct-GGUF\blobs\a1b2';   {noi18n}
    FAiFiles[3].Name := 'openai/whisper-large-v3'; FAiFiles[3].Size := Int64(3100) * 1024 * 1024;   {noi18n}
    FAiFiles[3].Path := 'C:\Users\an\.cache\huggingface\hub\models--openai--whisper-large-v3\blobs\c3d4';   {noi18n}
    SetLength(FAiDups, 1);
    FAiDups[0].Size := FAiFiles[0].Size;
    FAiDups[0].Items := [0, 2];
    FAiDups[0].Saving := FAiFiles[0].Size;
    ShowAi;
    DemoStorage;
    DemoAppSize;
    DemoInst;
    DemoSys;
  end;
  v := LowerCase(EnvUtf8('TCK_DLG'));
  if v = 'about' then
    AboutClick(nil)
  else if v = 'pro' then
    ShowProActivate(Self)
  else if v = 'clip' then
    ShowClipboardDlg(Self, True)
  else if v = 'confirm' then
  begin
    if not FScanned then
    begin
      FResults := DemoResults;
      ApplySelection(FResults, nil);
      FScanned := True;
    end;
    StartClean;
  end
  else if v = 'text' then
  begin
    cur0 := '';
    AskText(Self, _('Đặt tên gợi nhớ'), _('Tên dễ nhớ cho tài khoản Zalo này (VD Zalo công ty, Zalo cá nhân). Chỉ lưu trên máy này.'),
      cur0, True);
  end
  else if v = 'update' then
    ShowUpdateDialog(Self, '0.2.0', '- ' + _('Thêm quy tắc dọn mới'), True)   {noi18n}
  else if v = 'restart' then
    ShowRestartCountdown(Self, '0.2.0', 10);   {noi18n}
end;

{ bản mẫu thẻ Dung lượng: số liệu giả, đường dẫn kiểu Windows, không đọc ổ đĩa }
procedure TMainForm.DemoStorage;
const
  GB = Int64(1024) * 1024 * 1024;
  IDS: array[0..4] of string = ('ollama', 'huggingface', 'android-sdk', 'gradle', 'npm');   {noi18n}
  DIRS: array[0..4] of string = ('C:\Users\an\.ollama\models', 'C:\Users\an\.cache\huggingface',   {noi18n}
    'C:\Users\an\AppData\Local\Android\Sdk', 'C:\Users\an\.gradle', 'C:\Users\an\AppData\Local\npm-cache');   {noi18n}
  SIZES: array[0..4] of Int64 = (38 * GB, 12 * GB, 17 * GB, 6 * GB, 3 * GB);
var
  cat: TRelocItems;
  i, k, n: Integer;
begin
  cat := RelocCatalog;
  SetLength(FReloc, 0);
  for i := 0 to High(IDS) do
    for k := 0 to High(cat) do
      if cat[k].Id = IDS[i] then
      begin
        n := Length(FReloc);
        SetLength(FReloc, n + 1);
        FReloc[n] := Default(TRelocState);
        FReloc[n].Item := cat[k];
        FReloc[n].Dir := DIRS[i];
        FReloc[n].Bytes := SIZES[i];
      end;
  if Length(FReloc) > 1 then
  begin
    FReloc[1].Linked := True;
    FReloc[1].Target := 'D:\AppData\HuggingFace\huggingface';   {noi18n}
  end;
  FRelScanned := True;
  ShowReloc;
  SetLength(FComp, 4);
  FComp[0].Name := _('Game Steam');
  FComp[0].Dir := 'C:\Program Files (x86)\Steam\steamapps\common';   {noi18n}
  FComp[1].Name := _('Ứng dụng cài cho riêng bạn');
  FComp[1].Dir := 'C:\Users\an\AppData\Local\Programs';   {noi18n}
  FComp[2].Name := _('Android SDK');
  FComp[2].Dir := 'C:\Users\an\AppData\Local\Android\Sdk';   {noi18n}
  FComp[3].Name := _('Chương trình (64-bit)');
  FComp[3].Dir := 'C:\Program Files';   {noi18n}
  for i := 0 to 3 do
  begin
    FComp[i].Measured := True;
    FComp[i].St.Files := 1000;
  end;
  FComp[0].Admin := True;
  FComp[3].Admin := True;
  FComp[0].St.Size := 142 * GB; FComp[0].St.OnDisk := 97 * GB; FComp[0].St.Already := 640;
  FComp[1].St.Size := 9 * GB; FComp[1].St.OnDisk := 9 * GB;
  FComp[2].St.Size := 17 * GB; FComp[2].St.OnDisk := 17 * GB;
  FComp[3].St.Size := 31 * GB; FComp[3].St.OnDisk := 31 * GB;
  FOsState := 0;
  ShowComp;
end;

{ ---------- quyền quản trị (chỉ khi người dùng bấm) ---------- }

procedure TMainForm.UpdateAdminButton;
begin
  if IsElevated and not (FDemo and (EnvUtf8('TCK_ADMIN') = 'warn')) then   {noi18n}
  begin
    BtnAdmin.Kind := bkOk;
    BtnAdmin.Icon := 'shield-check';
    BtnAdmin.Caption := _('Quyền quản trị');
    BtnAdmin.Hint := _('Đang chạy với quyền quản trị – quét và dọn được cả mục hệ thống. Vẫn chỉ dọn mục bạn chọn, theo đúng mức an toàn.');
    BtnAdmin.Cursor := crDefault;
  end
  else
  begin
    BtnAdmin.Kind := bkWarn;
    BtnAdmin.Icon := 'shield-alert';
    BtnAdmin.Caption := _('Chạy quyền quản trị');
    BtnAdmin.Hint := _('Mở lại tCleanKit với quyền quản trị (Windows hỏi qua UAC) để dọn cả mục hệ thống: Windows Update, tệp tạm của Windows, nén hệ điều hành… tCleanKit không bao giờ tự nâng quyền.');
  end;
  {$IFDEF WINDOWS}
  BtnAdmin.Visible := True;
  {$ELSE}
  // Linux / macOS: không mở lại bằng sudo – mục cần root có cách tự dọn bằng sudo; TCK_ADMIN=1 hiện nút ở bản mẫu để chụp ảnh
  BtnAdmin.Visible := FDemo and (EnvUtf8('TCK_ADMIN') <> '');
  {$ENDIF}
end;

procedure TMainForm.AdminClick(Sender: TObject);
var
  par: string;
begin
  if IsElevated then
  begin
    SetStatus(BtnAdmin.Hint);
    Exit;
  end;
  if ((FScanTh <> nil) or (FCleanTh <> nil) or ((FBg <> nil) and not FBg.Done) or (FBgR <> nil)) then
  begin
    SetStatus(_('Đang quét / dọn / chạy việc khác – chờ xong rồi mở lại với quyền quản trị.'));
    Exit;
  end;
  par := '';
  if (Pages.ActivePageIndex >= 0) and (Pages.ActivePageIndex <= High(TCK_PAGES)) then
    par := '--page ' + TCK_PAGES[Pages.ActivePageIndex];   {noi18n}
  if not FDemo then
    Store.Save;
  if RelaunchAsAdmin(par) then
    Close
  else
    SetStatus(_('Không mở lại được với quyền quản trị (đã huỷ hoặc tài khoản không có quyền). tCleanKit vẫn chạy như cũ.'));
end;

{ Việc cần quyền quản trị mà app chưa có: hỏi có mở lại không – không tự nâng quyền }
function TMainForm.AskAdmin(const Why: string): Boolean;
begin
  Result := False;
  {$IFDEF WINDOWS}
  if AskConfirm(Self, _('Cần quyền quản trị'), Why + LineEnding + LineEnding +
    _('Mở lại tCleanKit với quyền quản trị? Windows sẽ hỏi xác nhận (UAC); tCleanKit mở lại đúng thẻ đang xem.'),
    _('Chạy quyền quản trị'), 'shield-alert') then
  begin
    AdminClick(nil);
    Result := True;
  end;
  {$ELSE}
  SetStatus(Why + ' ' + _('Chạy tCleanKit bằng sudo hoặc dùng cách tự dọn trong thẻ Dọn tuỳ chọn.'));
  {$ENDIF}
end;

procedure TMainForm.OpenPageArg;
var
  a: TStringArray;
  i: Integer;
begin
  a := nil;
  // Arg của tck_sys (UTF-8 từ dòng lệnh UTF-16): ParamStr trên Windows là bảng mã ANSI – --root "D:\Dự án" hỏng dấu
  SetLength(a, ArgCount);
  for i := 1 to ArgCount do
    a[i - 1] := Arg(i);
  HandleArgs(a);
end;

{ tham số khi mở app / chuyển từ lần mở sau (menu chuột phải, tKit Link): --page <trang> [--drive <ổ>] [--root <thư mục>] }
procedure TMainForm.HandleArgs(const Args: TStringArray);
var
  i: Integer;
  pg, drv, root: string;
begin
  pg := '';
  drv := '';
  root := '';
  for i := 0 to High(Args) - 1 do
    if SameText(Args[i], '--page') then   {noi18n}
      pg := LowerCase(Args[i + 1])
    else if SameText(Args[i], '--drive') then   {noi18n}
      drv := Args[i + 1]
    else if SameText(Args[i], '--root') then   {noi18n}
      root := Args[i + 1];
  // menu chuột phải gửi --drive "%1" / --root "%V": với gốc ổ thành "D:\" – quy tắc tách tham số của Windows coi \" là dấu
  // nháy thật nên nhận được D:" (đường dẫn Windows không bao giờ chứa ") → bỏ dấu nháy rồi mới chuẩn hoá
  drv := Trim(StringReplace(drv, '"', '', [rfReplaceAll]));
  root := Trim(StringReplace(root, '"', '', [rfReplaceAll]));
  // nền thư mục / ổ của Explorer có thể gửi "D:" hoặc "D:\" – chuẩn hoá
  if (drv <> '') and (drv[Length(drv)] <> PathDelim) then
    drv := drv + PathDelim;
  if (root <> '') and (Length(root) > 3) then
    root := ExcludeTrailingPathDelimiter(root)
  else if (Length(root) = 2) and (root[2] = ':') then
    root := root + PathDelim;   // "D:" = thư mục hiện hành của ổ D, không phải gốc ổ
  if pg = '' then
    Exit;
  if (FScanTh <> nil) or (FCleanTh <> nil) or (FBg <> nil) or (FBgR <> nil) then
    if pg <> 'clean' then   {noi18n}
    begin
      SetStatus(_('Đang quét / dọn / chạy việc nền – đợi xong rồi thử lại lệnh từ menu chuột phải.'));
      Exit;
    end;
  if (pg = 'scan') and (drv <> '') then   {noi18n}
    StartScanDrive(drv)
  else if pg = 'projects' then   {noi18n}
  begin
    Pages.ActivePage := TsAi;
    AiNav.ActivePage := AiNav.PageAt(2);
    PagesChange(nil);
    if (root <> '') and DirectoryExists(root) and not FDemo then
    begin
      FProjRoot := root;
      FProjCancel := False;
      if StartBg(@BgProjScan, BG_PROJSCAN, Format(_('Đang tìm dự án trong %s…'), [FProjRoot])) then
        BtnProjStop.Enabled := True;
    end;
  end
  else if pg = 'compact' then   {noi18n}
  begin
    Pages.ActivePage := TsStorage;
    StoNav.ActivePage := StoNav.PageAt(1);
    PagesChange(nil);
    if (root <> '') and DirectoryExists(root) then
      if CompactRefuse(root) <> '' then
        SetStatus(CompactRefuse(root))
      else
      begin
        SetLength(FCompExtra, Length(FCompExtra) + 1);
        FCompExtra[High(FCompExtra)] := root;
        CompScanClick(nil);
      end;
  end
  else if pg = 'compactos' then   {noi18n}
  begin
    Pages.ActivePage := TsStorage;
    StoNav.ActivePage := StoNav.PageAt(1);
    PagesChange(nil);
  end
  else if pg = 'relocate' then   {noi18n}
  begin
    Pages.ActivePage := TsStorage;
    StoNav.ActivePage := StoNav.PageAt(0);
    PagesChange(nil);
  end
  else if pg = 'appsize' then   {noi18n}
  begin
    Pages.ActivePage := TsApps;
    AppNav.ActivePage := AppNav.PageAt(0);
    PagesChange(nil);
    if not FDemo then
      AppSizeScanClick(nil);
  end
  else if pg = 'recycle' then   {noi18n}
    StageShortcut(nil, SC_RECYCLE)
  else if pg = 'browser' then   {noi18n}
    StageShortcut(nil, SC_BROWSER)   // extension tKit tinsoftware (tck.browsers): Dọn tuỳ chọn lọc nhóm Trình duyệt
  else
    GoPage(pg);
end;

{ Quét rác trên một ổ (menu chuột phải ổ đĩa): chỉ quy tắc có thư mục thật nằm trên ổ đó }
procedure TMainForm.StartScanDrive(const Drive: string);
var
  idx: TIntegerArray;
  i: Integer;
  p: string;
  hit: Boolean;
begin
  if (FScanTh <> nil) or (FCleanTh <> nil) or (FDemoMode <> 0) then
    Exit;
  if FDemo then
  begin
    StartScan;
    Exit;
  end;
  idx := nil;
  for i in ApplicableIdx do
  begin
    if Rules[i].Pro and not ProAllowed(pfServer) then
      Continue;
    hit := False;
    for p in RulePaths(Rules[i]) do
      if SameText(Copy(IncludeTrailingPathDelimiter(p), 1, Length(Drive)), Drive) then
        hit := True;
    if hit then
    begin
      SetLength(idx, Length(idx) + 1);
      idx[High(idx)] := i;
    end;
  end;
  Pages.ActivePage := TsClean;
  if Length(idx) = 0 then
  begin
    SetStatus(Format(_('Trên ổ %s không có thư mục rác nào tCleanKit dọn được.'), [Drive]));
    MessageDlg(AppName, Format(_('Trên ổ %s không có thư mục rác nào tCleanKit dọn được (bộ nhớ đệm, tệp tạm… thường nằm ở ổ hệ thống).'), [Drive]) +
      LineEnding + LineEnding + _('Thử "Tìm dự án ít dùng ở đây" cho thư mục dự án trên ổ này.'), mtInformation, [mbOK], 0);
    Exit;
  end;
  FreeResults(FResults);
  FDoneNotes.Clear;
  FDoneSize.Clear;
  FScanned := False;
  Stage.SetState(ssScanning);
  SetStatus(Format(_('Đang quét rác trên ổ %s (%d nhóm)… (Esc để dừng)'), [Drive, Length(idx)]));
  FScanTh := TScanThread.Create(idx, Store.Settings.Excludes);
end;

{ mở thẻ theo tên – dùng cho --page (app tinsoftware khác gọi sang) }
procedure TMainForm.GoPage(const Pg: string);
var
  i: Integer;
begin
  for i := 0 to High(TCK_PAGES) do
    if TCK_PAGES[i] = Pg then
      Pages.ActivePageIndex := i;
  if Pg = 'system' then   // thẻ Hệ thống cũ (đã gộp vào Phần mềm) {noi18n}
  begin
    Pages.ActivePage := TsSoft;
    SoftNav.ActivePage := PgSysApps;
  end;
  if Pg = 'scan' then   {noi18n}
    StartScan;
end;

end.
