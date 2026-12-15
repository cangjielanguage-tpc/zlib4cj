/*
 * Copyright (c) Huawei Technologies Co., Ltd. 2021-2025. All rights reserved.
 */

/**
 * @file
 *
 * This is a class library that implements compression functions.
 * Provides streaming compression interfaces such as deflateInit, deflate, deflateEnd, deflateBound, setGzipHeader, and setDictionary.
 */

package zlib4cj

/* Some constants */
let LENGTH_CODES: UInt32 = 29
let LITERALS: UInt32 = 256
let L_CODES: UInt32 = LITERALS + 1 + LENGTH_CODES
let D_CODES: UInt32 = 30
let BL_CODES: UInt32 = 19
let HEAP_SIZE: UInt32 = 2 * L_CODES + 1
let MAX_BITS: UInt32 = 15
let TOO_FAR: UInt32 = 4096

let MIN_LOOKAHEAD: UInt32 = MAX_MATCH + MIN_MATCH + 1
let MAX_STORED: UInt32 = 65535

let MAX_BL_BITS: UInt32 = 7
let END_BLOCK: Int64 = 256
let REP_3_6: Int64 = 16
let REPZ_3_10: Int64 = 17
let REPZ_11_138: Int64 = 18

let SMALLEST: Int64 = 1

/* Stream state set by deflateEnd after the raw tree buffers are released.
 * Out-of-band value: deflateStateCheck() rejects it, so any deflate()
 * call on an ended stream returns Z_STREAM_ERROR instead of touching
 * freed memory (mirrors C zlib's state == Z_NULL). */
let FREE_STATE: UInt32 = 777

/* Raw memory support for the Huffman-tree hot path. The tree structures
 * (dyn trees, heap, depth, bl_count) and the per-symbol code tables are
 * malloc'd/memset'd instead of managed Array<T>: every element access in
 * downHeap/buildTree/compressBlock/tallyLiteral previously carried a
 * bounds check plus a GC barrier, which dominated closeEntry time
 * (build_tree + compress_block were ~20% of total write time). The
 * buffers are stream-lifetime memory, released by deflateEnd, exactly
 * like C zlib's own state allocations. */
@C
foreign func malloc(size: UIntNative): CPointer<UInt8>
@C
foreign func free(ptr: CPointer<UInt8>): Unit
@C
foreign func memset(dst: CPointer<UInt8>, value: Int32, num: UIntNative): CPointer<UInt8>

/* Copy a managed UInt16 array into process-lifetime raw memory. Used for
 * the static Huffman tables and the small per-symbol code tables, which
 * are read-only after package init and are read through CPointer by the
 * hot loops so static and dynamic blocks share one code path. */
func copyU16ArrayToRaw(src: Array<UInt16>): CPointer<UInt16> {
    let p = unsafe { CPointer<UInt16>(malloc(UIntNative(src.size) * 2)) }
    for (i in 0..src.size) {
        unsafe { p.write(i, src[i]) }
    }
    return p
}

func copyU8ArrayToRaw(src: Array<UInt8>): CPointer<UInt8> {
    let p = unsafe { malloc(UIntNative(src.size)) }
    for (i in 0..src.size) {
        unsafe { p.write(i, src[i]) }
    }
    return p
}

func copyU32ArrayToRaw(src: Array<UInt32>): CPointer<UInt32> {
    let p = unsafe { CPointer<UInt32>(malloc(UIntNative(src.size) * 4)) }
    for (i in 0..src.size) {
        unsafe { p.write(i, src[i]) }
    }
    return p
}

/* Compressed state */
let INIT_STATE: UInt32    = 42
let GZIP_STATE: UInt32    = 57
let EXTRA_STATE: UInt32   = 69
let NAME_STATE: UInt32    = 73
let COMMENT_STATE: UInt32 = 91
let HCRC_STATE: UInt32    = 103
let BUSY_STATE: UInt32    = 113
let FINISH_STATE: UInt32  = 666

/*
 * Compressed Block Status
 * return value of the deflateStored deflateFast deflateSlow function
 */
let NEED_MORE: UInt32      = 201
let BLOCK_DONE: UInt32     = 202
let FINISH_STARTED: UInt32 = 203
let FINISH_DONE: UInt32    = 204


class StaticTreeDesc {
    @Frozen
    StaticTreeDesc(var static_tree: CPointer<UInt16>, var extra_bits: CPointer<UInt8>, var extra_base: UInt32, var max_element: UInt32, var max_length: UInt32) {}
}

class TreeDescription {
    @Frozen
    TreeDescription(var dyn_tree: CPointer<UInt16>, var max_code: UInt32, var static_desc: StaticTreeDesc) {}
}

let good_length = 0
let max_lazy = 1
let nice_length = 2
let max_chain = 3
let deflate_func = 4

/* Static Huffman compression code table of literal length */
let static_ltree: Array<UInt16> = [
    12,8,140,8,76,8,204,8,44,8,172,8,108,8,236,8,
    28,8,156,8,92,8,220,8,60,8,188,8,124,8,252,8,
    2,8,130,8,66,8,194,8,34,8,162,8,98,8,226,8,
    18,8,146,8,82,8,210,8,50,8,178,8,114,8,242,8,
    10,8,138,8,74,8,202,8,42,8,170,8,106,8,234,8,
    26,8,154,8,90,8,218,8,58,8,186,8,122,8,250,8,
    6,8,134,8,70,8,198,8,38,8,166,8,102,8,230,8,
    22,8,150,8,86,8,214,8,54,8,182,8,118,8,246,8,
    14,8,142,8,78,8,206,8,46,8,174,8,110,8,238,8,
    30,8,158,8,94,8,222,8,62,8,190,8,126,8,254,8,
    1,8,129,8,65,8,193,8,33,8,161,8,97,8,225,8,
    17,8,145,8,81,8,209,8,49,8,177,8,113,8,241,8,
    9,8,137,8,73,8,201,8,41,8,169,8,105,8,233,8,
    25,8,153,8,89,8,217,8,57,8,185,8,121,8,249,8,
    5,8,133,8,69,8,197,8,37,8,165,8,101,8,229,8,
    21,8,149,8,85,8,213,8,53,8,181,8,117,8,245,8,
    13,8,141,8,77,8,205,8,45,8,173,8,109,8,237,8,
    29,8,157,8,93,8,221,8,61,8,189,8,125,8,253,8,
    19,9,275,9,147,9,403,9,83,9,339,9,211,9,467,9,
    51,9,307,9,179,9,435,9,115,9,371,9,243,9,499,9,
    11,9,267,9,139,9,395,9,75,9,331,9,203,9,459,9,
    43,9,299,9,171,9,427,9,107,9,363,9,235,9,491,9,
    27,9,283,9,155,9,411,9,91,9,347,9,219,9,475,9,
    59,9,315,9,187,9,443,9,123,9,379,9,251,9,507,9,
    7,9,263,9,135,9,391,9,71,9,327,9,199,9,455,9,
    39,9,295,9,167,9,423,9,103,9,359,9,231,9,487,9,
    23,9,279,9,151,9,407,9,87,9,343,9,215,9,471,9,
    55,9,311,9,183,9,439,9,119,9,375,9,247,9,503,9,
    15,9,271,9,143,9,399,9,79,9,335,9,207,9,463,9,
    47,9,303,9,175,9,431,9,111,9,367,9,239,9,495,9,
    31,9,287,9,159,9,415,9,95,9,351,9,223,9,479,9,
    63,9,319,9,191,9,447,9,127,9,383,9,255,9,511,9,
    0,7,64,7,32,7,96,7,16,7,80,7,48,7,112,7,
    8,7,72,7,40,7,104,7,24,7,88,7,56,7,120,7,
    4,7,68,7,36,7,100,7,20,7,84,7,52,7,116,7,
    3,8,131,8,67,8,195,8,35,8,163,8,99,8,227,8
]

/*
 * Compressed code table of the distance interval number in the static huffman policy
 * Fixed 5 bits indicate the range number from 0 to 29. The code value is in reverse order.
 */
let static_dtree: Array<UInt16> = [
    0,5,16,5,8,5,24,5,4,5,
    20,5,12,5,28,5,2,5,18,5,
    10,5,26,5,6,5,22,5,14,5,
    30,5,1,5,17,5,9,5,25,5,
    5,5,21,5,13,5,29,5,3,5,
    19,5,11,5,27,5,7,5,23,5
]

/* Mapping between distance values and ranges */
let dist_code: Array<UInt8> = [
    0,  1,  2,  3,  4,  4,  5,  5,  6,  6,  6,  6,  7,  7,  7,  7,  8,  8,  8,  8,
    8,  8,  8,  8,  9,  9,  9,  9,  9,  9,  9,  9, 10, 10, 10, 10, 10, 10, 10, 10,
    10, 10, 10, 10, 10, 10, 10, 10, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11,
    11, 11, 11, 11, 12, 12, 12, 12, 12, 12, 12, 12, 12, 12, 12, 12, 12, 12, 12, 12,
    12, 12, 12, 12, 12, 12, 12, 12, 12, 12, 12, 12, 12, 12, 12, 12, 13, 13, 13, 13,
    13, 13, 13, 13, 13, 13, 13, 13, 13, 13, 13, 13, 13, 13, 13, 13, 13, 13, 13, 13,
    13, 13, 13, 13, 13, 13, 13, 13, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14,
    14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14,
    14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14,
    14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 15, 15, 15, 15, 15, 15, 15, 15,
    15, 15, 15, 15, 15, 15, 15, 15, 15, 15, 15, 15, 15, 15, 15, 15, 15, 15, 15, 15,
    15, 15, 15, 15, 15, 15, 15, 15, 15, 15, 15, 15, 15, 15, 15, 15, 15, 15, 15, 15,
    15, 15, 15, 15, 15, 15, 15, 15, 15, 15, 15, 15, 15, 15, 15, 15,  0,  0, 16, 17,
    18, 18, 19, 19, 20, 20, 20, 20, 21, 21, 21, 21, 22, 22, 22, 22, 22, 22, 22, 22,
    23, 23, 23, 23, 23, 23, 23, 23, 24, 24, 24, 24, 24, 24, 24, 24, 24, 24, 24, 24,
    24, 24, 24, 24, 25, 25, 25, 25, 25, 25, 25, 25, 25, 25, 25, 25, 25, 25, 25, 25,
    26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26,
    26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 27, 27, 27, 27, 27, 27, 27, 27,
    27, 27, 27, 27, 27, 27, 27, 27, 27, 27, 27, 27, 27, 27, 27, 27, 27, 27, 27, 27,
    27, 27, 27, 27, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28,
    28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28,
    28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28,
    28, 28, 28, 28, 28, 28, 28, 28, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29,
    29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29,
    29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29,
    29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29
]

/* Mapping between literal length values and ranges */
let length_code: Array<UInt8> = [
    0,  1,  2,  3,  4,  5,  6,  7,  8,  8,  9,  9, 10, 10, 11, 11, 12, 12, 12, 12,
    13, 13, 13, 13, 14, 14, 14, 14, 15, 15, 15, 15, 16, 16, 16, 16, 16, 16, 16, 16,
    17, 17, 17, 17, 17, 17, 17, 17, 18, 18, 18, 18, 18, 18, 18, 18, 19, 19, 19, 19,
    19, 19, 19, 19, 20, 20, 20, 20, 20, 20, 20, 20, 20, 20, 20, 20, 20, 20, 20, 20,
    21, 21, 21, 21, 21, 21, 21, 21, 21, 21, 21, 21, 21, 21, 21, 21, 22, 22, 22, 22,
    22, 22, 22, 22, 22, 22, 22, 22, 22, 22, 22, 22, 23, 23, 23, 23, 23, 23, 23, 23,
    23, 23, 23, 23, 23, 23, 23, 23, 24, 24, 24, 24, 24, 24, 24, 24, 24, 24, 24, 24,
    24, 24, 24, 24, 24, 24, 24, 24, 24, 24, 24, 24, 24, 24, 24, 24, 24, 24, 24, 24,
    25, 25, 25, 25, 25, 25, 25, 25, 25, 25, 25, 25, 25, 25, 25, 25, 25, 25, 25, 25,
    25, 25, 25, 25, 25, 25, 25, 25, 25, 25, 25, 25, 26, 26, 26, 26, 26, 26, 26, 26,
    26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26,
    26, 26, 26, 26, 27, 27, 27, 27, 27, 27, 27, 27, 27, 27, 27, 27, 27, 27, 27, 27,
    27, 27, 27, 27, 27, 27, 27, 27, 27, 27, 27, 27, 27, 27, 27, 28
]

/* Mapping between literal length ranges and basic values */
let base_length: Array<UInt32> = [
    0, 1, 2, 3, 4, 5, 6, 7, 8, 10, 12, 14, 16, 20, 24, 28, 32, 40, 48, 56, 64, 80, 96, 112, 128, 160, 192, 224, 0
]

/* Mapping between distance range numbers and basic values */
let base_dist: Array<UInt32> = [
    0,     1,     2,     3,     4,     6,     8,    12,    16,    24,
    32,    48,    64,    96,   128,   192,   256,   384,   512,   768,
    1024,  1536,  2048,  3072,  4096,  6144,  8192, 12288, 16384, 24576
]

/* Mapping between the range number and the number of extended bits */
let extra_lbits: Array<UInt8> = [0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4, 4, 5, 5, 5, 5, 0]
let extra_dbits: Array<UInt8> = [0, 0, 0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 7, 7, 8, 8, 9, 9, 10, 10, 11, 11, 12, 12, 13, 13]
let extra_blbits: Array<UInt8> = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 2, 3, 7]

/* Raw, read-only copies of the static Huffman tables and the small
 * per-symbol code tables. They are populated once at package init and
 * never freed (process lifetime, like C zlib's const tables); the hot
 * loops read them through CPointer so static and dynamic blocks share a
 * single code path. */
let static_ltree_raw = copyU16ArrayToRaw(static_ltree)
let static_dtree_raw = copyU16ArrayToRaw(static_dtree)
let extra_lbits_raw = copyU8ArrayToRaw(extra_lbits)
let extra_dbits_raw = copyU8ArrayToRaw(extra_dbits)
let extra_blbits_raw = copyU8ArrayToRaw(extra_blbits)
let length_code_raw = copyU8ArrayToRaw(length_code)
let dist_code_raw = copyU8ArrayToRaw(dist_code)
let base_length_raw = copyU32ArrayToRaw(base_length)
let base_dist_raw = copyU32ArrayToRaw(base_dist)

let static_l_desc = StaticTreeDesc(static_ltree_raw, extra_lbits_raw, LITERALS + UInt32(1), L_CODES,  MAX_BITS)
let static_d_desc = StaticTreeDesc(static_dtree_raw, extra_dbits_raw, 0,              D_CODES,  MAX_BITS)
let static_bl_desc = StaticTreeDesc(CPointer<UInt16>(), extra_blbits_raw, 0,          BL_CODES, MAX_BL_BITS)

/**
 * This class Deflate implements the compression function.
 *
 * @since 0.24.2
 */
public class Deflate <: Stream {

    /* Compressed state */
    private var status: UInt32 = INIT_STATE

    private var lit_bufsize: Int64 = 1 << (DEF_MEM_LEVEL + 6)

    /* Wait for the buffer to save the compressed data */
    private var pending_buf: Array<UInt8> = NULL_ARR_UINT8
    private var pending_buf_size: Int64 = lit_bufsize * 4

    /* Read position of pending_buf */
    private var pending_start: Int64 = 0

    /* Number of bytes in pending_buf that are not read to the output buffer */
    private var pending: Int64 = 0

    /* Compressed data outer wrapper type: ZLIB format, GZIP format, or DEFLATE */
    private var wrap: Int64 = ZLIB

    /* Header information in GZIP format */
    private var gzhead: GZIPHeader = GZIPHeader()
    private var gzindex: Int64 = 0

    /* compression algorithm: Only one DEFLATE = 8 */
    private var method: UInt32 = METHOD_DEFLATE
    private var last_flush: Int32 = -2

    /* Controls the size of the sliding window and the size of the prev array */
    private var w_bits: Int64 = 15

    /* 1 << w_bits */
    private var w_size: UInt32 = 1 << w_bits

    /* Mask = w_size - 1 */
    private var w_mask: UInt32 = w_size - 1

    /* Sliding window, compression table */
    private var window: Array<UInt8> = NULL_ARR_UINT8

    /* Sliding window size = w_size * 2 */
    private var window_size: UInt32 = w_size * 2

    /* prev [current position] = previous position (hash value is the same as current position) */
    private var prev: CPointer<UInt16> = CPointer<UInt16>()

    /* head [hash value] = position */
    private var head: CPointer<UInt16> = CPointer<UInt16>()

    /* Hash value */
    private var ins_h: UInt16 = 0

    /* Number of bits of the hash value */
    private var hash_bits: UInt32 = DEF_MEM_LEVEL + 7

    /* 1 << hash_bits */
    private var hash_size: UInt32 = 1 << hash_bits

    /* hash_mask = hash_size - 1 */
    private var hash_mask: UInt32 = hash_size - 1

    /* Number of left scrolling bits of the rolling hash */
    private var hash_shift: UInt32 = ((hash_bits + MIN_MATCH - 1) / MIN_MATCH)

    /* Uncompressed data in the sliding window */
    private var lookahead: UInt32 = 0
    private var block_start: Int64 = 0

    /* Current compression position (in sliding window) */
    private var strstart: UInt32 = 0
    private var match_start: Int64 = 0
    private var match_length: UInt32 = MIN_MATCH - 1
    private var prev_start: UInt32 = 0
    private var prev_length: UInt32 = MIN_MATCH - 1
    private var match_available: Bool = false

    static let configuration_table: Array<(UInt32,UInt32,UInt32,UInt32,(Deflate, Int32) -> UInt32)> = [
        /*      good lazy nice chain */
        /* 0 */ (0,  0,   0,   0,    deflateStored),  /* store only */
        /* 1 */ (4,  4,   8,   4,    deflateFast), /* max speed, no lazy matches */
        /* 2 */ (4,  5,   16,  8,    deflateFast),
        /* 3 */ (4,  6,   32,  32,   deflateFast),
        /* 4 */ (4,  4,   16,  16,   deflateSlow),/* lazy matches */
        /* 5 */ (8,  16,  32,  32,   deflateSlow),
        /* 6 */ (8,  16,  128, 128,  deflateSlow),
        /* 7 */ (8,  32,  128, 256,  deflateSlow),
        /* 8 */ (32, 128, 258, 1024, deflateSlow),
        /* 9 */ (32, 258, 258, 4096, deflateSlow)/* max compression */
        ]

    /* Compression level 0 - 9 */
    private var level: Int64 = 6

    /* Number of forward search times in the longest match (following the prev chain) */
    private var max_chain_length: UInt32 = configuration_table[Int64(level)][3]

    /* The value is the same as max_chain_length. This parameter is used when level is less than 4. */
    private var max_insert_length: UInt32 = max_chain_length

    /* Maximum number of times that a lazy match moves backwards */
    private var max_lazy_match: UInt32 = configuration_table[Int64(level)][1]

    /*
     * Good matching length.
     * If the length is greater than or equal to this length, the current chain_length is reduced.
     */
    private var good_length: UInt32 = configuration_table[Int64(level)][0]

    /*
     * Very good match length.
     * If the length is greater than or equal to this length, the longest match ends.
     */
    private var nice_length: UInt32 = configuration_table[Int64(level)][2]

    /* Compression Policy */
    private var strategy: UInt32 = Z_DEFAULT_STRATEGY

    /* Huffman tree structures live in raw malloc'd memory (see allocRawTrees):
     * the tree-building hot path (downHeap/buildTree/genBitLength) and the
     * per-symbol emitters (tally funcs and compressBlock) touch them several
     * times per byte, and managed Array accesses there carry bounds checks
     * plus GC barriers that dominated closeEntry time. */
    private var dyn_ltree: CPointer<UInt16> = CPointer<UInt16>()
    private var dyn_dtree: CPointer<UInt16> = CPointer<UInt16>()
    private var bl_tree: CPointer<UInt16> = CPointer<UInt16>()

    private var l_desc: TreeDescription = TreeDescription(dyn_ltree, 0, static_l_desc)
    private var d_desc: TreeDescription = TreeDescription(dyn_dtree, 0, static_d_desc)
    private var bl_desc: TreeDescription = TreeDescription(bl_tree,  0, static_bl_desc)

    private var bl_count: CPointer<UInt16> = CPointer<UInt16>()

    /* Scratch buffer for genCodes (previously a fresh Array allocation on
     * every call). Entries 1..=MAX_BITS are written before being read on
     * every invocation, so reuse is safe. */
    private var next_code_buf: CPointer<UInt16> = CPointer<UInt16>()

    private var heap: CPointer<UInt32> = CPointer<UInt32>()
    private var heap_len: UInt32 = 0
    private var heap_max: Int64 = Int64(HEAP_SIZE)
    private var depth: CPointer<UInt8> = CPointer<UInt8>()

    /* Raw symbol buffer, indexed by the absolute sym_next exactly like the
     * previous Array alias of pending_buf (size 4 * lit_bufsize). Only
     * tallyDistance/tallyLiteral write it and compressBlock reads it, so the
     * three reads and writes per symbol lose their bounds checks. */
    private var sym_raw: CPointer<UInt8> = CPointer<UInt8>()
    private var sym_next: Int64 = lit_bufsize
    private var sym_end: Int64 = (lit_bufsize - 1) * 3 + lit_bufsize
    /* sym_end + lit_bufsize, precomputed once per block: the tally loops
     * compare sym_next against it on every input byte. */
    private var sym_flush_point: Int64 = (lit_bufsize - 1) * 3 + lit_bufsize + lit_bufsize

    private var opt_len: Int64 = 0
    private var static_len: Int64 = 0
    private var insert: UInt32 = 0

    private var bits_buf: UInt32 = 0
    private var bits_valid: UInt32 = 0
    private var high_water: UInt64 = 0

    private var max_dist: UInt32 = w_size - MIN_LOOKAHEAD

    private var stored_len: UInt32 = 0
    private var stored_state: UInt32 = 0

    var finished: Bool = false

    @Frozen
    public init() {}

    @Frozen
    public func deflateInit(level: Int64): Int32 {
        return this.deflateInit2(level, 15, DEF_MEM_LEVEL, Z_DEFAULT_STRATEGY)
    }

    @Frozen
    public func deflateInit(level: Int64, wbits: Int64): Int32 {
        return this.deflateInit2(level, wbits, DEF_MEM_LEVEL, Z_DEFAULT_STRATEGY)
    }

    /* Allocate the raw tree buffers (dyn trees, bl_count, genCodes scratch,
     * heap, depth). Frees any previous buffers first, so running deflateInit2
     * on an already-initialized stream does not leak. Returns Z_OK, or
     * Z_MEM_ERROR with every partially allocated buffer released. */
    private func allocRawTrees(): Int32 {
        freeRawTrees()
        let lt = unsafe { CPointer<UInt16>(malloc(UIntNative(2 * HEAP_SIZE) * 2)) }
        let dt = unsafe { CPointer<UInt16>(malloc(UIntNative(2 * (2 * D_CODES + 1)) * 2)) }
        let bl = unsafe { CPointer<UInt16>(malloc(UIntNative(2 * (2 * BL_CODES + 1)) * 2)) }
        let bc = unsafe { CPointer<UInt16>(malloc(UIntNative(MAX_BITS + 1) * 2)) }
        let nc = unsafe { CPointer<UInt16>(malloc(UIntNative(MAX_BITS + 1) * 2)) }
        let hp = unsafe { CPointer<UInt32>(malloc(UIntNative(HEAP_SIZE) * 4)) }
        let dp = unsafe { malloc(UIntNative(HEAP_SIZE)) }
        let sy = unsafe { malloc(UIntNative(4 * lit_bufsize)) }
        let pv = unsafe { CPointer<UInt16>(malloc(UIntNative(w_size) * 2)) }
        let hd = unsafe { CPointer<UInt16>(malloc(UIntNative(hash_size) * 2)) }
        if (lt.isNull() || dt.isNull() || bl.isNull() || bc.isNull() ||
            nc.isNull() || hp.isNull() || dp.isNull() || sy.isNull() ||
            pv.isNull() || hd.isNull()) {
            unsafe {
                if (!lt.isNull()) { free(CPointer<UInt8>(lt)) }
                if (!dt.isNull()) { free(CPointer<UInt8>(dt)) }
                if (!bl.isNull()) { free(CPointer<UInt8>(bl)) }
                if (!bc.isNull()) { free(CPointer<UInt8>(bc)) }
                if (!nc.isNull()) { free(CPointer<UInt8>(nc)) }
                if (!hp.isNull()) { free(CPointer<UInt8>(hp)) }
                if (!dp.isNull()) { free(dp) }
                if (!sy.isNull()) { free(sy) }
                if (!pv.isNull()) { free(CPointer<UInt8>(pv)) }
                if (!hd.isNull()) { free(CPointer<UInt8>(hd)) }
            }
            return Z_MEM_ERROR
        }
        unsafe {
            memset(CPointer<UInt8>(lt), 0, UIntNative(2 * HEAP_SIZE) * 2)
            memset(CPointer<UInt8>(dt), 0, UIntNative(2 * (2 * D_CODES + 1)) * 2)
            memset(CPointer<UInt8>(bl), 0, UIntNative(2 * (2 * BL_CODES + 1)) * 2)
            memset(CPointer<UInt8>(bc), 0, UIntNative(MAX_BITS + 1) * 2)
            memset(CPointer<UInt8>(nc), 0, UIntNative(MAX_BITS + 1) * 2)
            memset(CPointer<UInt8>(hp), 0, UIntNative(HEAP_SIZE) * 4)
            memset(dp, 0, UIntNative(HEAP_SIZE))
            memset(sy, 0, UIntNative(4 * lit_bufsize))
            memset(CPointer<UInt8>(pv), 0, UIntNative(w_size) * 2)
            memset(CPointer<UInt8>(hd), 0, UIntNative(hash_size) * 2)
        }
        this.dyn_ltree = lt
        this.dyn_dtree = dt
        this.bl_tree = bl
        this.bl_count = bc
        this.next_code_buf = nc
        this.heap = hp
        this.depth = dp
        this.sym_raw = sy
        this.prev = pv
        this.head = hd
        return Z_OK
    }

    /* Release the raw tree buffers. Pointers are nulled so a repeated call
     * (double deflateEnd) cannot double-free. */
    private func freeRawTrees(): Unit {
        unsafe {
            if (!dyn_ltree.isNull()) { free(CPointer<UInt8>(dyn_ltree)); dyn_ltree = CPointer<UInt16>() }
            if (!dyn_dtree.isNull()) { free(CPointer<UInt8>(dyn_dtree)); dyn_dtree = CPointer<UInt16>() }
            if (!bl_tree.isNull()) { free(CPointer<UInt8>(bl_tree)); bl_tree = CPointer<UInt16>() }
            if (!bl_count.isNull()) { free(CPointer<UInt8>(bl_count)); bl_count = CPointer<UInt16>() }
            if (!next_code_buf.isNull()) { free(CPointer<UInt8>(next_code_buf)); next_code_buf = CPointer<UInt16>() }
            if (!heap.isNull()) { free(CPointer<UInt8>(heap)); heap = CPointer<UInt32>() }
            if (!depth.isNull()) { free(depth); depth = CPointer<UInt8>() }
            if (!sym_raw.isNull()) { free(sym_raw); sym_raw = CPointer<UInt8>() }
            if (!prev.isNull()) { free(CPointer<UInt8>(prev)); prev = CPointer<UInt16>() }
            if (!head.isNull()) { free(CPointer<UInt8>(head)); head = CPointer<UInt16>() }
        }
    }

    @Frozen
    public func deflateInit2(lev: Int64, wbits: Int64, memLevel: UInt32, strategy: UInt32): Int32 {
        var level = lev
        var wrap = 1
        if (level == Z_DEFAULT_COMPRESSION) {
            level = 6
        }
        var windowBits = wbits
        if (windowBits < 0) { /* suppress zlib wrapper */
            wrap = 0
            if (windowBits < -15) {
                return Z_STREAM_ERROR
            }
            windowBits = -windowBits;
        } else if (windowBits > 15) { /* write gzip wrapper instead */
            wrap = 2
            windowBits -= 16;
        }
        if (memLevel < 1 || memLevel > MAX_MEM_LEVEL ||
            windowBits < 8 || windowBits > 15 || level < 0 || level > 9 ||
            strategy > Z_FIXED || (windowBits == 8 && wrap != 1)) {
            return Z_STREAM_ERROR;
        }
        if(windowBits == 8) {
            windowBits = 9
        }
        this.status = INIT_STATE
        this.wrap = wrap
        // s->gzhead = Z_NULL;
        this.w_bits = windowBits
        this.w_size = 1 << windowBits
        this.w_mask = this.w_size - 1
        this.hash_bits = memLevel + 7
        this.hash_size = 1 << hash_bits
        this.hash_mask = hash_size - 1
        this.hash_shift = ((hash_bits + MIN_MATCH - 1) / MIN_MATCH)
        this.window_size = w_size * 2
        try {
            this.window = Array<UInt8>(Int64(window_size), repeat: 0)
            this.high_water = 0
            this.lit_bufsize = 1 << (memLevel + 6)
            this.pending_buf = Array<UInt8>(this.lit_bufsize * 4, repeat: 0)
            this.pending_buf_size = this.lit_bufsize * 4
        } catch (e: Exception) {
            this.status = FINISH_STATE
            this.message = erroMsg(Z_MEM_ERROR)
            deflateEnd()
            return Z_MEM_ERROR
        }
        if (allocRawTrees() != Z_OK) {
            this.status = FINISH_STATE
            this.message = erroMsg(Z_MEM_ERROR)
            deflateEnd()
            return Z_MEM_ERROR
        }
        this.sym_end = (this.lit_bufsize - 1) * 3;
        this.level = Int64(level)
        this.strategy = UInt32(strategy)
        this.bl_desc = TreeDescription(bl_tree, 0, static_bl_desc)
        this.d_desc = TreeDescription(dyn_dtree, 0, static_d_desc)
        this.l_desc = TreeDescription(dyn_ltree, 0, static_l_desc)
        treeInit()
        return deflateReset()
    }

    @Frozen
    public func deflateReset(): Int32 {
        // Reject streams ended by deflateEnd (FREE_STATE): treeInit below
        // would otherwise memset the already-freed raw tree buffers.
        if (deflateStateCheck() != 0) {
            return Z_STREAM_ERROR
        }
        let ret = deflateResetKeep()
        if (ret != Z_OK) {
            return ret
        }
        // lm_init + _tr_init equivalents so a reused Deflate starts a fresh,
        // independent stream against the already-allocated window/hash/trees.
        // Without clearing the LZ77 match-finder state, stale strstart and
        // head[] entries would make the next stream emit references into the
        // PREVIOUS stream's window contents, corrupting the output.
        this.window_size = w_size * 2
        this.max_dist = w_size - MIN_LOOKAHEAD
        // Raw head table: bulk-clear instead of the per-element loop.
        unsafe {
            memset(CPointer<UInt8>(head), 0, UIntNative(hash_size) * 2)
        }
        this.ins_h = 0
        this.strstart = 0
        this.block_start = 0
        this.lookahead = 0
        this.insert = 0
        this.match_length = MIN_MATCH - 1
        this.prev_length = MIN_MATCH - 1
        this.match_available = false
        this.high_water = 0
        this.finished = false
        treeInit()
        return Z_OK
    }

    /**
     * Change compression level and strategy without re-allocating the window,
     * hash table, trees or pending buffer. Mirrors C zlib's deflateParams().
     * Call deflateReset() first when this is used between independent entries.
     */
    @Frozen
    public func setLevelStrategy(lev: Int64, strat: UInt32): Int32 {
        let lvl = if (lev == Z_DEFAULT_COMPRESSION) {
            Int64(6)
        } else if (lev < 0 || lev > 9) {
            return Z_STREAM_ERROR
        } else {
            lev
        }
        if (strat > Z_FIXED) {
            return Z_STREAM_ERROR
        }
        this.level = lvl
        this.strategy = strat
        return Z_OK
    }

    @Frozen
    func deflateResetKeep(): Int32 {
        this.total_in = 0
        this.total_out = 0
        this.data_type = 2  // Z_UNKNOWN
        this.pending = 0
        // this.pending_out = this.pending_buf
        if(this.wrap < 0) {
            this.wrap = -this.wrap
        }
        this.status = if (this.wrap == 2) {
            GZIP_STATE
        } else {
            INIT_STATE
        }
        this.adler = if (this.wrap == 2) {
            DEFAULT_CRC32
        } else {
            DEFAULT_ADLER32
        }
        this.last_flush = -2
        return Z_OK
    }

    @Frozen
    func hcrcUpdate(beg: Int64) {
        if (gzhead.hcrc != 0 && pending > beg) {
            adler = crc32(adler, pending_buf, beg, pending_start + pending - beg)
        }
    }

    /**
     * Compressing data.
     *
     * @param flush Compressing data
     * @return UInt32 Returns a value of the UInt32 type.
     *
     * @since 0.24.2
     */
    @Frozen
    public func deflate(flush: Int32): Int32 {
        if (deflateStateCheck() == 1 || flush > Z_BLOCK || flush < Z_NO_FLUSH) {
            return Z_STREAM_ERROR
        }
        if (avail_out == 0 ||
            (avail_in != 0 && next_in.size == 0) ||
            (status == FINISH_STATE && flush != Z_FINISH)) {
            message = erroMsg(Z_STREAM_ERROR)
            return Z_STREAM_ERROR
        }
        if (avail_out == 0) {
            message = erroMsg(Z_BUF_ERROR)
            return Z_BUF_ERROR
        }
        let old_flush: Int32 = last_flush
        last_flush = flush
        if (pending != 0) {
            flushPending()
            if (avail_out == 0) {
                last_flush = Z_UNKNOWN_FLUSH
                return Z_OK
            }
        }
        /*
         else if (strm->avail_in == 0 && RANK(flush) <= RANK(old_flush) &&
               flush != Z_FINISH) {
         */
        else if (avail_in == 0 && flush != Z_FINISH) {
            /* to do: Repeated useless Z_FINISH calls return Z_STREAM_END */
            message = erroMsg(Z_BUF_ERROR)
            return Z_BUF_ERROR
        }
        if (status == FINISH_STATE && avail_in != 0) {
            message = erroMsg(Z_BUF_ERROR)
            return Z_BUF_ERROR
        }
        if (status == INIT_STATE && this.wrap == 0) {
            status = BUSY_STATE
        }
        if (status == INIT_STATE) {
            var header: UInt32 = (method + UInt32((w_bits - 8) << 4)) << 8
            var level_flags: UInt32
            if (strategy >= Z_HUFFMAN_ONLY || level < 2) {
                level_flags = 0
            } else if (level < 6) {
                level_flags = 1
            } else if (level == 6) {
                level_flags = 2
            } else {
                level_flags = 3
            }
            header |= (level_flags << 6)
            if (strstart != 0) {
                header |= PRESET_DICT
            }
            header += 31 - (header % 31)
            putShortMSB(UInt16(header))
            if (strstart != 0) {
                putShortMSB(UInt16(adler >> 16))
                putShortMSB(UInt16(adler & 0xFFFF))
            }
            adler = DEFAULT_ADLER32
            status = BUSY_STATE
            flushPending()
            if (pending != 0) {
                last_flush = Z_UNKNOWN_FLUSH
                return Z_OK
            }
        }
        // start GZIP
        if (status == GZIP_STATE) {
            adler = DEFAULT_CRC32
            /* to do: Currently, the done flag is used. Then, check whether the done flag has other functions. */
            putByte(31)
            putByte(139)
            putByte(8)
            if (gzhead.done == 0) {
                putByte(0)
                putByte(0)
                putByte(0)
                putByte(0)
                putByte(0)
                let uu: UInt8= if (level == 9) {
                    2
                } else if (strategy >= Z_HUFFMAN_ONLY || level < 2) {
                    4
                } else {
                    0
                }
                putByte(uu)
                putByte(UInt8(OS_CODE))
                status = BUSY_STATE
                flushPending()
                if (pending != 0) {
                    last_flush = Z_UNKNOWN_FLUSH
                    return Z_OK
                }
            } else {
                putByte(if (gzhead.text != 0) { 1 } else { 0 } +
                        if (gzhead.hcrc != 0) { 2 } else { 0 } +
                        if (let Some(v) <- gzhead.extra) { 0 } else { 4 } +
                        if (let Some(v) <- gzhead.name) { 0 } else { 8 } +
                        if (let Some(v) <- gzhead.comment) { 0 } else { 16 })
                putByte(UInt8(gzhead.time & 0xFF))
                putByte(UInt8((gzhead.time >> 8) & 0xFF))
                putByte(UInt8((gzhead.time >> 16) & 0xFF))
                putByte(UInt8((gzhead.time >> 24) & 0xFF))
                putByte(if (level == 9) { 2 } else if (strategy != Z_FILTERED || level < 2) { 4 } else { 0 })
                putByte(UInt8(gzhead.os & 0xFF))
                if (let Some(gzhead_extra) <- gzhead.extra) {
                    putByte(UInt8(gzhead.extra_len & 0xFF))
                    putByte(UInt8((gzhead.extra_len >> 8) & 0xFF))
                }
                if (gzhead.hcrc != 0) {
                    adler = crc32(adler, pending_buf, pending_start, pending)
                }
                gzindex = 0
                status = EXTRA_STATE
            }
        }
        if (status == EXTRA_STATE) {
            if (let Some(gzhead_extra) <- gzhead.extra) {
                var beging: Int64 = pending_start + pending
                var left: Int64 = (gzhead_extra.size & 0xFFFF) - gzindex
                while (pending_start + pending + left > pending_buf_size) {
                    var copy: Int64 = pending_buf_size - pending
                    for (i in 0..copy) {
                        pending_buf[pending_start + pending] = gzhead_extra[gzindex]
                        gzindex++
                        pending++ // SEE
                    }
                    // if (gzhead.hcrc != 0 && pending_start + pending > beging) {
                    //     adler = crc32(adler, pending_buf, beging, pending_start + pending - beging)
                    // }
                    this.hcrcUpdate(beging)
                    flushPending()
                    if (pending != 0) {
                        last_flush = Z_UNKNOWN_FLUSH
                        return Z_OK
                    }
                    beging = 0
                    left -= copy
                }
                for (i in 0..left) {
                    pending_buf[pending_start + pending] = gzhead_extra[gzindex]
                    pending++
                    gzindex++
                }
                // if (gzhead.hcrc != 0 && pending > beging) {
                //     adler = crc32(adler, pending_buf, beging, pending_start + pending - beging)
                // }
                this.hcrcUpdate(beging)
                gzindex = 0
            }
            status = NAME_STATE
        }
        if (status == NAME_STATE) {
            var gzhead_name: Array<Byte> = NULL_ARR_UINT8
            if (let Some(v) <- gzhead.name) {
                gzhead_name = v
            }
            if (gzhead_name.size > 0) {
                var begin: Int64 = pending_start + pending
                var pos: Int64
                do {
                    pos = pending_start + pending
                    if (pos == pending_buf_size) {
                        // if (gzhead.hcrc != 0 && pos > begin) {
                        //     adler = crc32(adler, pending_buf, begin, pos - begin)
                        // }
                        this.hcrcUpdate(begin)
                        flushPending()
                        if (pending != 0) {
                            last_flush = Z_UNKNOWN_FLUSH
                            return Z_OK
                        }
                        begin = 0
                    }
                    putByte(gzhead_name[Int64(gzindex)])
                    gzindex++
                } while (gzindex < gzhead_name.size)
                // putByte(0)
                this.hcrcUpdate(begin)
                gzindex = 0
                // pos = pending_start + pending
                // if (gzhead.hcrc != 0 && pos > begin) {
                    // adler = crc32(adler, pending_buf, begin, pos - begin)
                // }
            }
            status = COMMENT_STATE
        }
        if (status == COMMENT_STATE) {
            var gzhead_comment: Array<Byte> = NULL_ARR_UINT8
            if (let Some(v) <- gzhead.comment) {
                gzhead_comment = v
            }
            if (gzhead_comment.size > 0) {
                var begin: Int64 = pending_start + pending
                var pos: Int64
                do {
                    pos = pending_start + pending
                    if (pos == pending_buf_size) {
                        // if (gzhead.hcrc != 0 && pos > begin) {
                        //     adler = crc32(adler, pending_buf, begin, pos - begin)
                        // }
                        this.hcrcUpdate(begin)
                        flushPending()
                        if (pending != 0) {
                            last_flush = Z_UNKNOWN_FLUSH
                            return Z_OK
                        }
                        begin = 0
                    }
                    putByte(gzhead_comment[Int64(gzindex)])
                    gzindex++
                } while (gzindex < gzhead_comment.size)
                this.hcrcUpdate(begin)
                // putByte(0)
                // gzindex = 0
                // pos = pending_start + pending
                // if (gzhead.hcrc != 0 && pos > begin) {
                //     adler = crc32(adler, pending_buf, begin, pos - begin)
                // }
            }
            status = HCRC_STATE
        }
        if (status == HCRC_STATE) {
            if (gzhead.hcrc != 0) {
                if (pending_start + pending + 2 > pending_buf_size) {
                    flushPending()
                    if (pending != 0) {
                        last_flush = Z_UNKNOWN_FLUSH
                        return Z_OK
                    }
                }
                putByte(UInt8(adler & 0xFF))
                putByte(UInt8((adler >> 8) & 0xFF))
                adler = DEFAULT_CRC32
            }
            status = BUSY_STATE
            flushPending()
            if (pending != 0) {
                last_flush = Z_UNKNOWN_FLUSH
                return Z_OK
            }
        }
        // end GZIP
        if (avail_in != 0 || lookahead != 0 || (flush != Z_NO_FLUSH && status != FINISH_STATE)) {
            var bstate: UInt32
            if (level == 0) {
                bstate = deflateStored(this, flush)
            } else if (strategy == Z_HUFFMAN_ONLY) {
                bstate = deflateHuffman(flush)
            } else if (strategy == Z_RLE) {
                bstate = deflateRLE(flush)
            } else {
                bstate = configuration_table[Int64(level)][4](this, flush)
            }

            if (bstate == FINISH_STARTED || bstate == FINISH_DONE) {
                status = FINISH_STATE
            }
            if (bstate == NEED_MORE || bstate == FINISH_STARTED) {
                if (avail_out == 0) {
                    last_flush = Z_UNKNOWN_FLUSH
                }
                return Z_OK
            }
            if (bstate == BLOCK_DONE) {
                if (flush == Z_PARTIAL_FLUSH) {
                    flushEmptyStaticBlock()
                } else if (flush != Z_BLOCK) {
                    storedBlock(0, 0, false)
                    if (flush == Z_FULL_FLUSH) {
                        unsafe {
                            memset(CPointer<UInt8>(head), 0, UIntNative(hash_size) * 2)
                        }
                        if (lookahead == 0) {
                            strstart = 0
                            block_start = 0
                            insert = 0
                        }
                    }
                }
                flushPending()
                if (avail_out == 0) {
                    last_flush = Z_UNKNOWN_FLUSH
                    return Z_OK
                }
            }
        }
        if (flush != Z_FINISH) {
            return Z_OK
        }
        if (this.wrap <= 0) {
            message = erroMsg(Z_STREAM_END)
            this.finished = true
            return Z_STREAM_END
        }
        match (wrap) {
            /* to do: wrap */
            case 0 =>
                this.finished = true
                return Z_STREAM_END
            case 2 =>
                putByte(UInt8(adler & 0xFF))
                putByte(UInt8((adler >> 8) & 0xFF))
                putByte(UInt8((adler >> 16) & 0xFF))
                putByte(UInt8((adler >> 24) & 0xFF))
                putByte(UInt8(total_in & 0xFF))
                putByte(UInt8((total_in >> 8) & 0xFF))
                putByte(UInt8((total_in >> 16) & 0xFF))
                putByte(UInt8((total_in >> 24) & 0xFF))
            case _ =>
                putShortMSB(UInt16(adler >> 16))
                putShortMSB(UInt16(adler & 0xFFFF))
        }
        flushPending()
        /* to do: wrap */
        if (this.wrap > 0) {
            this.wrap = -this.wrap
        }
        if (pending != 0) {
            return Z_OK
        }
        message = erroMsg(Z_STREAM_END)
        this.finished = true
        return Z_STREAM_END
    }

    /**
     * This command is invoked after the compression is complete to check the compression status.
     *
     * @return UInt32 Returns a value of the UInt32 type.
     *
     * @since 0.24.2
     */
    @Frozen
    public func deflateEnd(): Int32 {
        if (deflateStateCheck() != 0) {
            message = erroMsg(Z_STREAM_ERROR)
            return Z_STREAM_ERROR
        }
        if (status == BUSY_STATE) {
            message = erroMsg(Z_DATA_ERROR)
            return Z_DATA_ERROR
        }
        this.finished = true
        // Release the raw tree buffers (see allocRawTrees) and mark the
        // stream ended: FREE_STATE fails deflateStateCheck, so any later
        // deflate()/deflateReset() call returns Z_STREAM_ERROR instead of
        // dereferencing freed memory (C zlib semantics).
        freeRawTrees()
        this.status = FREE_STATE
        return Z_OK
    }

    func deflateStateCheck(): UInt32 {
        if (this.status != INIT_STATE &&
            this.status != GZIP_STATE &&
            this.status != EXTRA_STATE &&
            this.status != NAME_STATE &&
            this.status != COMMENT_STATE &&
            this.status != HCRC_STATE &&
            this.status != BUSY_STATE &&
            this.status != FINISH_STATE){
                return 1
        }
        return 0
    }

    /**
     * Calculate the maximum size of compressed data based on the source data size.
     *
     * @param sourceLen Source data size
     * @return Int64 Returns a value of the Int64 type.
     *
     * @since 0.24.2
     */
    @Frozen
    public func deflateBound(sourceLen: Int64): Int64 {
        var fixedlen = sourceLen + (sourceLen >> 3) + (sourceLen >> 8) + (sourceLen >> 9) + 4
        var storelen = sourceLen + (sourceLen >> 5) + (sourceLen >> 7) + (sourceLen >> 11) + 7
        if (deflateStateCheck() != 0) {
            return if(fixedlen > storelen) {
                fixedlen
            } else {
                storelen
            } + 6
        }
        // var complen: Int64 = sourceLen + ((sourceLen + 7) >> 3) + ((sourceLen + 63) >> 6) + 5
        var wraplen: Int64 = 0
        match (wrap) {
            case 0 => wraplen = 0
            case 1    => wraplen = 6 + if (strstart > 0) { 4 } else { 0 }
            case 2    =>
                wraplen = 18

                if (let Some(gzhead_extra) <- gzhead.extra) {
                    wraplen += 2 + Int64(gzhead.extra_len)
                }
                if (let Some(gzhead_name) <- gzhead.name) {
                    wraplen += gzhead_name.size
                }
                if (let Some(gzhead_comment) <- gzhead.comment) {
                    wraplen += gzhead_comment.size
                }

                if (gzhead.hcrc != 0) {
                    wraplen += 2
                }
            case _ => wraplen = 6
        }
        if (w_bits != 15 || hash_bits != 8 + 7) {
            return if (w_bits <= Int64(hash_bits) && level != 0) {
                fixedlen
            } else {
                storelen
            } + wraplen
        }
        return sourceLen + (sourceLen >> 12) + (sourceLen >> 14) + (sourceLen >> 25) + 13 - 6 + wraplen
    }

    /**
     * After initialization is complete and before compression starts, call this function to set the dictionary.
     * The zlib file format supports the dictionary.
     *
     * @param dict Set dictionary data
     * @return UInt32 Returns a value of the UInt32 type.
     *
     * @since 0.24.2
     */
    @Frozen
    public func setDictionary(dict: Array<UInt8>): Int32 {
        if (status < INIT_STATE || status > FINISH_STATE || dict.size == 0) {
            return Z_STREAM_ERROR
        }
        var wrap: Int64 = this.wrap
        match (wrap) {
            case 2 =>
                return Z_STREAM_ERROR
            case 1 =>
                if (status != INIT_STATE || lookahead > 0) {
                    return Z_STREAM_ERROR
                }
                adler = adler32(adler, dict, 0, dict.size)
            case 0 =>
                if (lookahead > 0) {
                    return Z_STREAM_ERROR
                }
            case _ => ()
        }
        this.wrap = 0
        var start: Int64 = 0
        if (dict.size >= Int64(w_size)) {
            if (wrap == 0) {
                unsafe {
                    memset(CPointer<UInt8>(head), 0, UIntNative(hash_size) * 2)
                }
                strstart = 0
                block_start = 0
                insert = 0
            }
            start = dict.size - Int64(w_size)
        }

        var avail: Int64 = avail_in
        var posin: Int64 = pos_in
        var next: Array<UInt8> = next_in
        avail_in = dict.size - start
        pos_in = start
        next_in = dict
        fillWindow()
        var str: UInt32
        var n: UInt32
        while (lookahead >= MIN_MATCH) {
            str = strstart
            n = lookahead - (MIN_MATCH - 1)
            do {
                updateHash(ins_h, window[Int64(str + MIN_MATCH - 1)])
                unsafe {
                    prev.write(Int64(str & w_mask), head.read(Int64(ins_h)))
                    head.write(Int64(ins_h), UInt16(str))
                }
                str++
                n--
            } while (n > 0)
            strstart = str
            lookahead = MIN_MATCH - 1
            fillWindow()
        }
        strstart += lookahead
        block_start = Int64(strstart)
        insert = lookahead
        lookahead = 0
        match_length = MIN_MATCH - 1
        prev_length = MIN_MATCH - 1
        match_available = false
        next_in = next
        avail_in = avail
        pos_in = posin
        this.wrap = wrap
        return Z_OK
    }

    /**
     * This command is used to set the header information in the gzip format when the compressed file is in the gzip format.
     *
     * @param gzhead Header information in gzip format
     * @return UInt32 Returns a value of the UInt32 type.
     *
     * @since 0.24.2
     */
    @Frozen
    public func deflateSetHeader(gzhead: GZIPHeader): Int32 {
        if (deflateStateCheck() != 0 || this.wrap != 2) {
            return Z_STREAM_ERROR
        }
        this.gzhead = gzhead
        return Z_OK
    }

    @Frozen
    private func putByte(data: UInt8): Unit {
        pending_buf[Int64(pending_start + pending)] = data
        pending++
    }

    @Frozen
    private func putShortMSB(data: UInt16): Unit {
        putByte(UInt8(data >> 8))
        putByte(UInt8(data & 0xFF))
    }

    @Frozen
    private func putShort(data: UInt16): Unit {
        putByte(UInt8(data & 0xFF))
        putByte(UInt8(data >> 8))
    }

    @Frozen
    private func sendBits(value: UInt32, length: UInt32): Unit {
        // 32-bit accumulator: emit whole bytes whenever at least 8 bits are
        // pending. Produces the identical byte stream as the old 16-bit
        // version (LSB-first packing) with half the flush cycles.
        while (bits_valid + length > 32) {
            putByte(UInt8(bits_buf & 0xFF))
            bits_buf >>= 8
            bits_valid -= 8
        }
        bits_buf |= value << bits_valid
        bits_valid += length
    }

    @Frozen
    private func flushPending(): Unit {
        bitsFlush()
        var len: Int64 = pending
        if (len > Int64(avail_out)) {
            len = avail_out
        }
        if (len == 0) {
            return
        }
        pending_buf.copyTo(next_out, pending_start, pos_out, len)
        pos_out += len
        pending_start += len
        avail_out -= len
        total_out += len
        pending -= Int64(len)
        if (pending == 0) {
            pending_start = 0
        }
    }

    @Frozen
    private func tallyDistance(distance: UInt32, length: UInt32): Bool {
        var dist: UInt32 = distance
        unsafe {
            let sr = sym_raw
            sr.write(sym_next, UInt8(dist & 0xFF))
            sym_next++
            sr.write(sym_next, UInt8((dist >> 8) & 0xFF))
            sym_next++
            sr.write(sym_next, UInt8(length & 0xFF))
            sym_next++
            dist--
            let lIdx: Int64 = 2 * (Int64(length_code_raw.read(Int64(length))) + Int64(LITERALS) + 1)
            dyn_ltree.write(lIdx, dyn_ltree.read(lIdx) + 1)
            let dIdx: Int64 = if (dist < 256) {
                2 * Int64(dist_code_raw.read(Int64(dist)))
            } else {
                2 * Int64(dist_code_raw.read(256 + Int64(dist >> 7)))
            }
            dyn_dtree.write(dIdx, dyn_dtree.read(dIdx) + 1)
        }
        return sym_next == sym_flush_point
    }

    @Frozen
    private func tallyLiteral(c: UInt8): Bool {
        unsafe {
            let sr = sym_raw
            sr.write(sym_next, 0)
            sym_next++
            sr.write(sym_next, 0)
            sym_next++
            sr.write(sym_next, c)
            sym_next++
            let idx: Int64 = 2 * Int64(c)
            dyn_ltree.write(idx, dyn_ltree.read(idx) + 1)
        }
        return sym_next == sym_flush_point
    }

    // configuration_table
    @Frozen
    private static func deflateStored(_: Deflate, _: Int32): UInt32 {
        return FINISH_DONE
    }

    @Frozen
    private func deflateHuffman(flush: Int32): UInt32 {
        var bflush: Bool
        while (true) {
            if (lookahead == 0) {
                fillWindow()
                if (lookahead == 0) {
                    if (flush == Z_NO_FLUSH) {
                        return NEED_MORE
                    }
                    break
                }
            }
            match_length = 0
            bflush = tallyLiteral(window[Int64(strstart)])
            lookahead--
            strstart++
            if (bflush) {
                flushBlock(block_start, Int64(strstart) - block_start, false)
                block_start = Int64(strstart)
                flushPending()
                if (avail_out == 0) {
                    return NEED_MORE
                }
            }
        }
        insert = 0
        if (flush == Z_FINISH) {
            flushBlock(block_start, Int64(strstart) - block_start, true)
            block_start = Int64(strstart)
            flushPending()
            if (avail_out == 0) {
                return FINISH_STARTED
            }
            return FINISH_DONE
        }
        if (sym_next == sym_end) {
            flushBlock(block_start, Int64(strstart) - block_start, false)
            block_start = Int64(strstart)
            flushPending()
            if (avail_out == 0) {
                return NEED_MORE
            }
            return BLOCK_DONE
        }
        return NEED_MORE
    }

    @Frozen
    private func deflateRLE(flush: Int32): UInt32 {
        var bflush: Bool
        var prev: UInt8
        var scanPos: Int64
        var scanEnd: Int64
        while (true) {
            if (lookahead <= MAX_MATCH) {
                fillWindow()
                if (lookahead <= MAX_MATCH && flush == Z_NO_FLUSH) {
                    return NEED_MORE
                }
                if (lookahead == 0) {
                    break
                }
            }
            match_length = 0
            if (lookahead >= MIN_MATCH && strstart > 0) {
                scanPos = Int64(strstart) - 1
                prev = window[Int64(scanPos)]
                if (lookahead > MAX_MATCH) {
                    scanEnd = Int64(strstart + MAX_MATCH)
                } else {
                    scanEnd = Int64(strstart + lookahead)
                }
                while (scanPos < scanEnd) {
                    if (prev != window[scanPos]) {
                        break
                    }
                    scanPos++
                }
                match_length = UInt32(scanPos) - strstart
            }
            if (match_length >= MIN_MATCH) {
                bflush = tallyDistance(1, match_length - MIN_MATCH)
                lookahead -= match_length
                strstart += match_length
                match_length = 0
            } else {
                bflush = tallyLiteral(window[Int64(strstart)])
                lookahead--
                strstart++
            }
            if (bflush) {
                flushBlock(block_start, Int64(strstart) - block_start, false)
                block_start = Int64(strstart)
                flushPending()
                if (avail_out == 0) {
                    return NEED_MORE
                }
            }
        }
        insert = 0
        if (flush == Z_FINISH) {
            flushBlock(block_start, Int64(strstart) - block_start, true)
            block_start = Int64(strstart)
            flushPending()
            if (avail_out == 0) {
                return FINISH_STARTED
            }
            return FINISH_DONE
        }
        if (sym_next == sym_end) {
            flushBlock(block_start, Int64(strstart) - block_start, false)
            block_start = Int64(strstart)
            flushPending()
            if (avail_out == 0) {
                return NEED_MORE
            }
            return BLOCK_DONE
        }
        return NEED_MORE
    }

    @Frozen
    private func deflateQuick(_: Int32): UInt32 {
        return FINISH_DONE
    }

    // configuration_table
    @Frozen
    private static func deflateFast(that: Deflate, flush: Int32): UInt32 {
        // Cache immutable-in-call references: the window is only reallocated
        // by deflateInit2 (never during deflate) and fillWindow slides its
        // contents in place, so the array identity is stable here.
        let win = that.window
        let headTable = that.head
        let prevChain = that.prev
        let hashShift = that.hash_shift
        let hashMask16 = UInt16(that.hash_mask)
        // ins_h in a register across the loop (see deflateSlow for the sync
        // discipline: field written back around fillWindow and at exits).
        var insH = that.ins_h
        var hash_head: UInt32 = 0
        var bflush: Bool
        while (true) {
            if (that.lookahead < MIN_LOOKAHEAD) {
                that.ins_h = insH
                that.fillWindow()
                insH = that.ins_h
                if (that.lookahead < MIN_LOOKAHEAD && flush == Z_NO_FLUSH) {
                    return NEED_MORE
                }
                if (that.lookahead == 0) {
                    break
                }
            }
            hash_head = 0
            if (that.lookahead >= MIN_MATCH) {
                // Inline of insertString.
                insH = ((insH << hashShift) ^ UInt16(win[Int64(that.strstart) + 2])) & hashMask16
                unsafe {
                    hash_head = UInt32(headTable.read(Int64(insH)))
                    prevChain.write(Int64(that.strstart & that.w_mask), UInt16(hash_head))
                    headTable.write(Int64(insH), UInt16(that.strstart))
                }
            }
            if (hash_head != 0 && (that.strstart - hash_head) <= that.max_dist) {
                that.match_length = that.longestMatch(hash_head)
            }
            if (that.match_length >= MIN_MATCH) {
                bflush = that.tallyDistance(UInt32(Int64(that.strstart) - that.match_start), that.match_length - MIN_MATCH)
                that.lookahead -= that.match_length
                if (that.match_length <= that.max_insert_length && that.lookahead >= MIN_MATCH) {
                    that.match_length--
                    // Inline of insertString for each covered position: the
                    // hash chain insert runs once per matched byte, so the
                    // method call + repeated field loads are worth removing.
                    do {
                        that.strstart += 1
                        let p: Int64 = Int64(that.strstart)
                        insH = ((insH << hashShift) ^ UInt16(win[p + 2])) & hashMask16
                        unsafe {
                            prevChain.write(Int64(that.strstart & that.w_mask), headTable.read(Int64(insH)))
                            headTable.write(Int64(insH), UInt16(that.strstart))
                        }
                        that.match_length -= 1
                    } while (that.match_length != 0)
                    that.strstart++
                } else {
                    that.strstart += that.match_length
                    that.match_length = 0
                    insH = UInt16(win[Int64(that.strstart)])
                    insH = ((insH << hashShift) ^ UInt16(win[Int64(that.strstart) + 1])) & hashMask16
                }
            } else {
                bflush = that.tallyLiteral(win[Int64(that.strstart)])
                that.lookahead--
                that.strstart++
            }
            if (bflush) {
                that.flushBlock(that.block_start, Int64(that.strstart) - that.block_start, false)
                that.block_start = Int64(that.strstart)
                that.flushPending()
                if (that.avail_out == 0) {
                    that.ins_h = insH
                    return NEED_MORE
                }
            }
        }
        that.ins_h = insH
        that.insert = if (that.strstart < MIN_MATCH - 1) { that.strstart } else { MIN_MATCH - 1 }
        if (flush == Z_FINISH) {
            that.flushBlock(that.block_start, Int64(that.strstart) - that.block_start, true)
            that.block_start = Int64(that.strstart)
            that.flushPending()
            if (that.avail_out == 0) {
                return FINISH_STARTED
            }
            return FINISH_DONE
        }
        /* to do: Compress the block into one block only when it is full. Check whether Z_FIXED has a bug. */
        if (that.sym_next == that.sym_end) {
            that.flushBlock(that.block_start, Int64(that.strstart) - that.block_start, false)
            that.block_start = Int64(that.strstart)
            that.flushPending()
            if (that.avail_out == 0) {
                return NEED_MORE
            }
            return BLOCK_DONE
        }
        return NEED_MORE
    }

    @Frozen
    private func deflateMedium(_: UInt32): UInt32 {
        return FINISH_DONE
    }

    // configuration_table
    @Frozen
    private static func deflateSlow(that: Deflate, flush: Int32): UInt32 {
        // Window/chain arrays are stable during deflate (see deflateFast).
        let win = that.window
        let headTable = that.head
        let prevChain = that.prev
        let wMask = that.w_mask
        let hashShift = that.hash_shift
        let hashMask16 = UInt16(that.hash_mask)
        // ins_h lives in a register across the loop: insertString/updateHash
        // become inline expressions, so the hash state stops round-tripping
        // through the object field on every input position. The field is
        // written back at each fillWindow call (which mutates it) and at
        // every exit.
        var insH = that.ins_h
        var hash_head: UInt32 = 0
        var bflush: Bool = false
        while (true) {
            if (that.lookahead < MIN_LOOKAHEAD) {
                that.ins_h = insH
                that.fillWindow()
                insH = that.ins_h
                if (that.lookahead < MIN_LOOKAHEAD && flush == Z_NO_FLUSH) {
                    return NEED_MORE
                }
                if (that.lookahead == 0) {
                    break
                }
            }
            hash_head = 0
            if (that.lookahead >= MIN_MATCH) {
                // Inline of insertString: hash update + chain head read/write
                // with no method call and no ins_h field round-trip.
                insH = ((insH << hashShift) ^ UInt16(win[Int64(that.strstart) + 2])) & hashMask16
                unsafe {
                    hash_head = UInt32(headTable.read(Int64(insH)))
                    prevChain.write(Int64(that.strstart & wMask), UInt16(hash_head))
                    headTable.write(Int64(insH), UInt16(that.strstart))
                }
            }

            that.prev_length = that.match_length
            that.prev_start = if (that.match_start > 0) { UInt32(that.match_start) } else { 0 }
            that.match_length = MIN_MATCH - 1
            if (hash_head != 0 && that.prev_length < that.max_lazy_match && that.strstart - hash_head <= that.max_dist) {
                that.match_length = that.longestMatch(hash_head)
                /* to do: I don't know why. */
                if ((that.strategy == Z_FILTERED && that.match_length <= 5) ||
                    (that.match_length == MIN_MATCH && UInt32(Int64(that.strstart) - that.match_start) > TOO_FAR)) {
                    that.match_length = MIN_MATCH - 1
                }
            }
            if (that.prev_length >= MIN_MATCH && that.match_length <= that.prev_length) {
                var max_insert: UInt32 = that.strstart + that.lookahead - MIN_MATCH

                bflush = that.tallyDistance(that.strstart - 1 - that.prev_start, that.prev_length - MIN_MATCH)
                that.lookahead -= that.prev_length - 1
                that.prev_length -= 2
                do {
                    that.strstart++
                    if (that.strstart <= max_insert) {
                        insH = ((insH << hashShift) ^ UInt16(win[Int64(that.strstart) + 2])) & hashMask16
                        unsafe {
                            prevChain.write(Int64(that.strstart & wMask), headTable.read(Int64(insH)))
                            headTable.write(Int64(insH), UInt16(that.strstart))
                        }
                    }
                    that.prev_length--
                } while (that.prev_length != 0)
                that.match_available = false
                that.match_length = MIN_MATCH - 1
                that.strstart++
                if (bflush) {
                    that.flushBlock(that.block_start, Int64(that.strstart) - that.block_start, false)
                    that.block_start = Int64(that.strstart)
                    that.flushPending()
                    if (that.avail_out == 0) {
                        that.ins_h = insH
                        return NEED_MORE
                    }
                }
            } else if (that.match_available) {
                bflush = that.tallyLiteral(win[Int64(that.strstart) - 1])
                if (bflush) {
                    that.flushBlock(that.block_start, Int64(that.strstart) - that.block_start, false)
                    that.block_start = Int64(that.strstart)
                    that.flushPending()
                }
                that.strstart++
                that.lookahead--
                if (that.avail_out == 0) {
                    that.ins_h = insH
                    return NEED_MORE
                }
            } else {
                that.match_available = true
                that.strstart++
                that.lookahead--
            }
        }
        if (that.match_available) {
            bflush = that.tallyLiteral(win[Int64(that.strstart) - 1])
            that.match_available = false
        }
        that.ins_h = insH
        that.insert = if (that.strstart < MIN_MATCH - 1) { that.strstart } else { MIN_MATCH - 1 }
        if (flush == Z_FINISH) {
            that.flushBlock(that.block_start, Int64(that.strstart) - that.block_start, true)
            that.block_start = Int64(that.strstart)
            that.flushPending()
            if (that.avail_out == 0) {
                return FINISH_STARTED
            }
            return FINISH_DONE
        }
        if (that.sym_next == that.sym_end) {
            that.flushBlock(that.block_start, Int64(that.strstart) - that.block_start, false)
            that.block_start = Int64(that.strstart)
            that.flushPending()
            if (that.avail_out == 0) {
                return NEED_MORE
            }
            return BLOCK_DONE
        }
        return NEED_MORE
    }

    @Frozen
    private func fillWindow(): Unit {
        let win = window
        let headTable = head
        let prevChain = prev
        var n: UInt32
        var more: UInt32
        var offset: UInt32
        do {
            more = window_size - lookahead - strstart
            if (strstart >= window_size - MIN_LOOKAHEAD) {
                offset = w_size - more
                for (i in 0..Int64(offset)) {
                    win[i] = win[i + Int64(w_size)]
                }
                match_start -= Int64(w_size)
                strstart -= w_size
                block_start -= Int64(w_size)
                if (insert > strstart) {
                    insert = strstart
                }
                let off = UInt16(w_size)
                unsafe {
                    for (i in 0..Int64(hash_size)) {
                        let j = headTable.read(i)
                        headTable.write(i, if (j > off) { j - off } else { 0 })
                    }
                    for (i in 0..Int64(w_size)) {
                        let j = prevChain.read(i)
                        prevChain.write(i, if (j > off) { j - off } else { 0 })
                    }
                }
                more += w_size
            }
            if (avail_in == 0) {
                break
            }
            n = readBuf(win, strstart + lookahead, more)
            lookahead += n
            /* to do: */
            if (lookahead + insert >= MIN_MATCH) {
                var str: Int64 = Int64(strstart - insert)
                updateHash(UInt16(win[str]), win[str + 1])
                while (insert != 0) {
                    updateHash(ins_h, win[str + Int64(MIN_MATCH) - 1])
                    unsafe {
                        prevChain.write(str & Int64(w_mask), headTable.read(Int64(ins_h)))
                        headTable.write(Int64(ins_h), UInt16(str))
                    }
                    str++
                    insert--
                    if (lookahead + insert < MIN_MATCH) {
                        break
                    }
                }
            }
        } while (lookahead < MIN_LOOKAHEAD && avail_in != 0)
    }

    @Frozen
    private func updateHash(hash: UInt16, c: UInt8): Unit {
        ins_h = ((hash << hash_shift) ^ UInt16(c)) & UInt16(hash_mask)
    }

    @Frozen
    private func insertString(pos: UInt32): UInt32 {
        // Hot: called once per position. Cache the three tables locally.
        let win = window
        let headTable = head
        let prevChain = prev
        updateHash(ins_h, win[Int64(pos) + 2])
        unsafe {
            let prev_pos: UInt32 = UInt32(headTable.read(Int64(ins_h)))
            prevChain.write(Int64(pos & w_mask), UInt16(prev_pos))
            headTable.write(Int64(ins_h), UInt16(pos))
            return prev_pos
        }
    }

    @Frozen
    private func readBuf(buf: Array<UInt8>, start: UInt32, size: UInt32): UInt32 {
        var len: Int64 = avail_in
        if (len > Int64(size)) {
            len = Int64(size)
        }
        if (len == 0) {
            return 0
        }
        avail_in -= len
        // Bulk copy from the pending input into the window (one memmove-style
        // copy instead of a byte-at-a-time loop).
        next_in.copyTo(buf, pos_in, Int64(start), len)
        pos_in += len
        match (wrap) {
            case 2 => adler = crc32(adler, buf, Int64(start), len)
            case 1 => adler = adler32(adler, buf, Int64(start), len)
            case _ => ()
        }
        total_in += len
        return UInt32(len)
    }

    @Frozen
    private func longestMatch(curmatch: UInt32): UInt32 {
        // Hot loop: hoist the window/chain arrays into locals (avoids repeated
        // field loads) and do all index math in Int64 (avoids a UInt32->Int64
        // conversion on every window access). The candidate ordering and the
        // produced match length are identical to the previous version, so the
        // compressed output stays bit-for-bit the same.
        let win = window
        let prevChain = prev
        var cur_match: UInt32 = curmatch
        var chain_length: UInt32 = max_chain_length
        var best_len: UInt32 = prev_length
        var nice_len: UInt32 = nice_length
        let limit: UInt32 = if (strstart > max_dist) { strstart - max_dist } else { 0 }
        let max_pos: Int64 = Int64(strstart) + if (lookahead >= MAX_MATCH) { Int64(MAX_MATCH) } else { Int64(lookahead) }
        let scan0: Int64 = Int64(strstart)
        if (prev_length >= good_length) {
            chain_length >>= 2
        }
        if (nice_len > lookahead) {
            nice_len = lookahead
        }
        do {
            let match_pos: Int64 = Int64(cur_match)
            let best: Int64 = Int64(best_len)
            // Quick reject: candidate must agree at the tail pair and the
            // head pair of the current best match.
            if (win[match_pos + best] != win[scan0 + best] ||
                win[match_pos + best - 1] != win[scan0 + best - 1] ||
                win[match_pos] != win[scan0] ||
                win[match_pos + 1] != win[scan0 + 1]) {
                unsafe {
                    cur_match = UInt32(prevChain.read(Int64(cur_match & w_mask)))
                }
                chain_length -= 1
                /* The break code is added to the language bug. To do: The code is deleted after this problem is solved. */
                if (cur_match > limit && chain_length != 0) {
                    continue
                }
                break
            }
            // Full compare from offset 2 (offsets 0 and 1 already verified).
            var sp: Int64 = scan0 + 2
            var mp: Int64 = match_pos + 2
            while (sp < max_pos) {
                if (win[mp] != win[sp]) {
                    break
                }
                sp += 1
                mp += 1
            }
            let len: UInt32 = UInt32(sp - scan0)
            if (len > best_len) {
                match_start = Int64(cur_match)
                best_len = len
                if (len >= nice_len) {
                    break
                }
            }
            unsafe {
                cur_match = UInt32(prevChain.read(Int64(cur_match & w_mask)))
            }
            chain_length -= 1
        } while (cur_match > limit && chain_length != 0)
        if (best_len > lookahead) {
            return lookahead
        }
        return best_len
    }

    @Frozen
    private func treeInit(): Unit {
        initStaticTree()
        l_desc.dyn_tree = dyn_ltree
        l_desc.static_desc = static_l_desc
        d_desc.dyn_tree = dyn_dtree
        d_desc.static_desc = static_d_desc
        bl_desc.dyn_tree = bl_tree
        bl_desc.static_desc = static_bl_desc
        bits_buf = 0
        bits_valid = 0
        initBlock()
    }

    /* to do */
    @Frozen
    private func initStaticTree() {}

    @Frozen
    private func initBlock(): Unit {
        // Zero the whole dynamic trees (freq and code halves) with memset
        // instead of the previous strided per-element loops. No code/length
        // slot is read between initBlock and its rebuild by
        // buildTree/genBitLength/genCodes inside the next flushBlock, so the
        // extra zeros are unobservable; the byte stream is unchanged.
        unsafe {
            memset(CPointer<UInt8>(dyn_ltree), 0, UIntNative(2 * HEAP_SIZE) * 2)
            memset(CPointer<UInt8>(dyn_dtree), 0, UIntNative(2 * (2 * D_CODES + 1)) * 2)
            memset(CPointer<UInt8>(bl_tree), 0, UIntNative(2 * (2 * BL_CODES + 1)) * 2)
            dyn_ltree.write(2 * Int64(END_BLOCK), 1)
        }
        opt_len = 0
        static_len = 0
        sym_next = lit_bufsize
        sym_flush_point = sym_end + lit_bufsize
    }

    @Frozen
    private func bitsReverse(code: UInt32, len: Int32): UInt32 {
        var result: UInt32 = 0
        var val: UInt32 = code
        var length: Int32 = len
        do {
            result |= val & 1
            val >>= 1
            result <<= 1
            length -= 1
        } while (length > 0)
        return result >> 1
    }

    @Frozen
    private func bitsFlush(): Unit {
        while (bits_valid >= 8) {
            putByte(UInt8(bits_buf & 0xFF))
            bits_buf >>= 8
            bits_valid -= 8
        }
    }

    @Frozen
    private func bitsFlushAlign(): Unit {
        // Zero-pad the pending bits to a byte boundary and flush everything.
        while (bits_valid > 0) {
            putByte(UInt8(bits_buf & 0xFF))
            bits_buf >>= 8
            bits_valid = if (bits_valid >= 8) { bits_valid - 8 } else { 0 }
        }
    }

    @Frozen
    private func flushBlock(start: Int64, stored_lenb: Int64, last: Bool): Unit {
        var opt_lenb: UInt32 = 0
        var static_lenb: UInt32 = 0
        var max_bindex: UInt32 = 0
        if (level > 0) {
            match (data_type) {
                case 0 => data_type = detectDataType()
                case _ => ()
            }
            buildTree(l_desc)
            buildTree(d_desc)
            max_bindex = buildBLTree()
            opt_lenb = UInt32((opt_len + 3 + 7) >> 3)
            static_lenb = UInt32((static_len + 3 + 7) >> 3)
            if (static_lenb <= opt_lenb) {
                opt_lenb = static_lenb
            }
        } else {
            static_lenb = UInt32(stored_lenb) + 5
            opt_lenb = static_lenb
        }
        var last_val: UInt32 = if (last) { 1 } else { 0 }
        if (stored_lenb + 4 <= Int64(opt_lenb) && start >= 0) {
            storedBlock(UInt32(start), UInt32(stored_lenb), last)
        } else if (strategy == Z_FIXED || static_lenb == opt_lenb) {
            sendBits((STATIC_TREES << 1) + last_val, 3)
            compressBlock(static_ltree_raw, static_dtree_raw)
        } else {
            sendBits((DYN_TREES << 1) + last_val, 3)
            sendAllTrees(l_desc.max_code + 1, d_desc.max_code + 1, max_bindex + 1)
            compressBlock(dyn_ltree, dyn_dtree)
        }
        initBlock()
        if (last) {
            bitsFlushAlign()
        }
    }

    @Frozen
    private func flushEmptyStaticBlock(): Unit {
        sendBits(STATIC_TREES << 1, 3)
        unsafe {
            sendBits(UInt32(static_ltree_raw.read(2 * Int64(END_BLOCK))), UInt32(static_ltree_raw.read(2 * Int64(END_BLOCK) + 1)))
        }
        bitsFlush()
    }

    @Frozen
    private func detectDataType(): Int32 {
        unsafe {
            var black_mask: UInt32 = 0xF3FFC07F
            for (i in 0..=31) {
                if ((black_mask & 1) != 0 && dyn_ltree.read(2 * i) != 0) {
                    return Z_BINARY
                }
            }
            if (dyn_ltree.read(2 * 9) != 0 || dyn_ltree.read(2 * 10) != 0 || dyn_ltree.read(2 * 13) != 0) {
                return Z_TEXT
            }
            for (i in 32..Int64(LITERALS)) {
                if (dyn_ltree.read(2 * i) != 0) {
                    return Z_TEXT
                }
            }
            return Z_BINARY
        }
    }

    @Frozen
    private func downHeap(tree: CPointer<UInt16>, pos: Int64): Unit {
        // Hot: this ran on managed arrays where every element access carried
        // a bounds check and a GC barrier, and the two-step child selection
        // re-read the same slots several times. The raw buffer drops the
        // checks; each node's freq/depth is now loaded exactly once per
        // comparison. The child selection and break predicates are
        // condition-for-condition identical to the previous version, so the
        // heap and the produced tree stay bit-for-bit the same.
        unsafe {
            let hp = heap
            let dp = depth
            var k: Int64 = pos
            let v: Int64 = Int64(hp.read(k))
            let heapLen: Int64 = Int64(heap_len)
            var j: Int64 = k << 1
            // v never moves during the sift, so its freq/depth are loop
            // invariants and are loaded once instead of per iteration.
            let vFreq: UInt16 = tree.read(2 * v)
            let vDepth: UInt8 = dp.read(v)
            while (j <= heapLen) {
                let c1: Int64 = Int64(hp.read(j))
                var child: Int64 = c1
                var freq: UInt16 = tree.read(2 * c1)
                var childDepth: UInt8 = dp.read(c1)
                // Slot the sift continues from: the left child's slot by
                // default, the right one when the right child wins the
                // selection (mirrors the original's j++ before k = j).
                var chosen: Int64 = j
                if (j < heapLen) {
                    let c2: Int64 = Int64(hp.read(j + 1))
                    let f2: UInt16 = tree.read(2 * c2)
                    let d2: UInt8 = dp.read(c2)
                    if (f2 < freq || (f2 == freq && d2 <= childDepth)) {
                        child = c2
                        freq = f2
                        childDepth = d2
                        chosen = j + 1
                    }
                }
                if (vFreq < freq || (vFreq == freq && vDepth <= childDepth)) {
                    break
                }
                hp.write(k, UInt32(child))
                k = chosen
                j = chosen << 1
            }
            hp.write(k, UInt32(v))
        }
    }

    @Frozen
    private func genBitLength(desc: TreeDescription): Unit {
        unsafe {
            let tree = desc.dyn_tree
            let max_code: Int64 = Int64(desc.max_code)
            let stree = desc.static_desc.static_tree
            let extra = desc.static_desc.extra_bits
            let base: Int64 = Int64(desc.static_desc.extra_base)
            let max_length: Int64 = Int64(desc.static_desc.max_length)
            let hp = heap
            let bc = bl_count
            for (i in 0..=Int64(MAX_BITS)) {
                bc.write(i, 0)
            }
            tree.write(2 * Int64(hp.read(heap_max)) + 1, 0)
            var n: Int64
            var m: Int64
            var bits: Int64
            var xbits: UInt32
            var overflow: Int32 = 0
            var freq: UInt16
            var start: Int64 = heap_max + 1
            for (i in start..Int64(HEAP_SIZE)) {
                n = Int64(hp.read(i))
                bits = Int64(tree.read(2 * Int64(tree.read(2 * n + 1)) + 1)) + 1
                if (bits > max_length) {
                    bits = max_length
                    overflow++
                }
                tree.write(2 * n + 1, UInt16(bits))

                if (n > max_code) {
                    continue
                }
                bc.write(bits, bc.read(bits) + 1)
                xbits = 0
                if (n >= base) {
                    xbits = UInt32(extra.read(n - base))
                }
                freq = tree.read(2 * n)
                opt_len += Int64(freq) * (bits + Int64(xbits))
                if (!stree.isNull()) {
                    static_len += Int64(freq) * (Int64(stree.read(2 * n + 1)) + Int64(xbits))
                }
            }
            if (overflow == 0) {
                return
            }
            do {
                bits = max_length - 1
                while (bc.read(bits) == 0) {
                    bits--
                }
                bc.write(bits, bc.read(bits) - 1)
                bc.write(bits + 1, bc.read(bits + 1) + 2)
                bc.write(max_length, bc.read(max_length) - 1)
                overflow -= 2
            } while (overflow > 0)
            var h: Int64 = Int64(HEAP_SIZE)
            bits = max_length
            while (bits != 0) {
                n = Int64(bc.read(bits))
                while (n != 0) {
                    h--
                    m = Int64(hp.read(h))
                    if (m > max_code) {
                        continue
                    }
                    if (tree.read(2 * m + 1) != UInt16(bits)) {
                        if (UInt32(bits) >= UInt32(tree.read(2 * m + 1))) {
                            opt_len += (bits - Int64(tree.read(2 * m + 1))) * Int64(tree.read(2 * m))
                        } else {
                            opt_len += (Int64(tree.read(2 * m + 1)) - bits) * Int64(tree.read(2 * m))
                        }
                        tree.write(2 * m + 1, UInt16(bits))
                    }
                    n--
                }
                bits--
            }
        }
    }

    @Frozen
    private func genCodes(tree: CPointer<UInt16>, max_code: UInt32, bl_count: CPointer<UInt16>): Unit {
        unsafe {
            var code: UInt32 = 0
            let max_bits: Int64 = Int64(MAX_BITS)
            // next_code_buf is a stream-lifetime scratch buffer (see
            // allocRawTrees) instead of a per-call Array allocation. All
            // entries 1..=max_bits are written here before being read, and
            // bl_count[0] is always zero when this runs, so the produced
            // codes are identical to the previous fresh-allocation version.
            let next_code = next_code_buf
            for (i in 1..=max_bits) {
                code = (code + UInt32(bl_count.read(i - 1))) << 1
                next_code.write(i, UInt16(code))
            }
            var len: UInt16
            for (i in 0..=Int64(max_code)) {
                len = tree.read(2 * i + 1)
                if (len == 0) {
                    continue
                }
                let nc: UInt16 = next_code.read(Int64(len))
                tree.write(2 * i, UInt16(bitsReverse(UInt32(nc), Int32(len))))
                next_code.write(Int64(len), nc + 1)
            }
        }
    }

    @Frozen
    private func buildTree(desc: TreeDescription): Unit {
        unsafe {
            let tree = desc.dyn_tree
            let stree = desc.static_desc.static_tree
            let hp = heap
            let dp = depth
            let element: Int64 = Int64(desc.static_desc.max_element)
            var max_code: Int32 = -1
            var node: Int64
            heap_len = 0
            heap_max = Int64(HEAP_SIZE)
            for (i in 0..element) {
                if (tree.read(2 * i) != 0) {
                    heap_len++
                    hp.write(Int64(heap_len), UInt32(i))
                    max_code = Int32(i)
                    dp.write(i, 0)
                } else {
                    tree.write(2 * i + 1, 0)
                }
            }
            while (heap_len < 2) {
                heap_len++
                if (max_code < 2) {
                    max_code++
                    hp.write(Int64(heap_len), UInt32(max_code))
                    node = Int64(max_code)
                } else {
                    hp.write(Int64(heap_len), 0)
                    node = 0
                }
                tree.write(2 * node, 1)
                dp.write(node, 0)
                opt_len--
                if (!stree.isNull()) {
                    static_len -= Int64(stree.read(2 * node + 1))
                }
            }
            desc.max_code = UInt32(max_code)
            for (i in Int64(heap_len/2)..=1:-1) {
                downHeap(tree, i)
            }
            node = element
            var top1: Int64
            var top2: Int64
            do {
                top1 = Int64(hp.read(SMALLEST))
                hp.write(SMALLEST, hp.read(Int64(heap_len)))
                heap_len--
                downHeap(tree, SMALLEST)
                top2 = Int64(hp.read(SMALLEST))
                heap_max--
                hp.write(heap_max, UInt32(top1))
                heap_max--
                hp.write(heap_max, UInt32(top2))
                tree.write(2 * node, tree.read(2 * top1) + tree.read(2 * top2))
                let d1: UInt8 = dp.read(top1)
                let d2: UInt8 = dp.read(top2)
                dp.write(node, UInt8(if (d1 >= d2) { d1 + 1 } else { d2 + 1 }))
                tree.write(2 * top1 + 1, UInt16(node))
                tree.write(2 * top2 + 1, UInt16(node))
                hp.write(SMALLEST, UInt32(node))
                node++
                downHeap(tree, SMALLEST)
            } while (heap_len >= 2)
            heap_max--
            hp.write(heap_max, hp.read(SMALLEST))
            genBitLength(desc)
            genCodes(tree, UInt32(max_code), bl_count)
        }
    }

    @Frozen
    private func scanTree(tree: CPointer<UInt16>, max_code: UInt32): Unit {
        unsafe {
            let bt = bl_tree
            var prevlen: Int32 = -1
            var curlen: Int32
            var nextlen: Int32 = Int32(tree.read(1))
            var count: Int32 = 0
            var max_count: Int32 = 7
            var min_count: Int32 = 4
            if (nextlen == 0) {
                max_count = 138
                min_count = 3
            }
            tree.write(2 * (Int64(max_code) + 1) + 1, UInt16(0xFFFF))
            for (n in 0..=Int64(max_code)) {
                curlen = nextlen
                nextlen = Int32(tree.read(2 * (n + 1) + 1))
                count++
                if (count < max_count && curlen == nextlen) {
                    continue
                } else if (count < min_count) {
                    bt.write(2 * Int64(curlen), bt.read(2 * Int64(curlen)) + UInt16(count))
                } else if (curlen != 0) {
                    if (curlen != prevlen) {
                        bt.write(2 * Int64(curlen), bt.read(2 * Int64(curlen)) + 1)
                    }
                    bt.write(2 * REP_3_6, bt.read(2 * REP_3_6) + 1)
                } else if (count <= 10) {
                    bt.write(2 * REPZ_3_10, bt.read(2 * REPZ_3_10) + 1)
                } else {
                    bt.write(2 * REPZ_11_138, bt.read(2 * REPZ_11_138) + 1)
                }
                count = 0
                prevlen = curlen
                if (nextlen == 0) {
                    max_count = 138
                    min_count = 3
                } else if (curlen == nextlen) {
                    max_count = 6
                    min_count = 3
                } else {
                    max_count = 7
                    min_count = 4
                }
            }
        }
    }

    @Frozen
    private func buildBLTree(): UInt32 {
        scanTree(dyn_ltree, l_desc.max_code)
        scanTree(dyn_dtree, d_desc.max_code)
        buildTree(bl_desc)
        var max_bindex: UInt32 = BL_CODES - 1
        unsafe {
            let bt = bl_tree
            while (max_bindex >= 3) {
                if (bt.read(2 * bl_order[Int64(max_bindex)] + 1) != 0) {
                    break
                }
                max_bindex--
            }
        }
        opt_len += Int64(3 * (max_bindex + 1) + 5 + 5 + 4)
        return max_bindex
    }

    @Frozen
    private func storedBlock(s: UInt32, l: UInt32, las: Bool): Unit {
        var start = Int64(s)
        var len = UInt16(l)
        var last_val: UInt32 = if (las) { 1 } else { 0 }
        sendBits((STORED_BLOCK << 1) + last_val, 3)
        bitsFlushAlign()
        putShort(len & 0xFFFF)
        putShort((!len) & 0xFFFF) // TODO put_short(s, (ush)~stored_len);
        if (len > 0) {
            for (i in 0..len) {
                pending_buf[Int64(pending_start + pending)] = window[start]
                pending++
                start++
            }
        }
    }

    @Frozen
    private func compressBlock(ltree: CPointer<UInt16>, dtree: CPointer<UInt16>): Unit {
        unsafe {
            var dist: UInt32
            var sx: Int64 = lit_bufsize
            // Raw symbol buffer and loop bounds hoisted to locals: sym_next
            // and lit_bufsize are stable across this call.
            let symBuf = sym_raw
            let symEnd: Int64 = sym_next
            let litSize: Int64 = lit_bufsize
            let lCode = length_code_raw
            let dCode = dist_code_raw
            var lc: Int64
            var code: Int64
            var extra: UInt32
            var index: Int64
            if (symEnd != litSize) {
                do {
                    dist = UInt32(symBuf.read(sx)) & 0xFF
                    sx++
                    dist += (UInt32(symBuf.read(sx)) & 0xFF) << 8
                    sx++
                    lc = Int64(symBuf.read(sx))
                    sx++
                    if (dist == 0) {
                        sendBits(UInt32(ltree.read(2 * lc)), UInt32(ltree.read(2 * lc + 1)))
                    } else {
                        code = Int64(lCode.read(lc))
                        index = code + Int64(LITERALS) + 1
                        sendBits(UInt32(ltree.read(2 * index)), UInt32(ltree.read(2 * index + 1)))
                        extra = UInt32(extra_lbits_raw.read(code))
                        if (extra != 0) {
                            lc -= Int64(base_length_raw.read(code))
                            sendBits(UInt32(lc), extra)
                        }
                        dist--
                        if (dist < 256) {
                            code = Int64(dCode.read(Int64(dist)))
                        } else {
                            code = Int64(dCode.read(256 + (Int64(dist) >> 7)))
                        }
                        sendBits(UInt32(dtree.read(2 * code)), UInt32(dtree.read(2 * code + 1)))
                        extra = UInt32(extra_dbits_raw.read(code))
                        if (extra != 0) {
                            dist -= base_dist_raw.read(code)
                            sendBits(dist, extra)
                        }
                    }
                } while (sx < symEnd)
            }
            sendBits(UInt32(ltree.read(2 * Int64(END_BLOCK))), UInt32(ltree.read(2 * Int64(END_BLOCK) + 1)))
        }
    }

    @Frozen
    private func sendTree(tree: CPointer<UInt16>, max_code: UInt32): Unit {
        unsafe {
            let bt = bl_tree
            var max_count: UInt32 = 7
            var min_count: UInt32 = 4
            var curlen: Int64
            var nextlen: Int64 = Int64(tree.read(1))
            var count: UInt32 = 0
            var prevlen: Int64 = -1
            if (nextlen == 0) {
                max_count = 138
                min_count = 3
            }
            for (n in 0..=Int64(max_code)) {
                curlen = nextlen
                nextlen = Int64(tree.read(2 * (n + 1) + 1))
                count++
                if (count < max_count && curlen == nextlen) {
                    continue
                } else if (count < min_count) {
                    do {
                        sendBits(UInt32(bt.read(2 * curlen)), UInt32(bt.read(2 * curlen + 1)))
                        count--
                    } while (count != 0)
                } else if (curlen != 0) {
                    if (curlen != prevlen) {
                        sendBits(UInt32(bt.read(2 * curlen)), UInt32(bt.read(2 * curlen + 1)))
                        count--
                    }
                    sendBits(UInt32(bt.read(2 * REP_3_6)), UInt32(bt.read(2 * REP_3_6 + 1)))
                    sendBits(count - 3, 2)
                } else if (count <= 10) {
                    sendBits(UInt32(bt.read(2 * REPZ_3_10)), UInt32(bt.read(2 * REPZ_3_10 + 1)))
                    sendBits(count - 3, 3)
                } else {
                    sendBits(UInt32(bt.read(2 * REPZ_11_138)), UInt32(bt.read(2 * REPZ_11_138 + 1)))
                    sendBits(count - 11, 7)
                }
                count = 0
                prevlen = curlen
                if (nextlen == 0) {
                    max_count = 138
                    min_count = 3
                } else if (curlen == nextlen) {
                    max_count = 6
                    min_count = 3
                } else {
                    max_count = 7
                    min_count = 4
                }
            }
        }
    }

    @Frozen
    private func sendAllTrees(lcodes: UInt32, dcodes: UInt32, blcodes: UInt32): Unit {
        sendBits(lcodes - 257, 5)
        sendBits(dcodes - 1, 5)
        sendBits(blcodes - 4, 4)
        unsafe {
            let bt = bl_tree
            for (i in 0..Int64(blcodes)) {
                sendBits(UInt32(bt.read(2 * bl_order[i] + 1)), 3)
            }
        }
        sendTree(dyn_ltree, lcodes - 1)
        sendTree(dyn_dtree, dcodes - 1)
    }
}
