-- ============================================================
-- 01_schema.sql  |  bank_dw 银行零售数据仓库 · 建库建表
-- MySQL 8.x  |  字符集 utf8mb4
-- 用法：整段执行
-- ============================================================

CREATE DATABASE IF NOT EXISTS bank_dw
  DEFAULT CHARACTER SET utf8mb4
  DEFAULT COLLATE utf8mb4_general_ci;

USE bank_dw;

SET FOREIGN_KEY_CHECKS = 0;
DROP TABLE IF EXISTS `trans`;
DROP TABLE IF EXISTS loan;
DROP TABLE IF EXISTS account;
DROP TABLE IF EXISTS customer;
SET FOREIGN_KEY_CHECKS = 1;

-- 1. 客户表
CREATE TABLE customer (
  customer_id    INT          NOT NULL COMMENT '客户ID',
  customer_name  VARCHAR(20)  NOT NULL COMMENT '客户编号化名称',
  gender         CHAR(1)      NOT NULL COMMENT 'M/F',
  birth_date     DATE         NOT NULL COMMENT '出生日期',
  city           VARCHAR(20)  NOT NULL COMMENT '所在城市',
  register_date  DATE         NOT NULL COMMENT '注册日期',
  is_churn       TINYINT      NOT NULL DEFAULT 0 COMMENT '是否流失 1=流失 0=未流失（90天无交易）',
  churn_date     DATE         NULL COMMENT '流失判定日（未流失为空）',
  PRIMARY KEY (customer_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='客户主表';

-- 2. 账户表
CREATE TABLE account (
  account_id     INT           NOT NULL COMMENT '账户ID',
  customer_id    INT           NOT NULL COMMENT '所属客户',
  account_type   VARCHAR(10)   NOT NULL COMMENT '储蓄/活期/定期',
  open_date      DATE          NOT NULL COMMENT '开户日期',
  balance        DECIMAL(14,2) NOT NULL COMMENT '当前余额',
  status         VARCHAR(10)   NOT NULL COMMENT '正常/销户',
  PRIMARY KEY (account_id),
  KEY idx_account_cust (customer_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='账户表';

-- 3. 交易流水表
CREATE TABLE `trans` (
  trans_id     BIGINT        NOT NULL COMMENT '交易ID',
  account_id   INT           NOT NULL COMMENT '交易账户',
  trans_date   DATE          NOT NULL COMMENT '交易日期',
  trans_type   VARCHAR(10)   NOT NULL COMMENT '消费/转账/存款/取款/缴费',
  amount       DECIMAL(14,2) NULL COMMENT '金额（含少量空值与负数脏数据）',
  channel      VARCHAR(10)   NOT NULL COMMENT 'APP/网银/柜面/ATM',
  merchant_category VARCHAR(20) NULL COMMENT '消费商户类目（非消费为空）',
  PRIMARY KEY (trans_id),
  KEY idx_trans_acc  (account_id),
  KEY idx_trans_date (trans_date)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='交易流水表';

-- 4. 贷款表
CREATE TABLE loan (
  loan_id        INT           NOT NULL COMMENT '贷款ID',
  customer_id    INT           NOT NULL COMMENT '借款人',
  loan_type      VARCHAR(10)   NOT NULL COMMENT '房贷/消费贷/经营贷',
  loan_amount    DECIMAL(14,2) NOT NULL COMMENT '贷款金额',
  issue_date     DATE          NOT NULL COMMENT '放款日期',
  interest_rate  DECIMAL(5,2)  NOT NULL COMMENT '年利率%',
  status         VARCHAR(10)   NOT NULL COMMENT '正常/逾期/结清',
  PRIMARY KEY (loan_id),
  KEY idx_loan_cust (customer_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='贷款表';
