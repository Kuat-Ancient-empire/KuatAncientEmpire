# AGENTS.md — Kuat Ancient Empire 项目协作与编写规范

本文件约束在本仓库中开发、重构以及审查/合并 Pull Request 的所有 AI Agent 与协作者。机器生成的项目索引与事实位于 `.cwtools/project/`；本文记录稳定的项目规范、PR 合入标准与踩坑约束。

---

## 1. 项目概览

- **Mod 名称**：`Star Wars: Dawn of the Kuat`（见 `descriptor.mod`）
- **当前版本 / 支持版本**：`version="8.1"`，`supported_version="v4.6.*"`，创意工坊 ID `2461014769`
- **工作语言**：文档、提交说明、汇报与沟通统一使用**简体中文**。
- **汇报风格**：简洁直白，按需求点或可感知行为变化总结；不堆砌无关内部细节或冗长日志；验证结果需如实注明是否已进《群星》本体实测及未覆盖边界。

---

## 2. 接受与合并 PR 的要求及处理事项

外部或内部 PR 进入 `main` 前，必须逐项完成以下审查与处理（按 PR #1–#6 合并重构实践固化）：

### 2.1 隔离性与影响面控制
- **不破坏既有内容**：不得在无明确需求的情况下改动已有危机、事件链、舰船设计、武器平衡或星系生成规则。
- **明确是否接入事件链**：仅提供单位、建筑、机制原型与测试事件的内容，必须显式说明**尚未接入正式危机/剧情事件链**，并确认：
  - 新增星系/星类使用 `spawn_odds = 0`，不会意外刷入正常星图；
  - 挂载到 `on_actions` 的新事件必须在 `trigger` 中严格限定新船型或专属 flag，避免误伤原有舰队。
- **改造公共逻辑必须向后兼容**：确需参数化现有共享模板或 scripted effect 时，必须让所有旧调用方保持原有行为（例如：
  - `starkiller_country_destroyed_system_everything` 使用可选参数 `[[STARKILLER_DIPLO] ...]`，弑星者基地调用显式传 `STARKILLER_DIPLO = yes` 以保留外交惩罚与宣战，新武器不传则跳过；
  - `kuat_aux_sheild_and_armor_destroyed.txt` 对现有 `KUAT_ENIGMATIC_ENCODER` 与 `KUAT_ENIGMATIC_ENCODER_VENATOR` 显式保留 `DEFENDER = 1 / HARDENING = 0 / HAS_EXTRA = yes`）。

### 2.2 文件归并、命名前缀与资产整理
- **拒绝碎片化独立文件**：不要为单个功能/PR 新建大量零散的脚本文件、本地化文件或独立资产子目录（如不要在各处新建 `kuat_dc/` 一类独立目录）。新增定义应追加归并到对应现有宿主文件中，并加清晰分区注释（例如 `# === Kuat DC: ... ===`）。
- **新增文件命名对齐目录前缀**：极少数确需新增的独立文件（如全新的通用模板或模型/贴图文件），文件名开头必须与目标目录既有前缀保持一致。
- **合并事件命名空间**：不要随意新增独立的事件命名空间。常规机制/剧情扩展与测试事件分别并入现有宿主文件与命名空间，并同步更新事件 ID、本地化 key、`on_actions` 及脚本内全部引用（见第 3.2 节）。

### 2.3 模板复用与冗余清理
- **优先复用项目既有模板与公共实现**（见第 3.3 节）：武器、超级激光、舰载机、舰船属性、装饰巨构、盾甲生成、星系保护、毁星、速度变量、动态修正池等均须优先复用现有实现。
- **例外须有注释说明**：若某组件与现有模板语义冲突（如 0 伤害友军治疗光束 `KUAT_DC_LUX_MENDER`，无法套用敌方伤害/窃取/秒杀 `on_hit`），允许保留独立写法，但须在定义处写明原因。
- **彻底清理废弃残留**：改用现有模板或归并文件后，同步删除不再使用的旧文件、空目录、废弃 scripted variable、旧命名空间引用、废弃 tooltip key 与过时注释。

### 2.4 Git LFS 与二进制资产
- **精准追踪**：所有 `*.mesh` 以及新合入的 `*.dds` 资产必须在 `.gitattributes` 中按精准路径加入 Git LFS 追踪（**不要**用通配 `*.dds` 规则波及仓库原有的老 `.dds` 文件）。
- **移动/归并同步更新规则**：将资产迁入现有目录后，须同步更新 `.gitattributes` 与 `.asset` / `.gfx` / `.txt` 中的贴图与模型路径。
- **强制检出核验**：执行 `git lfs migrate`、切分支或合并含 LFS 的 PR 后，必须执行 `git lfs checkout`，确保工作区里的 `.mesh` 和 `.dds` 是真实二进制（`.dds` 文件头为 `DDS `），而非 LFS 指针文本。
- **警惕 DLC 与外部模型依赖**：审查新增 `.asset` / `.mesh` 时，核对其引用的原版网格/材质是否依赖特定 DLC（如 Distant Stars 网格），并在汇报中提示。

### 2.5 脚本正确性与常见边界检查
合入 PR 时重点排查以下问题：
- **作用域与空引用**：跨事件传递的 `from` / `fromfrom`、命中/损毁脚本里的开火方及控制者必须校验 `exists = ...`，避免悬空报错。
- **事件类型与根作用域**：调用公共 scripted effect 前核对其要求的 `ROOT` 作用域（例如调用 `starkiller_country_destroyed_system_everything` 需在 `country_event` 中执行，使 `ROOT` 为攻击方国家）。
- **避免重复通知与共享 `event_target` 污染**：排查弹窗事件重复触发；清理逻辑中尽量直接在目标 `random_system` 作用域内完成，不跨事件复用易被覆盖的全局/临时 `event_target`。
- **脚本直接删舰兜底**：凡依赖 `on_ship_destroyed_victim` 清理的状态、星标或环境物体（如跨星系充能光束），必须额外挂载目标星系/恒星的定期巡检兜底事件，防止 `destroy_ship` / `delete_fleet` 等脚本操作留下永久残留。
- **多方混战清理**：系统级光环/压制/监护协议在某个阵营离场或战败时，须确认同星系内不存在其他仍在对该目标施加敌对效应的阵营，避免误清第三方效果。
- **舰船形态与 `init_effect` 一致性**：多形态设计切换（常态 / 充能 / 开火 / 测试设计）需保证结束或中断后正确还原；隐藏炮塔数量与区段模板槽位须一致；测试/生成用星系与巨构须检查 `init_effect` 绑定是否完整。
- **武器时间单位与特效时长**：《群星》武器 `windup` 与 `total_fire_time` 单位为 **tick（10 tick = 1 天）**。超级武器参考既有超级激光标准调整，但若带较长的蓄力实体特效（如 3 秒蓄力），蓄力时间不宜压得过短（例如不建议压到 50 tick），须兼顾高倍速下的视觉表现。

### 2.6 PR 处理与 Git 操作流程
1. **审查先行**：拉取 PR 分支审查改动内容、LFS 体积与潜在冲突；若远程临时引用受自动 prune 影响，可拉取至 `refs/pr-review/` 或 `refs/pr-merge/`，事后删除临时引用。
2. **明确方案**：涉及平衡数值修改（且用户未给具体值）、是否接入事件链或较大架构取舍时，先给出对照方案向用户确认，**不擅自拍板改数值**。
3. **归并重构与修复**：合入后按本文件规范完成归并、前缀对齐、模板复用、残留清理与 bug 修复。
4. **静态验证与暂存**：完成第 4 节静态校验；`git add` 时**只暂存本次改动的文件**，不强行提交或丢弃无关文件的换行/空行脏标记。
5. **推送与关闭 PR**：日常改动仅在本地提交；**仅在用户明确要求时**才执行 `git push` 或关闭远端 PR。关闭 PR 时应附上清晰的合并/处理说明。

---

## 3. 本项目编写规则

### 3.1 编码、换行、注释与本地化规范
- **代码与注释同步变更（硬性要求）**：今后每次新增、修改、重构、调参或修复脚本时，**必须同步新增或更新对应的简体中文注释**，说明模块职责、作用域、参数含义、数值取舍或特例原因；若改动导致原有注释过时、编号失步或指向已删除文件，必须一并修正或清理，不允许只改逻辑不改注释。
- **脚本与界面/图形定义**（`.txt` / `.gfx` / `.asset` / `.gui`）：必须为 **UTF-8 无 BOM**，大括号 `{` / `}` 数量严格匹配。
- **本地化文件**（`localisation/simp_chinese/*.yml`、`localisation/english/*.yml`）：必须为 **UTF-8 带 BOM**；中英文词条需同步新增/改名/清理；禁止引入重复 key；避免在文案中硬编码易与脚本失步的具体数值。
- **克制改动**：不要顺手修改老文件里与当前任务无关的历史重复键、旧注释或换行风格。
- **保留历史拼写**：仓库既有路径与标识符中存在少量历史拼写（如 `kuat_utllities_component`、`kuat_component_weapon_artellarys`、`kuat_component_weapon_superlazer`、`kuat_aux_sheild_and_armor_destroyed`、`kuat_execution_all_system_protecal_flags`、`kuat_galatic_empire_e_area_system`、`kuat_fire_base_hositle`），引用时**必须原样保留**，不要在无关任务中擅自重命名。

### 3.2 目录归并映射与宿主文件

新增内容优先追加到以下现有宿主文件或资产目录：

| 内容类别 | 目标宿主文件 / 目录 | 命名与归并说明 |
| --- | --- | --- |
| 环境物体 | `common/ambient_objects/kuat_effect_objects.txt` | 直接追加 |
| 组件集合 | `common/component_sets/exe_ship_weapon_set.txt` | 直接追加 |
| 炮塔槽位模板 | `common/component_slot_templates/exe_component_slots_turrets.txt` | 直接追加 |
| 武器组件 | `common/component_templates/exe_weapon.txt` | 直接追加 |
| 辅助/反应堆/光环组件 | `common/component_templates/exe_kuat_battle_componet_utilities.txt` | 直接追加 |
| 事件/Boss 全局舰船设计 | `common/global_ship_designs/kuat_boss_created_design.txt` | 直接追加 |
| 漂泊者/冬眠者巨构 | `common/megastructures/exe_kuat_drift_station.txt` | 直接追加 |
| 全局触发钩子 | `common/on_actions/kuat_on_action.txt` | 仅挂载严格过滤后的事件 |
| 星球类型 | `common/planet_classes/kuat_planet_class.txt` | 直接追加 |
| 通用 scripted effect | `common/scripted_effects/kuat_kuat_standard_effects.txt` | 战斗修正池清理在 `kuat_invasion_battle_system_effect.txt` |
| 通用 scripted trigger | `common/scripted_triggers/kuat_scripted_triggers.txt` | 直接追加 |
| 通用变量 | `common/scripted_variables/exe_invasion_variables.txt` | 直接追加，优先复用现有变量 |
| 漂泊者/冬眠者区段 | `common/section_templates/kuat_Drift_warships.txt` | 其余船体按 `kuat_*.txt` 归类 |
| 事件船体 / 星基尺寸 | `common/ship_sizes/exe_event_starbase.txt` | 直接追加 |
| 漂泊者危机星系初始化 | `common/solar_system_initializers/exe_kuat_drft_crisis_system.txt` | 非正式生成星系保持 `spawn_odds = 0` |
| 星类定义 | `common/star_classes/kuat_star_classes.txt` | 直接追加 |
| 静态修正 | `common/static_modifiers/executor_static_modifiers.txt` | 直接追加；通用抵消优先复用 `basic_*` |
| 扩张/危机机制事件 | `events/kuat_under_shadow_extramonster_expand_events.txt` | 使用命名空间 `kuat_extramonster_expand` |
| 控制台测试事件 | `events/kuat_testing_events.txt` | 使用命名空间 `kuat_testing` |
| GUI 图标注册 | `interface/kuat_gui_icons.gfx` | 直接追加 |
| 星系光照（worldgfx） | `gfx/worldgfx/star_kuat_class.txt` | 多 `gfx_settings` 合并后需实机核验 |
| 粒子注册 / 定义 / 贴图 | `gfx/particles/exe_kuat_particles.gfx`、`gfx/particles/combat/*.asset`、`gfx/particles/*.dds` | 按类型归位 |
| 组件图标 | `gfx/interface/icons/ship_parts/` | 直接放入 |
| 武器网格与战斗特效 | `gfx/models/combat_items/` | 直接放入 |
| 舰船模型与贴图 | `gfx/models/ships/Concord/fortizar/`（铁壁）、`gfx/models/ships/Drft_fleet_warship/`（漂泊者/冬眠者/朱庇特） | 按阵营子目录存放，LFS 追踪 |
| 舰船/武器/新增事件本地化 | `localisation/simp_chinese/exe_ship_names_l_simp_chinese.yml` 及 `localisation/english/exe_ship_names_l_english.yml` | 中英文同步追加，保留 UTF-8 BOM |

### 3.3 核心模板与公共逻辑复用规范

`common/inline_scripts/` 下目录统一使用单数 `kuat_*` 命名（子变体放对应目录的 `sub/` 下）。编写新内容时优先调用以下模板与公共逻辑：

- **常规武器（炮台 / 光束 / 火炮）**：`kuat_utllities_component/kuat_component_weapon_artellarys`
  - **重要陷阱**：传入 `inline_script` 后会被代入 `@[ ... ]` 表达式的数值参数（如 `MULT`、`RANGE`），**不能带 `@` 前缀**（应写 `MULT = kuat_dc_hoplite_gun`，而非 `MULT = @kuat_dc_hoplite_gun`）。
- **超级激光 / 大型范围秒杀武器**：`kuat_utllities_component/kuat_component_weapon_superlazer`（配合 `INLINE = kuat_exe_superlazer_destroyed`、`kuat_base_type = aoe`、`ON_HIT_TYPE = aoe`）。
  - 数值参考（`common/component_templates/exe_weapon.txt`）：
    - `EXE_SUPERLASER`：蓄力 `50` / 周期 `50` / 命中 `0.95` / 追踪 `0.05` / 射程 `800`
    - `DE_SUPERLASER` / `DED_SUPERLASER`：蓄力 `50` / 周期 `250` / 命中 `0.95` / 追踪 `0.05` / 射程 `800`
    - `EE_SUPERLASER`：蓄力 `100~150` / 周期 `600` / 命中 `0.60` / 追踪 `0.00` / 射程 `800`
    - `KUAT_DC_OBLIVION_LANCE`：蓄力 `200` / 周期 `250` / 命中 `0.95` / 追踪 `0.05` / 射程 `800`（跨星系毁星冷却 `@kuat_dc_oblivion_cooldown = 360` 天）
- **舰载机**：`kuat_utllities_component/kuat_component_weapon_strikecraft`
- **随船体生成盾甲组件**：`kuat_weapon_event/kuat_aux_sheild_and_armor_destroyed`（参数：`DEFENDER`、`HARDENING`、`HAS_EXTRA = yes/no`；`sub/` 下区分是否附带额外主力舰加成）。
- **舰船 / 星基通用属性**：`kuat_ship_size/kuat_ship_common_properties`（及同目录下 `kuat_megastarbase_common_properties` 等）。
- **纯布景 / 装饰巨构**（不可建造、无功能、脚本生成）：`kuat_megastructure/kuat_mega_scenery`。
- **星系保护规则**：统一复用 `kuat_execution_all_system_protecal_flags = { type = set }` 以及 `kuat_dc_oblivion_is_protected_system` 涵盖的规则（`sc_kuat`、`kuat_is_kuat_system`、`kuat_cannot_be_hit_by_starkillerbase`、`kuat_galatic_empire_e_area_system`、`star_cracked`）。
- **跨星系毁星实现**：统一复用 `starkiller_country_destroyed_system_everything`（非弑星者本体调用时省略 `STARKILLER_DIPLO` 参数）。
- **速度与动态修正池**：
  - 舰速优先复用 `exe_invasion_variables.txt` 中的 `@kuat_boss_speed`（`100`）、`@kuat_boss_speed_2`（`200`）。
  - 抵消友军负修正或压制敌军正修正时，优先复用 `executor_static_modifiers.txt` 中的 `basic_*`（`= -1`）修正池配差量变量追踪；若补齐缺失的 `basic_*` 条目，须同步更新 `kuat_invasion_battle_system_effect.txt` 的 `kuat_battle_remove_standard_modifier_system` 与 `kuat_battle_remove_standard_variable_system` 以及中英文词条。

- **常规改动与 PR 审查中同步规范**：`AGENTS.md` 为项目协作与编写唯一主规范，`CWTOOLS.md` 同步指向本文件。

---

## 4. 校验与验收要求

每次修改脚本或合并 PR 后，至少完成以下检查：

1. **编码与语法**：脚本文件无 BOM、本地化文件带 BOM；改动文件大括号 `{` / `}` 平衡；`git diff` 无误删原有定义。
2. **注释同步**：确认本次新增/修改的逻辑、参数、事件编号、路径与数值均有准确对应的简体中文注释，且无过时或笔误注释残留。
3. **残留与一致性**：搜索旧路径、旧文件名、旧命名空间、废弃变量与失效本地化 key，确保零残留；新增本地化 key 无重复。
4. **LFS 校验**（涉及模型/贴图时）：确认 `.gitattributes` 覆盖新增路径，`git lfs ls-files` 无缺失，抽查或全量核验 `.dds` 文件头为 `DDS `。
5. **CWTools 诊断**（索引稳定时）：检查目标文件诊断结果；若索引仍在重建中，如实说明未获取稳态结果。
6. **实机未覆盖项显式声明**：未进《群星》游戏实测时，必须在汇报中明确告知用户，并点出关键实机验证点（例如：单文件多 `gfx_settings` 光照效果、蓄力特效与武器周期衔接、外部/DLC 网格加载、多方混战与毁星中断表现）。
