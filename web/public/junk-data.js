// TỰ SINH – node scripts/sync-data.mjs từ ../data/devjunk.json (dùng chung với bản máy tính). Đừng sửa tay.
export const JUNK = {
 "version": 1,
 "date": "2026-12-16",
 "staleDays": 90,
 "skip": [
  ".git",
  ".hg",
  ".svn"
 ],
 "dirs": [
  {
   "id": "node_modules",
   "names": [
    "node_modules"
   ],
   "mark": {
    "parent": [
     "package.json"
    ]
   },
   "risk": 1,
   "type": "Node.js",
   "vi": "Thư viện Node.js (node_modules)",
   "en": "Node.js packages (node_modules)",
   "how_vi": "Xoá thư mục node_modules; khi làm lại dự án chạy npm install (hoặc yarn / pnpm install) để tải lại.",
   "how_en": "Delete node_modules; run npm install (or yarn / pnpm install) to download it again when you work on the project."
  },
  {
   "id": "js-build-cache",
   "names": [
    ".next",
    ".nuxt",
    ".svelte-kit",
    ".angular",
    ".parcel-cache",
    ".turbo",
    ".vite",
    ".astro",
    ".docusaurus"
   ],
   "mark": {
    "parent": [
     "package.json"
    ]
   },
   "risk": 0,
   "type": "Node.js",
   "vi": "Bộ nhớ đệm dựng web (.next, .nuxt, .turbo…)",
   "en": "Web build cache (.next, .nuxt, .turbo…)",
   "how_vi": "Xoá được – lần chạy dev / build sau tự tạo lại.",
   "how_en": "Safe to delete – the next dev / build run recreates it."
  },
  {
   "id": "rust-target",
   "names": [
    "target"
   ],
   "mark": {
    "parent": [
     "Cargo.toml"
    ]
   },
   "risk": 1,
   "type": "Rust",
   "vi": "Kết quả dựng Rust (target)",
   "en": "Rust build output (target)",
   "how_vi": "Trong thư mục dự án chạy cargo clean.",
   "how_en": "Run cargo clean in the project folder.",
   "cmd": "cargo clean"
  },
  {
   "id": "maven-target",
   "names": [
    "target"
   ],
   "mark": {
    "parent": [
     "pom.xml"
    ]
   },
   "risk": 1,
   "type": "Maven",
   "vi": "Kết quả dựng Maven (target)",
   "en": "Maven build output (target)",
   "how_vi": "Trong thư mục dự án chạy mvn clean.",
   "how_en": "Run mvn clean in the project folder.",
   "cmd": "mvn clean"
  },
  {
   "id": "gradle-build",
   "names": [
    "build",
    ".gradle",
    ".cxx",
    ".externalNativeBuild"
   ],
   "mark": {
    "parent": [
     "build.gradle",
     "build.gradle.kts",
     "settings.gradle",
     "settings.gradle.kts"
    ]
   },
   "risk": 1,
   "type": "Gradle / Android",
   "vi": "Kết quả dựng Gradle / Android (build, .gradle)",
   "en": "Gradle / Android build output (build, .gradle)",
   "how_vi": "Trong thư mục dự án chạy gradlew clean (hoặc Build › Clean Project trong Android Studio).",
   "how_en": "Run gradlew clean in the project folder (or Build › Clean Project in Android Studio).",
   "cmd": "gradlew clean"
  },
  {
   "id": "flutter-build",
   "names": [
    "build",
    ".dart_tool"
   ],
   "mark": {
    "parent": [
     "pubspec.yaml"
    ]
   },
   "risk": 0,
   "type": "Flutter / Dart",
   "vi": "Kết quả dựng Flutter (build, .dart_tool)",
   "en": "Flutter build output (build, .dart_tool)",
   "how_vi": "Trong thư mục dự án chạy flutter clean.",
   "how_en": "Run flutter clean in the project folder.",
   "cmd": "flutter clean"
  },
  {
   "id": "dotnet-obj",
   "names": [
    "obj"
   ],
   "mark": {
    "parentExt": [
     ".csproj",
     ".fsproj",
     ".vbproj"
    ]
   },
   "risk": 0,
   "type": ".NET",
   "vi": "Tệp trung gian .NET (obj)",
   "en": ".NET intermediate files (obj)",
   "how_vi": "Xoá được – lần dựng sau tự tạo lại (dotnet clean, hoặc Build › Clean Solution trong Visual Studio).",
   "how_en": "Safe to delete – the next build recreates it (dotnet clean, or Build › Clean Solution in Visual Studio).",
   "cmd": "dotnet clean"
  },
  {
   "id": "dotnet-bin",
   "names": [
    "bin"
   ],
   "mark": {
    "parentExt": [
     ".csproj",
     ".fsproj",
     ".vbproj"
    ]
   },
   "risk": 1,
   "type": ".NET",
   "vi": "Kết quả dựng .NET (bin)",
   "en": ".NET build output (bin)",
   "how_vi": "Chương trình đã dựng – xoá thì phải dựng lại (dotnet build). Giữ lại nếu đang dùng bản trong bin.",
   "how_en": "Built program – rebuild with dotnet build after deleting. Keep it if you run the copy in bin.",
   "cmd": "dotnet clean"
  },
  {
   "id": "py-cache",
   "names": [
    "__pycache__",
    ".pytest_cache",
    ".mypy_cache",
    ".ruff_cache",
    ".hypothesis"
   ],
   "mark": {},
   "risk": 0,
   "type": "Python",
   "vi": "Bộ nhớ đệm Python (__pycache__, .pytest_cache…)",
   "en": "Python caches (__pycache__, .pytest_cache…)",
   "how_vi": "Xoá được – Python và công cụ kiểm thử tự tạo lại.",
   "how_en": "Safe to delete – Python and test tools recreate them."
  },
  {
   "id": "py-venv",
   "names": [
    ".venv",
    "venv",
    "env",
    ".env"
   ],
   "mark": {
    "self": [
     "pyvenv.cfg"
    ]
   },
   "risk": 1,
   "type": "Python",
   "vi": "Môi trường ảo Python (.venv)",
   "en": "Python virtual environment (.venv)",
   "how_vi": "Xoá thư mục; tạo lại bằng python -m venv .venv rồi pip install -r requirements.txt.",
   "how_en": "Delete the folder; recreate with python -m venv .venv and pip install -r requirements.txt."
  },
  {
   "id": "py-tox",
   "names": [
    ".tox",
    ".nox"
   ],
   "mark": {
    "parent": [
     "tox.ini",
     "noxfile.py",
     "pyproject.toml",
     "setup.cfg"
    ]
   },
   "risk": 0,
   "type": "Python",
   "vi": "Môi trường kiểm thử tox / nox",
   "en": "tox / nox test environments",
   "how_vi": "Xoá được – tox / nox tự tạo lại.",
   "how_en": "Safe to delete – tox / nox recreate them."
  },
  {
   "id": "cocoapods",
   "names": [
    "Pods"
   ],
   "mark": {
    "parent": [
     "Podfile"
    ]
   },
   "risk": 1,
   "type": "iOS / CocoaPods",
   "vi": "Thư viện CocoaPods (Pods)",
   "en": "CocoaPods libraries (Pods)",
   "how_vi": "Xoá thư mục Pods; chạy pod install để tải lại.",
   "how_en": "Delete Pods; run pod install to download them again.",
   "cmd": "pod install"
  },
  {
   "id": "xcode-derived",
   "names": [
    "DerivedData"
   ],
   "mark": {},
   "risk": 0,
   "type": "Xcode",
   "vi": "Dữ liệu dựng Xcode (DerivedData)",
   "en": "Xcode build data (DerivedData)",
   "how_vi": "Xoá được – Xcode tự tạo lại (Product › Clean Build Folder).",
   "how_en": "Safe to delete – Xcode recreates it (Product › Clean Build Folder)."
  },
  {
   "id": "php-vendor",
   "names": [
    "vendor"
   ],
   "mark": {
    "parent": [
     "composer.json"
    ]
   },
   "risk": 1,
   "type": "PHP / Composer",
   "vi": "Thư viện Composer (vendor)",
   "en": "Composer packages (vendor)",
   "how_vi": "Xoá thư mục vendor; chạy composer install để tải lại.",
   "how_en": "Delete vendor; run composer install to download it again.",
   "cmd": "composer install"
  },
  {
   "id": "terraform",
   "names": [
    ".terraform"
   ],
   "mark": {
    "parentExt": [
     ".tf"
    ]
   },
   "risk": 1,
   "type": "Terraform",
   "vi": "Provider Terraform (.terraform)",
   "en": "Terraform providers (.terraform)",
   "how_vi": "Xoá thư mục; chạy terraform init để tải lại provider.",
   "how_en": "Delete the folder; run terraform init to download providers again.",
   "cmd": "terraform init"
  },
  {
   "id": "elixir-build",
   "names": [
    "_build",
    "deps"
   ],
   "mark": {
    "parent": [
     "mix.exs"
    ]
   },
   "risk": 1,
   "type": "Elixir",
   "vi": "Kết quả dựng Elixir (_build, deps)",
   "en": "Elixir build output (_build, deps)",
   "how_vi": "Xoá được; chạy mix deps.get và mix compile để dựng lại.",
   "how_en": "Delete; run mix deps.get and mix compile to rebuild.",
   "cmd": "mix deps.get"
  },
  {
   "id": "haskell-stack",
   "names": [
    ".stack-work",
    "dist-newstyle"
   ],
   "mark": {
    "parent": [
     "stack.yaml"
    ],
    "parentExt": [
     ".cabal"
    ]
   },
   "risk": 1,
   "type": "Haskell",
   "vi": "Kết quả dựng Haskell (.stack-work)",
   "en": "Haskell build output (.stack-work)",
   "how_vi": "Xoá được – stack / cabal build dựng lại.",
   "how_en": "Safe to delete – stack / cabal build rebuilds it."
  },
  {
   "id": "zig-cache",
   "names": [
    "zig-cache",
    ".zig-cache",
    "zig-out"
   ],
   "mark": {
    "parent": [
     "build.zig"
    ]
   },
   "risk": 0,
   "type": "Zig",
   "vi": "Bộ nhớ đệm Zig",
   "en": "Zig cache",
   "how_vi": "Xoá được – zig build tạo lại.",
   "how_en": "Safe to delete – zig build recreates it."
  },
  {
   "id": "elm-stuff",
   "names": [
    "elm-stuff"
   ],
   "mark": {
    "parent": [
     "elm.json"
    ]
   },
   "risk": 0,
   "type": "Elm",
   "vi": "Bộ nhớ đệm Elm (elm-stuff)",
   "en": "Elm cache (elm-stuff)",
   "how_vi": "Xoá được – elm make tạo lại.",
   "how_en": "Safe to delete – elm make recreates it."
  }
 ]
};
