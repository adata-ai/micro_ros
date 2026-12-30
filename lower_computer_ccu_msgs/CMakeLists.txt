cmake_minimum_required(VERSION 3.8)
project(lower_computer_ccu_msgs)

find_package(ament_cmake REQUIRED)
find_package(rosidl_default_generators REQUIRED)

rosidl_generate_interfaces(${PROJECT_NAME}
  "msg/CmdIpcSetting.msg"
  "msg/CmdLedCtrl.msg"
  "msg/CmdSysCtrl.msg"
  "msg/InfoDevAlarm.msg"
  "msg/InfoDevSetup.msg"
  "msg/InfoDevStatus.msg"
)

ament_export_dependencies(rosidl_default_runtime)
ament_package()
