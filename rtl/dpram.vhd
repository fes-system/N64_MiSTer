-- FES: Agilex 5 block RAM has no two-clock true dual port, no mixed-width true
-- dual port and no NO_NBE read during write, so each instance names the shape it
-- uses in `mode`:
--   "sdp_ab"     port A writes on clock_a, port B reads on clock_b (q_a reads 0)
--   "sdp_ba"     port B writes on clock_b, port A reads on clock_a (q_b reads 0)
--   "sdp_ab_qa"  as sdp_ab, and a second copy written alike gives q_a on clock_a
--   "tdp_a"      true dual port, both ports on clock_a and clken_a
--   "tdp_b"      true dual port, both ports on clock_b and clken_b
-- A true dual port of two widths is one RAM of the wider width; the narrower
-- port writes its bytes with byte enables and reads its slice of the word.
-- A read port under 8 bits wide is a slice of the writer's word, because the
-- block RAM has no such shape.

LIBRARY ieee;
USE ieee.std_logic_1164.all;

LIBRARY altera_mf;
USE altera_mf.altera_mf_components.all;

ENTITY fes_sdpram IS
	generic (
		addr_width_w : integer;
		data_width_w : integer;
		addr_width_r : integer;
		data_width_r : integer
	);
	PORT
	(
		clock_w   : IN STD_LOGIC;
		clken_w   : IN STD_LOGIC;
		address_w : IN STD_LOGIC_VECTOR (addr_width_w-1 DOWNTO 0);
		data_w    : IN STD_LOGIC_VECTOR (data_width_w-1 DOWNTO 0);
		wren_w    : IN STD_LOGIC;

		clock_r   : IN STD_LOGIC;
		clken_r   : IN STD_LOGIC;
		address_r : IN STD_LOGIC_VECTOR (addr_width_r-1 DOWNTO 0);
		q_r       : OUT STD_LOGIC_VECTOR (data_width_r-1 DOWNTO 0)
	);
END fes_sdpram;

ARCHITECTURE SYN OF fes_sdpram IS
BEGIN
	altsyncram_component : altsyncram
	GENERIC MAP (
		address_aclr_b => "NONE",
		address_reg_b => "CLOCK1",
		clock_enable_input_a => "NORMAL",
		clock_enable_input_b => "NORMAL",
		clock_enable_output_b => "BYPASS",
		lpm_type => "altsyncram",
		numwords_a => 2**addr_width_w,
		numwords_b => 2**addr_width_r,
		operation_mode => "DUAL_PORT",
		outdata_aclr_b => "NONE",
		outdata_reg_b => "UNREGISTERED",
		power_up_uninitialized => "FALSE",
		read_during_write_mode_mixed_ports => "DONT_CARE",
		widthad_a => addr_width_w,
		widthad_b => addr_width_r,
		width_a => data_width_w,
		width_b => data_width_r,
		width_byteena_a => 1
	)
	PORT MAP (
		address_a => address_w,
		address_b => address_r,
		clock0 => clock_w,
		clock1 => clock_r,
		clocken0 => clken_w,
		clocken1 => clken_r,
		data_a => data_w,
		wren_a => wren_w,
		q_b => q_r
	);
END SYN;


LIBRARY ieee;
USE ieee.std_logic_1164.all;
USE ieee.numeric_std.all;

LIBRARY altera_mf;
USE altera_mf.altera_mf_components.all;

-- True dual port on one clock; port N may be narrower than port W.
ENTITY fes_tdpram IS
	generic (
		addr_width_w : integer;
		data_width_w : integer;
		addr_width_n : integer;
		data_width_n : integer
	);
	PORT
	(
		clock     : IN STD_LOGIC;
		clken     : IN STD_LOGIC;

		address_w : IN STD_LOGIC_VECTOR (addr_width_w-1 DOWNTO 0);
		data_w    : IN STD_LOGIC_VECTOR (data_width_w-1 DOWNTO 0);
		wren_w    : IN STD_LOGIC;
		q_w       : OUT STD_LOGIC_VECTOR (data_width_w-1 DOWNTO 0);

		address_n : IN STD_LOGIC_VECTOR (addr_width_n-1 DOWNTO 0);
		data_n    : IN STD_LOGIC_VECTOR (data_width_n-1 DOWNTO 0);
		wren_n    : IN STD_LOGIC;
		q_n       : OUT STD_LOGIC_VECTOR (data_width_n-1 DOWNTO 0)
	);
END fes_tdpram;

ARCHITECTURE SYN OF fes_tdpram IS
	constant RATIO   : integer := data_width_w / data_width_n;
	constant SELBITS : integer := addr_width_n - addr_width_w;
	constant MIXED   : boolean := RATIO > 1;
	-- Byte enables only where the narrow port needs them.
	constant BYTES   : integer := data_width_w / 8;
	constant NBYTES  : integer := data_width_n / 8;
BEGIN
	assert RATIO * data_width_n = data_width_w and 2**SELBITS = RATIO
		report "fes_tdpram: the narrow port must divide the wide word evenly" severity failure;

	gsame: if not MIXED generate
		altsyncram_component : altsyncram
		GENERIC MAP (
			address_reg_b => "CLOCK0",
			clock_enable_input_a => "NORMAL",
			clock_enable_input_b => "NORMAL",
			clock_enable_output_a => "BYPASS",
			clock_enable_output_b => "BYPASS",
			indata_reg_b => "CLOCK0",
			lpm_type => "altsyncram",
			numwords_a => 2**addr_width_w,
			numwords_b => 2**addr_width_w,
			operation_mode => "BIDIR_DUAL_PORT",
			outdata_aclr_a => "NONE",
			outdata_aclr_b => "NONE",
			outdata_reg_a => "UNREGISTERED",
			outdata_reg_b => "UNREGISTERED",
			power_up_uninitialized => "FALSE",
			read_during_write_mode_mixed_ports => "DONT_CARE",
			read_during_write_mode_port_a => "NEW_DATA_WITH_NBE_READ",
			read_during_write_mode_port_b => "NEW_DATA_WITH_NBE_READ",
			widthad_a => addr_width_w,
			widthad_b => addr_width_w,
			width_a => data_width_w,
			width_b => data_width_w,
			width_byteena_a => 1,
			width_byteena_b => 1,
			wrcontrol_wraddress_reg_b => "CLOCK0"
		)
		PORT MAP (
			address_a => address_w,
			address_b => address_n,
			clock0 => clock,
			clocken0 => clken,
			data_a => data_w,
			data_b => data_n,
			wren_a => wren_w,
			wren_b => wren_n,
			q_a => q_w,
			q_b => q_n
		);
	end generate;

	gmixed: if MIXED generate
		signal word_n    : std_logic_vector(data_width_w-1 downto 0);
		signal data_wide : std_logic_vector(data_width_w-1 downto 0);
		signal byteena_n : std_logic_vector(BYTES-1 downto 0);
		signal sel       : integer range 0 to RATIO-1;
		signal sel_q     : integer range 0 to RATIO-1 := 0;
	begin
		assert NBYTES * 8 = data_width_n
			report "fes_tdpram: a narrow port of two widths writes whole bytes" severity failure;

		sel <= to_integer(unsigned(address_n(SELBITS-1 downto 0)));
		gdata: for i in 0 to RATIO-1 generate
			data_wide((i+1)*data_width_n-1 downto i*data_width_n) <= data_n;
		end generate;
		gbe: for i in 0 to BYTES-1 generate
			byteena_n(i) <= '1' when i / NBYTES = sel else '0';
		end generate;
		-- The read slice follows the address the RAM registered.
		process (clock)
		begin
			if rising_edge(clock) then
				if clken = '1' then
					sel_q <= sel;
				end if;
			end if;
		end process;
		process (word_n, sel_q)
		begin
			q_n <= word_n(data_width_n-1 downto 0);
			for i in 1 to RATIO-1 loop
				if i = sel_q then
					q_n <= word_n((i+1)*data_width_n-1 downto i*data_width_n);
				end if;
			end loop;
		end process;

		altsyncram_component : altsyncram
		GENERIC MAP (
			address_reg_b => "CLOCK0",
			byte_size => 8,
			byteena_reg_b => "CLOCK0",
			clock_enable_input_a => "NORMAL",
			clock_enable_input_b => "NORMAL",
			clock_enable_output_a => "BYPASS",
			clock_enable_output_b => "BYPASS",
			indata_reg_b => "CLOCK0",
			lpm_type => "altsyncram",
			numwords_a => 2**addr_width_w,
			numwords_b => 2**addr_width_w,
			operation_mode => "BIDIR_DUAL_PORT",
			outdata_aclr_a => "NONE",
			outdata_aclr_b => "NONE",
			outdata_reg_a => "UNREGISTERED",
			outdata_reg_b => "UNREGISTERED",
			power_up_uninitialized => "FALSE",
			read_during_write_mode_mixed_ports => "DONT_CARE",
			read_during_write_mode_port_a => "NEW_DATA_WITH_NBE_READ",
			read_during_write_mode_port_b => "NEW_DATA_WITH_NBE_READ",
			widthad_a => addr_width_w,
			widthad_b => addr_width_w,
			width_a => data_width_w,
			width_b => data_width_w,
			width_byteena_a => 1,
			width_byteena_b => BYTES,
			wrcontrol_wraddress_reg_b => "CLOCK0"
		)
		PORT MAP (
			address_a => address_w,
			address_b => address_n(addr_width_n-1 downto SELBITS),
			byteena_b => byteena_n,
			clock0 => clock,
			clocken0 => clken,
			data_a => data_w,
			data_b => data_wide,
			wren_a => wren_w,
			wren_b => wren_n,
			q_a => q_w,
			q_b => word_n
		);
	end generate;
END SYN;


LIBRARY ieee;
USE ieee.std_logic_1164.all;

ENTITY dpram IS
	generic (
		 addr_width : integer := 8;
		 data_width : integer := 8;
		 mode       : string  := "sdp_ab" -- FES: see the top of this file
	);
	PORT
	(
		clock_a		: IN STD_LOGIC;
		clken_a		: IN STD_LOGIC := '1';
		address_a	: IN STD_LOGIC_VECTOR (addr_width-1 DOWNTO 0);
		data_a		: IN STD_LOGIC_VECTOR (data_width-1 DOWNTO 0);
		wren_a		: IN STD_LOGIC := '0';
		q_a			: OUT STD_LOGIC_VECTOR (data_width-1 DOWNTO 0);

		clock_b		: IN STD_LOGIC;
		clken_b		: IN STD_LOGIC := '1';
		address_b	: IN STD_LOGIC_VECTOR (addr_width-1 DOWNTO 0);
		data_b		: IN STD_LOGIC_VECTOR (data_width-1 DOWNTO 0) := (others => '0');
		wren_b		: IN STD_LOGIC := '0';
		q_b			: OUT STD_LOGIC_VECTOR (data_width-1 DOWNTO 0)
	);
END dpram;


ARCHITECTURE SYN OF dpram IS
BEGIN
	assert mode = "sdp_ab" or mode = "sdp_ba" or mode = "sdp_ab_qa" or mode = "tdp_a" or mode = "tdp_b"
		report "dpram: unknown mode " & mode severity failure;

	gab: if mode = "sdp_ab" or mode = "sdp_ab_qa" generate
		iram: entity work.fes_sdpram
		generic map (addr_width, data_width, addr_width, data_width)
		port map (clock_a, clken_a, address_a, data_a, wren_a, clock_b, clken_b, address_b, q_b);
	end generate;

	gnoqa: if mode = "sdp_ab" generate
		q_a <= (others => '0');
	end generate;

	gqa: if mode = "sdp_ab_qa" generate
		iram_a: entity work.fes_sdpram
		generic map (addr_width, data_width, addr_width, data_width)
		port map (clock_a, clken_a, address_a, data_a, wren_a, clock_a, clken_a, address_a, q_a);
	end generate;

	gba: if mode = "sdp_ba" generate
		iram: entity work.fes_sdpram
		generic map (addr_width, data_width, addr_width, data_width)
		port map (clock_b, clken_b, address_b, data_b, wren_b, clock_a, clken_a, address_a, q_a);
		q_b <= (others => '0');
	end generate;

	gtdpa: if mode = "tdp_a" generate
		iram: entity work.fes_tdpram
		generic map (addr_width, data_width, addr_width, data_width)
		port map (clock_a, clken_a, address_a, data_a, wren_a, q_a, address_b, data_b, wren_b, q_b);
	end generate;

	gtdpb: if mode = "tdp_b" generate
		iram: entity work.fes_tdpram
		generic map (addr_width, data_width, addr_width, data_width)
		port map (clock_b, clken_b, address_a, data_a, wren_a, q_a, address_b, data_b, wren_b, q_b);
	end generate;
END SYN;


--------------------------------------------------------------
-- Dual port Block RAM different parameters on ports
--------------------------------------------------------------
LIBRARY ieee;
USE ieee.std_logic_1164.all;
USE ieee.numeric_std.all;

entity dpram_dif is
	generic (
		addr_width_a  : integer := 8;
		data_width_a  : integer := 8;
		addr_width_b  : integer := 8;
		data_width_b  : integer := 8;
		mode          : string  := "sdp_ab" -- FES: sdp_ab, sdp_ba, tdp_a or tdp_b, see dpram
	);
	PORT
	(
		clock_a		: in  STD_LOGIC;
		address_a	: in  STD_LOGIC_VECTOR (addr_width_a-1 DOWNTO 0);
		data_a		: in  STD_LOGIC_VECTOR (data_width_a-1 DOWNTO 0) := (others => '0');
		clken_a		: in  STD_LOGIC := '1';
		wren_a		: in  STD_LOGIC := '0';
		q_a			: out STD_LOGIC_VECTOR (data_width_a-1 DOWNTO 0);
		cs_a        : in  std_logic := '1';

      clock_b		: in  STD_LOGIC;
		address_b	: in  STD_LOGIC_VECTOR (addr_width_b-1 DOWNTO 0) := (others => '0');
		data_b		: in  STD_LOGIC_VECTOR (data_width_b-1 DOWNTO 0) := (others => '0');
		clken_b		: in  STD_LOGIC := '1';
		wren_b		: in  STD_LOGIC := '0';
		q_b			: out STD_LOGIC_VECTOR (data_width_b-1 DOWNTO 0);
		cs_b        : in  std_logic := '1'
	);
end entity;


ARCHITECTURE SYN OF dpram_dif IS

	signal q0 : std_logic_vector((data_width_a - 1) downto 0);
	signal q1 : std_logic_vector((data_width_b - 1) downto 0);

   signal wren_a_comb : std_logic;
   signal wren_b_comb : std_logic;

BEGIN
	assert mode = "sdp_ab" or mode = "sdp_ba" or mode = "tdp_a" or mode = "tdp_b"
		report "dpram_dif: unknown mode " & mode severity failure;

	q_a<= q0 when cs_a = '1' else (others => '1');
	q_b<= q1 when cs_b = '1' else (others => '1');

   wren_a_comb <= wren_a and cs_a;
   wren_b_comb <= wren_b and cs_b;

	gab: if mode = "sdp_ab" and data_width_b >= 8 generate
		iram: entity work.fes_sdpram
		generic map (addr_width_a, data_width_a, addr_width_b, data_width_b)
		port map (clock_a, clken_a, address_a, data_a, wren_a_comb, clock_b, clken_b, address_b, q1);
		q0 <= (others => '0');
	end generate;

	gab_slice: if mode = "sdp_ab" and data_width_b < 8 generate
		constant SELBITS : integer := addr_width_b - addr_width_a;
		signal word_b : std_logic_vector(data_width_a-1 downto 0);
		signal sel_q  : integer range 0 to 2**SELBITS-1 := 0;
	begin
		assert 2**SELBITS * data_width_b = data_width_a
			report "dpram_dif: the read port must divide the written word evenly" severity failure;

		iram: entity work.fes_sdpram
		generic map (addr_width_a, data_width_a, addr_width_a, data_width_a)
		port map (clock_a, clken_a, address_a, data_a, wren_a_comb, clock_b, clken_b, address_b(addr_width_b-1 downto SELBITS), word_b);

		process (clock_b)
		begin
			if rising_edge(clock_b) then
				if clken_b = '1' then
					sel_q <= to_integer(unsigned(address_b(SELBITS-1 downto 0)));
				end if;
			end if;
		end process;
		process (word_b, sel_q)
		begin
			q1 <= word_b(data_width_b-1 downto 0);
			for i in 1 to 2**SELBITS-1 loop
				if i = sel_q then
					q1 <= word_b((i+1)*data_width_b-1 downto i*data_width_b);
				end if;
			end loop;
		end process;
		q0 <= (others => '0');
	end generate;

	gba: if mode = "sdp_ba" generate
		iram: entity work.fes_sdpram
		generic map (addr_width_b, data_width_b, addr_width_a, data_width_a)
		port map (clock_b, clken_b, address_b, data_b, wren_b_comb, clock_a, clken_a, address_a, q0);
		q1 <= (others => '0');
	end generate;

	-- The wider port is the RAM's own; the narrower writes bytes of its word.
	gtdpa_wa: if mode = "tdp_a" and data_width_a >= data_width_b generate
		iram: entity work.fes_tdpram
		generic map (addr_width_a, data_width_a, addr_width_b, data_width_b)
		port map (clock_a, clken_a, address_a, data_a, wren_a_comb, q0, address_b, data_b, wren_b_comb, q1);
	end generate;

	gtdpa_wb: if mode = "tdp_a" and data_width_a < data_width_b generate
		iram: entity work.fes_tdpram
		generic map (addr_width_b, data_width_b, addr_width_a, data_width_a)
		port map (clock_a, clken_a, address_b, data_b, wren_b_comb, q1, address_a, data_a, wren_a_comb, q0);
	end generate;

	gtdpb_wa: if mode = "tdp_b" and data_width_a >= data_width_b generate
		iram: entity work.fes_tdpram
		generic map (addr_width_a, data_width_a, addr_width_b, data_width_b)
		port map (clock_b, clken_b, address_a, data_a, wren_a_comb, q0, address_b, data_b, wren_b_comb, q1);
	end generate;

	gtdpb_wb: if mode = "tdp_b" and data_width_a < data_width_b generate
		iram: entity work.fes_tdpram
		generic map (addr_width_b, data_width_b, addr_width_a, data_width_a)
		port map (clock_b, clken_b, address_b, data_b, wren_b_comb, q1, address_a, data_a, wren_a_comb, q0);
	end generate;

END SYN;


--------------------------------------------------------------
-- Dual port Block RAM different parameters on ports and byte enable
--------------------------------------------------------------
LIBRARY ieee;
USE ieee.std_logic_1164.all;

LIBRARY altera_mf;
USE altera_mf.altera_mf_components.all;

-- FES: only port A writes in this core, so this is two copies of one RAM,
-- written alike: one read by port A, one by port B. Port B's write side stays
-- in the port list for upstream's instances and must be unused.
entity dpram_dif_be is
	generic (
		addr_width_a    : integer := 8;
		data_width_a    : integer := 8;
		addr_width_b    : integer := 8;
		data_width_b    : integer := 8;
		width_byteena_a : integer := 1;
		width_byteena_b : integer := 1
	);
	PORT
	(
		clock_a		: in  STD_LOGIC;
		address_a	: in  STD_LOGIC_VECTOR (addr_width_a-1 DOWNTO 0);
		data_a		: in  STD_LOGIC_VECTOR (data_width_a-1 DOWNTO 0) := (others => '0');
		clken_a		: in  STD_LOGIC := '1';
		byteena_a   : in  STD_LOGIC_VECTOR(width_byteena_a - 1 downto 0) := (others => '1');
		wren_a		: in  STD_LOGIC := '0';
		q_a			: out STD_LOGIC_VECTOR (data_width_a-1 DOWNTO 0);
		cs_a        : in  std_logic := '1';

      clock_b		: in  STD_LOGIC;
		address_b	: in  STD_LOGIC_VECTOR (addr_width_b-1 DOWNTO 0) := (others => '0');
		data_b		: in  STD_LOGIC_VECTOR (data_width_b-1 DOWNTO 0) := (others => '0');
		clken_b		: in  STD_LOGIC := '1';
		byteena_b   : in  STD_LOGIC_VECTOR(width_byteena_b - 1 downto 0) := (others => '1');
		wren_b		: in  STD_LOGIC := '0';
		q_b			: out STD_LOGIC_VECTOR (data_width_b-1 DOWNTO 0);
		cs_b        : in  std_logic := '1'
	);
end entity;

ARCHITECTURE SYN OF dpram_dif_be IS

	signal q0 : std_logic_vector((data_width_a - 1) downto 0);
	signal q1 : std_logic_vector((data_width_b - 1) downto 0);

   signal wren_a_comb : std_logic;

BEGIN
	q_a<= q0 when cs_a = '1' else (others => '1');
	q_b<= q1 when cs_b = '1' else (others => '1');

   wren_a_comb <= wren_a and cs_a;

	iram_a : altsyncram
	GENERIC MAP (
		address_aclr_b => "NONE",
		address_reg_b => "CLOCK1",
		byte_size => 8,
		clock_enable_input_a => "NORMAL",
		clock_enable_input_b => "NORMAL",
		clock_enable_output_b => "BYPASS",
		lpm_type => "altsyncram",
		numwords_a => 2**addr_width_a,
		numwords_b => 2**addr_width_a,
		operation_mode => "DUAL_PORT",
		outdata_aclr_b => "NONE",
		outdata_reg_b => "UNREGISTERED",
		power_up_uninitialized => "FALSE",
		read_during_write_mode_mixed_ports => "DONT_CARE",
		widthad_a => addr_width_a,
		widthad_b => addr_width_a,
		width_a => data_width_a,
		width_b => data_width_a,
		width_byteena_a => width_byteena_a
	)
	PORT MAP (
		address_a => address_a,
		address_b => address_a,
		byteena_a => byteena_a,
		clock0 => clock_a,
		clock1 => clock_a,
		clocken0 => clken_a,
		clocken1 => clken_a,
		data_a => data_a,
		wren_a => wren_a_comb,
		q_b => q0
	);

	iram_b : altsyncram
	GENERIC MAP (
		address_aclr_b => "NONE",
		address_reg_b => "CLOCK1",
		byte_size => 8,
		clock_enable_input_a => "NORMAL",
		clock_enable_input_b => "NORMAL",
		clock_enable_output_b => "BYPASS",
		lpm_type => "altsyncram",
		numwords_a => 2**addr_width_a,
		numwords_b => 2**addr_width_b,
		operation_mode => "DUAL_PORT",
		outdata_aclr_b => "NONE",
		outdata_reg_b => "UNREGISTERED",
		power_up_uninitialized => "FALSE",
		read_during_write_mode_mixed_ports => "DONT_CARE",
		widthad_a => addr_width_a,
		widthad_b => addr_width_b,
		width_a => data_width_a,
		width_b => data_width_b,
		width_byteena_a => width_byteena_a
	)
	PORT MAP (
		address_a => address_a,
		address_b => address_b,
		byteena_a => byteena_a,
		clock0 => clock_a,
		clock1 => clock_b,
		clocken0 => clken_a,
		clocken1 => clken_b,
		data_a => data_a,
		wren_a => wren_a_comb,
		q_b => q1
	);
END SYN;


--------------------------------------------------------------
-- FES: the CPU data cache's data RAM
--------------------------------------------------------------
LIBRARY ieee;
USE ieee.std_logic_1164.all;

LIBRARY altera_mf;
USE altera_mf.altera_mf_components.all;

-- One 512 x 64 half of the cache: one clock, byte enables, and a read of the
-- address being written returns the old word.
entity fes_cachebank is
	PORT
	(
		clock     : in  std_logic;
		address_w : in  std_logic_vector(8 downto 0);
		data_w    : in  std_logic_vector(63 downto 0);
		be_w      : in  std_logic_vector(7 downto 0);
		wren_w    : in  std_logic;
		address_r : in  std_logic_vector(8 downto 0);
		q_r       : out std_logic_vector(63 downto 0)
	);
end entity;

ARCHITECTURE SYN OF fes_cachebank IS
BEGIN
	altsyncram_component : altsyncram
	GENERIC MAP (
		address_aclr_b => "NONE",
		address_reg_b => "CLOCK0",
		byte_size => 8,
		clock_enable_input_a => "BYPASS",
		clock_enable_input_b => "BYPASS",
		clock_enable_output_b => "BYPASS",
		lpm_type => "altsyncram",
		numwords_a => 512,
		numwords_b => 512,
		operation_mode => "DUAL_PORT",
		outdata_aclr_b => "NONE",
		outdata_reg_b => "UNREGISTERED",
		power_up_uninitialized => "FALSE",
		read_during_write_mode_mixed_ports => "OLD_DATA",
		widthad_a => 9,
		widthad_b => 9,
		width_a => 64,
		width_b => 64,
		width_byteena_a => 8
	)
	PORT MAP (
		address_a => address_w,
		address_b => address_r,
		byteena_a => be_w,
		clock0 => clock,
		data_a => data_w,
		wren_a => wren_w,
		q_b => q_r
	);
END SYN;
