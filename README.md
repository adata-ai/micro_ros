# micro_ros

在 ROS 2 主機上執行 micro-ROS Agent，讓 STM32 CCU（下位機）透過 USB 序列埠加入 ROS 2。

## 已驗證環境

| 項目 | 版本 |
|---|---|
| 主機 | 研華 MIC-732（arm64） |
| BSP | JetPack 6.2（L4T 36.4.3，kernel `5.15.148-tegra`） |
| container 系統 | Ubuntu 22.04 |
| container ROS 2 | Humble |
| 下位機 | STM32 CCU，以 USB 序列埠連接 |

以上是我們實際編譯、執行並確認過 topic 的環境，驗證日期為 2026-12-29。文件內容以這個環境的實測結果為準；其他硬體、BSP、ROS 2 版本或參數組合沒有驗證過，使用前請自行測試。

## 套件

| 套件 | 用途 |
|---|---|
| `micro_ros_agent` | Agent 執行檔（`ros2 run micro_ros_agent micro_ros_agent ...`） |
| `micro_ros_msgs` | Agent 的 graph manager 用來把 ROS 2 的節點與 topic 資訊傳給 micro-ROS 端的訊息 |
| `lower_computer_ccu_msgs` | CCU 自訂 topic（`/info_lc_*`、`/cmd_lc_*`）的訊息 |
| `micro_xrce_dds_agent_vendor` | 編譯 `Micro-XRCE-DDS-Agent/` 裡附帶的 Micro-XRCE-DDS-Agent 原始碼 |

Micro-XRCE-DDS-Agent 的原始碼已經放在本 repo 裡，編譯時不需要另外下載。

## 執行環境

以下指令都在 **container 裡**執行。container 的建立和進入方式見 [amr_dev_docker](https://github.com/adata-ai/amr_dev_docker) 的 README（本文件稱為 `docker` repo），進入後會自動 source ROS 2 和 workspace。clone 時請把資料夾改名成 `docker`：

```bash
git clone -b main https://github.com/adata-ai/amr_dev_docker.git ~/amr_dev/docker
```

已經照 `docker` repo 的 README 做到編譯完成時，直接從[執行](#執行)開始。標示「（選做）」的步驟預設收起來，符合說明的情況時才需要展開。

## 取得原始碼

`~/amr_dev` 是本專案的目錄名稱，由下面的第一個指令建立，裡面的 `ros2_ws` 是 ROS 2 workspace。本文件的原始碼、編譯、設定檔和 container 掛載路徑都以這個目錄為基準；要用別的名稱或位置時，這些路徑都要一起改。

```bash
mkdir -p ~/amr_dev/ros2_ws/src
cd ~/amr_dev/ros2_ws/src
git clone -b main https://github.com/adata-ai/micro_ros.git
```

## 安裝相依套件

`docker` repo 的 image 已經裝好相依套件，**不用再做**。編譯時出現缺少套件的錯誤才需要。

<details>
<summary>（選做）展開安裝步驟</summary>

用 rosdep 安裝，需要連網：

```bash
cd ~/amr_dev/ros2_ws
sudo apt-get update
rosdep update
rosdep install --from-paths src/micro_ros --ignore-src -r -y
```

</details>

## 編譯

```bash
cd ~/amr_dev/ros2_ws
source /opt/ros/humble/setup.bash
colcon build --symlink-install
source install/setup.bash
```

這會編譯 workspace 裡的所有套件。最後的 `Summary` 沒有 `failed` 或 `aborted` 就是成功；出現 `packages had stderr output` 是編譯警告，不影響使用。

## 執行

1. 確認 CCU 已經接上，通常會出現在 `/dev/ttyACM0`：

   ```bash
   ls /dev/ttyACM*
   ```

2. 在這個序列埠上啟動 Agent：

   ```bash
   ros2 run micro_ros_agent micro_ros_agent serial --dev /dev/ttyACM0
   ```

   同一個序列埠一次只能被一個程式開啟。Agent 回報開不了裝置時，先關掉其他正在使用它的程式（例如另一個 Agent），再重試。

CCU 連上時，**這個終端機**會在幾秒內印出 `session established`，接著是一串 `topic created`、`publisher created`、`subscriber created`（節錄）：

> **輸出範例（不用輸入）**
>
> ```text
> [1798430620.138539] info     | TermiosAgentLinux.cpp | init                     | running...             | fd: 3
> [1798430620.140786] info     | Root.cpp           | set_verbose_level        | logger setup           | verbose_level: 4
> [1798430621.108848] info     | Root.cpp           | create_client            | create                 | client_key: 0x68A20737, session_id: 0x81
> [1798430621.108987] info     | SessionManager.hpp | establish_session        | session established    | client_key: 0x68A20737, address: 0
> [1798430621.143747] info     | ProxyClient.cpp    | create_participant       | participant created    | client_key: 0x68A20737, participant_id: 0x000(1)
> [1798430621.147116] info     | ProxyClient.cpp    | create_topic             | topic created          | client_key: 0x68A20737, topic_id: 0x000(2), participant_id: 0x000(1)
> [1798430621.147808] info     | ProxyClient.cpp    | create_publisher         | publisher created      | client_key: 0x68A20737, publisher_id: 0x000(3), participant_id: 0x000(1)
> ```

### 確認 topic

看到 `session established` 之後，Agent 保持執行，**開另一個終端機**：

```bash
ros2 topic list
```

會出現 CCU 的 topic，其中使用 ROS 2 標準訊息、可以直接讀取的有：

| Topic | 內容 | 實測頻率 |
|---|---|---|
| `/odom` | 輪式里程計 | 約 20 Hz |
| `/battery_state` | 電池狀態 | 約 1 Hz |

```bash
ros2 topic hz /odom
```

> **輸出範例（不用輸入）**
>
> ```text
> average rate: 19.880
> 	min: 0.026s max: 0.099s std dev: 0.00835s window: 124
> average rate: 19.895
> 	min: 0.024s max: 0.099s std dev: 0.00846s window: 144
> ```

```bash
ros2 topic echo /battery_state --once
```

> **輸出範例（不用輸入）**
>
> ```text
> header:
>   stamp:
>     sec: 1798441952
>     nanosec: 756555757
>   frame_id: battery1
> voltage: 52.20000076293945
> temperature: 0.0
> current: -0.8999999761581421
> charge: 7.0
> capacity: 0.0
> design_capacity: 20.0
> percentage: 0.3700000047683716
> power_supply_status: 2
> power_supply_health: 1
> power_supply_technology: 1
> present: true
> cell_voltage:
> - 0.0
> cell_temperature: []
> location: plug
> serial_number: ''
> ---
> ```

`percentage` 是 0 到 1 的比例，`0.37` 就是 37%。

`/cmd_vel` 是 CCU 訂閱的速度指令，**對它發送指令時車子會移動**。

清單裡也有 CCU 專屬的 topic（`/info_lc_*`、`/cmd_lc_*`），訊息的欄位定義和用途見 [CCU ROS Protocol V1.2](docs/CCU_ROS_Protocol_V1.2.pdf)。

### CCU 自訂訊息

`/info_lc_*` 和 `/cmd_lc_*` 使用本 repo 的 `lower_computer_ccu_msgs`，和其他套件一起編譯，不用另外安裝。例如讀取 CCU 的狀態：

```bash
ros2 topic echo /info_lc_status --once
```

> **輸出範例（不用輸入）**
>
> ```text
> charge_mode: 0
> module_pwr: 0
> dot: 15
> dit: 128
> auto_recharge: 2
> check_soc: 1
> ---
> ```

| Topic | 訊息 | 方向 |
|---|---|---|
| `/info_lc_alarm` | `InfoDevAlarm` | CCU 發布 |
| `/info_lc_status` | `InfoDevStatus` | CCU 發布 |
| `/info_lc_setup` | `InfoDevSetup` | CCU 發布 |
| `/cmd_lc_sys_ctrl` | `CmdSysCtrl` | CCU 訂閱 |
| `/cmd_lc_led_ctrl` | `CmdLedCtrl` | CCU 訂閱 |
| `/cmd_lc_setting` | `CmdIpcSetting` | CCU 訂閱 |

- 直接使用這個套件就好，不用自己建立。每個欄位的用途見上面的 PDF，名稱和型別以本 repo 的 `.msg` 為準。
- `CmdSysCtrl` 的 `module_pwr`、`auto_recharge`、`check_soc`、`odom_reset`、`immed_stop` 填 `1` 是開或執行，`0` 是關。`InfoDevStatus` 的 `auto_recharge` 開啟時會回報 `2`，和填 `1` 的意思相同：CCU 直接回報內部設定旗標的 bit 1，不是另一種模式。請用「不是 0」判斷是否開啟。
- 不要修改 `.msg` 的名稱、欄位順序或型別，否則會收不到資料，或讀到錯的值。
- `/cmd_lc_*` 會改變車子的狀態，發送前請先看 PDF 的說明。
- workspace 裡已經有另一個 `lower_computer_ccu_msgs` 時，編譯會出現 `Duplicate package names not supported`。在本 repo 的這一份放一個 `COLCON_IGNORE`，colcon 就會略過它，改用另一份：

  ```bash
  touch ~/amr_dev/ros2_ws/src/micro_ros/lower_computer_ccu_msgs/COLCON_IGNORE
  ```

  要改回使用本 repo 的這一份時，把 `COLCON_IGNORE` 刪掉。

### CCU 的 ROS domain

CCU 的 topic 會出現在哪個 ROS domain，由 CCU 韌體決定，不受 Agent 這邊的 `ROS_DOMAIN_ID` 影響。目前確認過的車是 **99**。

- `docker` repo 的 container 已經設成 99，不用再設定。
- LiDAR、相機等其他節點也要用同一個 domain，才能和 CCU 的 topic 一起使用。
- Agent 顯示連線成功，`ros2 topic list` 卻看不到 CCU 的 topic 時，請確認該車 CCU 韌體使用的 domain，再於每個終端機用 `export ROS_DOMAIN_ID=<id>` 換成那個值。

## 疑難排解

| 症狀 | 處理方式 |
|---|---|
| 有 `session established`，卻沒有 `/odom` | `ROS_DOMAIN_ID` 和 CCU 不同，見上面的「CCU 的 ROS domain」 |
| 一直沒有 `session established` | 確認 CCU 有上電，並重新插拔 USB 或重新上電 |
| 讀 `/info_lc_*` 時出現 `The message type ... is invalid` | 終端機沒有載入 `lower_computer_ccu_msgs`。確認已經編譯，並在該終端機執行 `source ~/amr_dev/ros2_ws/install/setup.bash` |
| 找不到 `/dev/ttyACM0` | 重新插拔後編號可能改變。用 `ls /dev/ttyACM*` 查看，並把 `--dev` 換成實際的名稱 |
| Agent 開不了序列埠 | 可能是之前沒按 Ctrl-C 就關掉視窗，Agent 還在執行，或有其他 container 正在使用。先停掉它們，也可以在主機上執行 `docker restart <container_name>` 清掉殘留的程式 |

## 已知限制

- 只驗證過序列埠（`serial`）連線，沒有驗證 UDP 等其他連線方式。
- 同一個序列埠一次只能由一個 Agent 使用。

## 授權

`micro_ros_agent`、`micro_ros_msgs`、`micro_xrce_dds_agent_vendor` 和 `Micro-XRCE-DDS-Agent` 皆為 Apache License 2.0，授權條款見 [micro-ROS-Agent/LICENSE](micro-ROS-Agent/LICENSE) 和 [Micro-XRCE-DDS-Agent/LICENSE](Micro-XRCE-DDS-Agent/LICENSE)。

`lower_computer_ccu_msgs`：Copyright 2026 ADATA AI，Apache License 2.0，條款見 [lower_computer_ccu_msgs/LICENSE](lower_computer_ccu_msgs/LICENSE)。

`docs/CCU_ROS_Protocol_V1.2.pdf` 的著作權屬於威剛科技股份有限公司，不適用上述授權。

本軟體依授權條款以「現狀」提供，不附帶任何擔保。用在實際的機器人上之前，請自行評估並測試安全性。
