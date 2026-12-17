# 银行零售数据分析 · SQL 作品集

> 从 0 搭一个银行零售数据仓库，灌 5 万条模拟交易数据，再用 20 道 SQL 业务题 + 4 组分析，把「取数 → 清洗 → 分析 → 结论」走完一遍。
>
> **不用下载任何外部数据集**：数据由 SQL 脚本生成，一条命令就能复现。

| 数据规模 | 表 | 交易 | 客户 | 时间跨度 |
|---|---|---|---|---|
| bank_dw | 4 | 50,000 | 2,000 | 2022.01 – 2026.11 |

---

## 目录

```
bank_dw/
├── 01_data/                 # 第一部分：数据底座
│   ├── 01_schema.sql        # 建库建表（4 张表）
│   ├── 02_seed_data.sql     # 生成 5 万条数据 + 打流失标签 + 埋脏数据
│   └── data_dictionary.md   # 数据字典：字段、枚举、脏数据说明
├── 02_sql_20/               # 第二部分：SQL 20 题（多表关联/窗口/留存漏斗/同环比）
└── 03_analysis/             # 第三部分：业务分析结论
    └── analysis.md          # 4 组分析：城市结构、渠道、流失、RFM
```

---

## 快速开始

```bash
# 1. 建库建表
mysql -u root -p < 01_data/01_schema.sql

# 2. 生成数据（约 10 秒）
mysql -u root -p bank_dw < 01_data/02_seed_data.sql

# 3. 验证：应为 2000 / 3000 / 50000 / 500
mysql -u root -p bank_dw -e "
SELECT 'customer' t, COUNT(*) n FROM customer
UNION ALL SELECT 'account', COUNT(*) FROM account
UNION ALL SELECT 'trans',   COUNT(*) FROM trans
UNION ALL SELECT 'loan',    COUNT(*) FROM loan;"
```

也可以直接在 DBeaver 里逐段执行两个 `.sql` 文件。

---

## 第一部分 · 数据底座

**四张表的关系**

```
customer 1 ── N account 1 ── N trans
customer 1 ── N loan
```

**两个设计上的讲究**

1. **流失标签是按行为反推的，不是随机打的**
   `is_churn = 1` 的定义是「最后一笔交易距 2026-11-25 超过 90 天」。
   所以标签和交易数据完全自洽 —— 后面做流失分析或建模时，特征真的有解释力。

2. **刻意埋了脏数据**
   `amount` 约 150 条 NULL、约 100 条负数。
   练的是「拿到数据先查质量」的习惯，而不是假设数据天然干净。

字段与枚举见 [`01_data/data_dictionary.md`](01_data/data_dictionary.md)。

---

## 第二部分 · SQL 20 题

覆盖四类真实业务场景，每题沉淀「业务问题 → 解题思路 → 代码 → 结果说明」：

| 分组 | 考点 |
|---|---|
| 多表关联（5 题） | JOIN 条件、LEFT JOIN 找缺失、HAVING |
| 窗口函数（5 题） | ROW_NUMBER 分组 TopN、LAG 间隔、连续性判断 |
| 留存与漏斗（5 题） | 首笔转化、次月留存、同期群 cohort |
| 同环比（5 题） | LAG 环比、同比、移动平均、占比 |

---

## 第三部分 · 业务分析结论

四组分析，每组都有可直接跑的 SQL：

1. **客户结构** —— 城市分布与人均余额
2. **交易行为** —— 渠道占比与客单价
3. **流失分析** —— 流失客户画像与城市流失率
4. **RFM 分层** —— 客户价值分层与运营动作

详见 [`03_analysis/analysis.md`](03_analysis/analysis.md)。

---

## 技术栈

MySQL 8 · SQL（CTE / 窗口函数 / 聚合）· DBeaver

## 作者

麦尔旦 · 应用统计学（温州大学，2027 届）
