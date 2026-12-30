#include <Arduino.h>

int p1_up = 8;
int p1_down = 9;
int p2_up = 10;
int p2_down = 11;

void setup(){
  pinMode(p1_up, INPUT);
  pinMode(p1_down, INPUT);
  pinMode(p2_up, INPUT);
  pinMode(p2_down, INPUT);
  Serial.begin(9600);
}

void loop(){
  int p1_up_state = digitalRead(p1_up);
  int p1_down_state = digitalRead(p1_down);
  int p2_up_state = digitalRead(p2_up);
  int p2_down_state = digitalRead(p2_down);

  if (p1_up_state == HIGH){
    Serial.println("w");
    delay(500);
  }

  if (p1_down_state == HIGH){
    Serial.println("s");
    delay(500);
  }

  if (p2_up_state == HIGH){
    Serial.println("o");
    delay(500);
  }

  if (p2_down_state == HIGH){
    Serial.println("l");
    delay(500);
  }
}