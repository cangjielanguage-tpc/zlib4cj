import { requireCJLib } from 'libark_interop_loader.so'
import { CustomLib } from "./zlib4cj_ark";
import { CompressStream, DecompressStream, FastCompress, FastDecompress } from "./ZlibStreamArk";

const global_cjLib = requireCJLib("libzlib4cj.zlib4cjArkts.so") as CustomLib


export namespace zlib4cj {

    export enum constants {
        // StrategyValues
        Z_FILTERED = 1,
        Z_HUFFMAN_ONLY = 2,
        Z_RLE = 3,
        Z_FIXED = 4,
        Z_DEFAULT_STRATEGY = 0,
        // ReturnCodes
        Z_OK = 0,
        Z_STREAM_END = 1,
        Z_NEED_DICT = 2,
        Z_ERRNO = -1,
        Z_STREAM_ERROR = -2,
        Z_DATA_ERROR = -3,
        Z_BUF_ERROR = -5,
    }

    /**
     * DEFLATE_RAW  The same as deflate, but creates raw data, without wrapper (header and adler32 crc).
     * DEFLATE      Compress data with deflate algorithm and options.
     * GZIP         The same as deflate, but create gzip wrapper instead of deflate one.
     */
    export enum WrapType {
        DEFLATE_RAW = 0,
        DEFLATE = 1,
        GZIP = 2
    }

    export type StrategyValues =
        | constants.Z_FILTERED
        | constants.Z_HUFFMAN_ONLY
        | constants.Z_RLE
        | constants.Z_FIXED
        | constants.Z_DEFAULT_STRATEGY;

    export type ReturnCodes =
        | constants.Z_OK
        | constants.Z_STREAM_END
        | constants.Z_NEED_DICT
        | constants.Z_ERRNO
        | constants.Z_STREAM_ERROR
        | constants.Z_DATA_ERROR
        | constants.Z_BUF_ERROR
        | constants.Z_DEFAULT_STRATEGY;



    export type LevelType = -1 | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | undefined;

    export interface DeflateFunctionOptions {
        /**
         * The level of compression to use, ranging from 0-9.
         *
         * 0 will store the data without compression. This feature is temporarily not supported
         * 1 is fastest but compresses the worst, 9 is slowest but compresses the best.
         * The default level is 6.
         *
         * Typically, binary data benefits much more from higher values than text data.
         * In both cases, higher values usually take disproportionately longer than the reduction in final size that results.
         *
         * For example, a 1 MB text file could:
         * - become 1.01 MB with level 0 in 1ms
         * - become 400 kB with level 1 in 10ms
         * - become 320 kB with level 9 in 100ms
         */
        level?: LevelType;

        /**
         * The memory level to use, ranging from 0-9. Increasing this increases speed and compression ratio at the cost of memory.
         *
         * Note that this is exponential: while level 0 uses 4 kB, level 4 uses 64 kB, level 8 uses 1 MB
         * It is recommended not to lower the value below 4, since that tends to hurt performance.
         * In addition, values above 8 tend to help very little on most data and can even hurt performance.
         *
         * The default value is automatically determined based on the size of the input data.
         */
        memLevel?: number | undefined;

        /**
         * favor or force Huffman coding, ranging from 0-4.
         * #define Z_FILTERED            1
         * #define Z_HUFFMAN_ONLY        2
         * #define Z_RLE                 3
         * #define Z_FIXED               4
         * #define Z_DEFAULT_STRATEGY    0
         *
         */
        strategy?: StrategyValues | undefined;

        /**
         * Internal cache size, default 1024
         */
        bufferSize?: number | undefined;

        /**
         * A buffer containing common byte sequences in the input data that can be used to significantly improve compression ratios.
         *
         * Dictionaries should be 32kB or smaller and include strings or byte sequences likely to appear in the input.
         * The decompressor must supply the same dictionary as the compressor to extract the original data.
         *
         * Dictionaries only improve aggregate compression ratio when reused across multiple small inputs. They should typically not be used otherwise.
         *
         * Avoid using dictionaries with GZIP and ZIP to maximize software compatibility.
         */
        dictionary?: Uint8Array | undefined;
    }


    export interface InflateFunctionOptions {

        /**
         * A buffer containing common byte sequences in the input data that can be used to significantly improve compression ratios.
         *
         * Dictionaries should be 32kB or smaller and include strings or byte sequences likely to appear in the input.
         * The decompressor must supply the same dictionary as the compressor to extract the original data.
         *
         * Dictionaries only improve aggregate compression ratio when reused across multiple small inputs. They should typically not be used otherwise.
         *
         * Avoid using dictionaries with GZIP and ZIP to maximize software compatibility.
         */
        dictionary?: Uint8Array | undefined;
    }

    /**
     * Compress data with deflate algorithm and options.
     */
    export function deflate(data: Uint8Array, opt?: DeflateFunctionOptions): Uint8Array {
        if (data.byteLength == 0) {
            return data
        }
        let wrap = 1
        let compress: FastCompress
        if (opt == undefined) {
            compress = new FastCompress(new global_cjLib.FastCompressArkts(255, 255, 255, 1024, wrap));
        } else {
            compress = new FastCompress(new global_cjLib.FastCompressArkts(opt.level ?? 255, opt.memLevel ?? 255,
                opt.strategy ?? 255, opt.bufferSize ?? 1024, wrap));
            if (opt.dictionary != undefined) {
                compress.setDict(opt.dictionary)
            }
        }
        compress.push(data)
        compress.finish()
        return compress.result;
    }

    /**
     * asynchronous method, Compress data with deflate algorithm and options.
     */
    export async function deflateAsync(data: Uint8Array, opt?: DeflateFunctionOptions): Promise<Uint8Array> {
        return new Promise((resolve) => {
            resolve(deflate(data, opt));
        });
    }

    /**
     * The same as deflate, but creates raw data, without wrapper (header and adler32 crc).
     */
    export function deflateRaw(data: Uint8Array, opt?: DeflateFunctionOptions): Uint8Array {
        if (data.byteLength == 0) {
            return data
        }
        let wrap = 0
        let compress: FastCompress
        if (opt == undefined) {
            compress = new FastCompress(new global_cjLib.FastCompressArkts(255, 255, 255, 1024, wrap));
        } else {
            compress = new FastCompress(new global_cjLib.FastCompressArkts(opt.level ?? 255, opt.memLevel ?? 255,
                opt.strategy ?? 255, opt.bufferSize ?? 1024, wrap));
            if (opt.dictionary != undefined) {
                compress.setDict(opt.dictionary)
            }
        }
        compress.push(data)
        compress.finish()
        return compress.result;
    }

    /**
     * asynchronous method, The same as deflate, but creates raw data, without wrapper (header and adler32 crc).
     */
    export async function deflateRawAsync(data: Uint8Array, opt?: DeflateFunctionOptions): Promise<Uint8Array> {
        return new Promise((resolve) => {
            resolve(deflateRaw(data, opt));
        });
    }

    /**
     * The same as deflate, but create gzip wrapper instead of deflate one.
     */
    export function gzip(data: Uint8Array, opt?: DeflateFunctionOptions): Uint8Array {
        if (data.byteLength == 0) {
            return data
        }
        let wrap = 2
        let compress: FastCompress
        if (opt == undefined) {
            compress = new FastCompress(new global_cjLib.FastCompressArkts(255, 255, 255, 1024, wrap));
        } else {
            compress = new FastCompress(new global_cjLib.FastCompressArkts(opt.level ?? 255, opt.memLevel ?? 255,
                opt.strategy ?? 255, opt.bufferSize ?? 1024, wrap));
            if (opt.dictionary != undefined) {
                compress.setDict(opt.dictionary)
            }
        }
        compress.push(data)
        compress.finish()
        return compress.result;
    }

    /**
     * asynchronous method, The same as deflate, but create gzip wrapper instead of deflate one.
     */
    export async function gzipAsync(data: Uint8Array, opt?: DeflateFunctionOptions): Promise<Uint8Array> {
        return new Promise((resolve) => {
            resolve(gzip(data, opt));
        });
    }

    /**
     * Decompress data with inflate/ungzip and options. Autodetect format via wrapper header
     * by default. That's why we don't provide separate ungzip method.
     */
    export function inflate(data: Uint8Array, opt?: InflateFunctionOptions): Uint8Array {
        if (data.byteLength == 0) {
            return data
        }
        let decompress = new FastDecompress(new global_cjLib.FastAutoDeCompressArkts());
        if (opt != undefined && opt.dictionary != undefined) {
            decompress.setDictionary(opt.dictionary)
        }
        decompress.push(data)
        decompress.finish()
        return decompress.result;
    }

    /**
     * asynchronous method, Decompress data with inflate/ungzip and options. Autodetect format via wrapper header
     * by default. That's why we don't provide separate ungzip method.
     */
    export async function inflateAsync(data: Uint8Array, opt?: InflateFunctionOptions): Promise<Uint8Array> {
        return new Promise((resolve) => {
            resolve(inflate(data, opt));
        });
    }

    /**
     * The same as inflate, but creates raw data, without wrapper (header and adler32 crc).
     */
    export function inflateRaw(data: Uint8Array, opt?: InflateFunctionOptions): Uint8Array {
        if (data.byteLength == 0) {
            return data
        }
        let wrap = 0
        let decompress = new FastDecompress(new global_cjLib.FastDeCompressArkts(wrap));
        if (opt != undefined && opt.dictionary != undefined) {
            decompress.setDictionary(opt.dictionary)
        }
        decompress.push(data)
        decompress.finish()
        return decompress.result;
    }

    /**
     * asynchronous method, The same as inflate, but creates raw data, without wrapper (header and adler32 crc).
     */
    export async function inflateRawAsync(data: Uint8Array, opt?: InflateFunctionOptions): Promise<Uint8Array> {
        return new Promise((resolve) => {
            resolve(inflateRaw(data, opt));
        });
    }

    /**
     * Just shortcut to inflate, because it autodetects format by header.content. Done for convenience.
     */
    export function ungzip(data: Uint8Array, opt?: InflateFunctionOptions): Uint8Array {
        if (data.byteLength == 0) {
            return data
        }
        let wrap = 2
        let decompress = new FastDecompress(new global_cjLib.FastDeCompressArkts(wrap));
        if (opt != undefined && opt.dictionary != undefined) {
            decompress.setDictionary(opt.dictionary)
        }
        decompress.push(data)
        decompress.finish()
        return decompress.result;
    }

    /**
     * asynchronous method, Just shortcut to inflate, because it autodetects format by header.content. Done for convenience.
     */
    export async function ungzipAsync(data: Uint8Array, opt?: InflateFunctionOptions): Promise<Uint8Array> {
        return new Promise((resolve) => {
            resolve(ungzip(data, opt));
        });
    }

    export interface DeflateOptions {
        /**
         * The level of compression to use, ranging from 0-9.
         *
         * 0 will store the data without compression. This feature is temporarily not supported
         * 1 is fastest but compresses the worst, 9 is slowest but compresses the best.
         * The default level is 6.
         *
         * Typically, binary data benefits much more from higher values than text data.
         * In both cases, higher values usually take disproportionately longer than the reduction in final size that results.
         *
         * For example, a 1 MB text file could:
         * - become 1.01 MB with level 0 in 1ms
         * - become 400 kB with level 1 in 10ms
         * - become 320 kB with level 9 in 100ms
         */
        level?: LevelType

        /**
         * Which compression method should be used
         */
        type?: WrapType

        /**
         * Whether to use fast compression relative to time and a fast way to transfer data using files
         */
        fastType?: boolean

        /**
         * The memory level to use, ranging from 0-9. Increasing this increases speed and compression ratio at the cost of memory.
         *
         * Note that this is exponential: while level 0 uses 4 kB, level 4 uses 64 kB, level 8 uses 1 MB
         * It is recommended not to lower the value below 4, since that tends to hurt performance.
         * In addition, values above 8 tend to help very little on most data and can even hurt performance.
         *
         * The default value is automatically determined based on the size of the input data.
         */
        memLevel?: number | undefined;

        /**
         * favor or force Huffman coding, ranging from 0-4.
         * #define Z_FILTERED            1
         * #define Z_HUFFMAN_ONLY        2
         * #define Z_RLE                 3
         * #define Z_FIXED               4
         * #define Z_DEFAULT_STRATEGY    0
         *
         */
        strategy?: StrategyValues | undefined;

        /**
         * Internal cache size, default 1024
         */
        bufferSize?: number | undefined;

        /**
         * A buffer containing common byte sequences in the input data that can be used to significantly improve compression ratios.
         *
         * Dictionaries should be 32kB or smaller and include strings or byte sequences likely to appear in the input.
         * The decompressor must supply the same dictionary as the compressor to extract the original data.
         *
         * Dictionaries only improve aggregate compression ratio when reused across multiple small inputs. They should typically not be used otherwise.
         *
         * Avoid using dictionaries with GZIP and ZIP to maximize software compatibility.
         */
        dictionary?: Uint8Array | undefined;
    }

    export interface InflateOptions {
        /**
         * Which compression method should be used
         */
        type?: WrapType

        /**
         *
         Whether to use fast compression relative to time and a fast way to transfer data using files
         */
        fastType?: boolean

        /**
         * A buffer containing common byte sequences in the input data that can be used to significantly improve compression ratios.
         *
         * Dictionaries should be 32kB or smaller and include strings or byte sequences likely to appear in the input.
         * The decompressor must supply the same dictionary as the compressor to extract the original data.
         *
         * Dictionaries only improve aggregate compression ratio when reused across multiple small inputs. They should typically not be used otherwise.
         *
         * Avoid using dictionaries with GZIP and ZIP to maximize software compatibility.
         */
        dictionary?: Uint8Array | undefined;
    }

    /**
     * Compression class
     */
    export class Deflate {
        err: number
        msg: string
        result: Uint8Array
        total_size: number
        stream: FastCompress | CompressStream

        constructor(opt?: DeflateOptions) {
            this.err = 0
            this.total_size = 0
            this.msg = ''
            this.result = new Uint8Array
            if (opt == undefined) {
                this.stream = new FastCompress(new global_cjLib.FastCompressArkts(255, 255, 255, 1024, 0));
            } else {
                let type = opt.type == undefined ? 0 : opt.type
                let fastType = opt.fastType == undefined ? true : opt.fastType
                this.stream = fastType ?
                    new FastCompress(new global_cjLib.FastCompressArkts(opt.level ?? 255, opt.memLevel ?? 255,
                        opt.strategy ?? 255, opt.bufferSize ?? 1024, type)) :
                    new CompressStream(new global_cjLib.CompressStreamArkts(opt.level ?? 255, opt.memLevel ?? 255,
                        opt.strategy ?? 255, opt.bufferSize ?? 1024, type))
                if (opt.dictionary != undefined && type != 2) {
                    this.stream.setDictionary(opt.dictionary)
                }
            }
        }


        /**
         * Add compressed data, when mode is true, it represents the last compression action
         */
        public push(data: Uint8Array, mode?: boolean): boolean {
            this.total_size += data.byteLength
            if (this.total_size == 0) {
                return false
            }
            this.stream.push(data)
            if (mode != undefined && mode) {
                this.stream.finish()
                this.result = this.stream.result
            }
            if (this.stream instanceof CompressStream) {
                this.err = this.stream.err
            }
            return true
        }
    }

    /**
     * Decompression class, default decompression method using auto recognized format
     */
    export class Inflate {
        err: number
        total_size: number
        msg: string
        result: Uint8Array
        stream: DecompressStream | FastDecompress
        constructor(opt?: InflateOptions){
            this.err = 0
            this.total_size = 0
            this.msg = ''
            this.result = new Uint8Array
            if (opt == undefined) {
                this.stream = new FastDecompress(new global_cjLib.FastAutoDeCompressArkts());
            } else {
                let type = opt.type == undefined ? 0 : opt.type
                let fastType = opt.fastType == undefined ? true : opt.fastType
                this.stream = fastType ?
                    new FastDecompress(new global_cjLib.FastDeCompressArkts(type)) :
                    new DecompressStream(new global_cjLib.DecompressStreamArkts(type))
                if (opt.dictionary != undefined && type != 2) {
                    this.stream.setDictionary(opt.dictionary)
                }
            }
        }

        /**
         * Add decompressed data, when mode is true, it represents the last decompression action
         */
        public push(data: Uint8Array, mode?: boolean): boolean {
            this.total_size += data.byteLength
            if (this.total_size == 0) {
                return false
            }
            this.stream.push(data)
            if (mode != undefined && mode) {
                this.stream.finish()
                this.result = this.stream.result
            }
            if (this.stream instanceof DecompressStream) {
                this.err = this.stream.err
            }
            return true
        }

        /**
         * Get the remaining space size of the current buffer (in bytes), Suitable for not using wrappers (header and adler32 crc).
         */
        public getRemaining(): number {
            return this.stream.getRemaining()
        }
    }
}

