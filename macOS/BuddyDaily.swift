import Cocoa
let args=CommandLine.arguments
let prefs=UserDefaults.standard
let now=Date()
let fmt=DateFormatter()
fmt.dateFormat="yyyy-MM-dd"
let day=fmt.string(from:now)
let root=FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support/BuddyDaily")
func finish(_ msg:String,_ ok:Bool=false)->Never {
    print(msg)
    if !args.contains("--test") {
        let line="\(Date())  \(msg)\n"
        let file=root.appendingPathComponent("status.log")
        try? FileManager.default.createDirectory(at:root,withIntermediateDirectories:true)
        let previous=(try? String(contentsOf:file,encoding:.utf8)) ?? ""
        try? (String(previous.suffix(30000))+line).write(to:file,atomically:true,encoding:.utf8)
        if ok { prefs.set(day,forKey:"done"); prefs.synchronize() }
    }
    exit(ok ? 0 : 1)
}
enum Step {case wait, done, claim, gift, menu, station}
func decide(_ labels:[String],_ buttons:[String],_ opened:Bool,_ sent:Bool)->Step {
    guard !labels.isEmpty else{return .wait}
    let card=labels.contains("Buddy加油站") && labels.contains{$0.contains("每日可领")} && labels.contains{$0.contains("积分")}
    if card && labels.contains("今日已领取"){return .done}
    if opened && labels.contains("领取成功") && !labels.contains("立即领取") {return .done}
    if opened && !sent && buttons.contains("领取今日礼包") && labels.contains(where:{$0.contains("签到") || $0.contains("加油站")}) {return .gift}
    if opened {return .wait}
    if card && buttons.contains("立即领取"){return .claim}
    if buttons.contains(where:{$0.hasPrefix("Buddy加油站") && $0 != "Buddy加油站"}){return .station}
    return card ? .wait : .menu
}
if args.contains("--test"){
    let a=["示例账户"], c=a+["Buddy加油站","每日可领100积分"]
    precondition(decide(c,["立即领取"],false,false) == .claim)
    precondition(decide(c+["今日已领取"],[],false,false) == .done)
    precondition(decide(a+["领取成功"],["去邀约"],false,false) == .menu)
    precondition(decide(a,["Buddy加油站去邀约"],false,false) == .station)
    precondition(decide([],["立即领取"],false,false) == .wait)
    precondition(decide(c,["购买积分"],false,false) == .wait)
    precondition(decide(c,["领取今日礼包"],true,false) == .gift)
    precondition(decide(c,["领取今日礼包"],true,true) == .wait)
    finish("8 tests passed",true)
}
let setup=args.contains("--setup")
if !setup && (Calendar.current.component(.hour,from:now)<9 || prefs.string(forKey:"done")==day){exit(0)}
let opts=["AXTrustedCheckOptionPrompt":setup] as CFDictionary
guard AXIsProcessTrustedWithOptions(opts) else{finish("请在系统设置的隐私与安全性 → 辅助功能中允许 BuddyDaily")}
if setup {exit(0)}
let id="com.tencent.workbuddy.mac"
let url=URL(fileURLWithPath:"/Applications/WorkBuddy.app")
guard Bundle(url:url)?.bundleIdentifier==id else{finish("未找到 WorkBuddy")}
NSWorkspace.shared.open(url)
func attr(_ e:AXUIElement,_ key:String)->CFTypeRef?{
    var v:CFTypeRef?
    AXUIElementCopyAttributeValue(e,key as CFString,&v)
    return v
}
struct Node {
    let e:AXUIElement
    let role:String
    let label:String
}
func scan(_ e:AXUIElement,_ depth:Int,_ nodes:inout [Node]){
    if depth>26 || nodes.count>1600{return}
    let role=attr(e,"AXRole") as? String ?? ""
    if ["AXTextArea","AXTextField","AXMenuBar"].contains(role){return}
    if ["AXStaticText","AXButton","AXPopUpButton","AXMenuItem","AXHeading"].contains(role){
        let s=["AXTitle","AXDescription","AXValue"].compactMap{attr(e,$0) as? String}.first{!$0.isEmpty} ?? ""
        nodes.append(Node(e:e,role:role,label:s.filter{!$0.isWhitespace}))
    }
    for child in attr(e,"AXChildren") as? [AXUIElement] ?? [] {scan(child,depth+1,&nodes)}
}
var menu=false,station=false,opened=false,sent=false,oldSuccess=false
let end=Date().addingTimeInterval(48)
while Date()<end {
    Thread.sleep(forTimeInterval:1.4)
    guard let p=NSRunningApplication.runningApplications(withBundleIdentifier:id).first else{continue}
    let app=AXUIElementCreateApplication(p.processIdentifier)
    AXUIElementSetMessagingTimeout(app,2)
    AXUIElementSetAttributeValue(app,"AXManualAccessibility" as CFString,kCFBooleanTrue)
    guard let w=(attr(app,"AXWindows") as? [AXUIElement])?.first else{continue}
    var nodes=[Node]()
    scan(w,0,&nodes)
    let accounts=nodes.indices.filter { i in
        guard nodes[i].role=="AXPopUpButton", !nodes[i].label.isEmpty else{return false}
        return nodes.dropFirst(i+1).first(where:{$0.role=="AXButton" || $0.role=="AXPopUpButton"})?.label=="消息中心"
    }
    guard accounts.count==1, let account=accounts.first else{continue}
    let cardNodes=Array(nodes[..<account].suffix(18))
    let labels=nodes.map{$0.label}
    let b=nodes.filter{["AXButton","AXPopUpButton","AXMenuItem"].contains($0.role)}
    if !opened {oldSuccess=labels.contains("领取成功")}
    let action=decide(labels.filter{!oldSuccess || $0 != "领取成功"},b.map{$0.label},opened,sent)
    let target:[Node]
    switch action{
    case .wait: continue
    case .done:finish("今日已领取",true)
    case .menu:
        if menu || station {continue}
        target=[nodes[account]]
        menu=true
    case .station:
        if station {continue}
        target=b.filter{$0.label.hasPrefix("Buddy加油站") && $0.label != "Buddy加油站"}
        station=true
    case .claim:
        guard cardNodes.contains(where:{$0.label=="Buddy加油站"}),cardNodes.contains(where:{$0.label.contains("每日可领")}) else{continue}
        target=cardNodes.filter{$0.role=="AXButton" && $0.label=="立即领取"}
        opened=true
    case .gift:
        target=b.filter{$0.label=="领取今日礼包"}
        sent=true
    }
    guard target.count==1, (attr(target[0].e,"AXEnabled") as? Bool) != false,
        AXUIElementPerformAction(target[0].e,"AXPress" as CFString) == .success else{finish("无法唯一确认或操作按钮，请手动检查")}
}
finish("未确认领取，请检查登录、侧边栏和活动状态")
