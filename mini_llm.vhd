-- CP319 AI Milestone 2 - Mini Language Model Predictor
-- AI-GENERATED: entire new implementation. Based on the supplied Milestone 1
-- arithmetic, clocked FSM, learning rate and mistake-triggered updates.
-- No external source code used. Hidden supervision is a design assumption.
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use work.mini_llm_pkg.ALL;

entity mini_llm is
    generic (maxEpochs : positive := 100);
    port (
        clk, reset, start : in std_logic;
        features : in inputVector; -- only used after automatic training
        prediction : out classType;
        response : out std_logic_vector(3 downto 0);
        done, ready, trainingDone, converged, epochDone : out std_logic;
        epochNumber : out natural range 1 to maxEpochs;
        epochErrors : out natural range 0 to trainingSamples'length;
        sampleNumber : out natural range 0 to trainingSamples'length-1;
        stateCode : out natural range 0 to 8;
        hiddenValues : out hiddenVector;
        outputScores : out outputVector;
        parameters : out parameterBits;
        weight1Value, weight2Value, bias1Value, bias2Value : out valueType;
        weight1Other, weight2Other, bias1Other, bias2Other : out valueType
    );
end entity;

architecture Behavioral of mini_llm is
    type stateType is (LOAD_SAMPLE, CALCULATE_HIDDEN, CALCULATE_OUTPUT,
        COMPUTE_ERROR, UPDATE_WEIGHTS, NEXT_SAMPLE, NEXT_EPOCH,
        WAITING_PREDICTION, COMPLETED);
    signal currentState : stateType := LOAD_SAMPLE;
    signal w1 : hiddenWeights := (others => (others => (others => '0')));
    signal w2 : outputWeights := (others => (others => (others => '0')));
    signal b1 : hiddenVector := (others => (others => '0'));
    signal b2 : outputVector := (others => (others => '0'));
    signal savedX : inputVector := (others => (others => '0'));
    signal hidden : hiddenVector := (others => (others => '0'));
    signal scores : outputVector := (others => (others => '0'));
    signal target, savedPrediction : classType := 0;
    signal training : std_logic := '1';
    signal sampleIndex : natural range 0 to trainingSamples'length-1 := 0;
    signal epoch : natural range 1 to maxEpochs := 1;
    signal mistakes : natural range 0 to trainingSamples'length := 0;
    type hiddenErrors is array (0 to 7) of integer range -1 to 1;
    type outputErrors is array (0 to 3) of integer range -1 to 1;
    signal e1 : hiddenErrors := (others => 0);
    signal e2 : outputErrors := (others => 0);

    -- Same idea as Milestone 1 calculateWeightChange: align fractions.
    function inputChange(x : featureType) return integer is
    begin
        return to_integer(shift_right(x * learningRate, 4));
    end function;
    function hiddenChange(h : valueType) return integer is
    begin
        return to_integer(shift_right(h * learningRate, 8));
    end function;
begin
    prediction <= savedPrediction;
    response <= oneHot(savedPrediction);
    trainingDone <= not training;
    ready <= '1' when currentState = WAITING_PREDICTION else '0';
    stateCode <= stateType'pos(currentState);
    sampleNumber <= sampleIndex;
    hiddenValues <= hidden;
    outputScores <= scores;
    weight1Value <= w1(0,0); weight2Value <= w2(0,0);
    bias1Value <= b1(0); bias2Value <= b2(0);
    weight1Other <= w1(2,2); weight2Other <= w2(1,2);
    bias1Other <= b1(2); bias2Other <= b2(1);

    -- Flatten every register for a bit-exact no-update test and VCD inspection.
    pack1 : for j in 0 to 7 generate
        pack1i : for i in 0 to 7 generate
            parameters(16*(8*j+i)+15 downto 16*(8*j+i)) <= std_logic_vector(w1(j,i));
        end generate;
        parameters(16*(64+j)+15 downto 16*(64+j)) <= std_logic_vector(b1(j));
    end generate;
    pack2 : for j in 0 to 3 generate
        pack2i : for i in 0 to 7 generate
            parameters(16*(72+8*j+i)+15 downto 16*(72+8*j+i)) <= std_logic_vector(w2(j,i));
        end generate;
        parameters(16*(104+j)+15 downto 16*(104+j)) <= std_logic_vector(b2(j));
    end generate;

    process(clk)
        -- 36 bits safely hold eight full Q8.8 products plus aligned bias.
        variable sum : signed(35 downto 0);
        variable h : valueType;
        variable y : outputVector;
        variable localTarget, localPrediction : integer range 0 to 1;
    begin
        if rising_edge(clk) then
            if reset = '1' then
                w1 <= (others => (others => (others => '0')));
                w2 <= (others => (others => (others => '0')));
                b1 <= (others => (others => '0'));
                b2 <= (others => (others => '0'));
                savedX <= (others => (others => '0'));
                hidden <= (others => (others => '0'));
                scores <= (others => (others => '0'));
                e1 <= (others => 0); e2 <= (others => 0);
                target <= 0; savedPrediction <= 0;
                currentState <= LOAD_SAMPLE;
                training <= '1'; converged <= '0';
                sampleIndex <= 0; epoch <= 1; mistakes <= 0;
                epochNumber <= 1; epochErrors <= 0;
                epochDone <= '0'; done <= '0';
            else
                epochDone <= '0'; done <= '0';
                case currentState is
                    when LOAD_SAMPLE =>
                        savedX <= trainingSamples(sampleIndex).features;
                        target <= trainingSamples(sampleIndex).target;
                        currentState <= CALCULATE_HIDDEN;
                    when CALCULATE_HIDDEN =>
                        for j in 0 to 7 loop
                            sum := shift_left(resize(b1(j), 36), 4);
                            for i in 0 to 7 loop
                                sum := sum + resize(savedX(i) * w1(j,i), 36);
                            end loop;
                            h := saturate(shift_right(sum, 4));
                            if h < to_signed(0, 16) then h := to_signed(0, 16); end if;
                            hidden(j) <= h;
                        end loop;
                        currentState <= CALCULATE_OUTPUT;
                    when CALCULATE_OUTPUT =>
                        for j in 0 to 3 loop
                            sum := shift_left(resize(b2(j), 36), 8);
                            for i in 0 to 7 loop
                                sum := sum + resize(hidden(i) * w2(j,i), 36);
                            end loop;
                            y(j) := saturate(shift_right(sum, 8));
                        end loop;
                        scores <= y;
                        savedPrediction <= argmax(y);
                        if training = '1' then currentState <= COMPUTE_ERROR;
                        else currentState <= COMPLETED; end if;
                    when COMPUTE_ERROR =>
                        if savedPrediction = target then
                            currentState <= NEXT_SAMPLE;
                        else
                            mistakes <= mistakes + 1;
                            -- Multiclass perceptron: true class +1, predicted -1.
                            for j in 0 to 3 loop
                                if j = target then e2(j) <= 1;
                                elsif j = savedPrediction then e2(j) <= -1;
                                else e2(j) <= 0; end if;
                            end loop;
                            -- Local hidden targets: pair (2*c, 2*c+1) belongs
                            -- to class c. ReLU > 0 supplies a binary local prediction.
                            -- This is supervised local learning, not backpropagation.
                            for j in 0 to 7 loop
                                localTarget := 0; localPrediction := 0;
                                if j/2 = target then localTarget := 1; end if;
                                if hidden(j) > to_signed(0,16) then localPrediction := 1; end if;
                                e1(j) <= localTarget - localPrediction;
                            end loop;
                            currentState <= UPDATE_WEIGHTS;
                        end if;
                    when UPDATE_WEIGHTS =>
                        -- Both layers use their saved, pre-update activations.
                        for j in 0 to 7 loop
                            for i in 0 to 7 loop
                                w1(j,i) <= addSaturated(w1(j,i), e1(j)*inputChange(savedX(i)));
                            end loop;
                            b1(j) <= addSaturated(b1(j), e1(j)*to_integer(learningRate));
                        end loop;
                        for j in 0 to 3 loop
                            for i in 0 to 7 loop
                                w2(j,i) <= addSaturated(w2(j,i), e2(j)*hiddenChange(hidden(i)));
                            end loop;
                            b2(j) <= addSaturated(b2(j), e2(j)*to_integer(learningRate));
                        end loop;
                        currentState <= NEXT_SAMPLE;
                    when NEXT_SAMPLE =>
                        if sampleIndex = trainingSamples'length-1 then currentState <= NEXT_EPOCH;
                        else sampleIndex <= sampleIndex + 1; currentState <= LOAD_SAMPLE; end if;
                    when NEXT_EPOCH =>
                        epochNumber <= epoch; epochErrors <= mistakes; epochDone <= '1';
                        if mistakes = 0 or epoch = maxEpochs then
                            if mistakes = 0 then converged <= '1'; end if;
                            training <= '0'; currentState <= WAITING_PREDICTION;
                        else
                            epoch <= epoch + 1; mistakes <= 0; sampleIndex <= 0;
                            currentState <= LOAD_SAMPLE;
                        end if;
                    when WAITING_PREDICTION =>
                        if start = '1' then
                            savedX <= features; currentState <= CALCULATE_HIDDEN;
                        end if;
                    when COMPLETED =>
                        done <= '1'; currentState <= WAITING_PREDICTION;
                end case;
            end if;
        end if;
    end process;
end Behavioral;
