-- ============================================================
-- 02_seed_data.sql  |  生成 5 万条模拟交易数据
-- 前置：已执行 01_schema.sql
-- 说明：用数字辅助表做 CROSS JOIN 生成数据，不需要任何外部文件
-- 预期结果：customer 2000 / account 3000 / trans 50000 / loan 500
-- ============================================================

USE bank_dw;

SET FOREIGN_KEY_CHECKS = 0;
TRUNCATE TABLE `trans`;
TRUNCATE TABLE loan;
TRUNCATE TABLE account;
TRUNCATE TABLE customer;
SET FOREIGN_KEY_CHECKS = 1;

-- 数字辅助表 digits（0-9）
DROP TABLE IF EXISTS digits;
CREATE TABLE digits (i INT);
INSERT INTO digits VALUES (0),(1),(2),(3),(4),(5),(6),(7),(8),(9);

-- ------------------------------------------------------------
-- 1. 客户 2,000
-- ------------------------------------------------------------
INSERT INTO customer
SELECT s.n+1, CONCAT('C', LPAD(s.n+1,5,'0')), IF(RAND()<0.5,'M','F'),
       DATE_ADD('1962-01-01', INTERVAL FLOOR(RAND()*15000) DAY),
       ELT(1+FLOOR(RAND()*8),'杭州','宁波','温州','绍兴','嘉兴','金华','台州','湖州'),
       DATE_ADD('2022-01-01', INTERVAL FLOOR(RAND()*1450) DAY), 0, NULL
FROM (SELECT a.i+b.i*10+c.i*100+d.i*1000+e.i*10000 AS n
      FROM digits a, digits b, digits c, digits d, digits e) s
WHERE s.n < 2000;

-- ------------------------------------------------------------
-- 2. 账户 3,000
-- ------------------------------------------------------------
INSERT INTO account
SELECT s.n+1, FLOOR(RAND()*2000)+1,
       ELT(1+FLOOR(RAND()*3),'储蓄','活期','定期'),
       DATE_ADD('2022-01-01', INTERVAL FLOOR(RAND()*1450) DAY),
       ROUND(EXP(RAND()*3.2)*1200, 2),
       IF(RAND()<0.92,'正常','销户')
FROM (SELECT a.i+b.i*10+c.i*100+d.i*1000+e.i*10000 AS n
      FROM digits a, digits b, digits c, digits d, digits e) s
WHERE s.n < 3000;

-- ------------------------------------------------------------
-- 3. 交易 50,000
-- ------------------------------------------------------------
INSERT INTO `trans`
SELECT s.n+1, a.account_id,
       DATE_ADD('2022-01-01', INTERVAL
         IF(MOD(a.customer_id,10) < 3, FLOOR(RAND()*1150), FLOOR(RAND()*1790)) DAY),
       ELT(1+FLOOR(RAND()*5),'消费','转账','存款','取款','缴费'),
       ROUND(EXP(RAND()*2.8)*60, 2),
       ELT(1+FLOOR(RAND()*4),'APP','网银','柜面','ATM'),
       IF(RAND()<0.55,
          ELT(1+FLOOR(RAND()*10),'餐饮','商超','服饰','数码','出行','教育','医疗','娱乐','水电燃气','其他'),
          NULL)
FROM (SELECT a.i+b.i*10+c.i*100+d.i*1000+e.i*10000 AS n
      FROM digits a, digits b, digits c, digits d, digits e) s
JOIN account a ON a.account_id = (s.n % 3000) + 1
WHERE s.n < 50000;

-- ------------------------------------------------------------
-- 4. 贷款 500
-- ------------------------------------------------------------
INSERT INTO loan
SELECT s.n+1, FLOOR(RAND()*2000)+1,
       ELT(1+FLOOR(RAND()*3),'房贷','消费贷','经营贷'),
       ROUND(CASE FLOOR(RAND()*3)
               WHEN 0 THEN 500000+RAND()*200000
               WHEN 1 THEN 30000+RAND()*70000
               ELSE 200000+RAND()*500000 END, 2),
       DATE_ADD('2022-01-01', INTERVAL FLOOR(RAND()*1700) DAY),
       ROUND(3.4+RAND()*3.4, 2),
       IF(RAND()<0.85,'正常', IF(RAND()<0.7,'逾期','结清'))
FROM (SELECT a.i+b.i*10+c.i*100+d.i*1000+e.i*10000 AS n
      FROM digits a, digits b, digits c, digits d, digits e) s
WHERE s.n < 500;

-- ------------------------------------------------------------
-- 5. 按行为打流失标签：90 天无交易 = 流失
-- ------------------------------------------------------------
UPDATE customer c
LEFT JOIN (
  SELECT a.customer_id, MAX(t.trans_date) AS last_d
  FROM account a JOIN `trans` t ON t.account_id = a.account_id
  GROUP BY a.customer_id
) x ON x.customer_id = c.customer_id
SET c.is_churn = IF(x.last_d IS NULL OR DATEDIFF('2026-11-25', x.last_d) >= 90, 1, 0),
    c.churn_date = IF(x.last_d IS NOT NULL AND DATEDIFF('2026-11-25', x.last_d) >= 90,
                      DATE_ADD(x.last_d, INTERVAL 30 DAY), NULL);

-- ------------------------------------------------------------
-- 6. 注入脏数据（用于练习数据清洗）
-- ------------------------------------------------------------
UPDATE `trans` SET amount = NULL WHERE RAND() < 0.003;              -- 约 150 条
UPDATE `trans` SET amount = -amount WHERE amount IS NOT NULL AND RAND() < 0.002;  -- 约 100 条

DROP TABLE digits;

-- ------------------------------------------------------------
-- 7. 验证：应为 2000 / 3000 / 50000 / 500
-- ------------------------------------------------------------
SELECT 'customer' t, COUNT(*) n FROM customer
UNION ALL SELECT 'account', COUNT(*) FROM account
UNION ALL SELECT 'trans',   COUNT(*) FROM `trans`
UNION ALL SELECT 'loan',    COUNT(*) FROM loan;

SELECT is_churn, COUNT(*) AS 人数 FROM customer GROUP BY is_churn;
