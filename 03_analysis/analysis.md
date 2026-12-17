# 03 · 业务分析结论

> 基于 bank_dw 四张表做的四组分析。每组给出「问题 → SQL → 观察点 → 结论」。
> 跑完把结果填进「结论」那一行，就是一份完整的分析报告。

---

## 分析一 · 客户结构：业务集中在哪些城市？

```sql
SELECT c.city,
       COUNT(DISTINCT c.customer_id) AS 客户数,
       ROUND(AVG(a.balance), 2)      AS 人均余额
FROM customer c
JOIN account a ON a.customer_id = c.customer_id
GROUP BY c.city
ORDER BY 客户数 DESC;
```

**观察点**
- 客户数排名前三的城市是谁，集中度有多高
- 人均余额和客户数是否同向（人多 ≠ 钱多）

**结论**：`[填：客户数 Top3 城市是 ___，人均余额最高的是 ___，两者是否一致]`

---

## 分析二 · 交易行为：钱从哪个渠道走？

```sql
SELECT channel,
       COUNT(*)                          AS 交易笔数,
       ROUND(SUM(t.amount), 2)           AS 交易额,
       ROUND(AVG(t.amount), 2)           AS 客单价,
       ROUND(COUNT(*) / SUM(COUNT(*)) OVER () * 100, 2) AS 笔数占比
FROM `trans` t
WHERE t.amount IS NOT NULL
GROUP BY channel
ORDER BY 交易额 DESC;
```

**观察点**
- APP 和网银的占比合计是多少（线上化率）
- 柜面/ATM 的客单价是否显著更高（大额业务还在线下）

**结论**：`[填：线上渠道（APP+网银）占比 ___%，客单价最高的渠道是 ___]`

---

## 分析三 · 流失分析：谁在走，为什么走？

```sql
-- 3.1 流失客户的画像对比
SELECT c.is_churn,
       COUNT(DISTINCT c.customer_id)      AS 客户数,
       ROUND(AVG(a.balance), 2)           AS 人均余额,
       ROUND(AVG(CASE WHEN t.amount IS NOT NULL THEN t.amount END), 2) AS 笔均金额
FROM customer c
LEFT JOIN account a ON a.customer_id = c.customer_id
LEFT JOIN `trans` t ON t.account_id = a.account_id
GROUP BY c.is_churn;
```

```sql
-- 3.2 流失客户的城市分布
SELECT c.city,
       COUNT(*)                                      AS 客户总数,
       SUM(c.is_churn)                               AS 流失人数,
       ROUND(SUM(c.is_churn) / COUNT(*) * 100, 2)    AS 流失率
FROM customer c
GROUP BY c.city
ORDER BY 流失率 DESC;
```

**观察点**
- 流失客户的账户余额是否偏低（余额高但活跃低 = 高价值流失，最该召回）
- 哪个城市流失率最高

**结论**：`[填：流失客户的 ___ 显著低于/高于未流失客户；流失率最高的城市是 ___]`

---

## 分析四 · RFM 客户价值分层

```sql
WITH base AS (
  SELECT a.customer_id,
         MAX(t.trans_date)          AS last_t,
         COUNT(DISTINCT t.trans_id) AS f,
         SUM(t.amount)              AS m
  FROM bank_dw.account a
  JOIN bank_dw.`trans` t ON t.account_id = a.account_id
  WHERE t.amount IS NOT NULL
  GROUP BY a.customer_id
),
rfm AS (
  SELECT customer_id,
         DATEDIFF('2026-11-25', last_t) AS r,
         f, m,
         NTILE(4) OVER (ORDER BY DATEDIFF('2026-11-25', last_t) ASC) AS r_s,
         NTILE(4) OVER (ORDER BY f ASC)  AS f_s,
         NTILE(4) OVER (ORDER BY m ASC)  AS m_s
  FROM base
)
SELECT CASE
         WHEN r_s = 4 AND f_s = 4 THEN '重要价值'
         WHEN r_s = 4 AND f_s <  4 THEN '重要挽留'
         WHEN r_s <  4 AND f_s = 4 THEN '重要保持'
         ELSE '一般客户'
       END AS 分层,
       COUNT(*)         AS 人数,
       ROUND(AVG(m), 2) AS 平均交易额
FROM rfm
GROUP BY 1
ORDER BY 人数 DESC;
```

**观察点**
- 「重要挽留」的人数占比高不高（R 低但 F/M 高）
- 各层的平均交易额差距

**结论**：`[填：重要价值/重要保持/重要挽留/一般客户各 ___ 人；平均交易额最高的是 ___ 层]`

---

## 总结论（面试时可背的三句话）

1. **客户集中在头部城市**，但人均余额和客户数不同向 —— 说明「人多」不等于「有钱」。
2. **线上渠道占比最高**，但客单价未必最高 —— 大额业务仍在线下，这就是柜面存在的理由。
3. **流失客户与高价值客户的画像有明显差异**，按 RFM 分层后可以对「重要挽留」层做定向召回，而不是全网撒券。
