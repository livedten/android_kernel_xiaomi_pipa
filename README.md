# Linux 4.19.325-cip137 для Xiaomi Pad 6 (`pipa`)

Исходники и сборочные скрипты для Xiaomi Pad 6 с HyperOS `OS2.0.16.0.UMZMIXM`. База — ветка `17-hyperos4` проекта `utziacre/android_kernel_xiaomi_pipa`, коммит [`667ffa9c8f822b14373aaa3ea9da8544a9119058`](https://github.com/utziacre/android_kernel_xiaomi_pipa/commit/667ffa9c8f822b14373aaa3ea9da8544a9119058). Для сравнения использовалась официальная ветка Xiaomi [`pipa-t-oss`](https://github.com/MiCode/Xiaomi_Kernel_OpenSource/tree/pipa-t-oss).

## Обновление CIP

В этой ветке к ядру для HyperOS 2 применена разница между официальными выпусками [v4.19.325-cip136](https://gitlab.com/cip-project/cip-kernel/linux-cip/-/tags/v4.19.325-cip136) и [v4.19.325-cip137](https://gitlab.com/cip-project/cip-kernel/linux-cip/-/tags/v4.19.325-cip137). База обновлена с `st20` до `st21`. Остались действующие настройки планировщика, драйвер камеры для планшета, профиль Wi-Fi QCA6390 и автозагрузка модулей.

## Отличия от штатного ядра HyperOS

База сравнения — глобальная HyperOS `OS2.0.16.0.UMZMIXM` на Android 14 со штатным ядром `4.19.157-perf-g240e1d0a5f52`.

| Что | Штатная HyperOS | Эта сборка |
| --- | --- | --- |
| Ядро | Linux 4.19.157, сборка Xiaomi | Linux 4.19.325 с патчами сопровождения CIP для ветки 4.19 |
| Модули | Готовые модули Xiaomi для ABI штатного ядра | Десять модулей собраны вместе с ядром. Упаковщик сверяет ABI по `Module.symvers` и добавляет автозагрузку в ramdisk через уже установленный Magisk |
| Камера и перо | Драйверы штатной прошивки | Выбран планшетный драйвер камеры `camera-xiaomi-tablet`. Сохранён драйвер Novatek NT36532 для сенсорного экрана и стилуса |
| Wi-Fi, exFAT и звук | Штатные драйверы и модули | Wi-Fi QCA6390 и exFAT собраны как `wlan.ko` и `exfat.ko`. Аудиостек Qualcomm и драйверы усилителей встроены в ядро |

В сборке применены правки конфигурации и совместимости для ARM64 Clang 18. Отладочная трассировка Adreno CoreSight отключена. Полный PREEMPT_RT выключен. В проверенной установке менялся только `boot_a`. Использовались штатные `vendor_boot`, `dtbo` и системные разделы HyperOS.

## ThinLTO и WriteBooster

По умолчанию Clang 18 собирает ядро с WriteBooster. ThinLTO и Polly доступны как экспериментальные варианты. Polly выполняется в LLVM-бэкенде при линковке ядра и модулей. Используйте отдельный выходной каталог для каждого варианта.

```bash
bash pipa-build/scripts/build.sh "$PWD" "$HOME/build/pipa-cip137-wb"
PIPA_THINLTO=1 bash pipa-build/scripts/build.sh "$PWD" "$HOME/build/pipa-cip137-thinlto"
PIPA_POLLY=1 bash pipa-build/scripts/build.sh "$PWD" "$HOME/build/pipa-cip137-polly"
```

Первая сборка с ThinLTO прошла компиляцию и проверку CRC модулей, но после разовой загрузки планшет не появился в ADB. Для повседневной сборки используется прежний режим Clang.

Драйвер UFS включает WriteBooster на Pad 6, когда дескриптор устройства подтверждает поддержку функции и выделение общего буфера. Драйвер сохраняет флаг при изменении частоты контроллера и использует имеющийся механизм сброса буфера в Hibern8.

Сборка `4.19.325-cip137-rt140-st21-perf-g30d5c79dbb59` прошла разовую загрузку на HyperOS `OS2.0.16.0.UMZMIXM`. Загружены все десять модулей, Android увидел четыре камеры, а SELinux остался в режиме Enforcing. При повторной проверке Wi-Fi подключился автоматически, USB-зарядка была активна. Флаги `wb_enable` и `wb_flush_during_h8` показали `true`. Флаг `wb_enable` остался включён после записи 64 МиБ и паузы. После перезагрузки планшет вернулся на установленное ядро CIP 137, хеш записанного образа `boot_a` совпал.

Текущий Binder уже содержит все 11 реализованных обработчиков ioctl из [Android 13 на Linux 5.10](https://android.googlesource.com/kernel/common/+/a06fcf7c2c720f89d006f2679adec058833bc4db/drivers/android/) и дополнительно поддерживает `BINDER_GET_EXTENDED_ERROR`. Код Binder сохранён.

## Multi-Gen LRU

Отдельный профиль включает встроенный в дерево MGLRU при загрузке (`CONFIG_LRU_GEN=y`, `CONFIG_LRU_GEN_ENABLED=y`). Для сборки с WriteBooster и MGLRU используйте:

```bash
PIPA_MGLRU=1 bash pipa-build/scripts/build.sh "$PWD" "$HOME/build/pipa-cip137-mglru"
```

Сборка `4.19.325-cip137-rt140-st21-perf-mglru-gf3df6c2d83bc` прошла разовую загрузку на Pad 6. В `/sys/kernel/mm/lru_gen/enabled` получено `0x0003`, в `min_ttl_ms` — `0`. Загружены десять модулей. Подтверждены WriteBooster, подключение Wi-Fi, USB-зарядка и регистрация четырёх камер, звуковой карты и стилуса. SELinux остался в режиме Enforcing. Частоту перезапуска приложений при нехватке памяти в этом тесте не измеряли.

## Ветки

- [CIP 136 / st20](https://github.com/livedten/android_kernel_xiaomi_pipa/tree/pipa-hyperos2-4.19.325) — основная ветка и версия, проверенная после постоянной установки.
- [CIP 137 / st21](https://github.com/livedten/android_kernel_xiaomi_pipa/tree/pipa-hyperos2-cip137) — обновление официальных патчей CIP, проверенное разовой загрузкой через `fastboot boot`.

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

Результат включает `arch/arm64/boot/Image`, `Module.symvers` и десять `.ko`. Сборка использует `pipa_stock_defconfig`, поддержку QCA6390, модуль exFAT и ARM64 Clang 18. Ядро собрано без KernelSU. Патч устраняет ошибки компиляции и линковки, включает профиль `pipa` и планшетный драйвер камеры, отключает отладочную трассировку Adreno CoreSight.

## Разовая загрузка

Для сборки тестового образа нужен собственный дамп активного boot-раздела с заголовком v3 и ramdisk, уже пропатченным Magisk. Скрипт переносит ramdisk из этого файла, добавляет автозагрузку собранных модулей через существующий контекст Magisk и проверяет версии символов модулей. Он создаёт новый файл на ПК.

```bash
python3 pipa-build/scripts/repack-test-boot.py /path/to/your/boot.img \
  "$HOME/build/pipa-4.19.325-cip137" "$HOME/build/pipa-4.19.325-cip137-test.img"
```

На разблокированном `pipa` тест проводился через `fastboot boot` из RAM. Перед тестом сохраните исходный boot-раздел. Обычная перезагрузка после такого теста вернёт ядро, записанное в активном слоте.

## Результаты проверки CIP 137

- Испытание проведено через `fastboot boot`. Android дошёл до `sys.boot_completed=1`, SELinux остался в режиме Enforcing.
- Все десять модулей загрузились автоматически. Wi-Fi подключился к сохранённой сети, Android определил зарядку.
- Android увидел четыре камеры, оба физических сенсора ответили. Зарегистрировались звуковая карта `kona-mtp-snd-card`, стилус `NVTCapacitivePen` и файловая система exFAT.
- После обычной перезагрузки планшет вернулся на установленный CIP 136. Хеш содержимого `boot_a` совпал с хешем до испытания.

Фото, видео, воспроизведение звука, ввод физическим пером и подключение USB-накопителя exFAT в этом испытании отдельно не проверяли.

Правки ядра распространяются на условиях GPL-2.0. Лицензия исходного дерева указана в [COPYING](COPYING). Свой `boot.img` и файлы штатной прошивки храните локально.
