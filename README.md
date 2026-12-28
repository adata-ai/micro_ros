# micro_ros

在 ROS 2 主機上執行 micro-ROS Agent，讓 STM32 CCU（下位機）透過 USB 序列埠加入 ROS 2。

## 前提

本 repo 適用環境為 ROS 2 Humble。

## 套件

| 套件 | 用途 |
|---|---|
| `micro_ros_agent` | Agent 執行檔（`ros2 run micro_ros_agent micro_ros_agent ...`） |
| `micro_ros_msgs` | Agent 的 graph manager 用來把 ROS 2 的節點與 topic 資訊傳給 micro-ROS 端的訊息 |
| `micro_xrce_dds_agent_vendor` | 編譯 `Micro-XRCE-DDS-Agent/` 裡附帶的 Micro-XRCE-DDS-Agent 原始碼 |

Micro-XRCE-DDS-Agent 的原始碼已經放在本 repo 裡，編譯時不需要另外下載。

## 在 container 裡使用

如果你在 Docker container 裡編譯和執行本 repo，各步驟的執行位置如下：

| 步驟 | 在哪裡執行 |
|---|---|
| 取得原始碼 | 主機。clone 到會掛載進 container 的 workspace，例如 `~/amr_dev/ros2_ws/src` |
| 安裝相依套件 | container 裡。image 已經裝好相依套件時可以略過 |
| 編譯、執行 | container 裡 |

需要另一個終端機時，從主機進入同一個 container：

```bash
docker exec -it <container_name> bash
```

把 `<container_name>` 換成你的 container 名稱（`docker ps` 可以查到）。container 用 root 執行時，編譯產生的 `build/`、`install/`、`log/` 在主機上會屬於 root，要用 `sudo` 才能刪。

進入後，先 source ROS 2 和 workspace 才能使用 `ros2` 指令；image 已經設定好自動 source 時可以略過：

```bash
source /opt/ros/humble/setup.bash
source /path/to/ros2_ws/install/setup.bash
```

`/path/to/ros2_ws` 請換成 workspace 在 container 裡的實際路徑。

## 取得原始碼

```bash
mkdir -p ~/amr_dev/ros2_ws/src
cd ~/amr_dev/ros2_ws/src
git clone -b main https://github.com/adata-ai/micro_ros.git
```

## 安裝相依套件（選做）

環境裡已經裝好相依套件時（例如 container 的 image 已經裝好）可以略過。否則用 rosdep 安裝：

```bash
cd ~/amr_dev/ros2_ws
rosdep install --from-paths src --ignore-src -r -y
```

## 編譯

```bash
cd ~/amr_dev/ros2_ws
source /opt/ros/humble/setup.bash
colcon build --symlink-install --packages-up-to micro_ros_agent
source install/setup.bash
```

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

3. 開另一個終端機，設定和 CCU 相同的 ROS domain，確認 CCU 的 topic 有出現：

   ```bash
   export ROS_DOMAIN_ID=99
   ros2 topic list
   ```

### CCU 的 ROS domain

CCU 的 topic 會出現在哪個 ROS domain，由 CCU 韌體決定，不受 Agent 這邊的 `ROS_DOMAIN_ID` 影響。目前確認過的車是 **99**。

- 要和 CCU 溝通的每個終端機，都要先執行 `export ROS_DOMAIN_ID=99`，否則 Agent 顯示連線成功，`ros2 topic list` 卻看不到 CCU 的 topic。
- LiDAR、相機等其他節點也要用同一個 domain，才能和 CCU 的 topic 一起使用。
- 使用 container 時，可以在 `docker run` 加上 `-e ROS_DOMAIN_ID=99`，之後用 `docker exec` 開的終端機會沿用。
- 設成 99 仍看不到時，請確認該車 CCU 韌體使用的 domain。

### 預期結果

CCU 連上時，Agent 會在幾秒內印出 `session established`，接著是一串 `topic created`、`publisher created`、`subscriber created`（節錄）：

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

`ros2 topic list` 會出現 CCU 的 topic，其中使用 ROS 2 標準訊息、可以直接讀取的有：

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

清單裡也有 CCU 專屬的 topic。環境裡沒有它們的訊息定義時，`ros2 topic echo` 會回報找不到訊息類型，這不影響其他 topic。
