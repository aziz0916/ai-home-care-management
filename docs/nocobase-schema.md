# NocoBase Schema

本文件記錄 MVP 所需的核心 Collections。欄位名稱須與 Flutter App 及 n8n 工作流程一致。

## Clients (`clients`)

| Field | Type | Required | Notes |
| --- | --- | --- | --- |
| `full_name` | Single line text | Yes | 虛構個案姓名 |

## Service Records (`service_records`)

| Field | Type | Required | Notes |
| --- | --- | --- | --- |
| `client` | Many-to-one → `clients` | Yes | 所屬個案 |
| `service_date` | Date only | Yes | 服務日期 |
| `service_type` | Single line text | Yes | 服務類型 |
| `service_minutes` | Integer | Yes | 必須大於 0 |
| `notes` | Long text | No | 服務內容與備註 |
| `fall` | Checkbox / Boolean | Yes | 預設 `false` |
| `abnormal_description` | Long text | No | 無異常可留空 |
| `ai_summary` | Long text | No | 由 n8n 回寫 |
| `alert_sent` | Checkbox / Boolean | Yes | 預設 `false` |

## Automation access

建立僅供 n8n 使用的帳號及角色，例如 `n8n_automation`，並只授權登入、讀取服務紀錄，以及更新 `ai_summary` 和 `alert_sent`。

不要在工作流程 JSON 或 Repository 中保存此帳號的密碼或登入 Token。

## 服務紀錄內容版本

`service_records.content_version` 為 bigint，預設值為 0，目前允許 NULL。

當個案、服務日期、服務類型、服務分鐘數、備註、跌倒狀態或異常說明變更時，
資料庫觸發器會將內容版本加 1。僅更新 AI 摘要不會觸發此加版條件。

### AI 摘要失效與重新產生

服務內容變更時，資料庫觸發器會增加 `content_version`，並將：

- `ai_summary_status` 設為 `pending`（待產生）。
- `ai_review_status` 設為 `pending`（待審核）。
- `ai_review_comment` 清空；目前不保留舊審核意見歷史。

觸發器 SQL 位於 `docs/service-record-summary-invalidation.sql`，
須在 `service_records` 表及相關欄位建立後執行。

NocoBase 的「服務紀錄修改後處理 AI 摘要」工作流程會呼叫 n8n。
n8n 工作流程範例位於
`n8n/workflows/service-record-summary-regenerate.json`。

n8n 回寫摘要時，會比對紀錄 ID 與產生摘要時的內容版本；
版本仍相符時才寫入摘要並將產生狀態設為 `completed`。
此流程不發送 LINE 異常通知。

匯入其他 n8n 環境後，需重新指定 Webhook Header Auth、Gemini
及 PostgreSQL 憑證，並依環境設定 NocoBase 工作流程的請求網址與標頭。
請勿將密鑰或 Token 寫入工作流程檔案。

## 服務紀錄異常變更通知

`service_record_alerts` 記錄跌倒狀態或異常說明的變更快照。

| 欄位 | PostgreSQL 型別 | 可為 NULL | 說明 |
| --- | --- | --- | --- |
| `id` | bigint | 否 | 主鍵，由資料庫自動產生 |
| `service_record_id` | bigint | 否 | 服務紀錄 ID |
| `content_version` | bigint | 否 | 變更後的內容版本 |
| `status` | text | 否 | 處理狀態，預設 `pending` |
| `created_at` | timestamp with time zone | 否 | 建立時間，預設 `now()` |
| `sent_at` | timestamp with time zone | 是 | 發送時間 |
| `old_fall` | boolean | 是 | 變更前的跌倒狀態 |
| `new_fall` | boolean | 是 | 變更後的跌倒狀態 |
| `old_abnormal_description` | text | 是 | 變更前的異常說明 |
| `new_abnormal_description` | text | 是 | 變更後的異常說明 |
| `processing_started_at` | timestamp with time zone | 是 | 開始處理時間 |

`service_record_id` 與 `content_version` 的組合具有唯一約束。

## 異常變更通知工作流程

n8n 工作流程範例位於
`n8n/workflows/service-record-abnormal-changed.json`。

匯入其他 n8n 環境後，需重新設定並指定 Webhook Header 認證、
Postgres 連線及 LINE HTTP Custom Auth 憑證。請勿將密鑰或 Token
寫入工作流程檔案。
