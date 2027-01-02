import SceneKit
import SwiftUI

@main struct Television: App {
  var body: some Scene {
    WindowGroup {
      let library = UserDefaults.standard.string(forKey:"drawing") == "722B"
      ZStack {
        Color(white:0.08).ignoresSafeArea()
        HStack(spacing:60) {
          Demonstration()
          VStack(alignment:.leading,spacing:34) {
            if library {
              Text("Exercises").font(.title)
              ForEach(["Squat","Bench press","Barbell row"],id:\.self) { name in
                Button {
                } label: {
                  HStack {
                    Image("move-" + name.lowercased().replacing(" ",with:"-"))
                      .resizable().scaledToFit().frame(width:100,height:100)
                    Text(name)
                    Spacer()
                  }.frame(width:510)
                }
              }
              Button("Start warm-up") {}
            } else {
              Text("Squat").font(.title)
              Text("Rest").foregroundStyle(.secondary)
              Text("1:24").font(.system(size:160,weight:.semibold).monospacedDigit())
              Text("Next: set 3 of 4").font(.title2)
            }
          }.frame(width:620,alignment:.leading)
        }.padding(.horizontal,48)
      }.preferredColorScheme(.dark)
    }
  }
}

struct Demonstration: UIViewRepresentable {
  func makeUIView(context:Context) -> SCNView {
    let theatre = Theatre()
    let view = SCNView()
    let move = Move.named("Squat")
    theatre.fill(CGSize(width:960,height:920),free:CGRect(x:48,y:40,width:864,height:840),above:nil)
    theatre.face(move.turn)
    theatre.show(move,still:0.75,calm:true,row:0)
    theatre.paint(Dictionary(uniqueKeysWithValues:move.main.map { ($0,UIColor(Color.brand)) }
      + move.helps.map { ($0,UIColor(Color.helping)) }),edge:[],dark:true)
    view.scene = theatre.scene
    view.pointOfView = theatre.camera
    view.backgroundColor = .clear
    return view
  }
  func updateUIView(_ view:SCNView,context:Context) {}
}
