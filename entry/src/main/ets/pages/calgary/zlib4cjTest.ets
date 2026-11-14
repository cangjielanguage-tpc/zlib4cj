/*
 * Copyright (C) 2023 Huawei Device Co., Ltd.
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

import taskpool from '@ohos.taskpool';
import { DataSize, PerformanceResults, readRawFileUint8Array } from '../../utils/TaskUtil';
import { CalgarypakoHybirdBenchTestTask } from '../../utils/calgaryTestTask';
import hilog from '@ohos.hilog';

@Entry
@Component
struct Index {
  @State performanceResults: string = ''
  @State isTesting: boolean = false
  @State currentStatus: string = ''
  type: string = 'zlib4cj Calgary Corpus'


  // 修改 runPerformanceTest 方法
  private async runPerformanceTest(data: Uint8Array, sss: Function) {
    const task = new taskpool.Task(sss, data)
    return await taskpool.execute(task)
  }

  // 执行所有大小的性能测试
  async performanceTest() {
    this.isTesting = true
    this.performanceResults = '开始性能测试...\n'

    const testFiles: DataSize[] = [
      { size: '1KB', name: 'calgary/a.txt' },
      { size: '98KB', name: 'calgary/aaa.txt' },
      { size: '149KB', name: 'calgary/alice29.txt' },
      { size: '98KB', name: 'calgary/alphabet.txt' },
      { size: '127KB', name: 'calgary/asyoulik.txt' },
      { size: '115KB', name: 'calgary/bib' },
      { size: '3982KB', name: 'calgary/bible.txt' },
      { size: '751KB', name: 'calgary/book1' },
      { size: '612KB', name: 'calgary/book2' },
      { size: '25KB', name: 'calgary/cp.html' },
      { size: '4530KB', name: 'calgary/E.coli' },
      { size: '12KB', name: 'calgary/fields.c' },
      { size: '100KB', name: 'calgary/geo' },
      { size: '4KB', name: 'calgary/grammar.lsp' },
      { size: '1006KB', name: 'calgary/kennedy.xls' },
      { size: '417KB', name: 'calgary/lcet10.txt' },
      { size: '379KB', name: 'calgary/news' },
      { size: '21KB', name: 'calgary/obj1' },
      { size: '242KB', name: 'calgary/obj2' },
      { size: '54KB', name: 'calgary/paper1' },
      { size: '82KB', name: 'calgary/paper2' },
      { size: '47KB', name: 'calgary/paper3' },
      { size: '14KB', name: 'calgary/paper4' },
      { size: '12KB', name: 'calgary/paper5' },
      { size: '39KB', name: 'calgary/paper6' },
      { size: '977KB', name: 'calgary/pi.txt' },
      { size: '502KB', name: 'calgary/pic' },
      { size: '471KB', name: 'calgary/plrabn12.txt' },
      { size: '41KB', name: 'calgary/progc' },
      { size: '73KB', name: 'calgary/progl' },
      { size: '51KB', name: 'calgary/progp' },
      { size: '502KB', name: 'calgary/ptt5' },
      { size: '98KB', name: 'calgary/random.txt' },
      { size: '38KB', name: 'calgary/sum' },
      { size: '92KB', name: 'calgary/trans' },
      { size: '2416KB', name: 'calgary/world192.txt' },
      { size: '5KB', name: 'calgary/xargs.1' }
    ]

    try {
      let results: string[] = []
      for (const file of testFiles) {
        this.currentStatus = `正在读取 ${file.name} (${file.size})...`
        this.performanceResults = this.currentStatus + '\n'

        // 从资源文件读取数据
        const testData = readRawFileUint8Array(file.name);
        let size = testData.byteLength
        let p = 1000000000 / 1048576
        this.currentStatus = `正在测试 ${file.name} 数据...`
        this.performanceResults = this.currentStatus + '\n'
        const result = await this.runPerformanceTest(testData, CalgarypakoHybirdBenchTestTask);
        let presult = result as PerformanceResults
        const resultString = `
${file.name} (${file.size}) 测试结果:
[deflate]:
${presult.deflate.time}ns (压缩率: ${presult.deflate.ratio.toFixed(2)}%), (压缩速率: ${(size/presult.deflate.time * p).toFixed(4)} MB/s)
[inflate]:
${presult.inflate.time}ns (解压速率: ${(size/presult.deflate.time * p).toFixed(4)} MB/s)
[gzip]:
${presult.gzip.time}ns (压缩率: ${presult.gzip.ratio.toFixed(2)}%), (压缩速率: ${(size/presult.deflate.time * p).toFixed(4)} MB/s)
[ungzip]:
${presult.ungzip.time}ns (解压速率: ${(size/presult.deflate.time * p).toFixed(4)} MB/s)
[zlib]:
${presult.zlib.time}ns (压缩率: ${presult.zlib.ratio.toFixed(2)}%), (压缩速率: ${(size/presult.deflate.time * p).toFixed(4)} MB/s)
[unzlib]:
${presult.unzlib.time}ns (解压速率: ${(size/presult.deflate.time * p).toFixed(4)} MB/s)`

        results.push(resultString)
      }

      this.currentStatus = '测试完成'
      this.performanceResults = results.join('\n')
      for (let i = 0; i < results.length; i++) {
        hilog.error(0x00123, 'calgary', results[i].toString());
      }
      hilog.error(0x00123, '测试完成', this.performanceResults)
    } catch (error) {
      this.currentStatus = '测试失败'
      this.performanceResults = `测试失败: ${error.message}`
    } finally {
      this.isTesting = false
    }
  }

  build() {
    Flex({ direction: FlexDirection.Column, alignItems: ItemAlign.Start }) {
      Scroll() {
        Column({ space: 12 }) {
          // 添加性能测试按钮
          Button(`${this.type} 性能测试`, { type: ButtonType.Normal })
            .fontSize(18)
            .fontColor('#000')
            .height(60)
            .width(300)
            .margin({ top: 20 })
            .backgroundColor('#12939f')
            .enabled(!this.isTesting)
            .onClick(() => {
              this.performanceTest()
            })

          // 显示当前状态
          if (this.currentStatus) {
            Text(this.currentStatus)
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .margin({ top: 12 })
          }

          // 显示性能测试结果
          if (this.performanceResults) {
            Text(this.performanceResults)
              .fontSize(12)
              .margin({ top: 20, bottom: 20 })
              .padding(16)
              .backgroundColor('#f5f5f5')
              .width('90%')
          }
        }
      }
    }
  }
}