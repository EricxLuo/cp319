-- CP319 AI Milestone 2 - self-checking testbench
-- AI-GENERATED: entire new testbench, following Milestone 1's 10 ns clock
-- and assert-based validation. Run with GHDL --std=08.
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use work.mini_llm_pkg.ALL;

entity tb_mini_llm is end entity;
architecture Simulation of tb_mini_llm is
    signal clk : std_logic := '0';
    signal reset : std_logic := '1';
    signal start : std_logic := '0';
    signal features : inputVector := (others => (others => '0'));
    signal prediction : classType;
    signal response : std_logic_vector(3 downto 0);
    signal done, ready, trainingDone, converged, epochDone : std_logic;
    signal epochNumber : natural range 1 to 100;
    signal epochErrors : natural range 0 to trainingSamples'length;
    signal sampleNumber : natural range 0 to trainingSamples'length-1;
    signal stateCode : natural range 0 to 8;
    signal hiddenValues : hiddenVector;
    signal outputScores : outputVector;
    signal parameters : parameterBits;
    signal weight1Value, weight2Value, bias1Value, bias2Value : valueType;
    signal weight1Other, weight2Other, bias1Other, bias2Other : valueType;
    signal stopClock : boolean := false;
    -- Individual scalar signals are portable in VCD, unlike VHDL arrays.
    signal x0Trace, x1Trace : featureType;
    signal score0, score1, score2, score3, hidden0 : valueType;
    signal validationIndex : integer := -1;
    signal expectedClass : classType := 0;
begin
    dut : entity work.mini_llm port map (
        clk => clk, reset => reset, start => start, features => features,
        prediction => prediction, response => response, done => done, ready => ready,
        trainingDone => trainingDone, converged => converged, epochDone => epochDone,
        epochNumber => epochNumber, epochErrors => epochErrors, sampleNumber => sampleNumber,
        stateCode => stateCode, hiddenValues => hiddenValues, outputScores => outputScores,
        parameters => parameters, weight1Value => weight1Value, weight2Value => weight2Value,
        bias1Value => bias1Value, bias2Value => bias2Value,
        weight1Other => weight1Other, weight2Other => weight2Other,
        bias1Other => bias1Other, bias2Other => bias2Other);
    x0Trace <= features(0); x1Trace <= features(1);
    score0 <= outputScores(0); score1 <= outputScores(1);
    score2 <= outputScores(2); score3 <= outputScores(3); hidden0 <= hiddenValues(0);

    clockProcess : process
    begin
        while not stopClock loop
            clk <= '0'; wait for 5 ns; clk <= '1'; wait for 5 ns;
        end loop;
        wait;
    end process;

    epochMonitor : process
    begin
        wait until rising_edge(clk); wait for 1 ns;
        if epochDone = '1' then
            report "EPOCH " & integer'image(epochNumber) &
                " errors=" & integer'image(epochErrors) &
                " W1_00=" & integer'image(to_integer(weight1Value)) &
                " W2_00=" & integer'image(to_integer(weight2Value)) &
                " B1_0=" & integer'image(to_integer(bias1Value)) &
                " B2_0=" & integer'image(to_integer(bias2Value)) &
                " W1_22=" & integer'image(to_integer(weight1Other)) &
                " W2_12=" & integer'image(to_integer(weight2Other)) &
                " B1_2=" & integer'image(to_integer(bias1Other)) &
                " B2_1=" & integer'image(to_integer(bias2Other));
        end if;
    end process;

    testProcess : process
        variable frozen : parameterBits;
        variable actual : classType;
        variable initialParams : parameterBits;
        procedure runSample(constant item : in sampleType; variable result : out classType) is
        begin
            wait until falling_edge(clk);
            assert ready = '1' report "DUT not ready" severity failure;
            features <= item.features; expectedClass <= item.target; start <= '1';
            wait until rising_edge(clk); wait for 1 ns; start <= '0';
            wait until done = '1' for 100 ns;
            assert done = '1' report "Prediction timeout" severity failure;
            wait for 1 ns; result := prediction;
            assert response = oneHot(prediction) report "One-hot mismatch" severity failure;
            assert parameters = frozen report "A parameter changed during inference" severity failure;
        end procedure;
    begin
        assert saturate(to_signed(40000, 32)) = to_signed(32767, 16) severity failure;
        assert saturate(to_signed(-40000, 32)) = to_signed(-32768, 16) severity failure;
        assert shift_right(to_signed(-17, 16), 4) = to_signed(-2,16) severity failure;
        wait until rising_edge(clk); wait for 1 ns;
        initialParams := parameters;
        reset <= '0';
        report "Starting automatic hardware training; eta=0.25; parameters raw Q8.8";
        wait until trainingDone = '1' for 150 us;
        assert trainingDone = '1' report "Training timeout" severity failure;
        wait for 2 ns;
        assert converged = '1' and epochErrors = 0 report "Did not converge" severity failure;
        assert parameters /= initialParams report "Weights did not change" severity failure;
        frozen := parameters;
        report "TRAINING PASSED after " & integer'image(epochNumber) & " epochs";
        for i in trainingSamples'range loop
            runSample(trainingSamples(i), actual);
            assert actual = trainingSamples(i).target report "Training replay failed" severity failure;
        end loop;
        report "ALL 16 TRAINING SAMPLES CLASSIFIED CORRECTLY";
        for i in validationSamples'range loop
            validationIndex <= i;
            runSample(validationSamples(i), actual);
            report "VALIDATION " & integer'image(i) & " target=" & integer'image(validationSamples(i).target) &
                " predicted=" & integer'image(actual) & " response=" & responseText(actual) &
                " scores(raw)=" & integer'image(to_integer(outputScores(0))) & "," &
                integer'image(to_integer(outputScores(1))) & "," & integer'image(to_integer(outputScores(2))) &
                "," & integer'image(to_integer(outputScores(3)));
            assert actual = validationSamples(i).target report "Unseen sample failed" severity failure;
        end loop;
        report "ALL 8 VALIDATION SAMPLES PASSED; all 108 parameters frozen";
        report "SIMULATION COMPLETE";
        stopClock <= true; wait;
    end process;
end Simulation;
