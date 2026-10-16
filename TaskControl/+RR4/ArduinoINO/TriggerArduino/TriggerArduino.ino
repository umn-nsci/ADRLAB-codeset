/*
  Simple trigger
  
  Receives signal and outputs a pin click

  Commands:
    f --> Fire double pulse
    d ttt --> Delay ttt ms before firing (e.g. "d 200")
  */

//int baud_rate = 38400;
int baud_rate = 19200;
char fid = '0'; 
const int PIN_TTL = 7;  // Outbound 

int PULSE_WIDTH = 100;  // microseconds
int INTRA_PULSE = 20; // microseconds
int DELAYTOFIRE = 0;

String inputString = "";

void setup() {      
  Serial.begin(baud_rate);  // start serial communication w/ computer via usb  

  // Set up the trigger
  pinMode(PIN_TTL, OUTPUT);
  digitalWrite(PIN_TTL, LOW);

  // Set up input string
  inputString.reserve(200);
  
  //Serial.print("STARTING");
}

void loop() {
  if (Serial.available() > 0) {
        fid = Serial.read(); //read a byte
    
        if ((fid == 'f') || (fid == 'F')) {
          Fire();
        }
        else if ((fid == '?')) {
          Serial.print("Trigger Arduino, version 2.0 generated on 2022-11-06\n");
        }
        else if ((fid == 'd') || (fid == 'D')) {
          inputString = Serial.readString();
          DELAYTOFIRE = inputString.toInt();            
        } else if ((fid == 'r') || (fid == 'R')) {
          // reset
          DELAYTOFIRE = 0;
        }
        
  }
}

void Fire() {
  //Serial.print("Fire");
  if (DELAYTOFIRE > 0) 
    delay(DELAYTOFIRE); 
         
  digitalWrite(PIN_TTL, HIGH);
  delayMicroseconds(PULSE_WIDTH);
  digitalWrite(PIN_TTL, LOW);
        
  delayMicroseconds(INTRA_PULSE);
      
  digitalWrite(PIN_TTL, HIGH);
  delayMicroseconds(PULSE_WIDTH);
  digitalWrite(PIN_TTL, LOW);
}          
