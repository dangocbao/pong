import serial
import pynput

ser = serial.Serial(port="/dev/cu.usbmodem1301", baudrate=9600)
key = pynput.keyboard.Controller()

while True:
  value = ser.readline().decode("utf-8").strip()

  if value == 'w':
    key.type("w")
  elif value == 's': 
    key.type("s")
  elif value == 'o':
    key.type("o")
  elif value == 'l':
    key.type("l")
  
  print(value)
