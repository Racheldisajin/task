Betul, perintah awal kamu masih terlalu “rasa ngobrol”, jadi Codex bisa salah nangkap antara **project category**, **label tipe kategori**, dan **data yang muncul di /projects**. Pakai prompt di bawah ini saja supaya Codex dipaksa kerja berdasarkan alur data, bukan cuma utak-atik UI. Ini aku bikin dengan batasan jelas supaya dia tidak sembarangan edit sidebar/layout lagi.

```md
TASK: Rapikan fitur Project Categories agar benar-benar CRUD, support custom label/type, dan terhubung ke halaman /projects create + preview.

KONTEKS:
Saat ini di Settings ada section "Project Categories". Setiap project category punya nama kategori, misalnya:
- Development
- Design
- Marketing
- Infrastructure
- Internal
- Client Project
- Enterprise
- Personal Project

Setiap category juga punya label/type/scope, misalnya:
- Perusahaan
- Unit Bisnis
- Brand
- Produk
- Project
- Personal
- Lainnya

JANGAN menganggap label/type/scope ini sebagai enum mati. User harus tetap bisa memilih opsi default di atas, tetapi juga harus bisa menambahkan label/type/scope manual di luar opsi default tersebut.

TUJUAN UTAMA:
1. Project Categories harus tetap bisa CRUD.
2. Saat membuat atau mengedit project category, user bisa mengisi:
   - nama category
   - label/type/scope category
3. Label/type/scope default yang wajib tersedia:
   - Perusahaan
   - Unit Bisnis
   - Brand
   - Produk
   - Project
   - Personal
   - Lainnya
4. User juga bisa menambahkan label/type/scope manual selain daftar default di atas.
5. Data category + label/type/scope harus tersimpan, bukan hanya tampil di UI.
6. Data ini harus dipakai di halaman /projects, baik saat create project maupun preview/detail project.

DETAIL IMPLEMENTASI SETTINGS:
- Cari dulu implementasi Settings Project Categories yang sekarang dipakai.
- Jangan refactor besar-besaran dan jangan mengubah sidebar, layout admin, atau navigation kecuali benar-benar diperlukan.
- Di section Project Categories, setiap category harus tampil sebagai chip/card yang memperlihatkan:
  - nama category
  - badge label/type/scope
  - tombol Edit
  - tombol Delete
- Form tambah category harus punya:
  - input nama category
  - dropdown atau combobox untuk label/type/scope
- Dropdown/combobox label/type/scope harus menampilkan default options:
  Perusahaan, Unit Bisnis, Brand, Produk, Project, Personal, Lainnya.
- Selain default options, user harus bisa mengetik/menambahkan custom label/type/scope sendiri.
- Edit category harus bisa mengubah nama category dan label/type/scope.
- Delete category harus mengikuti pola delete yang sudah ada di project ini.
- Existing categories jangan hilang saat migration/update.

DETAIL DATA / API / DATABASE:
- Inspect dulu pola data project categories yang sudah ada.
- Kalau sudah ada API/settings storage untuk project categories, extend field-nya agar menyimpan label/type/scope.
- Kalau butuh migration, tambahkan field yang fleksibel sebagai string, misalnya `scope`, `type`, atau `label`, jangan enum kaku.
- Gunakan naming yang paling konsisten dengan codebase yang sudah ada.
- Pastikan default seed/fallback tetap aman untuk data lama.
- Untuk data lama yang belum punya label/type/scope, fallback ke "Lainnya".
- Jangan hardcode hanya di komponen UI. Data harus mengalir dari storage/API/settings yang sebenarnya.

DETAIL INTEGRASI KE /projects:
- Di halaman /projects create/edit form, field Project Category harus mengambil daftar category dari Settings Project Categories.
- Saat user memilih category, tampilkan juga badge label/type/scope milik category tersebut.
- Contoh:
  Jika user memilih "Development" dan category itu memiliki label "Produk", maka di create form harus terlihat:
  Development [Produk]
- Saat project disimpan, simpan relasi/nilai category dengan benar sesuai pola data project yang ada.
- Di preview/detail/card/table project, tampilkan category dan label/type/scope-nya.
- Contoh tampilan preview:
  Category: Development
  Type/Scope: Produk
  atau bisa dalam bentuk badge: Development [Produk]
- Jika project lama hanya punya nama category tanpa label/type/scope, tampilkan fallback label dari category settings. Kalau tetap tidak ditemukan, tampilkan "Lainnya".

ACCEPTANCE CRITERIA:
- Saya bisa menambahkan Project Category baru dari Settings.
- Saya bisa memilih label/type/scope dari default options.
- Saya bisa menambahkan label/type/scope custom/manual.
- Saya bisa edit nama category dan label/type/scope.
- Saya bisa delete category.
- Category yang sudah dibuat muncul di /projects create form.
- Saat memilih category di /projects create form, label/type/scope ikut terlihat.
- Saat project dibuat, preview/detail project juga memperlihatkan category dan label/type/scope.
- Contoh wajib berhasil:
  1. Buat category "Development" dengan label "Produk".
  2. Buka /projects create.
  3. Pilih "Development".
  4. UI harus menampilkan bahwa Development memiliki label "Produk".
  5. Setelah project dibuat, preview/detail project juga menampilkan "Development" dan "Produk".
- Contoh custom wajib berhasil:
  1. Buat category "AI Automation" dengan label custom "Automation".
  2. Buka /projects create.
  3. Pilih "AI Automation".
  4. UI harus menampilkan "Automation".
  5. Preview/detail project juga harus menampilkan "Automation".

BATASAN PENTING:
- Jangan mengubah desain global aplikasi.
- Jangan mengubah sidebar/admin layout/settings menu kecuali memang ada bug langsung terkait fitur ini.
- Jangan menghapus data dummy/default yang sudah ada.
- Jangan mengganti konsep Project Categories menjadi static select biasa.
- Jangan membuat label/type/scope hanya muncul di Settings tetapi tidak tersimpan.
- Jangan membuat solusi sementara yang hanya hardcode di frontend.
- Ikuti pola coding, styling, API, dan database yang sudah ada di project ini.

SETELAH SELESAI:
- Jalankan build/lint/typecheck yang tersedia di package.json.
- Berikan daftar file yang diubah.
- Jelaskan singkat alur data dari Settings Project Categories sampai muncul di /projects create dan preview.
```

Kalau mau lebih tegas lagi ke Codex, tambahkan kalimat ini di paling atas: **“Sebelum edit, baca dulu file terkait Project Categories, Settings, project create form, project preview/detail, API projects, dan schema/migration. Jangan langsung edit file layout/sidebar.”** Ini penting karena dari screenshot terlihat dia malah sempat menyentuh `AdminLayout.tsx`, `SettingsMenu.tsx`, dan `Sidebar.tsx`, padahal problem utamanya ada di data category dan integrasi ke `/projects`. Dengan prompt ini, dia harusnya lebih fokus ke alur CRUD dan relasi category → label/type/scope → project create/preview.
