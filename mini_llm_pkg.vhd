-- CP319 AI Milestone 2 - shared fixed-point types and datasets
-- AI-GENERATED: entire file; extends Milestone 1 Q4.4/Q8.8 conventions.
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

package mini_llm_pkg is
    subtype featureType is signed(7 downto 0); -- Q4.4
    subtype valueType is signed(15 downto 0);  -- Q8.8
    subtype classType is natural range 0 to 3;
    type inputVector is array (0 to 7) of featureType;
    type hiddenVector is array (0 to 7) of valueType;
    type outputVector is array (0 to 3) of valueType;
    type hiddenWeights is array (0 to 7, 0 to 7) of valueType;
    type outputWeights is array (0 to 3, 0 to 7) of valueType;
    subtype parameterBits is std_logic_vector(1727 downto 0); -- 108 x 16
    type sampleType is record
        features : inputVector;
        target : classType;
    end record;
    type sampleList is array (natural range <>) of sampleType;
    constant learningRate : valueType := to_signed(64, 16); -- 0.25
    function saturate(value : signed) return valueType;
    function addSaturated(value : valueType; delta : integer) return valueType;
    function oneHot(category : classType) return std_logic_vector;
    function argmax(scores : outputVector) return classType;
    function responseText(category : classType) return string;
    constant trainingSamples : sampleList(0 to 15) := (
        ((to_signed(16, 8), to_signed(0, 8), to_signed(0, 8), to_signed(0, 8), to_signed(0, 8), to_signed(0, 8), to_signed(0, 8), to_signed(0, 8)), 0), -- Hello there
        ((to_signed(0, 8), to_signed(16, 8), to_signed(0, 8), to_signed(0, 8), to_signed(0, 8), to_signed(0, 8), to_signed(0, 8), to_signed(0, 8)), 0), -- Hey friend
        ((to_signed(16, 8), to_signed(16, 8), to_signed(0, 8), to_signed(0, 8), to_signed(0, 8), to_signed(0, 8), to_signed(0, 8), to_signed(0, 8)), 0), -- Hello, hey!
        ((to_signed(12, 8), to_signed(4, 8), to_signed(2, 8), to_signed(0, 8), to_signed(0, 8), to_signed(0, 8), to_signed(0, 8), to_signed(0, 8)), 0), -- A warm hello
        ((to_signed(0, 8), to_signed(0, 8), to_signed(16, 8), to_signed(0, 8), to_signed(0, 8), to_signed(0, 8), to_signed(0, 8), to_signed(0, 8)), 1), -- Are you well?
        ((to_signed(0, 8), to_signed(0, 8), to_signed(0, 8), to_signed(16, 8), to_signed(0, 8), to_signed(0, 8), to_signed(0, 8), to_signed(0, 8)), 1), -- How are you feeling?
        ((to_signed(0, 8), to_signed(0, 8), to_signed(16, 8), to_signed(16, 8), to_signed(0, 8), to_signed(0, 8), to_signed(0, 8), to_signed(0, 8)), 1), -- Feeling well today?
        ((to_signed(0, 8), to_signed(0, 8), to_signed(12, 8), to_signed(4, 8), to_signed(2, 8), to_signed(0, 8), to_signed(0, 8), to_signed(0, 8)), 1), -- Are you feeling okay?
        ((to_signed(0, 8), to_signed(0, 8), to_signed(0, 8), to_signed(0, 8), to_signed(16, 8), to_signed(0, 8), to_signed(0, 8), to_signed(0, 8)), 2), -- What is your name?
        ((to_signed(0, 8), to_signed(0, 8), to_signed(0, 8), to_signed(0, 8), to_signed(0, 8), to_signed(16, 8), to_signed(0, 8), to_signed(0, 8)), 2), -- Tell me your identity
        ((to_signed(0, 8), to_signed(0, 8), to_signed(0, 8), to_signed(0, 8), to_signed(16, 8), to_signed(16, 8), to_signed(0, 8), to_signed(0, 8)), 2), -- Name and identity?
        ((to_signed(0, 8), to_signed(0, 8), to_signed(0, 8), to_signed(0, 8), to_signed(12, 8), to_signed(4, 8), to_signed(2, 8), to_signed(0, 8)), 2), -- May I know your name?
        ((to_signed(0, 8), to_signed(0, 8), to_signed(0, 8), to_signed(0, 8), to_signed(0, 8), to_signed(0, 8), to_signed(16, 8), to_signed(0, 8)), 3), -- Bye for now
        ((to_signed(0, 8), to_signed(0, 8), to_signed(0, 8), to_signed(0, 8), to_signed(0, 8), to_signed(0, 8), to_signed(0, 8), to_signed(16, 8)), 3), -- See you later
        ((to_signed(0, 8), to_signed(0, 8), to_signed(0, 8), to_signed(0, 8), to_signed(0, 8), to_signed(0, 8), to_signed(16, 8), to_signed(16, 8)), 3), -- Bye, see you later
        ((to_signed(2, 8), to_signed(0, 8), to_signed(0, 8), to_signed(0, 8), to_signed(0, 8), to_signed(0, 8), to_signed(12, 8), to_signed(4, 8)), 3) -- A quick goodbye
    );
    constant validationSamples : sampleList(0 to 7) := (
        ((to_signed(8, 8), to_signed(16, 8), to_signed(0, 8), to_signed(0, 8), to_signed(0, 8), to_signed(0, 8), to_signed(0, 8), to_signed(2, 8)), 0), -- Hey there, hello
        ((to_signed(16, 8), to_signed(8, 8), to_signed(0, 8), to_signed(0, 8), to_signed(0, 8), to_signed(0, 8), to_signed(0, 8), to_signed(0, 8)), 0), -- Hello, feeling good?
        ((to_signed(0, 8), to_signed(2, 8), to_signed(8, 8), to_signed(16, 8), to_signed(0, 8), to_signed(0, 8), to_signed(0, 8), to_signed(0, 8)), 1), -- Feeling well, hey?
        ((to_signed(0, 8), to_signed(0, 8), to_signed(16, 8), to_signed(8, 8), to_signed(0, 8), to_signed(0, 8), to_signed(0, 8), to_signed(0, 8)), 1), -- How well are you doing?
        ((to_signed(0, 8), to_signed(0, 8), to_signed(0, 8), to_signed(2, 8), to_signed(8, 8), to_signed(16, 8), to_signed(0, 8), to_signed(0, 8)), 2), -- Hey, what is your identity?
        ((to_signed(0, 8), to_signed(0, 8), to_signed(0, 8), to_signed(0, 8), to_signed(16, 8), to_signed(8, 8), to_signed(0, 8), to_signed(0, 8)), 2), -- What name do you go by?
        ((to_signed(0, 8), to_signed(0, 8), to_signed(0, 8), to_signed(0, 8), to_signed(0, 8), to_signed(2, 8), to_signed(8, 8), to_signed(16, 8)), 3), -- Later, bye for now
        ((to_signed(0, 8), to_signed(0, 8), to_signed(0, 8), to_signed(0, 8), to_signed(0, 8), to_signed(0, 8), to_signed(16, 8), to_signed(8, 8)), 3) -- Bye, hey friend
    );
end package;

package body mini_llm_pkg is
    function saturate(value : signed) return valueType is
    begin
        if value > to_signed(32767, value'length) then
            return to_signed(32767, 16);
        elsif value < to_signed(-32768, value'length) then
            return to_signed(-32768, 16);
        else
            return resize(value, 16);
        end if;
    end function;

    function addSaturated(value : valueType; delta : integer) return valueType is
    begin
        return saturate(to_signed(to_integer(value) + delta, 32));
    end function;

    -- Class 0 is the leftmost bit; class 3 is the rightmost bit.
    function oneHot(category : classType) return std_logic_vector is
        variable result : std_logic_vector(3 downto 0) := (others => '0');
    begin
        result(3-category) := '1';
        return result;
    end function;

    function argmax(scores : outputVector) return classType is
        variable best : classType := 0;
    begin
        for j in 1 to 3 loop
            if scores(j) > scores(best) then best := j; end if;
        end loop;
        return best; -- lowest index wins a tie
    end function;

    function responseText(category : classType) return string is
    begin
        case category is
            when 0 => return "Hi! Nice to meet you.";
            when 1 => return "I'm doing well, thanks.";
            when 2 => return "I'm a mini AI model.";
            when 3 => return "Take care!";
        end case;
    end function;
end package body;
