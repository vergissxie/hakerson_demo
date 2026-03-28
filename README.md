# Hackerson Demo (FlashShield)

本项目是一个“交易所行为模拟版”对冲策略 demo，展示如何通过 Reactive Network 监听 A 链事件，并自动在 B 链触发跨链操作（不开真实仓位，仅做演示）。

## 项目说明与架构

1. **A 链 (源) / Oracle 合约** (`src/FlashShieldOracle.sol`)
   - 负责模拟价格更新。提供 `crashPrice` 函数模拟资产暴跌。
   - 当价格低于阈值时，触发 `PriceDropped(address indexed user, uint256 currentPrice, uint256 targetHedgeAmount)` 事件。

2. **Reactive Network 合约** (`src/FlashShieldReactive.sol`)
   - 监听并订阅 A 链的 `PriceDropped` 事件。
   - 在 `react(...)` 方法中解析日志，并发起跨链回调（Callback）到 B 链指定的合约。

3. **B 链 (目标) / 交易所模拟合约** (`src/FlashShieldExchange.sol`)
   - 被动接收回调，仅验证回调来源的合法性。
   - 触发 `HedgeOpened(address indexed user, uint256 hedgeAmount, string message)` 事件，表示“开空单成功”。

## 配置文件说明

本项目在根目录提供了去敏的数据和配置以方便开源展示。请优先根据以下模板进行本地配置：

- `.env.example`: 部署所需环境变量（RPC 节点、私钥等）的占位模板。
- `config.example.json`: 合约参数配置文件示例。包含了测试链 ID、需要监听的特定事件的 topic 相关哈希等。

## 部署与操作步骤 (Windows PowerShell)

> **注**: `forge create` 会直接发送交易并在终端输出信息，不需要挂载 `--broadcast` 脚本标志。

### 1) 准备环境与参数

复制配置模板，替换为你的真实 RPC 和私钥等：
```powershell
cp .env.example .env
cp config.example.json config.json
```

在 PowerShell 中配置相关环境变量（参考 `config.json` 里的数据）：
```powershell
$env:RPC_URL = "https://sepolia.example"
$env:PRIVATE_KEY = "0x..."
$env:CHAIN_ID = "11155111"
$env:PRICE_DROPPED_TOPIC0 = "0x348585029674530d81cc56057efe10362f245a962b2a46e9818cdcc3f18333ed"
$env:CALLBACK_GAS_LIMIT = "1000000"
$env:LIQUIDATION_THRESHOLD = "2500"
$env:DEFAULT_HEDGE_AMOUNT = "10000"
```

### 2) 编译智能合约
```powershell
forge build
```

### 3) 依次部署三大合约

**A. 部署 A 链源合约 (Oracle):**
```powershell
forge create src/FlashShieldOracle.sol:FlashShieldOracle `
  --rpc-url $env:RPC_URL `
  --private-key $env:PRIVATE_KEY `
  --constructor-args $env:LIQUIDATION_THRESHOLD $env:DEFAULT_HEDGE_AMOUNT
```
_记录控制台输出的地址，记为_ `$env:ORIGIN_ADDR`

**B. 部署 B 链回调合约 (Exchange):**
```powershell
# 这里 <callbackSenderAddress> 填入系统分配的 Proxy 地址或者你个人的 deployer 地址
$env:CALLBACK_SENDER = "0x..." 

forge create src/FlashShieldExchange.sol:FlashShieldExchange `
  --rpc-url $env:RPC_URL `
  --private-key $env:PRIVATE_KEY `
  --constructor-args $env:CALLBACK_SENDER
```
_记录控制台输出的地址，记为_ `$env:DEST_ADDR`

**C. 部署 Reactive 中继合约:**
```powershell
forge create src/FlashShieldReactive.sol:FlashShieldReactive `
  --rpc-url $env:RPC_URL `
  --private-key $env:PRIVATE_KEY `
  --value 0.1ether `
  --constructor-args $env:ORIGIN_ADDR $env:DEST_ADDR $env:CHAIN_ID $env:PRICE_DROPPED_TOPIC0 $env:CALLBACK_GAS_LIMIT
```
_部署时发送一点以太坊(`--value 0.1ether`) 给中继合约以支付跨链 Callback 的 Gas 费用。_

### 4) 触发事件与验证

**在 A 链直接调用函数模拟价格下跌：**
```powershell
$env:USER_ADDRESS = "0x目标用户地址"
$env:NEW_PRICE = "2000"

cast send $env:ORIGIN_ADDR "crashPrice(address,uint256)" $env:USER_ADDRESS $env:NEW_PRICE `
  --rpc-url $env:RPC_URL `
  --private-key $env:PRIVATE_KEY
```

**在 B 链查看日志，验证系统是否跨链成功：**
```powershell
cast logs `
  --rpc-url $env:RPC_URL `
  --address $env:DEST_ADDR `
  "HedgeOpened(address,uint256,string)"
```
_如果能看到 `HedgeOpened` 控制台日志数据，即说明从“A 链发出降价信号 -> Reactive 感知跨链 -> B 链模拟开单”跑通。_
