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
docker exec -it -u $(id -u) <container_name> bash
```

把 `<container_name>` 換成你的 container 名稱（`docker ps` 可以查到）。加上 `-u $(id -u)` 是用你自己的使用者進入，避免編出來的檔案屬於 root。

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
colcon build --packages-up-to micro_ros_agent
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
- 光達、相機等其他節點也要用同一個 domain，才能和 CCU 的 topic 一起使用。
- 使用 container 時，可以在 `docker run` 加上 `-e ROS_DOMAIN_ID=99`，之後用 `docker exec` 開的終端機會沿用。
- 設成 99 仍看不到時，請確認該車 CCU 韌體使用的 domain。

### 預期結果

CCU 連上時，Agent 的輸出會顯示與 client 建立 session。

（待補：連線成功時的 Agent 輸出。）

（待補：CCU 連上後的 `ros2 topic list` 輸出。）
