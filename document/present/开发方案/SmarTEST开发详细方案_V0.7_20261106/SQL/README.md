# SQL草案使用边界

本轮仍为V0.5。001建立33表179字段；002增加device_observation.capture_ref后为33表180字段；003新增test_publication的7个字段，最终34表187字段。34表完整Mermaid外键图见../源文件/figs/v05_full_er.mmd；字段字典及所有服务门禁见04分册4.3、4.4、4.10、4.11。

仅在新建隔离数据库按001、002、003顺序执行；不连接或修改原版MDB/SQLite，不运行生产迁移。运行器检查前序版本、原脚本字节SHA-256和结构，向SET_BY_MIGRATION_RUNNER注入计算值；版本记录与DDL同事务。发现同版本不同哈希拒绝；失败显式回滚。001不得重复运行，不以IF NOT EXISTS掩盖结构漂移。

003发布记录独立于test_revision.design_status的draft/sealed；sealed不等于发布，发布不等于设备生效。revision_id及request_id唯一，引用修订、清单资源和业务请求。SQL不验证sealed状态、真实哈希、清单内容或不可变；需Host/Repository实施，尚未实现。子对象无row_version，所有成员变更必须经test_definition.row_version聚合门闩。

SQLite逐连接开启foreign_keys，使用受控单写者/本机WAL，不跨机器共享写；UTC、UUID、路径、有限数、型号、同修订、四态继承和字典快照另由应用检查。task_item、参数/安全和分段validation_state的服务枚举尚非数据库CHECK。参数字典没有默认值/型号适用集/版本列，安全表也缺动作、持续时间、滞回及IO引用；不得将骨架当成完整业务模型。

实际校核见维护校核记录/database_sql_validation_20261104.json；SQLite只证明离线合成DDL行为，PostgreSQL语法解析不等于引擎执行。PostgreSQL服务、麒麟、Host算法、文件崩溃恢复及实机均未运行。回退默认采用配套数据库、资源与相容应用备份；没有已验证反向脚本不自动DROP新增列/表。

发布目录只含DOCX，本目录和源文件仅维护使用。
