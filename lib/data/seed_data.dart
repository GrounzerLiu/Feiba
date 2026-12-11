import '../models.dart';

// 本地种子数据：全部为原创演示内容，仅用于界面开发与离线演示，
// 不包含任何真实账号、真实帖子或抓取数据。

DateTime _hoursAgo(int hours) => DateTime.now().subtract(Duration(hours: hours));

TiebaReply _reply(String id, String authorId, String content, int hoursAgo, int likes) {
  return TiebaReply(
    id: id,
    authorId: authorId,
    content: content,
    createdAt: _hoursAgo(hoursAgo),
    likeCount: likes,
  );
}

TiebaThread _thread(
  String id,
  String forumId,
  String authorId,
  String title,
  String content,
  int hoursAgo,
  int likes,
  List<TiebaReply> replies, {
  bool favorited = false,
}) {
  return TiebaThread(
    id: id,
    forumId: forumId,
    authorId: authorId,
    title: title,
    content: content,
    createdAt: _hoursAgo(hoursAgo),
    likeCount: likes,
    favorited: favorited,
    replies: replies,
  );
}

List<TiebaUser> seedUsers() {
  return <TiebaUser>[
    const TiebaUser(id: 'u_me', name: '南城旧友', level: 9, signature: '认真回帖，快乐冲浪', colorSeed: 0xFF2F7D6B),
    const TiebaUser(id: 'u_pixel', name: '像素诗人', level: 12, signature: '用代码记录生活', colorSeed: 0xFF2D5DA3),
    const TiebaUser(id: 'u_shan', name: '山外青山', level: 7, signature: '每周爬一次山', colorSeed: 0xFF3E7C59),
    const TiebaUser(id: 'u_zhou', name: '老周修相机', level: 15, signature: '质保期内随便拆', colorSeed: 0xFFB05C2A),
    const TiebaUser(id: 'u_tang', name: '糖炒栗子', level: 6, signature: '甜食爱好者，探店预备役', colorSeed: 0xFFA33B5E),
    const TiebaUser(id: 'u_code', name: '代码搬运工', level: 11, signature: '能跑就别改', colorSeed: 0xFF5B5BD6),
    const TiebaUser(id: 'u_wan', name: '晚风听雨', level: 8, signature: '夜里更新白天潜水', colorSeed: 0xFF7A4FA3),
    const TiebaUser(id: 'u_travel', name: '旅行日记本', level: 10, signature: '地图上还有很多空白', colorSeed: 0xFF2E86AB),
    const TiebaUser(id: 'u_coffee', name: '咖啡因过量', level: 5, signature: '靠咖啡续命的打工人', colorSeed: 0xFF8A5A2B),
  ];
}

List<Forum> seedForums() {
  return <Forum>[
    const Forum(id: 'f_tech', name: '技术分享吧', description: 'Flutter、Android 与前端开发的经验交流地', memberCount: 128400, threadCount: 34210, colorSeed: 0xFF2D5DA3, isFollowing: true),
    const Forum(id: 'f_photo', name: '摄影入门吧', description: '器材、构图与后期，欢迎新手提问', memberCount: 86300, threadCount: 21980, colorSeed: 0xFFB05C2A, isFollowing: true),
    const Forum(id: 'f_food', name: '美食探店吧', description: '分享值得跑一趟的店和家常做法', memberCount: 96500, threadCount: 27450, colorSeed: 0xFFA33B5E),
    const Forum(id: 'f_trip', name: '旅行攻略吧', description: '路线、预算和避坑经验汇总', memberCount: 55200, threadCount: 13860, colorSeed: 0xFF2E86AB, isFollowing: true),
    const Forum(id: 'f_study', name: '学习打卡吧', description: '每天一点进步，互相监督打卡', memberCount: 43100, threadCount: 19520, colorSeed: 0xFF3E7C59),
    const Forum(id: 'f_digital', name: '数码闲聊吧', description: '手机、电脑与数码配件闲聊', memberCount: 204700, threadCount: 61130, colorSeed: 0xFF5B5BD6),
  ];
}

List<TiebaThread> seedThreads() {
  return <TiebaThread>[
    _thread('t1', 'f_tech', 'u_pixel', 'Flutter 3.x 状态管理选型记录：先别急着上框架', '最近把一个老项目迁到 Flutter，状态管理纠结了很久。我的结论是：页面状态先用 ChangeNotifier，跨页面共享再考虑 Riverpod 这类方案，能少写很多样板代码。大家现在项目里都用哪套？', 2, 128, <TiebaReply>[
      _reply('r1_1', 'u_code', '深有同感。团队项目不大时，官方的 Listenable 完全够用，上框架反而增加学习成本。', 1, 42),
      _reply('r1_2', 'u_me', '同意，我这个 Feiba 就是用 ChangeNotifier 搭的，简单直接。', 1, 18),
      _reply('r1_3', 'u_coffee', '我们组用的 Riverpod，编译期安全确实香，不过上手要花两天。', 0, 9),
    ], favorited: true),
    _thread('t2', 'f_photo', 'u_zhou', '新手第一台相机怎么选？预算三千左右', '主要拍风景和家人，偶尔拍夜景。看了半天参数越看越晕，有没有过来人直接说结论：是要大底还是轻便好带？', 4, 96, <TiebaReply>[
      _reply('r2_1', 'u_shan', '先想清楚愿不愿意带出门。我那台天天背出去的卡片机，画质比不上单反，但拍到的照片多得多。', 3, 31),
      _reply('r2_2', 'u_pixel', '支持二楼，轻便第一。预算三千可以看看上一代的入门微单，镜头群便宜。', 2, 12),
    ]),
    _thread('t3', 'f_food', 'u_tang', '楼下新开的砂锅店测评：人均四十，吃到撑', '招牌是番茄土豆炖牛腩，汤能拌饭吃两碗。缺点是中午排队半小时，建议错峰去。定位放二楼了，自行截图。', 6, 204, <TiebaReply>[
      _reply('r3_1', 'u_me', '番茄牛腩拌饭这个组合很难输，明天就去排队。', 5, 26),
      _reply('r3_2', 'u_coffee', '排队半小时前面要加个前提：必须是饭点。平时人少得很。', 4, 8),
      _reply('r3_3', 'u_wan', '求地址！周末准备去探店。', 3, 5),
    ], favorited: true),
    _thread('t4', 'f_trip', 'u_travel', '三天两晚山里徒步路线：避开人挤人的主景区', '整理了一条冷门路线：第一天住山脚民宿，第二天走到半山腰营地，第三天从后山下到镇上。全程有补给点，预算按人均一千二整理好了，不绕路。', 9, 167, <TiebaReply>[
      _reply('r4_1', 'u_shan', '后山那段天气不好的时候有点滑，建议带登山杖，楼主的清单里记得加上。', 8, 44),
      _reply('r4_2', 'u_travel', '补上了。另外山上没有信号，每家营地都有手绘地图，可以去前台要一张。', 7, 19),
    ]),
    _thread('t5', 'f_study', 'u_wan', '打卡第 100 天：早起确实改变了我的节奏', '一百天前定下六点起床，刚开始痛苦，现在基本自然醒。分享一下我的方法：不设闹钟贪睡，把手机放客厅，靠生物钟起。', 12, 88, <TiebaReply>[
      _reply('r5_1', 'u_coffee', '手机放客厅这招狠。我试过，起床第一件事就是去摸手机……', 10, 15),
    ]),
    _thread('t6', 'f_digital', 'u_code', '换了折叠屏一周后的真实感受：合上那一刻很爽', '本来担心铰链和续航，结果一周下来最满意的是单手能握住，展开看文档不用缩在一起。重量比想象中轻，办公场景意外好用。', 16, 312, <TiebaReply>[
      _reply('r6_1', 'u_pixel', '展开看文档这点我深有体会，左右分屏查资料效率高很多。', 15, 37),
      _reply('r6_2', 'u_tang', '就是价格劝退，钱包在哭。', 14, 22),
      _reply('r6_3', 'u_zhou', '铰链耐用性等半年再看，现在下结论还早。', 13, 11),
    ]),
    _thread('t7', 'f_tech', 'u_code', '给新手的 Git 急救：误删分支怎么恢复', '误删分支先别慌，git reflog 里通常能找到最后一次提交的哈希，checkout 出来就是。文末附上我常用的别名配置，复制即用。', 20, 143, <TiebaReply>[
      _reply('r7_1', 'u_pixel', '关键命令收藏了，顺便推荐把 reflog 有效期调长，默认九十天够用。', 19, 28),
    ]),
    _thread('t8', 'f_photo', 'u_shan', '清晨六点的水库：雾气散场前十分钟', '守了三天才等到无风的早晨，雾在太阳出来前十分钟刚好散开，水面像镜子。参数用的是小光圈慢快门，手持也能拍稳。', 26, 229, <TiebaReply>[
      _reply('r8_1', 'u_travel', '这个时间点值得早起。为了一张照片守三天，很有耐心。', 24, 33),
      _reply('r8_2', 'u_zhou', '慢快门手持三张里挑一张最稳的，老办法很管用。', 22, 9),
    ], favorited: true),
    _thread('t9', 'f_food', 'u_me', '周末自制卤味拼盘：卤蛋、鸡翅、豆干全搞定', '买了一锅卤料包自己配比，鸡翅提前划刀更入味。提醒一句：豆干下锅时间短，晚点放，不然会发硬。配方比例放回复里了。', 30, 76, <TiebaReply>[
      _reply('r9_1', 'u_tang', '豆干发硬这条是坑，我上次就是全程下锅嚼不动。', 28, 14),
    ]),
    _thread('t10', 'f_study', 'u_pixel', '番茄钟用腻了，换成任务清单打卡反而坚持得更久', '时间块容易被打断，改成每天列三件最重要的事，完成后打勾。坚持两周，比之前番茄钟的完成率还高。', 48, 61, <TiebaReply>[
      _reply('r10_1', 'u_wan', '三件事很克制，每天目标小反而容易坚持。', 40, 7),
    ]),
    _thread('t11', 'f_trip', 'u_shan', '高铁沿线小城两日游：比热门城市便宜一半', '挑了两个高铁一小时的小城，住普通宾馆吃本地馆子，两天人均八百。详细路线和车次时间整理在正文里，按图索骥即可。', 72, 118, <TiebaReply>[
      _reply('r11_1', 'u_travel', '小城路线我最爱，节奏慢还省钱。补充一个：周一很多小馆子休息，别跑空。', 60, 21),
    ]),
    _thread('t12', 'f_digital', 'u_zhou', '给相机配卡的血泪史：高速卡和普通卡的差别', '连拍时普通卡会明显掉速，运动会拍了两百张就得停下来等缓冲。给有同样需求的朋友：看准写入速度而不是容量。', 96, 84, <TiebaReply>[
      _reply('r12_1', 'u_shan', '掉速那段太真实了，关键瞬间就是等不起。', 90, 12),
    ]),
  ];
}
