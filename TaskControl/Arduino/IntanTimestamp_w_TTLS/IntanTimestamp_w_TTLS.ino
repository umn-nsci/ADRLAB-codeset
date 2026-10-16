/*
  IntanTimestamp
  Receives timestamps from serial port (4 byte ints) and sends them to Intan
  board using clock and data digital ouput lines.

  2021-06-12 OLC Added feeder firing.
  */

int baud_rate = 9600;

char charSent = '0'; // charSent
int durationTTL = 5;   // TTL pulse duration (in ms)
// t + binary = Intan clock for timing hack
// number (0 to 9) means fire that feeder (send TTL pulse to that signal)

const int poutCLK = 12;  // for sending timestamps to Intan Board
const int poutDATA = 13;
int tsdur = 50;  // timestamp CLK duration (in us)
byte tsb; //byte of incoming timestamp
unsigned int ts; //entire value of incoming timestamp
boolean clkVal = false; //current value of the clock signal (to intan)
int btr = 0; //bytes to receive

void setup() {      
  Serial.begin(baud_rate);  // start serial communication w/ computer via usb  

  // Set up the clock
  pinMode(poutCLK, OUTPUT);
  pinMode(poutDATA, OUTPUT);
  digitalWrite(poutCLK, LOW);    // start w/ low for the intan output though
  digitalWrite(poutDATA, LOW);   

  // Set up the feeders
  int iTTL;
  for (iTTL = 0; iTTL<9; iTTL++) {
    pinMode(iTTL, OUTPUT);
    digitalWrite(iTTL, LOW);    
  }  
}

void loop() {
  while (Serial.available() > 0) {
    charSent = Serial.read(); //read a byte

// fire a TTL
if (charSent >= '0' && charSent <= '9') {
  int pinOut = charSent - '0';
  Serial.print("Fire feeder "); Serial.print(pinOut); Serial.println();
  digitalWrite(pinOut, HIGH);
  delay(durationTTL);
  digitalWrite(pinOut, LOW);
  };
  
// interpret character
    switch (charSent) {
      case '?':
       Serial.print("Intan Timestamp w TTLs for feeders.  Version 3.2.  Generated on 2022-11-06.\n");
       break;
       
       case 'r':  // reset
       Serial.print("Resetting feeders to LOW.");
       int iTTL;
       for (iTTL = 0; iTTL<9; iTTL++) {
          pinMode(iTTL, OUTPUT);
          digitalWrite(iTTL, LOW);    
        };
        break;
        
        case 't':    
        //Serial.print("Start time stamp");    
        // Do a pulse as soon as timestamp is initiated
        digitalWrite(poutCLK, HIGH);
        delayMicroseconds(tsdur);
        digitalWrite(poutCLK, LOW);
        delayMicroseconds(tsdur);
        
        // Then write timestamp bytes out to intan as they are received
        for (int b=0; b<4; b++) { 
          while(Serial.available() < 1) { 
            ; //wait for the next byte to come in
          }
          tsb = Serial.read(); //read b'th byte of timestamp          
          for (int i = 0; i<8; i++) { //write timestamp out to intan (for this byte)
            if (bitRead(tsb, i)) { //set the data bit
               digitalWrite(poutDATA, HIGH);
              } else {
               digitalWrite(poutDATA, LOW);
              }
            if (clkVal) { //set the clock signal
               digitalWrite(poutCLK, LOW);
               clkVal = false;
              } else {
               digitalWrite(poutCLK, HIGH);
               clkVal = true;
             }
             delayMicroseconds(tsdur);
           }
           digitalWrite(poutCLK, LOW);
          }        
        //Serial.println("End time stamp");
        break;
        
    }
  }
}
