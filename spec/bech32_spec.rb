require 'spec_helper'
require 'open3'

describe Bech32 do

  VALID_BECH32 = [
      "A12UEL5L",
      "a12uel5l",
      "an83characterlonghumanreadablepartthatcontainsthenumber1andtheexcludedcharactersbio1tt5tgs",
      "abcdef1qpzry9x8gf2tvdw0s3jn54khce6mua7lmqqqxw",
      "11qqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqc8247j",
      "split1checkupstagehandshakeupstreamerranterredcaperred2y9e3w",
      "?1ezyfcl"
  ]

  VALID_BECH32M = [
    "A1LQFN3A",
    "a1lqfn3a",
    "an83characterlonghumanreadablepartthatcontainsthetheexcludedcharactersbioandnumber11sg7hg6",
    "abcdef1l7aum6echk45nj3s0wdvt2fg8x9yrzpqzd3ryx",
    "11llllllllllllllllllllllllllllllllllllllllllllllllllllllllllllllllllllllllllllllllllludsr8",
    "split1checkupstagehandshakeupstreamerranterredcaperredlc445v",
    "?1v759aa",
  ]

  INVALID_BECH32 = [
      " 1nwldj5",         # HRP character out of range
      "\x7F" + "1axkwrx", # HRP character out of range
      "\x80" + "1eym55h", # HRP character out of range
      # overall max length exceeded
      "an84characterslonghumanreadablepartthatcontainsthenumber1andtheexcludedcharactersbio1569pvx",
      "pzry9x0s0muk",     # No separator character
      "1pzry9x0s0muk",    # Empty HRP
      "x1b4n0q5v",        # Invalid data character
      "li1dgmt3",         # Too short checksum
      "de1lg7wt" + "\xff",# Invalid character in checksum
      "A1G7SGD8",         # checksum calculated with uppercase form of HRP
      "10a06t8",          # empty HRP
      "1qzzfhee",         # empty HRP
  ]

  INVALID_BECH32M = [
    " 1xj0phk",          # HRP character out of range
    "\x7F" + "1g6xzxy",  # HRP character out of range
    "\x80" + "1vctc34",  # HRP character out of range
    # overall max length exceeded
    "an84characterslonghumanreadablepartthatcontainsthetheexcludedcharactersbioandnumber11d6pts4",
    "qyrz8wqd2c9m",      # No separator character
    "1qyrz8wqd2c9m",     # Empty HRP
    "y1b0jsk6g",         # Invalid data character
    "lt1igcx5c0",        # Invalid data character
    "in1muywd",          # Too short checksum
    "mm1crxm3i",         # Invalid character in checksum
    "au1s5cgom",         # Invalid character in checksum
    "M1VUXWEZ",          # Checksum calculated with uppercase form of HRP
    "16plkw9",           # Empty HRP
    "1p2gdwpf",          # Empty HRP
  ]

  VALID_ADDRESS = [
    ["BC1QW508D6QEJXTDG4Y5R3ZARVARY0C5XW7KV8F3T4", "0014751e76e8199196d454941c45d1b3a323f1433bd6"],
    ["tb1qrp33g0q5c5txsp9arysrx4k6zdkfs4nce4xj0gdcccefvpysxf3q0sl5k7",
     "00201863143c14c5166804bd19203356da136c985678cd4d27a1b8c6329604903262"],
    ["bc1pw508d6qejxtdg4y5r3zarvary0c5xw7kw508d6qejxtdg4y5r3zarvary0c5xw7kt5nd6y",
     "5128751e76e8199196d454941c45d1b3a323f1433bd6751e76e8199196d454941c45d1b3a323f1433bd6"],
    ["BC1SW50QGDZ25J", "6002751e"],
    ["bc1zw508d6qejxtdg4y5r3zarvaryvaxxpcs", "5210751e76e8199196d454941c45d1b3a323"],
    ["tb1qqqqqp399et2xygdj5xreqhjjvcmzhxw4aywxecjdzew6hylgvsesrxh6hy",
     "0020000000c4a5cad46221b2a187905e5266362b99d5e91c6ce24d165dab93e86433"],
    ["tb1pqqqqp399et2xygdj5xreqhjjvcmzhxw4aywxecjdzew6hylgvsesf3hn0c",
     "5120000000c4a5cad46221b2a187905e5266362b99d5e91c6ce24d165dab93e86433"],
    ["bc1p0xlxvlhemja6c4dqv22uapctqupfhlxm9h8z3k2e72q4k9hcz7vqzk5jj0",
     "512079be667ef9dcbbac55a06295ce870b07029bfcdb2dce28d959f2815b16f81798"]
  ]

  INVALID_ADDRESS = [
    # Invalid HRP
    "tc1p0xlxvlhemja6c4dqv22uapctqupfhlxm9h8z3k2e72q4k9hcz7vq5zuyut",
    # Invalid checksum algorithm (bech32 instead of bech32m)
    "bc1p0xlxvlhemja6c4dqv22uapctqupfhlxm9h8z3k2e72q4k9hcz7vqh2y7hd",
    # Invalid checksum algorithm (bech32 instead of bech32m)
    "tb1z0xlxvlhemja6c4dqv22uapctqupfhlxm9h8z3k2e72q4k9hcz7vqglt7rf",
    # Invalid checksum algorithm (bech32 instead of bech32m)
    "BC1S0XLXVLHEMJA6C4DQV22UAPCTQUPFHLXM9H8Z3K2E72Q4K9HCZ7VQ54WELL",
    # Invalid checksum algorithm (bech32m instead of bech32)
    "bc1qw508d6qejxtdg4y5r3zarvary0c5xw7kemeawh",
    # Invalid checksum algorithm (bech32m instead of bech32)
    "tb1q0xlxvlhemja6c4dqv22uapctqupfhlxm9h8z3k2e72q4k9hcz7vq24jc47",
    # Invalid character in checksum
    "bc1p38j9r5y49hruaue7wxjce0updqjuyyx0kh56v8s25huc6995vvpql3jow4",
    # Invalid witness version
    "BC130XLXVLHEMJA6C4DQV22UAPCTQUPFHLXM9H8Z3K2E72Q4K9HCZ7VQ7ZWS8R",
    # Invalid program length (1 byte)
    "bc1pw5dgrnzv",
    # Invalid program length (41 bytes)
    "bc1p0xlxvlhemja6c4dqv22uapctqupfhlxm9h8z3k2e72q4k9hcz7v8n0nx0muaewav253zgeav",
    # Invalid program length for witness version 0 (per BIP141)
    "BC1QR508D6QEJXTDG4Y5R3ZARVARYV98GJ9P",
    # Mixed case
    "tb1p0xlxvlhemja6c4dqv22uapctqupfhlxm9h8z3k2e72q4k9hcz7vq47Zagq",
    # More than 4 padding bits
    "bc1p0xlxvlhemja6c4dqv22uapctqupfhlxm9h8z3k2e72q4k9hcz7v07qwwzcrf",
    # Non-zero padding in 8-to-5 conversion
    "tb1p0xlxvlhemja6c4dqv22uapctqupfhlxm9h8z3k2e72q4k9hcz7vpggkg4j",
    # Empty data section
    "bc1gmk9yu"
  ]

  it 'valid checksum' do
    specs = {}
    specs[Bech32::Encoding::BECH32] = VALID_BECH32
    specs[Bech32::Encoding::BECH32M] = VALID_BECH32M
    specs.each do |k, v|
      v.each do |bech|
        hrp, _, spec = Bech32.decode(bech)
        expect(hrp).to be_truthy
        expect(spec).to eq(k)
        pos = bech.rindex('1')
        bech = bech[0..pos] + (bech[pos + 1].ord ^ 1).chr + bech[pos+2..-1]
        hrp, _ = Bech32.decode(bech)
        expect(hrp).to be_nil
      end
    end
  end

  it 'test_invalid_checksum' do
    specs = {}
    specs[Bech32::Encoding::BECH32] = INVALID_BECH32
    specs[Bech32::Encoding::BECH32M] = INVALID_BECH32M
    specs.each do |k, v|
      v.each do |bech|
        hrp, _, spec = Bech32.decode(bech)
        expect(hrp.nil? || spec != k).to be true
      end
    end
  end

  it 'valid address' do
    VALID_ADDRESS.each do |addr, hex|
      segwit_addr = Bech32::SegwitAddr.new(addr)
      expect(segwit_addr.ver).to be_truthy
      expect(segwit_addr.to_script_pubkey).to eq(hex)
      expect(segwit_addr.addr).to eq(addr.downcase)
      # from hex
      segwit_addr = Bech32::SegwitAddr.new
      segwit_addr.hrp = addr[0...addr.index('1')].downcase
      segwit_addr.script_pubkey = hex
      expect(segwit_addr.addr).to eq(addr.downcase)
    end
  end

  it 'invlid address' do
    INVALID_ADDRESS.each do |addr|
      expect{Bech32::SegwitAddr.new(addr)}.to raise_error(ArgumentError)
    end
  end

  it 'parse segwit script_pubkey' do
    segwit_addr = Bech32::SegwitAddr.new
    segwit_addr.script_pubkey = '0014751e76e8199196d454941c45d1b3a323f1433bd6'
    expect(segwit_addr.addr).to eq('BC1QW508D6QEJXTDG4Y5R3ZARVARY0C5XW7KV8F3T4'.downcase)
    # version 16, 40 bytes program
    segwit_addr.script_pubkey = '6028751e76e8199196d454941c45d1b3a323f1433bd6751e76e8199196d454941c45d1b3a323f1433bd6'
    expect(segwit_addr.ver).to eq(16)
    expect(segwit_addr.prog.length).to eq(40)
  end

  it 'reject non-hex script_pubkey' do
    ['zz14751e76e8199196d454941c45d1b3a323f1433bd6', '0014751e76e8199196d454941c45d1b3a323f1433bd', '0014 751e'].each do |script|
      expect{Bech32::SegwitAddr.new.script_pubkey = script}.to raise_error(ArgumentError, 'script_pubkey must be a hex string.')
    end
  end

  it 'checks hex string' do
    expect(Bech32.hex_string?('')).to be true
    expect(Bech32.hex_string?('00aBcD')).to be true
    expect(Bech32.hex_string?('0')).to be false
    expect(Bech32.hex_string?('0g')).to be false
    expect(Bech32.hex_string?("00\n")).to be false
    expect(Bech32.hex_string?('００')).to be false
    expect(Bech32.hex_string?(nil)).to be false
    # never raises for invalid or non-ASCII-compatible encodings
    expect(Bech32.hex_string?("\xff\xfe")).to be false
    expect(Bech32.hex_string?('00'.encode('UTF-16LE'))).to be false
    expect(Bech32.hex_string?('00'.b)).to be true
  end

  it 'reject non-segwit script_pubkey' do
    [
      '76a914751e76e8199196d454941c45d1b3a323f1433bd688ac', # P2PKH
      'a914751e76e8199196d454941c45d1b3a323f1433bd687',     # P2SH
      '6114751e76e8199196d454941c45d1b3a323f1433bd6',       # OP_17 (0x61) is not a witness version
      '0015751e76e8199196d454941c45d1b3a323f1433bd6',       # push length does not match program length
      '0014751e76e8199196d454941c45d1b3a323f1433b',         # truncated program
      '0014',                                               # no program
      '',
    ].each do |script|
      expect{Bech32::SegwitAddr.new.script_pubkey = script}.to raise_error(ArgumentError, 'Invalid segwit script pubkey.')
    end
    expect{Bech32::SegwitAddr.new.script_pubkey = '5101ab'}.to raise_error(ArgumentError, 'Invalid witness program')
    expect{Bech32::SegwitAddr.new.script_pubkey = '0029' + 'ab' * 41}.to raise_error(ArgumentError, 'Invalid witness program')
    expect{Bech32::SegwitAddr.new.script_pubkey = '0010' + 'ab' * 16}.
      to raise_error(ArgumentError, 'Invalid witness program with version 0')
    expect{Bech32::SegwitAddr.new.script_pubkey = nil}.to raise_error(ArgumentError, 'script_pubkey must be String.')
  end

  it 'reject invalid witness version or program on encode' do
    [
      [0, [0] * 33, 'Invalid witness program with version 0'],
      [0, [0] * 16, 'Invalid witness program with version 0'],
      [17, [0] * 32, 'Invalid witness version'],
      [-1, [0] * 32, 'Invalid witness version'],
      [nil, [0] * 32, 'Invalid witness version'],
      [1, [0] * 41, 'Invalid witness program'],
      [1, [0], 'Invalid witness program'],
      [1, [], 'Invalid witness program'],
      [1, [256, 0], 'Invalid witness program'],
      [1, nil, 'Invalid witness program'],
    ].each do |ver, prog, message|
      segwit_addr = Bech32::SegwitAddr.new
      segwit_addr.ver = ver
      segwit_addr.prog = prog
      expect{segwit_addr.addr}.to raise_error(ArgumentError, message)
      expect{segwit_addr.to_script_pubkey}.to raise_error(ArgumentError, message)
    end
    # boundary values are valid and round-trip
    [[0, [0] * 20], [0, [0] * 32], [1, [0xff] * 2], [16, [0] * 40]].each do |ver, prog|
      segwit_addr = Bech32::SegwitAddr.new
      segwit_addr.ver = ver
      segwit_addr.prog = prog
      decoded = Bech32::SegwitAddr.new(segwit_addr.addr)
      expect([decoded.ver, decoded.prog]).to eq([ver, prog])
    end
  end

  it 'reject a segwit address longer than 90 characters on encode' do
    # [program length, longest hrp length that fits in 90 characters]
    [[2, 78], [20, 50], [32, 30], [40, 18]].each do |prog_length, hrp_length|
      segwit_addr = Bech32::SegwitAddr.new
      segwit_addr.ver = 1
      segwit_addr.prog = [0xab] * prog_length
      segwit_addr.hrp = 'a' * hrp_length
      expect(segwit_addr.addr.length).to eq(90)
      expect(Bech32.decode(segwit_addr.addr)).not_to be_nil
      segwit_addr.hrp = 'a' * (hrp_length + 1)
      expect{segwit_addr.addr}.to raise_error(ArgumentError, 'Address must be at most 90 characters.')
      # the script pubkey does not depend on the hrp
      expect(segwit_addr.to_script_pubkey).to eq('51' + format('%02x', prog_length) + 'ab' * prog_length)
    end
  end

  OVER_MAXIMUM_CHARACTER = [
      'lnbc1pvjluezpp5qqqsyqcyq5rqwzqfqqqsyqcyq5rqwzqfqqqsyqcyq5rqwzqfqypqdpl2pkx2ctnv5sxxmmwwd5kgetjypeh2ursdae8g6twvus8g6rfwvs8qun0dfjkxaq8rkx3yf5tcsyz3d73gafnh3cax9rn449d9p5uxz9ezhhypd0elx87sjle52x86fux2ypatgddc6k63n7erqz25le42c4u4ecky03ylcqca784w',
      'lnbc1pvjluezpp5qqqsyqcyq5rqwzqfqqqsyqcyq5rqwzqfqqqsyqcyq5rqwzqfqypqdpl2pkx2ctnv5sxxmm7s34n6'
  ]

  it 'encode with invalid arguments' do
    valid_data = [0, 14, 20, 15, 7]
    # hrp
    expect{Bech32.encode('', valid_data, Bech32::Encoding::BECH32)}.
      to raise_error(ArgumentError, 'hrp must be between 1 and 83 characters.')
    expect{Bech32.encode('a' * 84, valid_data, Bech32::Encoding::BECH32)}.
      to raise_error(ArgumentError, 'hrp must be between 1 and 83 characters.')
    expect(Bech32.decode(Bech32.encode('a' * 83, valid_data, Bech32::Encoding::BECH32), 100)).not_to be_nil
    expect{Bech32.encode('BC', valid_data, Bech32::Encoding::BECH32)}.
      to raise_error(ArgumentError, 'hrp must consist of lowercase characters in the range 33-126.')
    expect{Bech32.encode("b c", valid_data, Bech32::Encoding::BECH32)}.
      to raise_error(ArgumentError, 'hrp must consist of lowercase characters in the range 33-126.')
    expect{Bech32.encode("bc\x7f", valid_data, Bech32::Encoding::BECH32)}.
      to raise_error(ArgumentError, 'hrp must consist of lowercase characters in the range 33-126.')
    expect{Bech32.encode(nil, valid_data, Bech32::Encoding::BECH32)}.
      to raise_error(ArgumentError, 'hrp must be String.')
    # data
    expect{Bech32.encode('bc', [32], Bech32::Encoding::BECH32)}.
      to raise_error(ArgumentError, 'data values must be Integer between 0 and 31.')
    expect{Bech32.encode('bc', [-1], Bech32::Encoding::BECH32)}.
      to raise_error(ArgumentError, 'data values must be Integer between 0 and 31.')
    expect{Bech32.encode('bc', ['q'], Bech32::Encoding::BECH32)}.
      to raise_error(ArgumentError, 'data values must be Integer between 0 and 31.')
    expect{Bech32.encode('bc', nil, Bech32::Encoding::BECH32)}.
      to raise_error(ArgumentError, 'data must be Array.')
    # spec
    [nil, 0, 3, :bech32m, 'bech32m'].each do |spec|
      expect{Bech32.encode('bc', valid_data, spec)}.
        to raise_error(ArgumentError, 'spec must be Bech32::Encoding::BECH32 or Bech32::Encoding::BECH32M.')
      expect{Bech32.create_checksum('bc', valid_data, spec)}.
        to raise_error(ArgumentError, 'spec must be Bech32::Encoding::BECH32 or Bech32::Encoding::BECH32M.')
    end
    # create_checksum with a valid spec matches the checksum part of encode
    [Bech32::Encoding::BECH32, Bech32::Encoding::BECH32M].each do |spec|
      checksum = Bech32.encode('bc', valid_data, spec)[-6..].each_char.map { |c| Bech32::CHARSET.index(c) }
      expect(Bech32.create_checksum('bc', valid_data, spec)).to eq(checksum)
    end
    # boundary values and empty data are valid
    expect(Bech32.decode(Bech32.encode('bc', [0, 31], Bech32::Encoding::BECH32M))).to eq(['bc', [0, 31], Bech32::Encoding::BECH32M])
    expect(Bech32.encode('bc', [], Bech32::Encoding::BECH32)).to eq('bc1gmk9yu')
  end

  it 'rejects an hrp longer than 83 characters even with a larger max_length' do
    # Build a string with a valid checksum and an 84-character hrp, which encode refuses to produce.
    hrp = 'a' * 84
    data = [0, 1, 2]
    checksum = Bech32.create_checksum(hrp, data, Bech32::Encoding::BECH32)
    bech = hrp + '1' + (data + checksum).map { |i| Bech32::CHARSET[i] }.join
    expect(Bech32.verify_checksum(hrp, data + checksum)).to eq(Bech32::Encoding::BECH32)
    expect(Bech32.decode(bech, 200)).to be_nil

    # 83 characters is still accepted
    hrp = 'a' * 83
    bech = Bech32.encode(hrp, data, Bech32::Encoding::BECH32)
    expect(Bech32.decode(bech, 200)).to eq([hrp, data, Bech32::Encoding::BECH32])
  end

  it 'advanced length option checked' do
    # over character decode
    expect(Bech32.decode(OVER_MAXIMUM_CHARACTER[0])).to be_nil
    expect(Bech32.decode(OVER_MAXIMUM_CHARACTER[0], 242)).to be_nil
    expect(Bech32.decode(OVER_MAXIMUM_CHARACTER[0], 243)).not_to be_nil
    expect(Bech32.decode(OVER_MAXIMUM_CHARACTER[1])).to be_nil
    expect(Bech32.decode(OVER_MAXIMUM_CHARACTER[1], 91)).not_to be_nil
    # default maximum character
    expect(Bech32.decode('lnbc1pvjluezpp5qqqsyqcyq5rqwzqfqqqsyqcyq5rqwzqfqqqsyqcyq5rqwzqfqypqdpl2pkx2ctnv5sxxmwed074')).not_to be_nil
  end

  it 'defines VERSION after require "bech32"' do
    # Run without RubyGems and Bundler: Bundler evaluates the gemspec, which already loads bech32/version.
    lib = File.expand_path('../lib', __dir__)
    out, _ = Open3.capture2e({ 'RUBYOPT' => nil }, RbConfig.ruby, '--disable-gems', '-I', lib, '-e',
                            'require "bech32"; print Bech32::VERSION')
    expect(out).to eq(Bech32::VERSION)
  end

end
