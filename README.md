# shrike-ntsc-test

Shrike-lite（RP2040 + Renesas ForgeFPGA SLG47910）でコンポジット映像（NTSC 240p、白黒）を表示するexample集です。

## examples

- `examples/ntsc_test` — テストパターン（外枠・縦バー・格子・移動ブロック）
- `examples/ntsc_icon` — Museアイコンのスクリーンセイバー風アニメーション（壁で反射しながら画面全体を移動）

## 回路

2抵抗DACで、同期チップ0V・黒約0.28V・白約0.84Vを75Ω負荷に対して作ります。

```
F0 (GPIO0) ──[660Ω]──┐
F1 (GPIO1) ──[330Ω]──┼── RCA黄色中心
GND ─────────────────── RCA黄色外側
```

設計値は620Ω／270Ω（黒約0.29V・白約0.94V）です。抵抗値は多少異なっても大丈夫で、目安は黒0.25〜0.35V、白0.8〜1.0Vです。

## 使い方

[Project-Inkwell/open-shrike](https://github.com/Project-Inkwell/open-shrike) の `examples/` にコピーして書き込みます。

```
cp -r examples/ntsc_icon /path/to/open-shrike/examples/
cd /path/to/open-shrike
PLATFORMIO_UPLOAD_PORT=/dev/cu.usbmodemXXXX make flash EXAMPLE=ntsc_icon
```

注意点:

- exampleには `fpga/` に加えて `mcu/main.cpp` が必要です
- 初回書き込みは、ファイルシステムとファームウェアの両方で手動BOOTSELが必要です
- バージョン切り替え時はソースを `touch` して再合成を強制してください（タイムスタンプ判定で省略されることがあります）
- PlatformIOがBluetooth機器のポートを誤検出することがあるため、`PLATFORMIO_UPLOAD_PORT` で指定するのが確実です
- 画面下端16ライン程度は、モニタ側スケーラの特性でノイズが出ることがあります

## タイミング

- 水平：3178サイクル（63.56µs）
- 垂直：262ライン、有効映像224ライン
- 垂直同期はセレーテッド方式、等化パルス付き
- 合成結果：199 LUT、27 FF（テストパターン版）
