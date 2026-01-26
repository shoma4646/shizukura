# しずくら - 設計ドキュメント

## MS1: 基盤実装

### 目的
ゲームの基盤となる4×4グリッドシステムと部屋の操作機能を実装する。

### 要件

#### 1. プロジェクトセットアップ
- Flutter + Flame の導入
- 必要なディレクトリ構造の作成
- 基本的な設定ファイルの整備

#### 2. 4×4グリッド表示
- **グリッドサイズ**: 4行 × 4列 = 16部屋
- **画面レイアウト**: 画面中央にグリッドを配置
- **部屋の状態管理**:
  - 存在する（掘られている）: 通行可能
  - 埋まっている: 壁として機能
- **初期状態**: すべての部屋が存在する状態

#### 3. 部屋の掘る/埋める機能
- **操作方法**: 部屋をタップで状態を切り替え
- **視覚的フィードバック**:
  - 存在する部屋: 床が見えている状態
  - 埋まっている部屋: 壁/土で埋まっている状態
- **タップイベント処理**: Flameのタップ検出機能を使用

### アーキテクチャ

#### コンポーネント構成

```
ShizukuraGame (FlameGame)
  └── GridManager
       └── Room × 16
```

#### クラス設計

##### 1. `ShizukuraGame` (lib/game/shizukura_game.dart)
- **役割**: メインのゲームクラス
- **責務**:
  - ゲーム全体の初期化
  - GridManagerの管理
  - タップイベントのルーティング

##### 2. `GridManager` (lib/game/managers/grid_manager.dart)
- **役割**: 4×4グリッドの管理
- **責務**:
  - 16個のRoomコンポーネントの生成と配置
  - グリッド座標とスクリーン座標の変換
  - タップされた部屋の特定

##### 3. `Room` (lib/game/components/room.dart)
- **役割**: 個別の部屋を表現
- **状態**:
  - `isExist`: 部屋が存在するか（true: 存在する, false: 埋まっている）
  - `gridX`, `gridY`: グリッド上の位置
- **責務**:
  - 自身の描画
  - タップイベントの検出
  - 状態の切り替え

##### 4. `GameConfig` (lib/game/config/game_config.dart)
- **役割**: ゲーム全体の定数管理
- **定数**:
  - グリッドサイズ（4×4）
  - 部屋のサイズ
  - 色の定義

### 技術的な実装詳細

#### グリッドレイアウト

```
┌─────┬─────┬─────┬─────┐
│ 0,0 │ 1,0 │ 2,0 │ 3,0 │
├─────┼─────┼─────┼─────┤
│ 0,1 │ 1,1 │ 2,1 │ 3,1 │
├─────┼─────┼─────┼─────┤
│ 0,2 │ 1,2 │ 2,2 │ 3,2 │
├─────┼─────┼─────┼─────┤
│ 0,3 │ 1,3 │ 2,3 │ 3,3 │
└─────┴─────┴─────┴─────┘
```

- **座標系**: (x, y) で x=列, y=行
- **レンダリング**: 左上から右下へ順番に配置

#### タップ処理フロー

1. ユーザーが画面をタップ
2. `ShizukuraGame` がタップイベントを受け取る
3. `GridManager` がタップ座標からグリッド座標を計算
4. 該当する `Room` の `toggle()` メソッドを呼び出し
5. `Room` の状態が切り替わり、再描画

### 成果物

- [ ] `lib/main.dart`: アプリケーションのエントリーポイント
- [ ] `lib/game/shizukura_game.dart`: メインゲームクラス
- [ ] `lib/game/components/room.dart`: 部屋コンポーネント
- [ ] `lib/game/managers/grid_manager.dart`: グリッド管理
- [ ] `lib/game/config/game_config.dart`: 定数定義

---

## MS2: 幽霊と侵入者

### 目的
幽霊の配置・移動システムと侵入者の経路探索・恐怖ゲージを実装する。

### 要件

#### 1. 幽霊システム
- **冷気（ColdSpot）**:
  - 暗い部屋に自動発生
  - 発生した部屋に固定
  - 恐怖値: 5
  - 範囲内の侵入者を減速

- **浮遊霊（FloatingGhost）**:
  - 冷気2体が同じ部屋で進化
  - 部屋内をランダムに移動
  - 恐怖値: 15

- **怨霊（VengefulGhost）**:
  - 浮遊霊2体が同じ部屋で進化
  - 侵入者を感知すると追跡
  - 恐怖値: 40

#### 2. 侵入者システム
- **肝試し学生**:
  - 恐怖耐性: 50
  - 移動速度: 普通
  - 入口から守る部屋へ最短経路で移動
  - 恐怖ゲージがMAXで撤退

#### 3. 経路探索
- **A*アルゴリズム**を使用
- 存在する部屋のみを通行可能と判定
- 埋まっている部屋は壁として扱う
- リアルタイムで経路を再計算

#### 4. 恐怖ゲージ
- 各侵入者が個別に保持
- 幽霊との距離に応じて上昇
- 計算式: `Σ(幽霊の恐怖値 / 距離)`
- ゲージが満タンで侵入者が撤退

### アーキテクチャ

#### コンポーネント構成

```
ShizukuraGame
  ├── GridManager
  │     └── Room × 16
  ├── GhostManager
  │     ├── ColdSpot × n
  │     ├── FloatingGhost × n
  │     └── VengefulGhost × n
  └── IntruderManager
        └── Intruder × n
```

#### クラス設計

##### 1. `Ghost` (lib/game/components/ghost.dart)
- **役割**: 幽霊の基底クラス
- **プロパティ**:
  - `fearValue`: 恐怖値
  - `currentRoom`: 現在いる部屋
  - `level`: レベル（1 or 2）
- **メソッド**:
  - `update()`: 毎フレームの更新処理
  - `evolve()`: 進化処理

##### 2. `ColdSpot` (lib/game/components/ghosts/cold_spot.dart)
- **役割**: 冷気を表現
- **特徴**: 固定位置、侵入者減速

##### 3. `FloatingGhost` (lib/game/components/ghosts/floating.dart)
- **役割**: 浮遊霊を表現
- **特徴**: ランダム移動

##### 4. `VengefulGhost` (lib/game/components/ghosts/vengeful.dart)
- **役割**: 怨霊を表現
- **特徴**: 侵入者追跡

##### 5. `Intruder` (lib/game/components/intruder.dart)
- **役割**: 侵入者を表現
- **プロパティ**:
  - `fearGauge`: 恐怖ゲージ（0〜100）
  - `fearMax`: 恐怖耐性
  - `speed`: 移動速度
  - `path`: 現在の経路
- **メソッド**:
  - `updatePath()`: 経路を再計算
  - `move()`: 経路に沿って移動
  - `addFear()`: 恐怖値を加算
  - `retreat()`: 撤退処理

##### 6. `PathFinder` (lib/game/managers/path_finder.dart)
- **役割**: 経路探索を提供
- **メソッド**:
  - `findPath(start, goal)`: A*で最短経路を計算
  - `isWalkable(x, y)`: 通行可能か判定

##### 7. `GhostManager` (lib/game/managers/ghost_manager.dart)
- **役割**: 幽霊の生成と管理
- **責務**:
  - 冷気の自動発生
  - 幽霊の進化判定
  - 幽霊の更新

##### 8. `IntruderManager` (lib/game/managers/intruder_manager.dart)
- **役割**: 侵入者の生成と管理
- **責務**:
  - 侵入者の出現
  - 経路探索の実行
  - 恐怖値の計算
  - 撤退判定

### 技術的な実装詳細

#### 経路探索（A*アルゴリズム）

```dart
List<Vector2> findPath(Vector2 start, Vector2 goal) {
  // 優先度キューで探索
  // ヒューリスティック: マンハッタン距離
  // コスト: 各部屋への移動コスト = 1
}
```

#### 恐怖値の計算

```dart
void updateFear(Intruder intruder, List<Ghost> ghosts) {
  double fearIncrease = 0;
  for (var ghost in ghosts) {
    double distance = intruder.position.distanceTo(ghost.position);
    if (distance > 0) {
      fearIncrease += ghost.fearValue / distance;
    }
  }
  intruder.addFear(fearIncrease * deltaTime);
}
```

#### 幽霊の進化

```dart
void checkEvolution(Room room) {
  var ghostsInRoom = getGhostsInRoom(room);

  // 冷気 → 浮遊霊
  var coldSpots = ghostsInRoom.whereType<ColdSpot>();
  if (coldSpots.length >= 2) {
    removeTwoGhosts(coldSpots);
    spawnFloatingGhost(room);
  }

  // 浮遊霊 → 怨霊
  var floating = ghostsInRoom.whereType<FloatingGhost>();
  if (floating.length >= 2) {
    removeTwoGhosts(floating);
    spawnVengefulGhost(room);
  }
}
```

### 成果物

- [ ] `lib/game/components/ghost.dart`: 幽霊基底クラス
- [ ] `lib/game/components/ghosts/cold_spot.dart`: 冷気
- [ ] `lib/game/components/ghosts/floating.dart`: 浮遊霊
- [ ] `lib/game/components/ghosts/vengeful.dart`: 怨霊
- [ ] `lib/game/components/intruder.dart`: 侵入者
- [ ] `lib/game/managers/path_finder.dart`: 経路探索
- [ ] `lib/game/managers/ghost_manager.dart`: 幽霊管理
- [ ] `lib/game/managers/intruder_manager.dart`: 侵入者管理

### テスト項目

- [ ] 冷気が暗い部屋に発生する
- [ ] 冷気2体が同じ部屋で浮遊霊に進化
- [ ] 浮遊霊2体が同じ部屋で怨霊に進化
- [ ] 侵入者が入口から守る部屋へ移動
- [ ] 侵入者が幽霊から恐怖を受ける
- [ ] 恐怖ゲージがMAXで侵入者が撤退
- [ ] 経路が埋まった部屋を避ける

### 次のステップ（MS3への準備）

MS2完了後、以下の機能を追加する準備が整う：
- 準備フェーズと侵入フェーズの実装
- ドアシステム
- Wave管理
