
int baud_rate = 9600;
char char_sent = '0'; // charSent


/****************************************************
* OSOYOO CAR CODE
*****************************************************/

#define speedPinR 9   //  RIGHT WHEEL PWM pin D45 connect front MODEL-X ENA 
#define RightMotorDirPin1  22    //Front Right Motor direction pin 1 to Front MODEL-X IN1  (K1)
#define RightMotorDirPin2  24   //Front Right Motor direction pin 2 to Front MODEL-X IN2   (K1)                                 
#define LeftMotorDirPin1  26    //Left front Motor direction pin 1 to Front MODEL-X IN3 (  K3)
#define LeftMotorDirPin2  28   //Left front Motor direction pin 2 to Front MODEL-X IN4 (  K3)
#define speedPinL 10   // Left WHEEL PWM pin D7 connect front MODEL-X ENB

#define speedPinRB 11   //  RIGHT WHEEL PWM pin connect Back MODEL-X ENA 
#define RightMotorDirPin1B  5    //Rear Right Motor direction pin 1 to Back MODEL-X IN1 (  K1)
#define RightMotorDirPin2B 6    //Rear Right Motor direction pin 2 to Back MODEL-X IN2 (  K1) 
#define LeftMotorDirPin1B 7    //Rear left Motor direction pin 1 to Back MODEL-X IN3  K3
#define LeftMotorDirPin2B 8  //Rear left Motor direction pin 2 to Back MODEL-X IN4  k3
#define speedPinLB 12    //   LEFT WHEEL  PWM pin D8 connect Rear MODEL-X ENB

//Pins initialize
void init_GPIO()
{
  pinMode(RightMotorDirPin1, OUTPUT); 
  pinMode(RightMotorDirPin2, OUTPUT); 
  pinMode(speedPinL, OUTPUT);  
 
  pinMode(LeftMotorDirPin1, OUTPUT);
  pinMode(LeftMotorDirPin2, OUTPUT); 
  pinMode(speedPinR, OUTPUT);
     pinMode(RightMotorDirPin1B, OUTPUT); 
  pinMode(RightMotorDirPin2B, OUTPUT); 
  pinMode(speedPinLB, OUTPUT);  
 
  pinMode(LeftMotorDirPin1B, OUTPUT);
  pinMode(LeftMotorDirPin2B, OUTPUT); 
  pinMode(speedPinRB, OUTPUT);

}


/*motor control*/
void FR_fwd(int speed)  //front-right wheel forward turn
{
  digitalWrite(RightMotorDirPin1,HIGH);
  digitalWrite(RightMotorDirPin2,LOW); 
  analogWrite(speedPinR,speed);
}
void FR_bck(int speed) // front-right wheel backward turn
{
  digitalWrite(RightMotorDirPin1,LOW);
  digitalWrite(RightMotorDirPin2,HIGH); 
  analogWrite(speedPinR,speed);
}
void FL_fwd(int speed) // front-left wheel forward turn
{
  digitalWrite(LeftMotorDirPin1,HIGH);
  digitalWrite(LeftMotorDirPin2,LOW);
  analogWrite(speedPinL,speed);
}
void FL_bck(int speed) // front-left wheel backward turn
{
  digitalWrite(LeftMotorDirPin1,LOW);
  digitalWrite(LeftMotorDirPin2,HIGH);
  analogWrite(speedPinL,speed);
}

void RR_fwd(int speed)  //rear-right wheel forward turn
{
  digitalWrite(RightMotorDirPin1B, HIGH);
  digitalWrite(RightMotorDirPin2B,LOW); 
  analogWrite(speedPinRB,speed);
}
void RR_bck(int speed)  //rear-right wheel backward turn
{
  digitalWrite(RightMotorDirPin1B, LOW);
  digitalWrite(RightMotorDirPin2B,HIGH); 
  analogWrite(speedPinRB,speed);
}
void RL_fwd(int speed)  //rear-left wheel forward turn
{
  digitalWrite(LeftMotorDirPin1B,HIGH);
  digitalWrite(LeftMotorDirPin2B,LOW);
  analogWrite(speedPinLB,speed);
}
void RL_bck(int speed)    //rear-left wheel backward turn
{
  digitalWrite(LeftMotorDirPin1B,LOW);
  digitalWrite(LeftMotorDirPin2B,HIGH);
  analogWrite(speedPinLB,speed);
}

void go_forward(int left_speed,int right_speed){
   RL_fwd(left_speed);
   RR_fwd(right_speed);
   FR_fwd(right_speed);
   FL_fwd(left_speed); 
}
void go_backward(int left_speed,int right_speed){
   RL_bck(left_speed);
   RR_bck(right_speed);
   FR_bck(right_speed);
   FL_bck(left_speed); 
}
 
void stop_stop()    //Stop
{
    analogWrite(speedPinLB,0);
 analogWrite(speedPinRB,0);
    analogWrite(speedPinL,0);
 analogWrite(speedPinR,0);
}

// **************************************************************


void setup() {
  // put your setup code here, to run once:
  init_GPIO();
  Serial.begin(9600);  
  stop_stop();
}


char old_status='0';

#define MAX_SPEED  250
#define MIN_SPEED  80

#define FWD_SPEED  150
#define BACK_SPEED  150

void loop() {
  // put your main code here, to run repeatedly:

  char_sent = '_';
  while (Serial.available() > 0) {
    char_sent = Serial.read(); //read a byte
  }  
  
  switch (char_sent) {   
    case 'F': 
      go_forward(FWD_SPEED, FWD_SPEED);
      delay(250);
      stop_stop();
      break;
    case 'B': 
      go_backward(BACK_SPEED,BACK_SPEED);      
      delay(250);
      stop_stop();
      break;        
    case 'L':
    {
      go_forward(0.5 * FWD_SPEED,0.5 * FWD_SPEED);
      delay(250);
      go_forward(0.0 * FWD_SPEED,1.0 * FWD_SPEED);
      delay(500);     
      stop_stop();   
      delay(1000);
      go_backward(0.0 * FWD_SPEED,1.0 * FWD_SPEED);
      delay(500);
      go_backward(0.5 * FWD_SPEED,0.5 * FWD_SPEED);
      delay(250);
      stop_stop();  
      break;
    }
    case 'R':
    {
      go_forward(0.5 * FWD_SPEED,0.5 * FWD_SPEED);
      delay(250);
      go_forward(1.0 * FWD_SPEED,0.0 * FWD_SPEED);
      delay(500);     
      stop_stop();      
      delay(1000);
      go_backward(1.0 * FWD_SPEED,0.0 * FWD_SPEED);
      delay(500);
      go_backward(0.5 * FWD_SPEED,0.5 * FWD_SPEED);
      delay(250);
      stop_stop();  
      break;
    }
    case 'X': 
      stop_stop();
      Serial.print("Stop.\n");   
      break;     
    case '?':
       Serial.print("Osoyoo car control, version 2.0, Generated on 2024-01-11.\n");
       break;
  }
  old_status = '0';  
}
