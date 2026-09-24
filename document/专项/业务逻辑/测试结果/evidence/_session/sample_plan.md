# D1 样本与账号计划

取证对象：C:\Program Files (x86)\Moog\AeroTEST（官方原版）。

## 已冻结（只读副本，未改原版）
目录：evidence/_session/sample-A-backup/

- SmarTEST.mdb 477184 字节，SHA256 4C02D23212958EEDEF324B56CD6E68603B035DBAA8D6F778ED32910ED6451763
- hw_config.xml（主机）全部 NOT_AVAILABLE
- emu_hw_config.xml（仿真器目录）同样全部 NOT_AVAILABLE
- Users.ini / Roles.ini 仅 Administrator

库内可见台架线索：MAJOR-RIG EH101。尚未从界面确认当前打开项目名。库内未检索到 Safeguarding / Calibration / Startup 字面。

## 计划中的样本
- 样本 A：上述冻结副本。用于正路径。当前还不能联机。
- 样本 B：尚未制作。必须从 sample-A-backup 再复制后才允许破坏 SG。
- 未备份前不上机改 Safeguarding、校准写回、Users.ini、hw_config。

账号：只有 Administrator。P1 权限矩阵暂不能做。
