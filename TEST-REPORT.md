# 0.99.2 検証結果
- Node.js: HTMLインラインJS、ranking.js、sw.js 構文チェック合格。
- Playwright Chromium 390×844、外部通信遮断・時間加速: 103/104/105期の初期AUTO HEART、設定変更、完走、FEVERラベル出現、レポート横軸と表の区間名、リトライ設定保持を確認。pageerror 0件。各期2回のテスト実行（後半は追加アサーションあり）。
- FEVERラベルの目視、実機、実Supabase、PWA更新、攻略操作・スコア比較は未検証。
- SQL・ランキング条件・計算式は変更なし。
