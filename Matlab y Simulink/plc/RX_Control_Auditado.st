// Main - programa RXA_Etileno_Auditado. Tarea PERIODICA de 10 ms.
// RXA v5, arreglos REAL[48]/REAL[20]. Calculo una vez por nueva muestra.
// HIL virtual. Sin asignaciones a salidas fisicas.
IF NOT InitDone THEN
    InitDone := TRUE;
    Umax := 65000.0;
    TwMin := 280.0;
    Watchdog := 1.2;
END_IF;
IF NOT RX_Enable THEN
    LastSeq := -1;
    LastTime := 0.0;
    Age := 0.0;
    ScanAge := 0;
    FaultLatched := FALSE;
    Alarm := 0;
    Mode := 0;
    Temp := 0.0;
    Conc := 0.0;
    Qactual := 0.0;
    Ref := 0.0;
    Error := 0.0;
    Surface := 0.0;
    Iacc := 0.0;
    Iused := 0.0;
    Vf := 0.0;
    Fnom := 0.0;
    Kused := 0.0;
    Kadapt := 0.0;
    PrevU := 0.0;
    CmdTw := 0.0;
ELSE
    IF ScanAge < 3001 THEN ScanAge := ScanAge + 1; END_IF;
    Age := ScanAge * 0.01;
    CPS(RX_In[0], Frame[0], 48);
    FrameValid := (Frame[0] >= 1.0) AND (Frame[0] <= 10000000.0)
        AND (Frame[47] = Frame[0]) AND (Frame[42] = 5.0) AND (Frame[43] = 32705.0);
    IF FrameValid AND (Frame[0] <> LastSeq) THEN
        HashA := 0; HashB := 0;
        FOR Idx := 0 TO 44 DO
            COP(Frame[Idx], WordBits, 1);
            LoBits := 0; HiBits := 0;
            BTD(WordBits, 0, LoBits, 0, 16); BTD(WordBits, 16, HiBits, 0, 16);
            HashA := (HashA + LoBits) MOD 65521; HashB := (HashB + HashA) MOD 65521;
            HashA := (HashA + HiBits) MOD 65521; HashB := (HashB + HashA) MOD 65521;
            IF NOT ((Frame[Idx] >= -1000000000.0) AND (Frame[Idx] <= 1000000000.0)) THEN
                FrameValid := FALSE;
            END_IF;
        END_FOR;
        FrameValid := FrameValid AND (Frame[45] = HashA) AND (Frame[46] = HashB);
        SeqIn := Frame[0];
        FrameValid := FrameValid AND (Frame[0] = SeqIn);
        IF LastSeq < 0 THEN
            FrameValid := FrameValid AND (SeqIn = 1) AND (Frame[1] = 0.0);
        ELSE
            FrameValid := FrameValid AND (SeqIn = LastSeq + 1);
        END_IF;
        IF FrameValid AND NOT FaultLatched THEN
            NewMode := Frame[8];
            Dt := Frame[32];
            Alarm := 0;
            IF NOT (((NewMode = 4) OR (NewMode = 5)) AND (Frame[8] = NewMode)
                AND (Dt >= 0.02) AND (Dt <= 5.0) AND (Frame[39] >= 3.0 * Dt)
                AND (Frame[39] <= 30.0) AND (Frame[19] > 0.0) AND (Frame[20] > 0.0)
                AND (Frame[34] > 0.0) AND (Frame[12] > 0.0) AND (Frame[13] > 0.0)
                AND (Frame[14] > 0.0) AND (Frame[35] > 0.0) AND (Frame[36] > Frame[35])
                AND (Frame[21] > 0.0) AND (Frame[22] > 0.0) AND (Frame[23] > 0.0)
                AND (Frame[24] >= 0.0) AND (Frame[25] >= 0.0) AND (Frame[26] > 0.0)
                AND (Frame[27] > 0.0) AND (Frame[28] >= 0.0) AND (Frame[29] >= 0.0)
                AND (Frame[41] >= Frame[22]) AND (Frame[44] > 0.0)
                AND (Frame[9] > 0.0) AND (Frame[15] > Frame[9])
                AND (Frame[30] >= 0.0) AND (Frame[31] > Frame[30])
                AND (Frame[33] > 0.0) AND (Frame[40] >= -Frame[33]) AND (Frame[40] <= Frame[33])
                AND (Frame[10] >= 0.0) AND (Frame[11] >= 0.0)
                AND (Frame[16] > 0.0) AND (Frame[17] >= 0.0)) THEN Alarm := 1; END_IF;
            IF (LastSeq >= 1) AND (NewMode <> Mode) THEN Alarm := 7; END_IF;
            IF (LastSeq >= 1) AND ((Frame[1] - LastTime < 0.75 * Dt)
                OR (Frame[1] - LastTime > 1.25 * Dt)) THEN Alarm := 3; END_IF;
            IF (Frame[3] < Frame[35]) OR (Frame[3] > Frame[36]) OR
                (Frame[5] < Frame[35]) OR (Frame[5] > Frame[36]) OR
                (Frame[2] < 0.0) OR (Frame[2] > Frame[37]) OR
                (Frame[4] < 0.0) OR (Frame[4] > Frame[38]) THEN Alarm := 5; END_IF;
            IF Alarm = 0 THEN
                Mode := NewMode;
                Conc := Frame[2]; Temp := Frame[3]; Qactual := Frame[4]; Ref := Frame[5];
                TwMin := Frame[9]; TwMax := Frame[15];
                Umax := Frame[31]; Watchdog := Frame[39];
                Exponent := Frame[13] * (1.0 / Frame[14] - 1.0 / Temp);
                IF (Exponent < -30.0) OR (Exponent > 30.0) THEN Alarm := 2; END_IF;
            END_IF;
            IF Alarm = 0 THEN
                // Derivada filtrada y modelo nominal de tres estados (actividad 1).
                IF LastSeq < 0 THEN
                    Iacc := Frame[40]; Kadapt := Frame[22]; Vf := 0.0;
                ELSE
                    FilterA := EXP(-Dt / Frame[34]);
                    Vf := FilterA * Vf + (1.0 - FilterA) * (Temp - PrevT) / Dt;
                END_IF;
                Kinetic := Frame[12] * EXP(Exponent);
                Fconc := Frame[10] * (Frame[11] - Conc) - Kinetic * Conc;
                HeatFactor := Frame[16] - Frame[25] * (Temp - Frame[14]);
                Gc := HeatFactor * Kinetic;
                Gt := HeatFactor * Kinetic * Conc * Frame[13] / (Temp * Temp)
                    - Frame[17] - Frame[25] * Kinetic * Conc;
                Bgain := 1.0 / (Frame[19] * Frame[20]);
                Fnom := Gc * Fconc + Gt * Vf + Bgain * Qactual;
                Error := Temp - Ref; Edot := Vf - Frame[6]; Iused := Iacc;
                Gamma := 0.0; Kused := Frame[22];
                IF Mode = 5 THEN Gamma := Frame[24]; Kused := Kadapt; END_IF;
                Surface := Edot + Frame[21] * Error + Gamma * Iacc;
                SatS := Surface / Frame[23];
                IF SatS > 1.0 THEN SatS := 1.0; END_IF;
                IF SatS < -1.0 THEN SatS := -1.0; END_IF;
                // Potencia factible por limites de Tw y del mando.
                LoU := Frame[44] * (Temp - TwMax);
                HiU := Frame[44] * (Temp - TwMin);
                IF LoU < Frame[30] THEN LoU := Frame[30]; END_IF;
                IF HiU > Umax THEN HiU := Umax; END_IF;
                IF LoU > HiU THEN Alarm := 6; END_IF;
                RawU := (Fnom - Frame[7] + Frame[21] * Edot + Gamma * Error + Kused * SatS) / Bgain;
                IF Mode = 5 THEN
                    Inext := Iacc;
                    IF NOT (((RawU >= HiU) AND (Error > 0.0)) OR ((RawU <= LoU) AND (Error < 0.0))) THEN
                        Inext := Iacc + Dt * Error;
                        IF Inext > Frame[33] THEN Inext := Frame[33]; END_IF;
                        IF Inext < -Frame[33] THEN Inext := -Frame[33]; END_IF;
                    END_IF;
                    RawU := RawU + Gamma * ((Inext - Iacc) / Dt - Error) / Bgain;
                    Iacc := Inext;
                END_IF;
                IF NOT ((RawU >= -1000000000.0) AND (RawU <= 1000000000.0)) THEN Alarm := 2; END_IF;
                IF Alarm = 0 THEN
                    PrevU := RawU;
                    IF PrevU > HiU THEN PrevU := HiU; END_IF;
                    IF PrevU < LoU THEN PrevU := LoU; END_IF;
                    CmdTw := Temp - PrevU / Frame[44];
                    IF CmdTw > TwMax THEN CmdTw := TwMax; END_IF;
                    IF CmdTw < TwMin THEN CmdTw := TwMin; END_IF;
                    IF Mode = 5 THEN
                        AbsE := Error; IF AbsE < 0.0 THEN AbsE := -AbsE; END_IF;
                        AbsEd := Edot; IF AbsEd < 0.0 THEN AbsEd := -AbsEd; END_IF;
                        Excess := AbsE / Frame[26] - 1.0;
                        IF AbsEd / Frame[27] - 1.0 > Excess THEN Excess := AbsEd / Frame[27] - 1.0; END_IF;
                        IF Excess < 0.0 THEN Excess := 0.0; END_IF;
                        IF ((RawU >= HiU) AND (Surface > 0.0)) OR ((RawU <= LoU) AND (Surface < 0.0)) THEN
                            Excess := 0.0;
                        END_IF;
                        Kadapt := Kadapt + Dt * (Frame[28] * Excess - Frame[29] * (Kadapt - Frame[22]));
                        IF Kadapt < Frame[22] THEN Kadapt := Frame[22]; END_IF;
                        IF Kadapt > Frame[41] THEN Kadapt := Frame[41]; END_IF;
                    END_IF;
                    PrevT := Temp;
                END_IF;
            END_IF;
            LastSeq := SeqIn;
            LastTime := Frame[1];
            ScanAge := 0;
            Age := 0.0;
            IF Alarm <> 0 THEN FaultLatched := TRUE; END_IF;
        END_IF;
    END_IF;
    IF (Age > Watchdog) AND NOT FaultLatched THEN Alarm := 4; FaultLatched := TRUE; END_IF;
    IF FaultLatched THEN
        // Mando de contingencia exclusivamente virtual; gateway aborta al detectar alarma.
        PrevU := Umax; CmdTw := TwMin;
    END_IF;
END_IF;

Reply[0] := LastSeq; Reply[1] := PrevU; Reply[2] := Error;
Reply[3] := Surface; Reply[4] := Iused; Reply[5] := Alarm;
Reply[6] := Vf; Reply[7] := Fnom; Reply[8] := Kused;
Reply[9] := Dt; Reply[10] := Mode; Reply[11] := LastTime; Reply[12] := Age;
Reply[13] := Conc; Reply[14] := Temp; Reply[15] := Qactual; Reply[16] := 5.0;
HashA := 0; HashB := 0;
FOR Idx := 0 TO 16 DO
    COP(Reply[Idx], WordBits, 1);
    LoBits := 0; HiBits := 0;
    BTD(WordBits, 0, LoBits, 0, 16); BTD(WordBits, 16, HiBits, 0, 16);
    HashA := (HashA + LoBits) MOD 65521; HashB := (HashB + HashA) MOD 65521;
    HashA := (HashA + HiBits) MOD 65521; HashB := (HashB + HashA) MOD 65521;
END_FOR;
Reply[17] := HashA; Reply[18] := HashB; Reply[19] := LastSeq;
CPS(Reply[0], RX_Out[0], 20);
SCADA_T_K := Temp; SCADA_T_C := Temp - 273.15; SCADA_C_molm3 := Conc;
SCADA_Q_kW := Qactual / 1000.0; SCADA_U_kW := PrevU / 1000.0; SCADA_Tw_K := CmdTw;
SCADA_Referencia_K := Ref; SCADA_Error_K := Error; SCADA_Superficie := Surface;
SCADA_Ganancia := Kused; SCADA_Modo := Mode;
SCADA_Alarma := Alarm; SCADA_Edad_s := Age;
SCADA_EnlaceOK := RX_Enable AND (LastSeq >= 1) AND (Age <= Watchdog) AND NOT FaultLatched;
SCADA_Automatico := SCADA_EnlaceOK;
