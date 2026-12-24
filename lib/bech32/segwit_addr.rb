module Bech32

  # Segwit address (BIP-173 / BIP-350).
  #
  # Parsing (+SegwitAddr.new(addr)+) accepts only the Bitcoin HRPs +bc+, +tb+ and +bcrt+, so that an address
  # of another chain is not taken for a Bitcoin address by mistake. Encoding (#addr) accepts any valid HRP,
  # so it can also build addresses of other chains that use segwit (e.g. +ltc+). Such an address can not be
  # parsed back with +SegwitAddr.new+; decode it with Bech32.decode instead.
  class SegwitAddr

    HRP_MAINNET = 'bc'
    HRP_TESTNET = 'tb'
    HRP_REGTEST = 'bcrt'

    # Maximum length of a segwit address (BIP-173).
    MAX_LENGTH = 90

    attr_accessor :hrp # human-readable part (default: bc). Any valid HRP can be set; see the class comment.
    attr_accessor :ver # witness version
    attr_accessor :prog # witness program

    # @param [String] addr segwit address. If given, it is parsed into hrp, witness version and program.
    # @raise [ArgumentError] if addr is not a valid segwit address, or its HRP is not bc, tb or bcrt.
    def initialize(addr = nil)
      @hrp = HRP_MAINNET
      parse_addr(addr) if addr
    end

    # Returns segwit script pubkey which generated from witness version and witness program.
    # @raise [ArgumentError] if the witness version or program is invalid.
    def to_script_pubkey
      validate_witness(ver, prog)
      v = ver == 0 ? ver : ver + 0x50
      ([v, prog.length] + prog).pack('C*').unpack("H*").first
    end

    # parse script pubkey into witness version and witness program
    # @param [String] script_pubkey segwit script pubkey with hex format.
    # @raise [ArgumentError] if the script is not a valid segwit script pubkey.
    def script_pubkey=(script_pubkey)
      raise ArgumentError, 'script_pubkey must be String.' unless script_pubkey.is_a?(String)
      raise ArgumentError, 'script_pubkey must be a hex string.' unless Bech32.hex_string?(script_pubkey)
      values = [script_pubkey].pack('H*').unpack('C*')
      raise ArgumentError, 'Invalid segwit script pubkey.' if values.length < 2
      op, push_len = values[0], values[1]
      prog = values[2..-1]
      ver = if op == 0
              0
            elsif op.between?(0x51, 0x60) # OP_1..OP_16
              op - 0x50
            else
              raise ArgumentError, 'Invalid segwit script pubkey.'
            end
      raise ArgumentError, 'Invalid segwit script pubkey.' unless push_len == prog.length
      validate_witness(ver, prog)
      @ver = ver
      @prog = prog
    end

    # Returns segwit address string which generated from hrp, witness version and witness program.
    # The HRP is not limited to bc, tb or bcrt, but an address with another HRP can not be parsed
    # with +SegwitAddr.new+.
    # @raise [ArgumentError] if the hrp, witness version or program is invalid, or the address is longer than
    # MAX_LENGTH characters.
    def addr
      validate_witness(ver, prog)
      spec = (ver == 0 ? Bech32::Encoding::BECH32 : Bech32::Encoding::BECH32M)
      address = Bech32.encode(hrp, [ver] + Bech32.convert_bits(prog, 8, 5), spec)
      raise ArgumentError, "Address must be at most #{MAX_LENGTH} characters." if address.length > MAX_LENGTH
      address
    end

    private

    # Check the witness version and program (BIP-141).
    # @param [Integer] ver witness version.
    # @param [Array<Integer>] prog witness program.
    # @raise [ArgumentError] if the version is not 0 to 16, or the program is not 2 to 40 bytes
    # (20 or 32 bytes for version 0).
    def validate_witness(ver, prog)
      raise ArgumentError, 'Invalid witness version' unless ver.is_a?(Integer) && ver.between?(0, 16)
      unless prog.is_a?(Array) && prog.all? { |b| b.is_a?(Integer) && b.between?(0, 0xff) }
        raise ArgumentError, 'Invalid witness program'
      end
      raise ArgumentError, 'Invalid witness program' if prog.length < 2 || prog.length > 40
      raise ArgumentError, 'Invalid witness program with version 0' if ver == 0 && prog.length != 20 && prog.length != 32
    end

    def parse_addr(addr)
      @hrp, data, spec = Bech32.decode(addr)
      raise ArgumentError, 'Invalid address.' if hrp.nil? || data[0].nil? || ![HRP_MAINNET, HRP_TESTNET, HRP_REGTEST].include?(hrp)
      @ver = data[0]
      @prog = Bech32.convert_bits(data[1..-1], 5, 8, false)
      raise ArgumentError, 'Invalid witness program' if @prog.nil?
      validate_witness(@ver, @prog)
      raise ArgumentError, 'Witness version and encoding spec do not match' if (@ver == 0 && spec != Bech32::Encoding::BECH32) || (@ver != 0 && spec != Bech32::Encoding::BECH32M)
    end

  end
end