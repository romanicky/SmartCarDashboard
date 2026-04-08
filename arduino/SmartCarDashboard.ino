// SmartCarDashboard Arduino sketch
// Gửi dữ liệu trạng thái xe qua Serial dưới dạng JSON.
// Không gửi capacity - được quản lý bởi ứng dụng Qt

const int potPin = A0;
const int btnGearPin = A1;
const int btnSignalPin = A2;
const int btnHeadlightsPin = A3;
const int btnChargePin = A4;

const char *gearStates[] = {"N", "D", "R", "P"};
int gearIndex = 0;
int signalState = 0; // 0 = off, 1 = left, 2 = right
bool headlightsOn = false;
bool isCharging = false;

int lastBtnGear = HIGH;
int lastBtnSignal = HIGH;
int lastBtnHeadlights = HIGH;
int lastBtnCharge = HIGH;

unsigned long lastUpdate = 0;

void setup()
{
    pinMode(potPin, INPUT);
    pinMode(btnGearPin, INPUT_PULLUP);
    pinMode(btnSignalPin, INPUT_PULLUP);
    pinMode(btnHeadlightsPin, INPUT_PULLUP);
    pinMode(btnChargePin, INPUT_PULLUP);

    Serial.begin(9600);
    while (!Serial)
    {
        ;
    }
    lastUpdate = millis();
}

void loop()
{
    unsigned long now = millis();
    unsigned long elapsed = now - lastUpdate;
    if (elapsed < 100)
    {
        return;
    }
    lastUpdate = now;

    int potValue = analogRead(potPin);
    int rawSpeed = map(potValue, 0, 1023, 0, 200);
    bool pressGear = false;
    bool pressSignal = false;
    bool pressHeadlights = false;
    bool pressCharge = false;

    int btnGear = digitalRead(btnGearPin);
    int btnSignal = digitalRead(btnSignalPin);
    int btnHeadlights = digitalRead(btnHeadlightsPin);
    int btnCharge = digitalRead(btnChargePin);

    if (btnGear == LOW && lastBtnGear == HIGH)
    {
        pressGear = true;
    }
    if (btnSignal == LOW && lastBtnSignal == HIGH)
    {
        pressSignal = true;
    }
    if (btnHeadlights == LOW && lastBtnHeadlights == HIGH)
    {
        pressHeadlights = true;
    }
    if (btnCharge == LOW && lastBtnCharge == HIGH)
    {
        pressCharge = true;
    }

    lastBtnGear = btnGear;
    lastBtnSignal = btnSignal;
    lastBtnHeadlights = btnHeadlights;
    lastBtnCharge = btnCharge;

    if (pressGear)
    {
        gearIndex = (gearIndex + 1) % 4;
    }

    if (pressSignal)
    {
        signalState = (signalState + 1) % 3;
    }

    if (pressHeadlights)
    {
        headlightsOn = !headlightsOn;
    }

    if (pressCharge)
    {
        isCharging = !isCharging;
    }

    String gear = gearStates[gearIndex];
    int speed = rawSpeed;
    if (gear == "N" || gear == "P")
    {
        speed = 0;
    }

    bool leftSignal = (signalState == 1);
    bool rightSignal = (signalState == 2);

    String output = "{";
    output += "\"speed\":" + String(speed) + ",";
    output += "\"gear\":\"" + gear + "\",";
    output += "\"leftSignal\":" + String(leftSignal ? "true" : "false") + ",";
    output += "\"rightSignal\":" + String(rightSignal ? "true" : "false") + ",";
    output += "\"headlightsOn\":" + String(headlightsOn ? "true" : "false") + ",";
    output += "\"isCharging\":" + String(isCharging ? "true" : "false");
    output += "}";

    Serial.println(output);
}
