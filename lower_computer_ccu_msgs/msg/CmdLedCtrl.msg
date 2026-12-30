# /cmd_lc_led_ctrl, subscribed by the CCU.
# Names, types and order must match the CCU firmware. Do not change them.
uint8 layer
uint8 type
int32 life_time
uint16[4] period_on
uint16[4] period_off
uint8[4] color_r
uint8[4] color_g
uint8[4] color_b
