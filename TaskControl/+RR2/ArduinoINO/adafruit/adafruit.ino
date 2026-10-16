// Sunrise / Sunset

// NeoPixel Ring simple sketch (c) 2013 Shae Erisson
// Released under the GPLv3 license to match the rest of the
// Adafruit NeoPixel library

#include <Adafruit_NeoPixel.h>

#define PIN        6 // adafruit pin out
#define NUMPIXELS 120 // total pixels available
Adafruit_NeoPixel pixels(NUMPIXELS, PIN, NEO_GRB + NEO_KHZ800);

int baud_rate = 19200;

char char_sent = '0';

int NUM_PIXELS_AT_A_TIME = 10;
int RED = 0; 
int GREEN = 100;
int BLUE = 100;
int starting_pixel = 30;
int reset_pixel = 30;

void setup() {
   pixels.begin(); // INITIALIZE NeoPixel strip object (REQUIRED)
   pixels.clear(); // Set all pixel colors to 'off'
   
   Serial.begin(baud_rate); // start serial communication with computer via USB
}

void loop() {
  while (Serial.available() > 0) {
    char_sent = Serial.read(); //read a byte

  switch (char_sent) {
    case '?':
      Serial.println("Adafruit pixel control to provide sunrise/sunset.  Version 1.02.  Generated on 2024-11-21 15:52.");
      break;

    case 'c': // clear
      pixels.clear(); // Set all pixel colors to 'off'  
      pixels.show();
      break;
      
    case 'r': // reset    
      pixels.clear(); // Set all pixel colors to 'off'  
      starting_pixel = reset_pixel;      
      for (int i = starting_pixel; i < starting_pixel + NUM_PIXELS_AT_A_TIME; i++) {
        pixels.setPixelColor(i, pixels.Color(RED, GREEN, BLUE));
      }    
      pixels.show();
      //Serial.print("Reset, starting pixel "); Serial.println(starting_pixel);
      break;

    case 's': // step  
      pixels.setPixelColor(starting_pixel, 0,0,0);
      pixels.setPixelColor(starting_pixel + NUM_PIXELS_AT_A_TIME, RED, GREEN, BLUE);
      starting_pixel = starting_pixel + 1;
      pixels.show();
      //Serial.print("Step, starting pixel "); Serial.println(starting_pixel);
      break;        
    }    
  }
}
