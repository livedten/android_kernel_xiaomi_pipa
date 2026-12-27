# pipa

Автономный профиль для Xiaomi Pad 6 формирует версию `4.19.325-pipa-r2` на базе CIP 137.

В этом профиле Bluetooth UART и десять драйверов прежнего профиля входят в kernel `Image`. GENI-консоль отключена. Для упаковки нужен штатный `boot.img` версии 3 из HyperOS `OS2.0.16.0.UMZMIXM`.

```bash
bash pipa-build/scripts/build.sh . /path/to/clean-output
python3 pipa-build/scripts/repack-test-boot.py /path/to/stock/boot.img \
    /path/to/clean-output /path/to/pipa-boot-test.img --stock-ramdisk
```

Упаковка сохраняет штатный ramdisk побайтно. Неподписанный образ предназначен для будущей разовой проверки загрузки на разблокированном планшете.

Исходники и сборочные скрипты для Xiaomi Pad 6 с HyperOS `OS2.0.16.0.UMZMIXM`. База — ветка `17-hyperos4` проекта `utziacre/android_kernel_xiaomi_pipa`, коммит [`667ffa9c8f822b14373aaa3ea9da8544a9119058`](https://github.com/utziacre/android_kernel_xiaomi_pipa/commit/667ffa9c8f822b14373aaa3ea9da8544a9119058). Для сравнения использовалась официальная ветка Xiaomi [`pipa-t-oss`](https://github.com/MiCode/Xiaomi_Kernel_OpenSource/tree/pipa-t-oss).

## Обновление CIP

В этой ветке к ядру для HyperOS 2 применена разница между официальными выпусками [v4.19.325-cip136](https://gitlab.com/cip-project/cip-kernel/linux-cip/-/tags/v4.19.325-cip136) и [v4.19.325-cip137](https://gitlab.com/cip-project/cip-kernel/linux-cip/-/tags/v4.19.325-cip137). База обновлена с `st20` до `st21`. Остались действующие настройки планировщика, драйвер камеры для планшета, профиль Wi-Fi QCA6390 и автозагрузка модулей.

## Отличия от штатного ядра HyperOS

База сравнения — глобальная HyperOS `OS2.0.16.0.UMZMIXM` на Android 14 со штатным ядром `4.19.157-perf-g240e1d0a5f52`.

- **Linux 4.19.325-cip137 / st21.** Обновлена база ядра и перенесены патчи сопровождения CIP для Linux 4.19.
- **Clang/LLD 21.1.8 и ThinLTO.** Ядро и модули собираются с ThinLTO. Polly оптимизирует `ZSTD_compressStream_generic` в отдельном нативном ARM64-объекте. KASLR и RELR включены.
- **UFS WriteBooster.** Драйвер проверяет, что накопитель поддерживает функцию и имеет выделенный общий буфер. На Pad 6 буфер включается при загрузке, а сброс буфера в Hibern8 остаётся активным.
- **Multi-Gen LRU.** MGLRU включён при загрузке. ZRAM использует LZ4, параметр `min_ttl_ms` оставлен равным нулю.
- **Энергоэффективность.** TEO выбирает состояния простоя процессора. Режим энергоэффективных рабочих очередей включён по умолчанию.
- **TCP CUBIC, BBR и FQ.** CUBIC работает по умолчанию. BBR доступен для переключения, а FQ собран в ядро.
- **Аппаратное декодирование и журналы.** Драйвер Qualcomm сохранён. Штатные сообщения о пробуждениях Wi-Fi и открытии видеосессии переведены на уровень отладки. Отключена отладочная трассировка Adreno CoreSight.
- **Драйверы Pad 6.** Выбран планшетный драйвер `camera-xiaomi-tablet`. Доступны Wi-Fi QCA6390, exFAT, аудиостек Qualcomm и драйвер Novatek NT36532 для сенсорного экрана и стилуса.
- **Десять модулей с проверкой ABI.** Модули собраны вместе с ядром. Упаковщик сверяет версии символов по `Module.symvers` и добавляет автозагрузку модулей в ramdisk через уже установленный Magisk.

Binder в базовых исходниках уже содержит все 11 обработчиков ioctl из [Android 13 на Linux 5.10](https://android.googlesource.com/kernel/common/+/a06fcf7c2c720f89d006f2679adec058833bc4db/drivers/android/) и дополнительно поддерживает `BINDER_GET_EXTENDED_ERROR`.

## 📦 Готовая сборка

В выпуске есть `Image`, десять модулей, `Module.symvers`, итоговая `.config`, упаковщик boot v3 и SHA-256 архива. Для упаковки нужен собственный исходный `boot.img` этой прошивки, уже пропатченный Magisk. Пошаговая инструкция находится в архиве. [Скачать выпуск Clang 21](https://github.com/livedten/android_kernel_xiaomi_pipa/releases/tag/pipa-cip137-clang21-r1)

## Ветки

- [CIP 137 / st21](https://github.com/livedten/android_kernel_xiaomi_pipa/tree/pipa-hyperos2-cip137) — актуальная версия для Pad 6.
- [CIP 136 / st20](https://github.com/livedten/android_kernel_xiaomi_pipa/tree/pipa-hyperos2-4.19.325) — предыдущая версия для той же прошивки.

## Сборка

Команды рассчитаны на Ubuntu 24.04 или WSL 2. Установите Clang, LLD и утилиты LLVM версии 21 из [репозитория LLVM](https://apt.llvm.org/) и зависимости сборки:

```bash
sudo apt install git build-essential clang-21 llvm-21 lld-21 \
  binutils-aarch64-linux-gnu bc bison flex cpio kmod python3 \
  libssl-dev libelf-dev rsync device-tree-compiler
bash pipa-build/scripts/build.sh "$PWD" "$HOME/build/pipa-cip137-clang21-r1"
```

Скрипт выбирает `/usr/lib/llvm-21/bin`. Для отдельной установки передайте её каталог `bin` через `LLVM_BIN`. Сборка включает `Image`, `Module.symvers` и десять модулей.

[Патч адаптации Pad 6 до обновления CIP](pipa-build/patches/pipa-4.19.325.patch) доступен для переноса в отдельное дерево.

Свежая пересборка по тому же профилю завершилась, но её образ не дошёл до ADB при разовой проверке. Для установки используйте проверенное ядро и модули из Release. Polly применяется при компиляции одной функции сжатия Zstandard. Глобальный запуск Polly в LLD не прошёл загрузочные тесты. ZRAM использует LZ4. В `/proc/config.gz` это дерево публикует исходный `pipa_stock_defconfig`, итоговая конфигурация Clang/ThinLTO находится в `.config` релизного архива.

## Разовая загрузка

Для сборки тестового образа нужен собственный исходный boot v3 этой прошивки с ramdisk, уже пропатченным Magisk. Скрипт переносит ramdisk из этого файла, добавляет автозагрузку собранных модулей через существующий контекст Magisk и проверяет версии символов модулей. Он создаёт новый файл на ПК.

```bash
python3 pipa-build/scripts/repack-test-boot.py /path/to/your/boot.img \
  "$HOME/build/pipa-cip137-clang21-r1" "$HOME/build/pipa-cip137-clang21-r1-test.img"
```

На разблокированном `pipa` тест проводился через `fastboot boot` из RAM. Перед тестом сохраните исходный boot-раздел. Обычная перезагрузка после такого теста вернёт ядро, записанное в активном слоте.

## ✅ Результаты проверки

- На HyperOS `OS2.0.16.0.UMZMIXM` проверена сборка `4.19.325-cip137-rt140-st21-perf-polly-zstd-native-g3dd24126cab6`. Этот образ дважды загрузился через `fastboot boot`, затем проверен после установки в `boot_a`. Подтверждены Clang/LLD 21.1.8, Magisk root и SELinux Enforcing. SHA-256 считанного образа `boot_a` совпал с хешем файла на ПК. В Release опубликован пакет именно этой проверенной сборки с исходным коммитом `3dd24126c`.
- Загружены десять модулей. Wi-Fi подключился, USB-зарядка была активна. Android обнаружил четыре камеры, звуковую карту и стилус.
- Подтверждены WriteBooster, MGLRU (`0x0003`), TEO, энергоэффективные очереди и CUBIC с доступным BBR.
- После прошивки аппаратный декодер `OMX.qcom.video.decoder.avc` декодировал 120 кадров H.264 в тестовом ролике.

Правки ядра распространяются на условиях GPL-2.0. Лицензия исходного дерева указана в [COPYING](COPYING). Свой `boot.img` и файлы штатной прошивки храните локально.
