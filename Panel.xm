// Panel.xm — Aurora 设置面板（复刻截图里那套界面）
//
// 不依赖宿主 App 的任何类名：自己起一个悬浮球，点开就是设置页。
// 数据存 NSUserDefaults，跟着 App 沙盒走。

#import <UIKit/UIKit.h>
#import <objc/runtime.h>

#define AURORA_DEFAULTS [NSUserDefaults standardUserDefaults]
#define KEY_DIAMOND   @"aurora.diamond"
#define KEY_LEVEL     @"aurora.level"
#define KEY_GIFT      @"aurora.giftOn"
#define KEY_RANK      @"aurora.rankOn"
#define KEY_BADGE     @"aurora.badgeOn"
#define KEY_PANEL     @"aurora.panelPos"

// ---------- 配置读写 ----------
long long AuroraDiamond(void) {
    NSNumber *n = [AURORA_DEFAULTS objectForKey:KEY_DIAMOND];
    return n ? n.longLongValue : 156806;
}
void AuroraSetDiamond(long long v) {
    [AURORA_DEFAULTS setObject:@(v) forKey:KEY_DIAMOND];
    [AURORA_DEFAULTS synchronize];
}
long long AuroraLevel(void) {
    NSNumber *n = [AURORA_DEFAULTS objectForKey:KEY_LEVEL];
    return n ? n.longLongValue : 45;
}
BOOL AuroraBool(NSString *key, BOOL dflt) {
    id v = [AURORA_DEFAULTS objectForKey:key];
    return v ? [v boolValue] : dflt;
}
void AuroraSetBool(NSString *key, BOOL v) {
    [AURORA_DEFAULTS setObject:@(v) forKey:key];
    [AURORA_DEFAULTS synchronize];
}

// ---------- 面板 ----------
@interface AuroraPanel : UIViewController <UITableViewDataSource, UITableViewDelegate, UITextFieldDelegate>
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) UILabel *balanceLabel;
@property (nonatomic, strong) NSArray *switches;
@property (nonatomic, strong) NSArray *switchKeys;
@end

@implementation AuroraPanel

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"直播间本地刷礼物";
    self.view.backgroundColor = [UIColor systemGroupedBackgroundColor];

    self.table = [[UITableView alloc] initWithFrame:self.view.bounds style:UITableViewStyleInsetGrouped];
    self.table.dataSource = self;
    self.table.delegate = self;
    self.table.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.view addSubview:self.table];

    self.navigationItem.rightBarButtonItem =
        [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemDone
                                                      target:self action:@selector(close)];

    self.switches = @[@"开启本地刷礼物", @"同步上「在线观众榜」", @"公屏财富等级徽章"];
    self.switchKeys = @[KEY_GIFT, KEY_RANK, KEY_BADGE];
}

- (void)close { [self dismissViewControllerAnimated:YES completion:nil]; }

// 顶部大卡
- (UIView *)headerCard {
    UIView *card = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 0, 190)];
    card.backgroundColor = [UIColor colorWithRed:0.05 green:0.42 blue:0.42 alpha:1.0];

    UILabel *dot = [[UILabel alloc] initWithFrame:CGRectMake(20, 18, 8, 8)];
    dot.backgroundColor = [UIColor colorWithRed:0.08 green:0.72 blue:0.65 alpha:1.0];
    dot.layer.cornerRadius = 4;
    dot.clipsToBounds = YES;
    [card addSubview:dot];

    UILabel *on = [[UILabel alloc] initWithFrame:CGRectMake(34, 12, 160, 20)];
    on.text = @"已开启 · 零扣钻";
    on.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
    on.textColor = [UIColor whiteColor];
    [card addSubview:on];

    UILabel *lv = [[UILabel alloc] initWithFrame:CGRectMake(card.bounds.size.width - 90, 12, 70, 20)];
    lv.text = [NSString stringWithFormat:@"Lv.%lld", AuroraLevel()];
    lv.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    lv.textColor = [UIColor colorWithRed:1.0 green:0.82 blue:0.42 alpha:1.0];
    lv.textAlignment = NSTextAlignmentRight;
    lv.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin;
    lv.tag = 901;
    [card addSubview:lv];

    UILabel *cap = [[UILabel alloc] initWithFrame:CGRectMake(20, 44, 300, 18)];
    cap.text = @"本地虚拟钻石余额（仅本机显示 · 零扣真钻）";
    cap.font = [UIFont systemFontOfSize:12];
    cap.textColor = [UIColor colorWithWhite:1 alpha:0.72];
    [card addSubview:cap];

    UILabel *num = [[UILabel alloc] initWithFrame:CGRectMake(20, 66, 320, 44)];
    num.text = [NSString stringWithFormat:@"%lld 钻", AuroraDiamond()];
    num.font = [UIFont systemFontOfSize:34 weight:UIFontWeightBold];
    num.textColor = [UIColor whiteColor];
    num.tag = 900;
    [card addSubview:num];

    NSArray *titles = @[@"+100万钻", @"设为 999 万", @"Lv.68", @"Lv.75"];
    CGFloat w = (card.bounds.size.width - 40 - 30) / 4.0;
    for (int i = 0; i < titles.count; i++) {
        UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
        b.frame = CGRectMake(20 + i * (w + 10), 124, w, 42);
        [b setTitle:titles[i] forState:UIControlStateNormal];
        [b setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
        b.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
        b.backgroundColor = [UIColor colorWithWhite:1 alpha:0.16];
        b.layer.cornerRadius = 10;
        b.tag = 100 + i;
        [b addTarget:self action:@selector(quickAction:) forControlEvents:UIControlEventTouchUpInside];
        b.autoresizingMask = UIViewAutoresizingFlexibleWidth;
        [card addSubview:b];
    }
    return card;
}

- (void)quickAction:(UIButton *)sender {
    long long v = AuroraDiamond();
    switch (sender.tag) {
        case 100: v += 1000000; break;
        case 101: v = 9990000; break;
        case 102: [AURORA_DEFAULTS setObject:@(68) forKey:KEY_LEVEL]; break;
        case 103: [AURORA_DEFAULTS setObject:@(75) forKey:KEY_LEVEL]; break;
        default: break;
    }
    if (sender.tag <= 101) AuroraSetDiamond(v);
    [self refreshHeader];
}

- (void)refreshHeader {
    UILabel *num = [self.view viewWithTag:900];
    UILabel *lv = [self.view viewWithTag:901];
    if (num) num.text = [NSString stringWithFormat:@"%lld 钻", AuroraDiamond()];
    if (lv) lv.text = [NSString stringWithFormat:@"Lv.%lld", AuroraLevel()];
}

#pragma mark - 表格

- (NSInteger)numberOfSectionsInTableView:(UITableView *)t { return 2; }

- (NSInteger)tableView:(UITableView *)t numberOfRowsInSection:(NSInteger)s {
    return s == 0 ? 1 : self.switches.count + 1;
}

- (NSString *)tableView:(UITableView *)t titleForHeaderInSection:(NSInteger)s {
    return s == 0 ? nil : @"神豪体验配置";
}

- (UITableViewCell *)tableView:(UITableView *)t cellForRowAtIndexPath:(NSIndexPath *)ip {
    static NSString *cid = @"aurora-cell";
    UITableViewCell *cell = [t dequeueReusableCellWithIdentifier:cid];
    if (!cell) cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:cid];

    if (ip.section == 0) {
        cell.textLabel.text = @"自定义本地钻石数";
        cell.detailTextLabel.text = @"点这里输入任意虚拟余额";
        cell.detailTextLabel.textColor = [UIColor secondaryLabelColor];
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        cell.textLabel.textColor = [UIColor labelColor];
        return cell;
    }

    if (ip.row < self.switches.count) {
        cell.textLabel.text = self.switches[ip.row];
        cell.detailTextLabel.text = ip.row == 0 ? @"原生面板直接送礼，零扣真实钻石" : @"";
        cell.accessoryView = nil;
        UISwitch *sw = [[UISwitch alloc] init];
        sw.onTintColor = [UIColor colorWithRed:0.08 green:0.72 blue:0.65 alpha:1.0];
        sw.on = AuroraBool(self.switchKeys[ip.row], YES);
        sw.tag = ip.row;
        [sw addTarget:self action:@selector(toggle:) forControlEvents:UIControlEventValueChanged];
        cell.accessoryView = sw;
        return cell;
    }

    cell.textLabel.text = @"重置本场贡献与余额";
    cell.textLabel.textColor = [UIColor systemRedColor];
    cell.detailTextLabel.text = @"清空累计贡献并恢复默认钻石";
    cell.accessoryView = nil;
    return cell;
}

- (void)toggle:(UISwitch *)sw {
    AuroraSetBool(self.switchKeys[sw.tag], sw.on);
}

- (void)tableView:(UITableView *)t didSelectRowAtIndexPath:(NSIndexPath *)ip {
    [t deselectRowAtIndexPath:ip animated:YES];
    if (ip.section == 0) { [self editDiamond]; return; }
    if (ip.row == self.switches.count) {
        AuroraSetDiamond(156806);
        [AURORA_DEFAULTS setObject:@(45) forKey:KEY_LEVEL];
        for (NSString *k in self.switchKeys) AuroraSetBool(k, YES);
        [t reloadData];
        [self refreshHeader];
    }
}

- (void)editDiamond {
    UIAlertController *ac = [UIAlertController alertControllerWithTitle:@"自定义本地钻石"
                                                              message:@"输入任意数字，只改本机显示"
                                                       preferredStyle:UIAlertControllerStyleAlert];
    [ac addTextFieldWithConfigurationHandler:^(UITextField *tf) {
        tf.keyboardType = UIKeyboardTypeNumberPad;
        tf.text = [NSString stringWithFormat:@"%lld", AuroraDiamond()];
        tf.delegate = self;
    }];
    [ac addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    __weak typeof(self) weakSelf = self;
    [ac addAction:[UIAlertAction actionWithTitle:@"确定" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        long long v = ac.textFields.firstObject.text.longLongValue;
        if (v < 0) v = 0;
        AuroraSetDiamond(v);
        [weakSelf refreshHeader];
    }]];
    [self presentViewController:ac animated:YES completion:nil];
}

- (UIView *)tableView:(UITableView *)t viewForHeaderInSection:(NSInteger)s {
    return s == 0 ? [self headerCard] : nil;
}

- (CGFloat)tableView:(UITableView *)t heightForHeaderInSection:(NSInteger)s {
    return s == 0 ? 190 : UITableViewAutomaticDimension;
}

@end

// ---------- 悬浮球 ----------
static UIButton *gOrb = nil;

static void AuroraInstallOrb(UIWindow *window) {
    if (gOrb) return;
    UIButton *b = [UIButton buttonWithType:UIButtonTypeCustom];
    b.frame = CGRectMake(16, 140, 48, 48);
    b.backgroundColor = [UIColor colorWithWhite:0.1 alpha:0.86];
    b.layer.cornerRadius = 24;
    b.layer.shadowColor = [UIColor blackColor].CGColor;
    b.layer.shadowOpacity = 0.28;
    b.layer.shadowRadius = 8;
    b.layer.shadowOffset = CGSizeMake(0, 3);
    [b setTitle:@"A" forState:UIControlStateNormal];
    [b setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    b.titleLabel.font = [UIFont systemFontOfSize:20 weight:UIFontWeightBold];
    [b addTarget:[AuroraPanel class] action:@selector(presentFromButton:) forControlEvents:UIControlEventTouchUpInside];
    objc_setAssociatedObject(b, @selector(presentFromButton:), window, OBJC_ASSOCIATION_ASSIGN);
    [window addSubview:b];

    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:[AuroraPanel class]
                                                                        action:@selector(handlePan:)];
    [b addGestureRecognizer:pan];

    gOrb = b;
}

@implementation AuroraPanel (Orb)

+ (void)presentFromButton:(UIButton *)sender {
    UIWindow *w = objc_getAssociatedObject(sender, @selector(presentFromButton:));
    if (!w) w = sender.window;
    UIViewController *root = w.rootViewController;
    if (!root) return;

    AuroraPanel *p = [[AuroraPanel alloc] init];
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:p];
    nav.modalPresentationStyle = UIModalPresentationPageSheet;
    [root presentViewController:nav animated:YES completion:nil];
}

+ (void)handlePan:(UIPanGestureRecognizer *)g {
    UIView *v = g.view;
    CGPoint t = [g translationInView:v.superview];
    v.center = CGPointMake(v.center.x + t.x, v.center.y + t.y);
    [g setTranslation:CGPointZero inView:v.superview];
    // 别拖出屏幕
    CGRect bounds = v.superview.bounds;
    CGFloat half = v.bounds.size.width / 2;
    v.center = CGPointMake(MIN(MAX(v.center.x, half), bounds.size.width - half),
                           MIN(MAX(v.center.y, half + 60), bounds.size.height - half));
}

@end

// ---------- 装配 ----------
__attribute__((constructor)) static void AuroraPanelInit(void) {
    @autoreleasepool {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.0 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{
            UIWindow *w = UIApplication.sharedApplication.keyWindow;
            if (!w) {
                for (UIWindow *win in UIApplication.sharedApplication.windows)
                    if (win.isKeyWindow) { w = win; break; }
            }
            if (w) AuroraInstallOrb(w);
        });
    }
}
