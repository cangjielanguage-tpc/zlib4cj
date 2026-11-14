// 将任务函数定义为独立的函数
import { PerformanceResults } from './TaskUtil'
import  "@ohos.util"
import { zlib4cj } from '@cangjie-tpc/zlib4cj';
import { fileIo as fs } from '@kit.CoreFileKit';
import { buffer, util } from '@kit.ArkTS';
import { GlobalContext } from '../entryability/GlobalContext';
import hilog from '@ohos.hilog';

interface CompressResult {
  results: PerformanceResults;
  compressedData: Uint8Array;
}

@Concurrent
export async function WriteCompressFile(context: Context, fileName: string, compressedData: Uint8Array): Promise<boolean> {
  // let  context = GlobalContext.getContext().getObject("context") as Context
  console.error("compressedData===" + compressedData.length / 1024)
  let data = context.filesDir
  if (fs.accessSync(data + '/' + fileName)) {
    console.error(`删除压缩文件名: ` + fileName);
    fs.unlinkSync(data + '/' + fileName)
  }
  let writer = fs.openSync(data + '/' + fileName, fs.OpenMode.READ_WRITE | fs.OpenMode.CREATE);
  console.error(`压缩文件名: ` + fileName);
  // console.error(`压缩文件数据: ` + compressedData);

  fs.writeSync(writer.fd, compressedData.buffer);// buffer.from(data.buffer).toString();
  fs.closeSync(writer);
  console.error("已完成");
  return true;
}

// "/data/storage/el2/base/files
@Concurrent
export async function CopyRawFilesTask(fileName: string, context: Context, context2: Context): Promise<boolean> {
  // let context: Context = GlobalContext.getContext().getObject("context") as Context
  let data = context.filesDir
  console.error("data + '/' + fileName==" + data + '/' + fileName)
  if (fs.accessSync(data + '/' + fileName)) {
    console.error(`读取文件名, 已存在: ` + fileName);
    return true
  }
  let writer = fs.openSync(data + '/' + fileName, fs.OpenMode.READ_WRITE | fs.OpenMode.CREATE);

  let result: string = ''
  console.error(`读取文件名: ` + fileName);
  try {
    const fileDescriptor = context2.resourceManager.getRawFdSync(fileName);
    console.log("文件大小：", fileDescriptor.length);
    let data : Uint8Array =  context2.resourceManager.getRawFileContentSync(fileName)
    result = buffer.from(data.buffer).toString();
  }catch (error) {
    console.error(`读取文件失败, error code: `);
  }

  fs.writeSync(writer.fd, result);
  fs.closeSync(writer);
  console.info("成功写入");
  return true
}

// @Concurrent
// export async


function readRawFile(fileName: string, context: Context): Uint8Array {
  return context.resourceManager.getRawFileContentSync(fileName)  // 建议使用这种方式

}

@Concurrent
export async function pakoDeflateTestTask(inputData: Uint8Array): Promise<CompressResult> {
  const results: PerformanceResults = {
    deflate: { time: 0, ratio: 0 },
    gzip: { time: 0, ratio: 0 },
    zlib: { time: 0 , ratio: 0 },
    inflate: { time: 0 },
    ungzip: { time: 0 },
    unzlib: { time: 0 }
  }

  // 测试 deflate
  const deflateStart = Date.now()
  const deflated = zlib4cj.deflateRaw(inputData, {level: 9})
  results.deflate.time = Date.now() - deflateStart
  results.deflate.ratio = (deflated.length / inputData.length) * 100

  return {
    results,
    compressedData: deflated
  }
}

@Concurrent
export async function pakoInflateTestTask(inputData: Uint8Array): Promise<PerformanceResults> {
  const results: PerformanceResults = {
    deflate: { time: 0, ratio: 0 },
    gzip: { time: 0, ratio: 0 },
    zlib: { time: 0 , ratio: 0 },
    inflate: { time: 0 },
    ungzip: { time: 0 },
    unzlib: { time: 0 }
  }

  // 测试 inflateRaw
  const inflateRawStart = Date.now()
  zlib4cj.inflateRaw(inputData)
  results.inflate.time = Date.now() - inflateRawStart

  return results
}

export function WriteRawFilesTask(fileName: string, arr: Uint8Array, context: Context): boolean {
  // let context: Context = GlobalContext.getContext().getObject("context") as Context
  let data = context.filesDir
  console.error("data + '/' + fileName==" + data + '/' + fileName)
  if (fs.accessSync(data + '/' + fileName)) {
    console.error(`读取文件名, 已存在: ` + fileName);
    return true
  }
  let writer = fs.openSync(data + '/' + fileName, fs.OpenMode.READ_WRITE | fs.OpenMode.CREATE);

  // let result: string = ''
  // console.error(`读取文件名: ` + fileName);
  // try {
  //   result = buffer.from(arr).toString();
  // }catch (error) {
  //   console.error(`读取文件失败, error code: `);
  // }

  fs.writeSync(writer.fd, arr.buffer);
  fs.closeSync(writer);
  console.info("成功写入");
  return true
}

@Concurrent
export async function pakoGzipTestTask(inputData: Uint8Array): Promise<CompressResult> {
  const results: PerformanceResults = {
    deflate: { time: 0, ratio: 0 },
    gzip: { time: 0, ratio: 0 },
    zlib: { time: 0 , ratio: 0 },
    inflate: { time: 0 },
    ungzip: { time: 0 },
    unzlib: { time: 0 }
  }

  // 测试 gzip
  const gzipStart = Date.now()
  const gzipped = zlib4cj.gzip(inputData)
  results.gzip.time = Date.now() - gzipStart
  results.gzip.ratio = (gzipped.length / inputData.length) * 100
  return {
    results,
    compressedData: gzipped
  }
}

@Concurrent
export async function pakoUnGzipTestTask(inputData: Uint8Array): Promise<PerformanceResults> {
  const results: PerformanceResults = {
    deflate: { time: 0, ratio: 0 },
    gzip: { time: 0, ratio: 0 },
    zlib: { time: 0 , ratio: 0 },
    inflate: { time: 0 },
    ungzip: { time: 0 },
    unzlib: { time: 0 }
  }
  // // 测试 ungzip
  const ungzipStart = Date.now()
  zlib4cj.ungzip(inputData)
  results.ungzip.time = Date.now() - ungzipStart

  return results
}

@Concurrent
export async function pakoZlibTestTask(inputData: Uint8Array): Promise<CompressResult> {
  const results: PerformanceResults = {
    deflate: { time: 0, ratio: 0 },
    gzip: { time: 0, ratio: 0 },
    zlib: { time: 0 , ratio: 0 },
    inflate: { time: 0 },
    ungzip: { time: 0 },
    unzlib: { time: 0 }
  }
  // 测试 zlib
  const zlibStart = Date.now()
  const zlibed = zlib4cj.deflate(inputData)
  results.zlib.time = Date.now() - zlibStart
  results.zlib.ratio = (zlibed.length / inputData.length) * 100

  return {
    results,
    compressedData: zlibed
  }
}

@Concurrent
export async function pakoUnZlibTestTask(inputData: Uint8Array): Promise<PerformanceResults> {
  const results: PerformanceResults = {
    deflate: { time: 0, ratio: 0 },
    gzip: { time: 0, ratio: 0 },
    zlib: { time: 0 , ratio: 0 },
    inflate: { time: 0 },
    ungzip: { time: 0 },
    unzlib: { time: 0 }
  }
  const unzlibStart = Date.now()
  zlib4cj.inflate(inputData)
  results.unzlib.time = Date.now() - unzlibStart
  return results
}


@Concurrent
export async function zlib4cjHybirdBenchTestTask(inputData: Uint8Array): Promise<PerformanceResults> {
  const results: PerformanceResults = {
    deflate: { time: 0, ratio: 0 },
    gzip: { time: 0, ratio: 0 },
    zlib: { time: 0 , ratio: 0 },
    inflate: { time: 0 },
    ungzip: { time: 0 },
    unzlib: { time: 0 }
  }

  // 测试 deflate
  const deflateStart = Date.now()
  const deflated = zlib4cj.deflate(inputData)
  results.deflate.time = Date.now() - deflateStart
  results.deflate.ratio = (deflated.length / inputData.length) * 100

  // 测试 inflateRaw
  const inflateRawStart = Date.now()
  zlib4cj.inflate(deflated)
  results.inflate.time = Date.now() - inflateRawStart


  // 测试 gzip
  const gzipStart = Date.now()
  const gzipped = zlib4cj.gzip(inputData)
  results.gzip.time = Date.now() - gzipStart
  results.gzip.ratio = (gzipped.length / inputData.length) * 100

  // // 测试 ungzip
  const ungzipStart = Date.now()
  zlib4cj.ungzip(gzipped)
  results.ungzip.time = Date.now() - ungzipStart


  // 测试 zlib
  const zlibStart = Date.now()
  const zlibed = zlib4cj.deflateRaw(inputData)
  results.zlib.time = Date.now() - zlibStart
  results.zlib.ratio = (deflated.length / inputData.length) * 100

  const unzlibStart = Date.now()
  zlib4cj.inflateRaw(zlibed)
  results.unzlib.time = Date.now() - unzlibStart
  return results
}