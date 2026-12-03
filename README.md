# AI Home Care Service & Incident Management System

> 中文名稱：AI 居家照護服務與異常管理系統
> 專案代號：CareFlow AI

以居家照護服務紀錄為情境的作品集系統。照服員可透過 Flutter App 登入、選擇個案並新增服務紀錄；NocoBase 保存資料，n8n 呼叫 Gemini 產生繁體中文摘要，偵測跌倒或異常說明後透過 LINE Messaging API 發送通知。

## Project Status

目前已發布 **v1.1.0 – MVP Hardening & Role-Based Access**；已完成角色權限控管、FlutterFlow 穩定性強化，以及異常事件通知流程驗證。

- [x] Docker Compose 開發環境
- [x] PostgreSQL、NocoBase、n8n、Mailpit
- [x] NocoBase 個案與服務紀錄資料模型
- [x] n8n Gemini 摘要、異常判斷及 LINE 通知
- [x] FlutterFlow 登入、紀錄清單及新增紀錄
- [x] 載入、空資料、錯誤與重試狀態
- [x] 320 px 窄螢幕版面測試
- [x] 建立 GitHub v1.0.0 Release

## Architecture

```mermaid
flowchart TD
    App["照服員<br/>FlutterFlow App"]
    Tunnel["Cloudflare Quick Tunnel<br/>NocoBase 對外網址"]

    subgraph Docker["Docker Compose 開發環境"]
        NocoBase["NocoBase<br/>REST API、資料模型與事件觸發"]
        DB[("PostgreSQL<br/>clients、service_records")]
        N8N["n8n<br/>AI 摘要與異常自動化"]
        Mailpit["Mailpit<br/>測試郵件服務"]

        NocoBase <--> DB
        NocoBase -->|"新增服務紀錄事件"| N8N
        N8N -->|"回寫 ai_summary、alert_sent"| NocoBase
    end

    Gemini["Gemini API<br/>繁體中文照護摘要"]
    LINE["LINE Messaging API<br/>異常通知"]

    App -->|"登入、查詢、新增、編輯"| Tunnel
    Tunnel --> NocoBase
    N8N -->|"生成摘要"| Gemini
    Gemini -->|"摘要結果"| N8N
    N8N -->|"fall = true 或<br/>abnormal_description 非空"| LINE
```

## Main Features

- NocoBase 帳號登入與 Token 驗證
- 動態載入個案下拉選單
- 新增服務日期、類型、分鐘數、備註、跌倒與異常說明
- 服務紀錄清單及 AI 摘要顯示
- 輸入驗證、載入、空資料、錯誤及重新載入狀態
- Gemini 生成 80 字內繁體中文照護摘要
- 跌倒或異常說明觸發 LINE 通知
- 通知成功後更新 `alert_sent`

## Technology Stack

- Flutter / FlutterFlow
- NocoBase `2.1.31-full`
- n8n `2.20.7`
- PostgreSQL `16.15-alpine`
- Mailpit `1.30.4`
- Cloudflare Quick Tunnel
- Gemini API
- LINE Messaging API

## Repository Structure

```text
.
├── app/                         # FlutterFlow 匯出的 Flutter 專案
├── docker/postgres/init/        # PostgreSQL 初始化 SQL
├── docs/                        # 設定文件與測試畫面
├── n8n/workflows/               # 可匯入的 n8n 工作流程
├── .env.example                 # 不含秘密資料的設定範本
└── docker-compose.yml
```

## Local Setup

### 1. Prepare environment variables

```bash
cp .env.example .env
```

將 `.env` 內所有 `CHANGE_ME` 值改為本機專用的高強度隨機值。`.env` 已由 `.gitignore` 排除。

### 2. Start backend services

```bash
docker compose up -d
docker compose ps
```

本機服務：

- NocoBase：`http://localhost:13001`
- n8n：`http://localhost:5679`
- Mailpit：`http://localhost:8026`

取得 NocoBase Quick Tunnel 網址：

```bash
docker compose logs cloudflared-nocobase
```

Quick Tunnel 網址每次重建都可能改變，只適合開發與展示。

### 3. Configure NocoBase

依 [NocoBase schema](docs/nocobase-schema.md) 建立 Collections、欄位、關聯與自動化專用角色。

### 4. Import n8n workflow

匯入 `n8n/workflows/ai-home-care-service-record-automation.json`，再設定 Webhook Header Auth、Gemini API、NocoBase 服務登入及 LINE Messaging API 四組 Credentials。確認完成後再啟用工作流程。

### 5. Run Flutter App

Flutter 專案不保存正式後端網址。啟動時以 `NOCOBASE_BASE_URL` 傳入本機或 Quick Tunnel 網址：

```bash
cd app
flutter pub get
flutter run --dart-define=NOCOBASE_BASE_URL=https://YOUR-NOCOBASE-HOST
```

Android Emulator 連接本機 NocoBase 時，可使用 `http://10.0.2.2:13001`。

## Screenshots

![Login and home pages](docs/screenshots/login-home-320.png)

![Create record and records pages](docs/screenshots/create-records-320.png)

## Demo Flow

1. 照服員透過 FlutterFlow App 登入，選擇個案並新增服務紀錄。
2. NocoBase 儲存資料後觸發 n8n Production Webhook。
3. n8n 呼叫 Gemini API 生成繁體中文照護摘要，並回寫 `ai_summary`。
4. 若 `fall = true` 或填有 `abnormal_description`，系統會透過 LINE Messaging API 發送異常通知。
5. 通知成功後，系統更新 `alert_sent` 狀態，供後續追蹤。

## Security and Privacy

- Repository 僅使用虛構測試資料。
- 不提交 `.env`、Token、API Key、Credential、Pinned Data 或執行紀錄。
- Flutter App 的後端網址由 `--dart-define` 注入。
- n8n 公開工作流程不含 Credential ID、Instance ID 或 Webhook 測試資料。
- AI 摘要僅供展示與人工審核，不構成醫療建議。

## Known Limitations

- Cloudflare Quick Tunnel 沒有固定網址，不適合作為正式部署方案。
- AI 摘要為非同步產生；清單可能需要重新整理後才會顯示最新摘要。
- 本 Repository 提供開發與作品展示環境，尚未包含正式網域、TLS 管理、備份及監控方案。
- AI 摘要審核尚未實作送出時的後端版本比對；多人同時修改或審核時，需重新整理並確認最新內容。

## Roadmap

### v1.2.0
- [x] 服務排程管理、服務狀態更新與 FlutterFlow「服務排程清單」

### v1.3.0（準備發布）
- [x] 血壓、脈搏、體溫等生命徵象紀錄
- [x] AI 摘要審核及異常處理狀態管理

### 後續規劃
- 照片／附件上傳
- GPS 到點／離點紀錄
- PDF 個案與服務報告
- AI 趨勢分析與風險分級

## License

尚未指定授權條款。在加入 LICENSE 前，保留所有權利。
