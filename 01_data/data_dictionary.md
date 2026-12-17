# 数据字典 · bank_dw

> 银行零售业务模拟数据。2022-01 至 2026-11，共 4 张表。
> 所有字段含义、取值枚举、已知脏数据都在这一页。

## 表一览

| 表 | 行数 | 说明 |
|---|---:|---|
| `customer` | 2,000 | 客户主表，含流失标签 |
| `account` | 3,000 | 账户表，1 客户 : 1–3 账户 |
| `trans` | 50,000 | 交易流水，2022.01 – 2026.11 |
| `loan` | 500 | 贷款表，约 25% 客户有贷款 |

## 实体关系

```
customer 1 ── N account 1 ── N trans
customer 1 ── N loan
```

- `account.customer_id` → `customer.customer_id`
- `trans.account_id` → `account.account_id`（**注意：trans 里没有 customer_id，必须经 account 中转**）
- `loan.customer_id` → `customer.customer_id`

## customer 客户表

| 字段 | 类型 | 说明 |
|---|---|---|
| customer_id | INT | 客户 ID，主键 |
| customer_name | VARCHAR(20) | 编号化姓名（C00001） |
| gender | CHAR(1) | M / F |
| birth_date | DATE | 出生日期，1962–2004 |
| city | VARCHAR(20) | 杭州 / 宁波 / 温州 / 绍兴 / 嘉兴 / 金华 / 台州 / 湖州 |
| register_date | DATE | 注册日期，2022-01-01 – 2025-12-31 |
| is_churn | TINYINT | 1 = 已流失，0 = 未流失 |
| churn_date | DATE | 流失判定日，未流失为 NULL |

**流失标签的定义**：客户最后一笔交易距 2026-11-25 超过 90 天，记 `is_churn = 1`。
标签由行为反推，和交易数据完全自洽（没有"标了流失但最近还在交易"的矛盾样本）。

## account 账户表

| 字段 | 类型 | 说明 |
|---|---|---|
| account_id | INT | 账户 ID，主键 |
| customer_id | INT | 所属客户 |
| account_type | VARCHAR(10) | 储蓄 / 活期 / 定期 |
| open_date | DATE | 开户日期 |
| balance | DECIMAL(14,2) | 当前余额 |
| status | VARCHAR(10) | 正常 / 销户 |

## trans 交易流水表

| 字段 | 类型 | 说明 |
|---|---|---|
| trans_id | BIGINT | 交易 ID，主键 |
| account_id | INT | 交易账户 |
| trans_date | DATE | 交易日期，2022-01-04 – 2026-11-25 |
| trans_type | VARCHAR(10) | 消费 / 转账 / 存款 / 取款 / 缴费 |
| amount | DECIMAL(14,2) | 金额，**有 NULL 和负数，见下** |
| channel | VARCHAR(10) | APP / 网银 / 柜面 / ATM |
| merchant_category | VARCHAR(20) | 餐饮/商超/服饰/数码/出行/教育/医疗/娱乐/水电燃气/其他；非消费为 NULL |

## loan 贷款表

| 字段 | 类型 | 说明 |
|---|---|---|
| loan_id | INT | 贷款 ID，主键 |
| customer_id | INT | 借款人 |
| loan_type | VARCHAR(10) | 房贷 / 消费贷 / 经营贷 |
| loan_amount | DECIMAL(14,2) | 贷款金额 |
| issue_date | DATE | 放款日期 |
| interest_rate | DECIMAL(5,2) | 年利率 % |
| status | VARCHAR(10) | 正常 / 逾期 / 结清 |

## 已知脏数据（刻意保留，用于练习清洗）

| 问题 | 约数量 | 位置 |
|---|---:|---|
| `amount` 为 NULL | 150 | trans |
| `amount` 为负数 | 100 | trans |
| `churn_date` 为 NULL | ~1,400 | 未流失客户，属正常 |
| 从未有交易的客户 | 少量 | 新注册未激活，可做漏斗反例 |

## 三条使用约定

1. **多表查询一律带表别名**（`c.city` / `a.balance` / `t.amount`），否则 `customer_id` 会报 `ambiguous`
2. **日期筛选用半开区间**：`>= '2025-01-01' AND < '2026-01-01'`，不要用 `YEAR()`
3. **trans 表名是 MySQL 关键字**，写 SQL 时用反引号 `` `trans` ``
