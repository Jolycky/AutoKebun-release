# Garden Voice Toolkit Auto

Skrip otomatisasi sisi klien (client side) untuk map Roblox **Garden Voice**,
dibuat sebagai proyek belajar Luau/Roblox scripting.

## Pakai

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/Jolycky/AutoKebun-release/main/AutoKebun.lua"))()
```

## Catatan belajar

Proyek ini jadi latihan memahami bagaimana game Roblox dibagi antara client dan server.

- **Client vs server**: client hanya mengirim permintaan (RemoteEvent / RemoteFunction), server yang memutuskan hasilnya. Karena itu pelanggaran aturan server, misalnya mengirim reel terlalu cepat, ditolak server (`invalid`) walau dari sisi client terlihat berhasil.
- **Layanan berbasis Knit**: logika game dipecah menjadi service (memancing, bertani, ternak) yang dipanggil lewat promise. Hasilnya dibaca dengan `:await()` yang mengembalikan `(ok, value)`.
- **Atribut sebagai state**: banyak status (streak, waktu panen, hama) disimpan sebagai Attribute pada Player atau Instance, jadi bisa dipantau dengan `GetAttributeChangedSignal`.
- **Penjadwalan kooperatif**: beberapa loop (mancing, farming, hama, ternak) berbagi satu karakter. Mereka berkoordinasi lewat flag status supaya tidak saling menimpa, misalnya teleport farming yang membatalkan lemparan pancing.
- **Timing itu penting**: jeda 0,4 dtk membuat sekitar 12% reel ditolak, jeda 1,2 dtk membuat 0 dari 22 gagal. Selalu ukur dengan data, jangan menebak.
- **Debugging dengan bisect**: matikan fitur satu per satu dan hitung kejadian (tool terlepas, streak turun) sampai penyebab ketemu.
- **Raycast dan fisika**: `RaycastParams.RespectCanCollide` mencegah karakter berdiri di atas part yang tidak solid.
- **Tooling**: Luau, Rayfield untuk UI, dan penyimpanan konfigurasi lewat file JSON.

## Catatan

Ini proyek belajar pribadi. Pemakaian skrip pihak ketiga bisa melanggar aturan game dan berisiko akun dikenai sanksi. Gunakan dengan risiko sendiri.
