import { router } from "@kit.ArkUI";


interface CJLib {
  testCJ(src: string): string
}

@Entry
@Component
struct Index {
  @State message: string = 'Hello World';

  build() {
    Row() {
      Column() {
        // Text(this.message)
        //   .fontSize(50)
        //   .fontWeight(FontWeight.Bold)

        // Row(){
        //   Button("典型fflate").borderRadius(8).margin(20).fontSize(15).fontWeight(FontWeight.Bold).margin({ top: 32 }).padding({ left: 10 }).width('30%').height('50')
        //     .onClick((event?: ClickEvent) => {
        //       router.pushUrl({url: 'pages/calgary/fflateTest'})
        //     })
        //   Button("典型pako").borderRadius(8).margin(20).fontSize(15).fontWeight(FontWeight.Bold).margin({ top: 32 }).padding({ left: 10 }).width('30%').height('50')
        //     .onClick((event?: ClickEvent) => {
        //       router.pushUrl({url: 'pages/calgary/pakoTest'})
        //     })
        //   Button("典型zlib4cj").borderRadius(8).margin(20).fontSize(15).fontWeight(FontWeight.Bold).margin({ top: 32 }).padding({ left: 10 }).width('30%').height('50')
        //     .onClick((event?: ClickEvent) => {
        //       router.pushUrl({url: 'pages/calgary/zlib4cjTest'})
        //     })
        // }

        Row(){
          Button("fflate 测试")
            .borderRadius(8)
            .margin(20)
            .fontSize(15)
            .fontWeight(FontWeight.Bold)
            .margin({ top: 32 })
            .padding({ left: 10 })
            .width('150')
            .height('50')
            .onClick((event?: ClickEvent) => {
              router.pushUrl({url: 'pages/All/fflateAllTest'})
            })
          Button("fflate part测试")
            .borderRadius(8)
            .margin(20)
            .fontSize(15)
            .fontWeight(FontWeight.Bold)
            .margin({ top: 32 })
            .padding({ left: 10 })
            .width('150')
            .height('50')
            .onClick((event?: ClickEvent) => {
              router.pushUrl({url: 'pages/part/fflateTest'})
            })
        }

        Row() {
          Button("pako测试")
            .borderRadius(8)
            .margin(20)
            .fontSize(15)
            .fontWeight(FontWeight.Bold)
            .margin({ top: 32 })
            .padding({ left: 10 })
            .width('150')
            .height('50')
            .onClick((event?: ClickEvent) => {
              router.pushUrl({url: 'pages/pako'})
            })
          Button("pako part测试")
            .borderRadius(8)
            .margin(20)
            .fontSize(15)
            .fontWeight(FontWeight.Bold)
            .margin({ top: 32 })
            .padding({ left: 10 })
            .width('150')
            .height('50')
            .onClick((event?: ClickEvent) => {
              router.pushUrl({url: 'pages/part/pakoTest'})
            })

        }
        Row() {
          Button("zlib4cj 互操作测试")
            .borderRadius(8)
            .margin(20)
            .fontSize(15)
            .fontWeight(FontWeight.Bold)
            .margin({ top: 32 })
            .padding({ left: 10 })
            .width('150')
            .height('50')
            .onClick((event?: ClickEvent) => {
              router.pushUrl({url: 'pages/pakoHybird'})
            })
          Button("zlib4cj 互操作part测试")
            .borderRadius(8)
            .margin(20)
            .fontSize(15)
            .fontWeight(FontWeight.Bold)
            .margin({ top: 32 })
            .padding({ left: 10 })
            .width('150')
            .height('50')
            .onClick((event?: ClickEvent) => {
              router.pushUrl({url: 'pages/part/pako4cjTest'})
            })

        }

        // Row() {
        //   Button("pako-流式测试")
        //     .borderRadius(8)
        //     .margin(20)
        //     .fontSize(15)
        //     .fontWeight(FontWeight.Bold)
        //     .margin({ top: 32 })
        //     .padding({ left: 10 })
        //     .width('150')
        //     .height('50')
        //     .onClick((event?: ClickEvent) => {
        //       router.pushUrl({url: 'pages/part/pakoTestStream'})
        //     })
        //   Button("zlib4cj-流式互操作测试")
        //     .borderRadius(8)
        //     .margin(20)
        //     .fontSize(15)
        //     .fontWeight(FontWeight.Bold)
        //     .margin({ top: 32 })
        //     .padding({ left: 10 })
        //     .width('150')
        //     .height('50')
        //     .onClick((event?: ClickEvent) => {
        //       router.pushUrl({url: 'pages/part/zlib4cjTest'})
        //     })
        // }

        // Row() {
        //   Button("zlib4cj-一次性流式互操作测试")
        //     .borderRadius(8)
        //     .margin(20)
        //     .fontSize(15)
        //     .fontWeight(FontWeight.Bold)
        //     .margin({ top: 32 })
        //     .padding({ left: 10 })
        //     .width('150')
        //     .height('50')
        //     .onClick((event?: ClickEvent) => {
        //       //router.pushUrl({url: 'pages/part/zlib4cjTest'})
        //       router.pushUrl({url: 'pages/part/zlib4cjTestOnce'})
        //     })
        //   Button("zlib4cj-文件互操作测试")
        //     .borderRadius(8)
        //     .margin(20)
        //     .fontSize(15)
        //     .fontWeight(FontWeight.Bold)
        //     .margin({ top: 32 })
        //     .padding({ left: 10 })
        //     .width('150')
        //     .height('50')
        //     .onClick((event?: ClickEvent) => {
        //       router.pushUrl({url: 'pages/part/zlib4cjTestFast'})
        //     })
        // }


      }
      .width('100%')
    }
    .height('100%')
    .width('100%')
  }
}