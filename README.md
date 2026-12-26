# Linux 4.19.325-cip137 для Xiaomi Pad 6 (`pipa`)

Исходники и сборочные скрипты для Xiaomi Pad 6 с HyperOS `OS2.0.16.0.UMZMIXM`. База — ветка `17-hyperos4` проекта `utziacre/android_kernel_xiaomi_pipa`, коммит [`667ffa9c8f822b14373aaa3ea9da8544a9119058`](https://github.com/utziacre/android_kernel_xiaomi_pipa/commit/667ffa9c8f822b14373aaa3ea9da8544a9119058). Для сравнения использовалась официальная ветка Xiaomi [`pipa-t-oss`](https://github.com/MiCode/Xiaomi_Kernel_OpenSource/tree/pipa-t-oss).

## Обновление CIP

В этой ветке к ядру для HyperOS 2 применена разница между официальными выпусками [v4.19.325-cip136](https://gitlab.com/cip-project/cip-kernel/linux-cip/-/tags/v4.19.325-cip136) и [v4.19.325-cip137](https://gitlab.com/cip-project/cip-kernel/linux-cip/-/tags/v4.19.325-cip137). База обновлена с `st20` до `st21`. Остались действующие настройки планировщика, драйвер камеры для планшета, профиль Wi-Fi QCA6390 и автозагрузка модулей.

## Отличия от штатного ядра HyperOS

База сравнения — глобальная HyperOS `OS2.0.16.0.UMZMIXM` на Android 14 со штатным ядром `4.19.157-perf-g240e1d0a5f52`.

- **Linux 4.19.325-cip137 / st21.** Обновлена база ядра и перенесены патчи сопровождения CIP для Linux 4.19.
- **Сборка Clang и LLD 18.** Внесены исправления совместимости ARM64. Повседневная конфигурация собирается без LTO.
- **UFS WriteBooster.** Драйвер проверяет, что накопитель поддерживает функцию и имеет выделенный общий буфер. На Pad 6 буфер включается при загрузке, а сброс буфера в Hibern8 остаётся активным.
- **Multi-Gen LRU.** MGLRU включён при загрузке. ZRAM использует LZ4, параметр `min_ttl_ms` оставлен равным нулю.
- **Энергоэффективность.** TEO выбирает состояния простоя процессора. Режим энергоэффективных рабочих очередей включён по умолчанию.
- **TCP CUBIC, BBR и FQ.** CUBIC работает по умолчанию. BBR доступен для переключения, а FQ собран в ядро.
- **Аппаратное декодирование и журналы.** Драйвер Qualcomm сохранён. Штатные сообщения о пробуждениях Wi-Fi и открытии видеосессии переведены на уровень отладки. Отключена отладочная трассировка Adreno CoreSight.
- **Драйверы Pad 6.** Выбран планшетный драйвер `camera-xiaomi-tablet`. Доступны Wi-Fi QCA6390, exFAT, аудиостек Qualcomm и драйвер Novatek NT36532 для сенсорного экрана и стилуса.
- **Десять модулей с проверкой ABI.** Модули собраны вместе с ядром. Упаковщик сверяет версии символов по `Module.symvers` и добавляет автозагрузку модулей в ramdisk через уже установленный Magisk.

Binder в базовых исходниках уже содержит все 11 обработчиков ioctl из [Android 13 на Linux 5.10](https://android.googlesource.com/kernel/common/+/a06fcf7c2c720f89d006f2679adec058833bc4db/drivers/android/) и дополнительно поддерживает `BINDER_GET_EXTENDED_ERROR`.

## Ветки

- [CIP 137 / st21](https://github.com/livedten/android_kernel_xiaomi_pipa/tree/pipa-hyperos2-cip137) — актуальная версия для Pad 6.
- [CIP 136 / st20](https://github.com/livedten/android_kernel_xiaomi_pipa/tree/pipa-hyperos2-4.19.325) — предыдущая версия для той же прошивки.

## Сборка

Команды рассчитаны на Ubuntu 24.04 или Ubuntu 24.04 в WSL 2. Храните дерево ядра и каталог сборки в файловой системе Linux.

```bash
sudo apt update
sudo apt install git build-essential clang-18 llvm-18 lld-18 \
  binutils-aarch64-linux-gnu bc bison flex cpio kmod python3 \
  libssl-dev libelf-dev rsync device-tree-compiler
```

Запускайте сборку из корня ветки `pipa-hyperos2-cip137`:

```bash
bash pipa-build/scripts/build.sh "$PWD" "$HOME/build/pipa-4.19.325-cip137"
```

[Патч адаптации Pad 6 до обновления CIP](pipa-build/patches/pipa-4.19.325.patch) доступен для переноса в отдельное дерево.

Результат включает `arch/arm64/boot/Image`, `Module.symvers` и десять модулей. Скрипт использует конфигурацию `pipa_stock_defconfig` и собирает ядро без KernelSU.

### Экспериментальные ThinLTO и Polly

```bash
PIPA_THINLTO=1 bash pipa-build/scripts/build.sh "$PWD" "$HOME/build/pipa-cip137-thinlto"
PIPA_POLLY=1 bash pipa-build/scripts/build.sh "$PWD" "$HOME/build/pipa-cip137-polly"
```

Сборки с ThinLTO прошли линковку и проверку CRC десяти модулей. После разовой загрузки планшет не появился в ADB ни со штатными параметрами ThinLTO, ни с `--lto-O1`. Вариант с Polly проверен сборкой.

## Разовая загрузка

Для сборки тестового образа нужен собственный дамп активного boot-раздела с заголовком v3 и ramdisk, уже пропатченным Magisk. Скрипт переносит ramdisk из этого файла, добавляет автозагрузку собранных модулей через существующий контекст Magisk и проверяет версии символов модулей. Он создаёт новый файл на ПК.

```bash
python3 pipa-build/scripts/repack-test-boot.py /path/to/your/boot.img \
  "$HOME/build/pipa-4.19.325-cip137" "$HOME/build/pipa-4.19.325-cip137-test.img"
```

На разблокированном `pipa` тест проводился через `fastboot boot` из RAM. Перед тестом сохраните исходный boot-раздел. Обычная перезагрузка после такого теста вернёт ядро, записанное в активном слоте.

## Результаты проверки

- На HyperOS `OS2.0.16.0.UMZMIXM` сборка `4.19.325-cip137-rt140-st21-perf-g43dfc69144e6` проверена разовой загрузкой и после записи в `boot_a`. Android завершил загрузку, Magisk предоставил root, SELinux остался в режиме Enforcing. SHA-256 считанного образа из `boot_a` совпал с хешем файла на ПК.
- Загружены десять модулей. Wi-Fi подключился, USB-зарядка была активна. Android обнаружил четыре камеры, звуковую карту и стилус.
- Подтверждены WriteBooster, MGLRU (`0x0003`), TEO, энергоэффективные очереди и CUBIC с доступным BBR. В отдельной проверке WriteBooster остался включён после записи 64 МиБ.
- При разовой загрузке аппаратный декодер `OMX.qcom.video.decoder.avc` декодировал 120 кадров H.264. Сообщение об открытии видеосессии в журнале не появилось.

Расход батареи и частоту перезапуска приложений при нехватке памяти пока не измеряли.

Правки ядра распространяются на условиях GPL-2.0. Лицензия исходного дерева указана в [COPYING](COPYING). Свой `boot.img` и файлы штатной прошивки храните локально.
